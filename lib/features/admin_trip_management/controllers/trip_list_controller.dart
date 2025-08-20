import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer' as developer;

import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/tour_guide_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/tour_guide_repository.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../core/utils/enums/trip_status.dart';
import '../../../core/utils/enums/booking_status.dart';
import '../../../core/utils/enums/payment_status.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/constants/business_rules.dart';
import '../../../core/widgets/dialog_templates.dart';
import '../../../core/widgets/modern_dialog.dart';
import '../../../routes/app_routes.dart';
import '../../../core/utils/snackbar_helper.dart';

/// Controller quản lý danh sách Trip cho Admin
///
/// **Chức năng:**
/// - Load trips với filter theo tourId (optional)
/// - Real-time updates qua streams
/// - Tab management với counts
/// - Filter trips theo status
/// - Navigation methods
class TripListController extends GetxController {
  // Dependencies
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final TourGuideRepository _tourGuideRepository;
  final BookingRepository _bookingRepository;

  TripListController(
    this._tripRepository,
    this._tourRepository,
    this._tourGuideRepository,
    this._bookingRepository,
  ) {
    developer.log('TripListController khởi tạo với dependencies',
        name: 'TripListController');
    try {
      // Verify dependencies are not null
      if (_tripRepository == null ||
          _tourRepository == null ||
          _tourGuideRepository == null ||
          _bookingRepository == null) {
        throw Exception('Một hoặc nhiều repository dependency bị null');
      }
      developer.log('TripListController khởi tạo thành công',
          name: 'TripListController');
    } catch (e) {
      developer.log('Lỗi khởi tạo TripListController: $e',
          name: 'TripListController');
      rethrow;
    }
  }

  // ===== REACTIVE STATE =====

  /// Loading state
  final isLoading = false.obs;

  /// Current tab index (0: Upcoming, 1: OnGoing, 2: Completed, 3: Cancelled)
  final currentTabIndex = 0.obs;

  /// Current tour filter (null = show all trips)
  final Rxn<Tour> currentTour = Rxn<Tour>();

  /// All trips
  final RxList<Trip> allTrips = <Trip>[].obs;

  /// Tour guides map for quick lookup
  final RxMap<String, TourGuide> tourGuides = <String, TourGuide>{}.obs;

  /// Tours map for quick lookup
  final RxMap<String, Tour> tours = <String, Tour>{}.obs;

  // ===== COMPUTED PROPERTIES =====

  /// Filtered trips theo status với logic real-time
  List<Trip> get upcomingTrips => allTrips
      .where((trip) => _getRealTimeStatus(trip) == TripStatus.upcoming)
      .toList();
  List<Trip> get ongoingTrips => allTrips
      .where((trip) => _getRealTimeStatus(trip) == TripStatus.on_going)
      .toList();
  List<Trip> get completedTrips => allTrips
      .where((trip) => _getRealTimeStatus(trip) == TripStatus.completed)
      .toList();
  List<Trip> get cancelledTrips => allTrips
      .where((trip) => _getRealTimeStatus(trip) == TripStatus.cancelled)
      .toList();

  /// Count cho badges
  int get upcomingTripCount => upcomingTrips.length;
  int get ongoingTripCount => ongoingTrips.length;
  int get completedTripCount => completedTrips.length;
  int get cancelledTripCount => cancelledTrips.length;

