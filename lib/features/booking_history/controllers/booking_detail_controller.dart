import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/tourist_model.dart';
import 'package:dat_tour_du_lich/data/models/review_model.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tourist_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/review_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import 'package:dat_tour_du_lich/core/widgets/dialog_templates.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'dart:developer' as developer;

/// Controller quản lý chi tiết của một booking
class BookingDetailController extends GetxController {
  final BookingRepository _bookingRepository;
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final TouristRepository _touristRepository;
  final ReviewRepository _reviewRepository;
  final TourImageRepository _tourImageRepository;

  BookingDetailController({
    required BookingRepository bookingRepository,
    required TripRepository tripRepository,
    required TourRepository tourRepository,
    required TouristRepository touristRepository,
    required ReviewRepository reviewRepository,
    required TourImageRepository tourImageRepository,
  })  : _bookingRepository = bookingRepository,
        _tripRepository = tripRepository,
        _tourRepository = tourRepository,
        _touristRepository = touristRepository,
        _reviewRepository = reviewRepository,
        _tourImageRepository = tourImageRepository;

  // State management
  final RxBool isLoading = true.obs;
  final Rxn<Booking> booking = Rxn<Booking>();
  final Rxn<Trip> trip = Rxn<Trip>();
  final Rxn<Tour> tour = Rxn<Tour>();
  final Rx<List<Tourist>> tourists = Rx<List<Tourist>>([]);

  // Review tracking
  final RxBool hasExistingReview = false.obs;
  final Rxn<Review> existingReview = Rxn<Review>();

  // Tour image tracking
  final RxString tourDefaultImageUrl = ''.obs;

  // Current UI status - để force update UI khi cần
  final Rx<BookingStatus?> currentBookingStatus = Rx<BookingStatus?>(null);

  // Refund amount tracking
  final RxDouble refundAmount = 0.0.obs;
  final RxString refundMessage = ''.obs;
  final RxBool isCalculatingRefund = false.obs;

  // Booking ID từ arguments
  String? bookingId;

  @override
  void onInit() {
    super.onInit();
    // Lấy bookingId từ arguments
    bookingId = Get.arguments as String?;
    if (bookingId != null) {
      _loadBookingDetails();
    } else {
      developer.log(
        'Không nhận được bookingId từ arguments',
        name: 'BookingDetailController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không tìm thấy thông tin booking',
      );
      isLoading.value = false;
    }
  }

