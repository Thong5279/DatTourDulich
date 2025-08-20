import 'dart:async';
import 'dart:developer' as developer;
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/tourist_model.dart';
import 'package:dat_tour_du_lich/data/models/base/base_user_model.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/customer_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tourist_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';

/// Controller chi tiết booking dành cho Admin
///
/// **🎯 CHỨC NĂNG CHÍNH:**
/// - Load và hiển thị chi tiết booking (tương tự BookingDetailController)
/// - Thêm thông tin khách hàng cho Admin view
/// - Actions đặc biệt cho Admin: Confirm Payment, Cancel Booking
/// - Real-time updates cho trạng thái booking
///
/// **🔄 BASED ON BookingDetailController:**
/// - Tái sử dụng core logic load booking/tour/trip/tourists
/// - Mở rộng với Admin-specific actions và data
/// - Thêm customer information loading
class AdminBookingDetailController extends GetxController {
  final BookingRepository _bookingRepository;
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final CustomerRepository _customerRepository;
  final TouristRepository _touristRepository;
  final TourImageRepository _tourImageRepository;

  AdminBookingDetailController({
    required BookingRepository bookingRepository,
    required TripRepository tripRepository,
    required TourRepository tourRepository,
    required CustomerRepository customerRepository,
    required TouristRepository touristRepository,
    required TourImageRepository tourImageRepository,
  }) : _bookingRepository = bookingRepository,
       _tripRepository = tripRepository,
       _tourRepository = tourRepository,
       _customerRepository = customerRepository,
       _touristRepository = touristRepository,
       _tourImageRepository = tourImageRepository;

  // === STATE MANAGEMENT ===
  
  final RxBool isLoading = true.obs;
  final Rxn<Booking> booking = Rxn<Booking>();
  final Rxn<Trip> trip = Rxn<Trip>();
  final Rxn<Tour> tour = Rxn<Tour>();
  final Rxn<BaseUserModel> customer = Rxn<BaseUserModel>();
  final RxList<Tourist> tourists = <Tourist>[].obs;
  final RxString tourDefaultImageUrl = ''.obs;

  // Admin-specific computed properties
  BookingStatus? get displayBookingStatus => booking.value?.bookingStatus;

  @override
  void onInit() {
    super.onInit();
    final bookingId = Get.arguments as String?;
    
    if (bookingId != null) {
      developer.log(
        'AdminBookingDetailController khởi tạo với bookingId: $bookingId',
        name: 'AdminBookingDetailController',
      );
      loadBookingDetail(bookingId);
    } else {
      developer.log(
        'Lỗi: Không có bookingId được truyền vào',
        name: 'AdminBookingDetailController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không tìm thấy thông tin đơn đặt tour',
      );
      Get.back();
    }
  }