  @override
  void onInit() {
    super.onInit();
    developer.log(
      'TripListController: Bắt đầu khởi tạo',
      name: 'TripListController',
    );

    try {
      // Xử lý arguments để set initial tab
      _handleArguments();
      _loadInitialData();
    } catch (e) {
      developer.log(
        'Lỗi trong onInit: $e',
        name: 'TripListController',
      );
      isLoading.value = false;
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể khởi tạo màn hình quản lý chuyến đi: $e',
      );
    }
  }

  /// Xử lý arguments từ navigation
  void _handleArguments() {
    final args = Get.arguments;
    if (args != null && args is Tour) {
      currentTour.value = args;
    }
  }

  /// Load dữ liệu ban đầu
  Future<void> _loadInitialData() async {
    try {
      isLoading.value = true;
      developer.log('Bắt đầu load dữ liệu trip list',
          name: 'TripListController');

      // Load trips
      await _loadTrips();

      // Load supporting data
      await _loadTourGuides();
      await _loadTours();

      developer.log('Hoàn thành load dữ liệu trip list',
          name: 'TripListController');
    } catch (e) {
      developer.log('Lỗi load dữ liệu trip list: $e',
          name: 'TripListController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải danh sách chuyến đi.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Load trips từ repository
  Future<void> _loadTrips() async {
    try {
      developer.log('Bắt đầu load trips', name: 'TripListController');

      final tour = currentTour.value;
      if (tour != null) {
        // Load trips cho tour cụ thể
        developer.log('Load trips cho tour: ${tour.tourId}',
            name: 'TripListController');
        final trips = await _tripRepository.getTripsByTourId(tour.tourId);
        allTrips.assignAll(trips);
        developer.log('Loaded ${trips.length} trips cho tour',
            name: 'TripListController');
      } else {
        // Load tất cả trips
        developer.log('Load tất cả trips', name: 'TripListController');
        final trips = await _tripRepository.getAllTrips();
        allTrips.assignAll(trips);
        developer.log('Loaded ${trips.length} trips tổng cộng',
            name: 'TripListController');
      }
    } catch (e) {
      developer.log('Lỗi load trips: $e', name: 'TripListController');
      throw e; // Re-throw để catch ở _loadInitialData
    }
  }

  /// Load tour guides để hiển thị thông tin
  Future<void> _loadTourGuides() async {
    try {
      final guidesStream = _tourGuideRepository.getAllTourGuides();
      final guides = await guidesStream.first;
      tourGuides.clear();
      for (final guide in guides) {
        tourGuides[guide.tgId] = guide;
      }
      developer.log('Loaded ${guides.length} tour guides',
          name: 'TripListController');
    } catch (e) {
      developer.log('Lỗi load tour guides: $e', name: 'TripListController');
      // Keep empty list on error
    }
  }

  /// Load tours để hiển thị thông tin
  Future<void> _loadTours() async {
    try {
      final tourList = await _tourRepository.getAllToursForAdmin();
      tours.clear();
      for (final tour in tourList) {
        tours[tour.tourId] = tour;
      }
      developer.log('Loaded ${tourList.length} tours',
          name: 'TripListController');
    } catch (e) {
      developer.log('Lỗi load tours: $e', name: 'TripListController');
      // Keep empty list on error
    }
  }

  /// Refresh dữ liệu
  Future<void> refreshTrips() async {
    await _loadInitialData();
  }

  /// Thay đổi tab
  void changeTab(int index) {
    currentTabIndex.value = index;
  }

  /// Navigate đến thêm trip mới
  void navigateToAddTrip() {
    Get.toNamed(
      AppRoutes.ADMIN_TRIP_ADD,
      arguments: currentTour.value, // Pass current tour if filtering
    );
  }

  /// Navigate đến edit trip
  void navigateToEditTrip(Trip trip) {
    Get.toNamed(
      AppRoutes.ADMIN_TRIP_EDIT,
      arguments: {
        'trip': trip,
        'tour': tours[trip.tourId],
      },
    );
  }


  /// Cancel trip với dialog 2 bước và thông tin hoàn tiền
  Future<void> cancelTrip(Trip trip) async {
    try {
      // Step 1: Đồng bộ capacity trước khi tính toán (khắc phục data inconsistency)
      final syncResult =
          await _tripRepository.synchronizeTripCapacity(trip.tripId);
      if (syncResult['updated'] == true) {
        developer.log(
          'Đã đồng bộ capacity cho trip ${trip.tripId}: ${syncResult['oldCapacity']} → ${syncResult['newCapacity']}',
          name: 'TripListController',
        );
        // Refresh trip list để hiển thị capacity mới
        await refreshTrips();
      }

      // Step 2: Tính toán thông tin booking và hoàn tiền
      final refundInfo = await _calculateTripRefundInfo(trip);

      // Lấy trip mới nhất (sau sync) để hiển thị capacity chính xác
      final updatedTrip = await _tripRepository.getTripById(trip.tripId);
      final tripToShow = updatedTrip ?? trip;

      // Step 3: Hiển thị dialog 2 bước với thông tin chi tiết
      final confirmed = await _showCancelTripConfirmation(
        trip: tripToShow,
        totalAffectedBookings: refundInfo['totalAffectedBookings'],
        paidBookingsCount: refundInfo['paidBookingsCount'],
        unpaidBookingsCount: refundInfo['unpaidBookingsCount'],
        totalRefundAmount: refundInfo['totalRefundAmount'],
        refundDetails: refundInfo['refundDetails'],
      );

      if (!confirmed) return;

      // Step 4: Thực hiện hủy trip
      await _tripRepository.updateTripStatus(
          tripToShow.tripId, TripStatus.cancelled);
      await refreshTrips();

      // Tạo message chi tiết
      final totalBookings = refundInfo['totalAffectedBookings'];
      final paidBookings = refundInfo['paidBookingsCount'];
      final unpaidBookings = refundInfo['unpaidBookingsCount'];

      String successMessage = 'Đã hủy chuyến đi thành công. ';

      // Thêm thông tin về capacity sync nếu có
      if (syncResult['updated'] == true) {
        final diff = syncResult['difference'];
        successMessage +=
            '(Đã điều chỉnh capacity: ${diff > 0 ? '+' : ''}$diff) ';
      }

      if (totalBookings > 0) {
        successMessage += '$totalBookings đơn đặt tour bị ảnh hưởng. ';
        if (paidBookings > 0) {
          successMessage += '$paidBookings đơn sẽ được hoàn tiền. ';
        }
        if (unpaidBookings > 0) {
          successMessage += '$unpaidBookings đơn chỉ bị hủy.';
        }
      } else {
        successMessage += 'Không có đơn đặt tour nào bị ảnh hưởng.';
      }

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: successMessage,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      developer.log('Lỗi hủy chuyến đi: $e', name: 'TripListController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể hủy chuyến đi: $e',
      );
    }
  }

  /// Get tour guide by ID
  TourGuide? getTourGuideById(String? guideId) {
    if (guideId == null) return null;
    return tourGuides[guideId];
  }

  /// Get tour by ID
  Tour? getTourById(String tourId) {
    return tours[tourId];
  }

  // /// **🔧 SYNC CAPACITY UTILITY**
  // /// Đồng bộ capacity cho một trip cụ thể (Admin manual fix)
  // /// DEPRECATED: Removed from UI for better UX, use pull-to-refresh instead
  // Future<void> syncTripCapacity(Trip trip) async {
  //   try {
  //     developer.log(
  //       'Admin yêu cầu đồng bộ capacity cho trip: ${trip.tripId}',
  //       name: 'TripListController',
  //     );

  //     final syncResult = await _tripRepository.synchronizeTripCapacity(trip.tripId);

  //     if (syncResult['updated'] == true) {
  //       final oldCapacity = syncResult['oldCapacity'];
  //       final newCapacity = syncResult['newCapacity'];
  //       final difference = syncResult['difference'];

  //       // Refresh trip list để hiển thị capacity mới
  //       await refreshTrips();

  //       Get.snackbar(
  //         'Đồng bộ thành công',
  //         'Capacity đã được cập nhật: $oldCapacity → $newCapacity (${difference > 0 ? '+' : ''}$difference)',
  //         duration: const Duration(seconds: 3),
  //       );

  //       developer.log(
  //         'Đồng bộ capacity thành công cho trip ${trip.tripId}: $oldCapacity → $newCapacity',
  //         name: 'TripListController',
  //       );
  //     } else {
  //       Get.snackbar(
  //         'Đã đồng bộ',
  //         'Capacity của trip ${trip.tripId} đã chính xác, không cần cập nhật.',
  //         duration: const Duration(seconds: 2),
  //       );

  //       developer.log(
  //         'Trip ${trip.tripId} đã đồng bộ, không cần cập nhật capacity',
  //         name: 'TripListController',
  //       );
  //     }
  //   } catch (e) {
  //     developer.log(
  //       'Lỗi đồng bộ capacity cho trip ${trip.tripId}: $e',
  //       name: 'TripListController',
  //     );
  //     Get.snackbar('Lỗi', 'Không thể đồng bộ capacity: $e');
  //   }
  // }

  /// Tính toán trạng thái real-time của trip dựa trên ngày hiện tại
  TripStatus _getRealTimeStatus(Trip trip) {
    // Nếu đã bị hủy hoặc hoàn thành trong DB, giữ nguyên status
    if (trip.tripStatus == TripStatus.cancelled ||
        trip.tripStatus == TripStatus.completed) {
      return trip.tripStatus;
    }

    final now = DateTime.now();
    final startDate = trip.tripStartDate;
    final endDate = trip.tripEndDate;

    // So sánh chỉ theo ngày, bỏ qua giờ
    final today = DateTime(now.year, now.month, now.day);
    final tripStart = DateTime(startDate.year, startDate.month, startDate.day);
    final tripEnd = DateTime(endDate.year, endDate.month, endDate.day);

    // Logic phân loại:
    if (today.isBefore(tripStart)) {
      // Hôm nay trước ngày khởi hành → Sắp diễn ra
      return TripStatus.upcoming;
    } else if (today.isAfter(tripEnd)) {
      // Hôm nay sau ngày kết thúc → Đã hoàn thành
      return TripStatus.completed;
    } else {
      // Hôm nay từ ngày khởi hành đến ngày kết thúc → Đang diễn ra
      return TripStatus.on_going;
    }
  }

  /// Tính toán thông tin chi tiết cho việc hủy chuyến đi
  Future<Map<String, dynamic>> _calculateTripRefundInfo(Trip trip) async {
    try {
      // Lấy chỉ booking ACTIVE cho chuyến đi này (loại trừ đã hủy)
      final allBookings = await _bookingRepository
          .getBookingsByTripId(trip.tripId, activeOnly: true);

      // Phân loại booking theo payment status
      final paidBookings = allBookings
          .where((booking) =>
              booking.paymentStatus == PaymentStatus.deposit_paid ||
              booking.paymentStatus == PaymentStatus.fully_paid)
          .toList();

      final unpaidBookings = allBookings
          .where((booking) =>
              booking.paymentStatus == PaymentStatus.pending_deposit)
          .toList();

      // Tính tổng số tiền cần hoàn trả (chỉ cho booking đã thanh toán)
      double totalRefundAmount = 0.0;
      List<Map<String, dynamic>> refundDetails = [];

      for (final booking in paidBookings) {
        // ADMIN HỦY CHUYẾN: Hoàn 100% số tiền công ty đã thực tế nhận được từ khách hàng
        // Lý do: Lỗi từ phía công ty, không phải lỗi của khách hàng
        double refundAmount = 0.0;
        String refundReason = '';

        if (booking.paymentStatus == PaymentStatus.deposit_paid) {
          // Hoàn 100% số tiền cọc đã nhận (50% giá tour)
          refundAmount = booking.finalTotalAmount * BusinessRules.depositRatio;
          refundReason = 'Hoàn 100% tiền cọc đã nhận (công ty hủy chuyến)';
        } else if (booking.paymentStatus == PaymentStatus.fully_paid) {
          // Hoàn 100% số tiền đã thanh toán đủ (100% giá tour) - dự phòng mở rộng
          refundAmount = booking.finalTotalAmount;
          refundReason = 'Hoàn 100% tiền đã thanh toán (công ty hủy chuyến)';
        }

        if (refundAmount > 0) {
          totalRefundAmount += refundAmount;
          refundDetails.add({
            'bookingId': booking.bookingId,
            'customerId': booking.cusId,
            'refundAmount': refundAmount,
            'refundReason': refundReason,
          });
        }
      }

      // Trả về thông tin chi tiết và đầy đủ
      return {
        // Thông tin tổng quan
        'totalAffectedBookings':
            allBookings.length, // Tất cả booking bị ảnh hưởng
        'paidBookingsCount': paidBookings.length, // Booking cần hoàn tiền
        'unpaidBookingsCount': unpaidBookings.length, // Booking chỉ hủy

        // Thông tin hoàn tiền
        'totalRefundAmount': totalRefundAmount, // Tổng tiền hoàn trả
        'refundDetails': refundDetails, // Chi tiết từng booking hoàn tiền

        // Backward compatibility (để không break existing code)
        'bookingCount': paidBookings.length, // Alias cho paidBookingsCount
      };
    } catch (e) {
      developer.log('Lỗi tính toán thông tin hủy chuyến: $e',
          name: 'TripListController');
      return {
        'totalAffectedBookings': 0,
        'paidBookingsCount': 0,
        'unpaidBookingsCount': 0,
        'totalRefundAmount': 0.0,
        'refundDetails': <Map<String, dynamic>>[],
        'bookingCount': 0,
      };
    }
  }

  /// Hiển thị dialog 2 bước xác nhận hủy chuyến đi với thông tin chi tiết
  Future<bool> _showCancelTripConfirmation({
    required Trip trip,
    required int totalAffectedBookings,
    required int paidBookingsCount,
    required int unpaidBookingsCount,
    required double totalRefundAmount,
    required List<Map<String, dynamic>> refundDetails,
  }) async {
    return await ModernDialog.showTwoStepDialog(
      step1Config: ModernDialogConfig(
        title: 'Thông tin hủy chuyến và hoàn tiền',
        headerIcon: Icons.info_outline,
        headerGradientColors: [
          Colors.blue.shade500,
          Colors.blue.shade700,
        ],
        contentPadding: 16, // Giảm padding content từ 24 xuống 16
        contentWidgets: [
          // Thông tin chuyến đi
          ModernDialog.createInfoBox(
            title: 'Chuyến đi sẽ bị hủy',
            message:
                'ID: ${trip.tripId}\nKhởi hành: ${Formatters.formatDate(trip.tripStartDate)}\nKết thúc: ${Formatters.formatDate(trip.tripEndDate)}',
            icon: Icons.directions_bus,
            color: Colors.orange.shade600,
            backgroundColor: Colors.orange.shade50,
            borderColor: Colors.orange.shade200,
            titleFontSize: 14, // Giảm từ 16 xuống 14
            messageFontSize: 13, // Giảm từ 15 xuống 13
            padding: 14, // Giảm từ 18 xuống 14
          ),

          const SizedBox(height: 16),

          // Tổng quan ảnh hưởng
          ModernDialog.createHighlightBox(
            title: 'Tổng số đơn đặt tour bị ảnh hưởng',
            value: '$totalAffectedBookings đơn',
            icon: Icons.cancel_outlined,
            iconColor: Colors.blue.shade700,
            gradientColors: [
              Colors.blue.shade50,
              Colors.blue.shade100,
            ],
            borderColor: Colors.blue.shade200,
            titleFontSize: 14, // Giảm từ 14 xuống 12
            valueFontSize: 24, // Giảm từ 26 xuống 20
            padding: 16, // Giảm từ 20 xuống 16
            iconSize: 32, // Giảm từ 40 xuống 32
          ),

          const SizedBox(height: 12),

          // Phân loại xử lý nếu có booking
          if (totalAffectedBookings > 0) ...[
            // Booking cần hoàn tiền
            if (paidBookingsCount > 0) ...[
              ModernDialog.createHighlightBox(
                title: 'Đơn đã đặt cọc (sẽ được hoàn tiền)',
                value:
                    '$paidBookingsCount đơn • ${Formatters.formatPrice(totalRefundAmount)}',
                icon: Icons.monetization_on,
                iconColor: Colors.green.shade700,
                gradientColors: [
                  Colors.green.shade50,
                  Colors.green.shade100,
                ],
                borderColor: Colors.green.shade200,
                titleFontSize: 14,
                valueFontSize: 24, // Nhỏ hơn vì text dài hơn
                padding: 16,
                iconSize: 32, // Giảm icon size
              ),
              const SizedBox(height: 12),
            ],

            // Booking chỉ hủy
            if (unpaidBookingsCount > 0) ...[
              ModernDialog.createHighlightBox(
                title: 'Đơn chưa đặt cọc (chỉ hủy đơn)',
                value: '$unpaidBookingsCount đơn • Không hoàn tiền',
                icon: Icons.cancel,
                iconColor: Colors.orange.shade700,
                gradientColors: [
                  Colors.orange.shade50,
                  Colors.orange.shade100,
                ],
                borderColor: Colors.orange.shade200,
                titleFontSize: 12,
                valueFontSize: 16,
                padding: 16,
                iconSize: 32, // Giảm icon size
              ),
            ],
          ] else ...[
            ModernDialog.createInfoBox(
              title: 'Chưa có đơn đặt tour nào',
              message:
                  'Chuyến đi này chưa có khách hàng đặt tour nên không có ảnh hưởng.',
              icon: Icons.info_outline,
              color: Colors.grey.shade600,
              backgroundColor: Colors.grey.shade50,
              borderColor: Colors.grey.shade200,
            ),
          ],
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy bỏ',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Đã hiểu',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: [
              Colors.blue.shade500,
              Colors.blue.shade700,
            ],
          ),
        ],
      ),
      step2Config: ModernDialogConfig(
        title: 'Xác nhận hủy chuyến đi',
        headerIcon: Icons.warning_rounded,
        headerGradientColors: [
          Colors.orange.shade500,
          Colors.red.shade600,
        ],
        maxWidth: 400,
        contentPadding: 16, // Giảm padding cho step 2
        contentWidgets: [
          // Warning message
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.red.shade50,
                  Colors.orange.shade50,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.orange.shade200,
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade700.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.error_outline,
                    color: Colors.red.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Bạn có chắc chắn \nmuốn hủy chuyến đi này?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Cảnh báo: \nHành động này \nkhông thể hoàn tác!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (totalAffectedBookings > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Tất cả $totalAffectedBookings đơn đặt tour sẽ bị hủy (bookingStatus = canceled).',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.red.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (paidBookingsCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Hệ thống sẽ tự động đặt $paidBookingsCount đơn đã đặt cọc vào trạng thái cần hoàn tiền.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Quay lại',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Xác nhận hủy',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: [
              Colors.orange.shade500,
              Colors.red.shade600,
            ],
          ),
        ],
      ),
    );
  }
}