  /// Load tất cả thông tin chi tiết liên quan đến booking
  Future<void> _loadBookingDetails() async {
    try {
      developer.log(
        'Bắt đầu load chi tiết booking: $bookingId',
        name: 'BookingDetailController',
      );

      // Lấy thông tin booking trước
      final bookingData = await _bookingRepository.getBookingById(bookingId!);
      if (bookingData == null) {
        throw Exception('Không tìm thấy booking');
      }
      booking.value = bookingData;
      // Cập nhật trạng thái UI
      currentBookingStatus.value = bookingData.bookingStatus;

      // Sau đó load thông tin trip trước để lấy tourId
      final tripData = await _tripRepository.getTripById(bookingData.tripId);
      if (tripData == null) {
        throw Exception('Không tìm thấy thông tin chuyến đi');
      }
      trip.value = tripData;

      // Sau đó load song song các thông tin còn lại
      final results = await Future.wait([
        _tourRepository.getTourById(tripData.tourId),
        _touristRepository.getTouristsByBookingId(bookingId!),
        _checkExistingReview(bookingId!),
        _loadTourDefaultImage(tripData.tourId),
      ]);

      // Gán kết quả
      tour.value = results[0] as Tour?;
      tourists.value = results[1] as List<Tourist>;

      developer.log(
        'Đã load xong chi tiết booking với ${tourists.value.length} hành khách',
        name: 'BookingDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi khi load chi tiết booking: $e',
        name: 'BookingDetailController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin booking',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Hủy booking - 2-step flow với tính toán refund
  Future<void> cancelBooking() async {
    if (bookingId == null || booking.value == null || trip.value == null) {
      return;
    }

    // Step 1: Tính toán số tiền hoàn trả
    await _calculateRefundAmount();

    // Step 2: Hiển thị dialog template 2 bước
    final confirmed = await DialogTemplates.showCancelBookingConfirmation(
      refundMessage: refundMessage.value,
      refundAmount: refundAmount.value,
    );

    if (!confirmed) return;

    try {
      isLoading.value = true; // Báo hiệu đang xử lý

      developer.log(
        'Bắt đầu hủy booking: $bookingId',
        name: 'BookingDetailController',
      );

      // Gọi repository để cancel booking
      await _bookingRepository.cancelBooking(bookingId: bookingId!);

      // Lấy lại booking data sau khi cancel để có thông tin refund
      final updatedBooking =
          await _bookingRepository.getBookingById(bookingId!);

      if (updatedBooking == null) {
        throw Exception('Không thể lấy thông tin booking sau khi hủy');
      }

      // Cập nhật trạng thái booking ngay lập tức trong UI
      currentBookingStatus.value = BookingStatus.canceled;
      booking.value = updatedBooking;
      // Force trigger UI update
      booking.refresh();

      developer.log(
        'Đã cập nhật UI booking status thành: ${currentBookingStatus.value}',
        name: 'BookingDetailController',
      );

      // Hiển thị thông báo thành công với thông tin refund
      String successMessage = 'Đã hủy tour thành công';
      if (updatedBooking.refundAmount != null &&
          updatedBooking.refundAmount! > 0) {
        successMessage +=
            '. Số tiền hoàn trả: ${_formatCurrency(updatedBooking.refundAmount!)}';
      }

      SnackbarHelper.showSuccess(
          title: 'Thành công',
          message: successMessage,
          duration: const Duration(seconds: 2));

      developer.log(
        'Đã hủy booking thành công: $bookingId',
        name: 'BookingDetailController',
      );

      // Delay một chút trước khi refresh để người dùng thấy thay đổi UI
      await Future.delayed(const Duration(milliseconds: 500));

      // Tự động refresh lại dữ liệu để đảm bảo sync với server
      await refreshData();
    } catch (e) {
      developer.log(
        'Lỗi khi hủy booking: $e',
        name: 'BookingDetailController',
      );

      // Hiển thị lỗi chi tiết từ repository
      SnackbarHelper.showError(
          title: 'Lỗi', message: e.toString().replaceFirst("Exception: ", ""));
    } finally {
      isLoading.value = false;
    }
  }

  /// Refresh lại dữ liệu
  Future<void> refreshData() async {
    if (bookingId != null) {
      // Không set isLoading ở đây vì có thể đã được set ở nơi khác
      await _loadBookingDetails();
    }
  }

  /// Điều hướng đến màn hình thanh toán
  void navigateToPayment() {
    if (booking.value == null) return;

    developer.log(
      'Navigate to payment for booking: $bookingId',
      name: 'BookingDetailController',
    );

    // Điều hướng đến màn hình đặt cọc/thanh toán
    Get.toNamed(
      AppRoutes.DEPOSIT_PAYMENT,
      arguments: booking.value,
    );
  }

  /// Điều hướng đến màn hình viết review
  ///
  /// **Business Logic:**
  /// - Chỉ cho phép review khi booking status = completed
  /// - Kiểm tra duplicate review trước khi navigate
  /// - Truyền bookingId và tripId sang AddReviewScreen
  void navigateToReview() async {
    if (booking.value == null || tour.value == null || trip.value == null) {
      return;
    }

    // Kiểm tra booking status phải là completed
    if (booking.value!.bookingStatus != BookingStatus.completed) {
      SnackbarHelper.showWarning(
        title: 'Chưa thể đánh giá',
        message: 'Bạn chỉ có thể đánh giá sau khi hoàn thành chuyến đi',
      );
      return;
    }

    developer.log(
      'Điều hướng đến màn hình đánh giá cho booking: ${booking.value!.bookingId}',
      name: 'BookingDetailController',
    );

    // Navigate to review screen với parameters
    final result = await Get.toNamed(
      AppRoutes.ADD_REVIEW,
      arguments: {
        'bookingId': booking.value!.bookingId,
        'tripId': booking.value!.tripId,
      },
    );

    // Nếu review thành công (result = true), refresh data
    if (result == true) {
      developer.log(
        'Đánh giá thành công, refresh dữ liệu',
        name: 'BookingDetailController',
      );
      await refreshData();
    }
  }

  /// Navigate đến màn hình xem review đã viết
  void navigateToViewReview() async {
    if (booking.value == null || !hasExistingReview.value) {
      return;
    }

    developer.log(
      'Điều hướng đến màn hình xem review cho booking: ${booking.value!.bookingId}',
      name: 'BookingDetailController',
    );

    await Get.toNamed(
      AppRoutes.VIEW_REVIEW,
      arguments: {
        'bookingId': booking.value!.bookingId,
      },
    );
  }

  /// Navigate đến màn hình chi tiết tour
  void navigateToTourDetail() {
    if (tour.value == null) {
      return;
    }

    developer.log(
      'Điều hướng đến màn hình chi tiết tour: ${tour.value!.tourId}',
      name: 'BookingDetailController',
    );

    Get.toNamed(
      AppRoutes.TOUR_DETAIL,
      arguments: tour.value!.tourId,
    );
  }

  /// Kiểm tra xem booking đã có review chưa
  Future<void> _checkExistingReview(String bookingId) async {
    try {
      final review = await _reviewRepository.findReviewByBookingId(bookingId);
      if (review != null) {
        hasExistingReview.value = true;
        existingReview.value = review;
        developer.log(
          'Đã tìm thấy review cho booking: ${review.reviewId}',
          name: 'BookingDetailController',
        );
      } else {
        hasExistingReview.value = false;
        existingReview.value = null;
      }
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra review: $e',
        name: 'BookingDetailController',
      );
      hasExistingReview.value = false;
    }
  }

  /// Load default image của tour
  Future<void> _loadTourDefaultImage(String tourId) async {
    try {
      final defaultImage =
          await _tourImageRepository.getDefaultImageForTour(tourId);
      if (defaultImage != null) {
        tourDefaultImageUrl.value = defaultImage.tourImageUrl;
        developer.log(
          'Đã load default image cho tour: ${defaultImage.tourImageUrl}',
          name: 'BookingDetailController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi load tour image: $e',
        name: 'BookingDetailController',
      );
      tourDefaultImageUrl.value = '';
    }
  }

  /// Getter để lấy trạng thái booking hiện tại cho UI
  BookingStatus? get displayBookingStatus =>
      currentBookingStatus.value ?? booking.value?.bookingStatus;

  /// Tính toán số tiền hoàn trả dựa trên business rules
  Future<void> _calculateRefundAmount() async {
    try {
      isCalculatingRefund.value = true;

      final currentBooking = booking.value!;
      final tripStartDate = trip.value!.tripStartDate;
      final daysUntilStart = tripStartDate.difference(DateTime.now()).inDays;

      double calculatedRefund = 0.0;
      String message = '';

      // Chính sách hoàn tiền: chỉ hoàn tiền khi đã có thanh toán thực tế
      if (currentBooking.paymentStatus == PaymentStatus.pending_deposit) {
        // Chưa đặt cọc → không có khoản tiền cần hoàn trả
        calculatedRefund = 0.0;
        message =
            'Do bạn chưa đặt cọc cho đơn đặt tour này nên không có khoản tiền nào cần hoàn trả.';
      } else if (currentBooking.paymentStatus == PaymentStatus.deposit_paid) {
        // Đã đặt cọc (admin đã xác nhận) nhưng chưa thanh toán đủ → chỉ hoàn cọc
        final paidAmount =
            currentBooking.finalTotalAmount * BusinessRules.depositRatio;

        if (daysUntilStart >= BusinessRules.refundThresholdDays) {
          calculatedRefund =
              paidAmount * BusinessRules.customerCancelRefundRatio;
          message =
              'Bạn sẽ được hoàn ${(BusinessRules.customerCancelRefundRatio * 100).toInt()}% số tiền cọc đã thanh toán ('
              '${_formatCurrency(paidAmount)}) do hủy tour trước khi khởi hành >= ${BusinessRules.refundThresholdDays} ngày.';
        } else {
          calculatedRefund = 0.0;
          message =
              'Rất tiếc, do bạn hủy tour trong vòng dưới ${BusinessRules.refundThresholdDays} ngày trước ngày khởi hành nên sẽ không được hoàn tiền.';
        }
      } else {
        // Các trạng thái khác (refund_required, refunded)
        calculatedRefund = 0.0;
        message =
            'Không xác định được trạng thái thanh toán để tính hoàn tiền.';
      }

      refundAmount.value = calculatedRefund;
      refundMessage.value = message;

      developer.log(
        'Tính toán refund: $daysUntilStart ngày, paymentStatus ${currentBooking.paymentStatus}, refund: $calculatedRefund',
        name: 'BookingDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi tính toán refund: $e',
        name: 'BookingDetailController',
      );
      refundMessage.value = 'Không thể tính toán số tiền hoàn trả.';
    } finally {
      isCalculatingRefund.value = false;
    }
  }

  /// Format tiền tệ
  String _formatCurrency(double amount) {
    return Formatters.formatPrice(amount);
  }
}