  /// Load chi tiết booking với tất cả thông tin liên quan
  Future<void> loadBookingDetail(String bookingId) async {
    try {
      isLoading.value = true;
      
      developer.log(
        'Bắt đầu load chi tiết booking: $bookingId',
        name: 'AdminBookingDetailController',
      );

      // Load booking trước
      final bookingData = await _bookingRepository.getBookingById(bookingId);
      if (bookingData == null) {
        throw Exception('Không tìm thấy đơn đặt tour với ID: $bookingId');
      }
      
      booking.value = bookingData;
      developer.log('Đã load booking thành công', name: 'AdminBookingDetailController');

      // Load các thông tin liên quan song song
      await Future.wait([
        _loadTripInfo(bookingData.tripId),
        _loadCustomerInfo(bookingData.cusId),
        _loadTourists(bookingData.bookingId),
      ]);

      developer.log(
        'Hoàn thành load tất cả thông tin booking detail',
        name: 'AdminBookingDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load booking detail: $e',
        name: 'AdminBookingDetailController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin đơn đặt tour: ${e.toString()}',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Load thông tin trip và tour
  Future<void> _loadTripInfo(String tripId) async {
    try {
      final tripData = await _tripRepository.getTripById(tripId);
      if (tripData != null) {
        trip.value = tripData;
        developer.log('Đã load trip thành công', name: 'AdminBookingDetailController');
        
        // Load tour info
        final tourData = await _tourRepository.getTourById(tripData.tourId);
        if (tourData != null) {
          tour.value = tourData;
          developer.log('Đã load tour thành công', name: 'AdminBookingDetailController');
          
          // Load tour default image
          await _loadTourDefaultImage(tourData.tourId);
        }
      }
    } catch (e) {
      developer.log('Lỗi load trip/tour: $e', name: 'AdminBookingDetailController');
    }
  }

  /// Load thông tin khách hàng (Admin-specific)
  Future<void> _loadCustomerInfo(String customerId) async {
    try {
      final customerData = await _customerRepository.getCustomerById(customerId);
      if (customerData != null) {
        customer.value = customerData;
        developer.log('Đã load customer thành công', name: 'AdminBookingDetailController');
      }
    } catch (e) {
      developer.log('Lỗi load customer: $e', name: 'AdminBookingDetailController');
    }
  }

  /// Load danh sách tourists
  Future<void> _loadTourists(String bookingId) async {
    try {
      final touristsList = await _touristRepository.getTouristsByBookingId(bookingId);
      tourists.value = touristsList;
      developer.log('Đã load ${touristsList.length} tourists', name: 'AdminBookingDetailController');
    } catch (e) {
      developer.log('Lỗi load tourists: $e', name: 'AdminBookingDetailController');
    }
  }

  /// Load ảnh đại diện tour
  Future<void> _loadTourDefaultImage(String tourId) async {
    try {
      final tourImage = await _tourImageRepository.getDefaultImageForTour(tourId);
      if (tourImage != null) {
        tourDefaultImageUrl.value = tourImage.tourImageUrl;
        developer.log('Đã load tour image thành công', name: 'AdminBookingDetailController');
      }
    } catch (e) {
      developer.log('Lỗi load tour image: $e', name: 'AdminBookingDetailController');
    }
  }

  // === ADMIN ACTIONS ===

  /// Xác nhận thanh toán đặt cọc (Admin action)
  Future<void> confirmPayment() async {
    if (booking.value == null) return;
    
    try {
      developer.log(
        'Admin xác nhận thanh toán cho booking: ${booking.value!.bookingId}',
        name: 'AdminBookingDetailController',
      );

      await _bookingRepository.updatePaymentStatus(
        bookingId: booking.value!.bookingId,
        newPaymentStatus: PaymentStatus.deposit_paid,
      );

      // Reload booking để cập nhật UI
      await loadBookingDetail(booking.value!.bookingId);

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã xác nhận thanh toán đặt cọc',
      );

      developer.log(
        'Xác nhận thanh toán thành công',
        name: 'AdminBookingDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi xác nhận thanh toán: $e',
        name: 'AdminBookingDetailController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xác nhận thanh toán: ${e.toString()}',
      );
    }
  }

  /// Hủy booking (Admin action)
  Future<void> cancelBooking() async {
    if (booking.value == null) return;
    
    try {
      developer.log(
        'Admin hủy booking: ${booking.value!.bookingId}',
        name: 'AdminBookingDetailController',
      );

      await _bookingRepository.cancelBooking(bookingId: booking.value!.bookingId);

      // Reload booking để cập nhật UI
      await loadBookingDetail(booking.value!.bookingId);

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã hủy đơn đặt tour',
      );

      developer.log(
        'Hủy booking thành công',
        name: 'AdminBookingDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi hủy booking: $e',
        name: 'AdminBookingDetailController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể hủy đơn đặt tour: ${e.toString()}',
      );
    }
  }

  /// Refresh tất cả data
  Future<void> refreshData() async {
    if (booking.value != null) {
      await loadBookingDetail(booking.value!.bookingId);
    }
  }

  /// Điều hướng đến chi tiết tour
  void navigateToTourDetail() {
    if (tour.value != null) {
      // TODO: Navigate to tour detail screen
      developer.log('Navigate to tour detail: ${tour.value!.tourId}');
    }
  }

  /// Điều hướng về trang contact khách hàng
  void contactCustomer() {
    if (customer.value != null) {
      // TODO: Open contact dialog or phone call
      developer.log('Contact customer: ${customer.value!.fullName}');
    }
  }
}