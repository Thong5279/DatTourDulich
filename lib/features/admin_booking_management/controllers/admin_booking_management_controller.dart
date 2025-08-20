import 'dart:async';
import 'dart:developer' as developer;
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/base/base_user_model.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/customer_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/notification_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/review_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tourist_repository.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';

/// Controller quản lý tất cả bookings cho Admin
///
/// **🎯 CHỨC NĂNG CHÍNH:**
/// - Load và watch realtime TẤT CẢ bookings trong hệ thống
/// - 7 getters thông minh cho tabs với business logic chính xác
/// - Smart caching cho Trip/Tour/Customer data để tối ưu performance
/// - Actions: confirmPayment(), cancelBooking(), batchCancelOverdue()
///
/// **📋 7 TABS CHỨC NĂNG:**
/// 1. "Cần Xác Nhận Ngay" - isConfirmedByCus==true, FIFO order
/// 2. "Sắp Hết Hạn" - bookingAge >= 36h, chưa confirmed
/// 3. "Chờ Thanh toán" - bookingAge < 24h, chưa confirmed  
/// 4. "Đã Xác Nhận" - status == confirmed
/// 5. "Đã Hoàn Thành" - status == completed
/// 6. "Đã Hủy" - status == canceled
/// 7. "Vắng Mặt" - confirmed nhưng trip đã kết thúc, chưa hoàn thành
///
/// **🚀 PERFORMANCE OPTIMIZATION:**
/// - Stream-based realtime updates
/// - Smart caching với RxMap để tránh N+1 queries
/// - Lazy loading với pagination
/// - Batch operations cho bulk actions
class AdminBookingManagementController extends GetxController {
  final BookingRepository _bookingRepository;
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final CustomerRepository _customerRepository;
  final NotificationRepository _notificationRepository;
  final TourImageRepository _tourImageRepository;
  final ReviewRepository _reviewRepository;
  final TouristRepository _touristRepository;

  AdminBookingManagementController({
    required BookingRepository bookingRepository,
    required TripRepository tripRepository,
    required TourRepository tourRepository,
    required CustomerRepository customerRepository,
    required NotificationRepository notificationRepository,
    required TourImageRepository tourImageRepository,
    required ReviewRepository reviewRepository,
    required TouristRepository touristRepository,
  }) : _bookingRepository = bookingRepository,
       _tripRepository = tripRepository,
       _tourRepository = tourRepository,
       _customerRepository = customerRepository,
       _notificationRepository = notificationRepository,
       _tourImageRepository = tourImageRepository,
       _reviewRepository = reviewRepository,
       _touristRepository = touristRepository;

  // === STATE MANAGEMENT ===
  
  final RxBool isLoading = true.obs;
  final Rx<List<Booking>> allBookings = Rx<List<Booking>>([]);
  final RxInt currentTabIndex = 0.obs;
  
  // Smart caching để tối ưu performance - tránh N+1 queries
  final RxMap<String, Trip> tripCache = <String, Trip>{}.obs;
  final RxMap<String, Tour> tourCache = <String, Tour>{}.obs;
  final RxMap<String, BaseUserModel> customerCache = <String, BaseUserModel>{}.obs;
  final RxMap<String, String> tourImageCache = <String, String>{}.obs;
  final RxMap<String, bool> reviewExistsCache = <String, bool>{}.obs;
  final RxMap<String, bool> checkedInStatusCache = <String, bool>{}.obs;

  // Stream subscription
  StreamSubscription<List<Booking>>? _bookingSubscription;

  // === LIFECYCLE ===

  @override
  void onInit() {
    super.onInit();
    developer.log(
      '🚀 AdminBookingManagementController khởi tạo',
      name: 'AdminBookingManagementController',
    );
    
    _loadAllBookings();
  }

  @override
  void onClose() {
    _bookingSubscription?.cancel();
    super.onClose();
    developer.log(
      '🔄 AdminBookingManagementController đã đóng',
      name: 'AdminBookingManagementController',
    );
  }

  // === CORE DATA LOADING ===

  /// Load tất cả bookings với smart caching
  void _loadAllBookings() {
    try {
      developer.log(
        '📋 Bắt đầu load tất cả bookings cho Admin dashboard',
        name: 'AdminBookingManagementController',
      );

      // Lắng nghe stream tất cả bookings
      _bookingSubscription = _bookingRepository.watchAllBookings(limit: 200).listen(
        (bookings) async {
          developer.log(
            '🎯 Nhận ${bookings.length} bookings từ stream',
            name: 'AdminBookingManagementController',
          );
          
          // Cập nhật bookings trước
          allBookings.value = bookings;
          
          // Batch preload related data để cải thiện performance
          await _preloadRelatedData(bookings);
          
          isLoading.value = false;
          
          developer.log(
            '✅ Hoàn thành load bookings và preload data liên quan',
            name: 'AdminBookingManagementController',
          );
        },
        onError: (error) {
          developer.log(
            '❌ Lỗi stream bookings: $error',
            name: 'AdminBookingManagementController',
          );
          SnackbarHelper.showError(
            title: 'Lỗi',
            message: 'Không thể tải danh sách đơn đặt tour',
          );
          isLoading.value = false;
        },
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi _loadAllBookings: $e',
        name: 'AdminBookingManagementController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Đã xảy ra lỗi khi tải dữ liệu',
      );
      isLoading.value = false;
    }
  }

  /// Preload Trip, Tour, Customer data để tối ưu performance
  ///
  /// **🚀 PERFORMANCE STRATEGY:**
  /// - Extract unique IDs từ bookings list
  /// - Batch load data song song
  /// - Cache tất cả vào RxMap để UI access nhanh
  /// - Timeout protection để tránh hang
  Future<void> _preloadRelatedData(List<Booking> bookings) async {
    try {
      if (bookings.isEmpty) {
        developer.log('Không có booking để preload data', name: 'AdminBookingManagementController');
        return;
      }

      // Extract unique IDs
      final tripIds = bookings.map((b) => b.tripId).where((id) => id.isNotEmpty).toSet();
      final customerIds = bookings.map((b) => b.cusId).where((id) => id.isNotEmpty).toSet();

      developer.log(
        'Preload data: ${tripIds.length} trips, ${customerIds.length} customers',
        name: 'AdminBookingManagementController',
      );

      // Load data song song với timeout
      final futures = <Future>[];

      // Load trips
      if (tripIds.isNotEmpty) {
        futures.add(_preloadTrips(tripIds.toList()));
      }

      // Load customers
      if (customerIds.isNotEmpty) {
        futures.add(_preloadCustomers(customerIds.toList()));
      }

      // Load checked-in status cho confirmed ended bookings
      futures.add(_preloadCheckedInStatus(bookings));

      await Future.wait(futures).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          developer.log('Timeout preload data - tiếp tục với cache hiện tại', name: 'AdminBookingManagementController');
          return [];
        },
      );

      developer.log(
        'Preload hoàn thành: ${tripCache.length} trips, ${tourCache.length} tours, ${customerCache.length} customers',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log(
        'Lỗi preload data: $e',
        name: 'AdminBookingManagementController',
      );
      // Không throw exception để không ảnh hưởng load bookings
    }
  }

  /// Preload trips và tours
  Future<void> _preloadTrips(List<String> tripIds) async {
    try {
      // Load trips song song
      final tripFutures = tripIds.map((id) => _tripRepository.getTripById(id));
      final trips = await Future.wait(tripFutures);
      
      // Cache trips và extract tour IDs
      final tourIds = <String>{};
      for (int i = 0; i < trips.length; i++) {
        final trip = trips[i];
        if (trip != null) {
          tripCache[tripIds[i]] = trip;
          tourIds.add(trip.tourId);
        }
      }

      // Load tours song song
      if (tourIds.isNotEmpty) {
        final tourFutures = tourIds.map((id) => _tourRepository.getTourById(id));
        final tours = await Future.wait(tourFutures);
        
        // Cache tours và load tour images
        final tourIdsList = tourIds.toList();
        for (int i = 0; i < tours.length; i++) {
          final tour = tours[i];
          if (tour != null) {
            tourCache[tourIdsList[i]] = tour;
            // Load tour image để cache
            _loadTourImage(tour.tourId);
          }
        }
      }
    } catch (e) {
      developer.log('Lỗi preload trips: $e', name: 'AdminBookingManagementController');
    }
  }

  /// Preload customers
  Future<void> _preloadCustomers(List<String> customerIds) async {
    try {
      final customerFutures = customerIds.map((id) => _customerRepository.getCustomerById(id));
      final customers = await Future.wait(customerFutures);
      
      // Cache customers
      for (int i = 0; i < customers.length; i++) {
        final customer = customers[i];
        if (customer != null) {
          customerCache[customerIds[i]] = customer;
        }
      }
    } catch (e) {
      developer.log('Lỗi preload customers: $e', name: 'AdminBookingManagementController');
    }
  }

  /// Preload checked-in status cho các booking có thể là no-show
  /// 
  /// **🎯 MỤC ĐÍCH:**
  /// - Load trước check-in status để noShowBookings getter hoạt động synchronous
  /// - Chỉ check các booking confirmed + đã kết thúc để tối ưu performance
  /// - Cache kết quả để tránh N+1 queries
  Future<void> _preloadCheckedInStatus(List<Booking> bookings) async {
    try {
      final now = DateTime.now();
      
      // Chỉ quan tâm booking confirmed và đã kết thúc
      final confirmedEndedBookings = bookings
          .where((booking) => 
              booking.bookingStatus == BookingStatus.confirmed &&
              booking.tripEndDate.isBefore(now))
          .toList();

      if (confirmedEndedBookings.isEmpty) {
        developer.log('Không có confirmed ended booking để check tourist status', 
            name: 'AdminBookingManagementController');
        return;
      }

      developer.log(
        'Preload check-in status cho ${confirmedEndedBookings.length} confirmed ended bookings',
        name: 'AdminBookingManagementController',
      );

      // Load check-in status song song
      final checkFutures = confirmedEndedBookings.map((booking) async {
        try {
          final hasCheckedIn = await _touristRepository.hasAnyCheckedInTourist(booking.bookingId);
          checkedInStatusCache[booking.bookingId] = hasCheckedIn;
          
          return '${booking.bookingId}: ${hasCheckedIn ? "có" : "không"} điểm danh';
        } catch (e) {
          developer.log('Lỗi check tourist status ${booking.bookingId}: $e', 
              name: 'AdminBookingManagementController');
          checkedInStatusCache[booking.bookingId] = false; // Safe fallback
          return '${booking.bookingId}: lỗi (default false)';
        }
      });

      final results = await Future.wait(checkFutures);
      
      developer.log(
        'Preload check-in status hoàn thành:\n${results.join("\n")}',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log('Lỗi preload check-in status: $e', name: 'AdminBookingManagementController');
      // Không throw exception để không ảnh hưởng đến việc load bookings
    }
  }

  // === TAB MANAGEMENT ===

  /// Thay đổi tab hiện tại
  void changeTab(int index) {
    currentTabIndex.value = index;
    developer.log(
      'Chuyển sang tab $index: ${_getTabName(index)}',
      name: 'AdminBookingManagementController',
    );
  }

  String _getTabName(int index) {
    switch (index) {
      case 0: return 'Cần Xác Nhận Ngay';
      case 1: return 'Sắp Hết Hạn';
      case 2: return 'Chờ Thanh toán';
      case 3: return 'Đã Xác Nhận';
      case 4: return 'Đã Hoàn Thành';
      case 5: return 'Đã Hủy';
      case 6: return 'Vắng Mặt';
      default: return 'Unknown';
    }
  }

  // === 7 SMART GETTERS FOR TABS ===

  /// Tab 0: Cần Xác Nhận Ngay (Ưu tiên cao nhất)
  ///
  /// **🔥 BUSINESS LOGIC:**
  /// - isConfirmedByCus == true (khách đã báo chuyển tiền)
  /// - paymentStatus == pending_deposit (chưa được Admin xác nhận)
  /// - bookingStatus != canceled (loại trừ đã hủy)
  /// - Sắp xếp FIFO: createdAt ASC (cũ nhất lên trên)
  /// - Đây là tab quan trọng nhất cho Admin
  List<Booking> get priorityBookings {
    return allBookings.value
        .where((booking) => 
            booking.isConfirmedByCus == true &&
            booking.paymentStatus == PaymentStatus.pending_deposit &&
            booking.bookingStatus != BookingStatus.canceled) // Loại trừ đã hủy
        .toList()
        ..sort((a, b) => a.bookingCreatedAt.compareTo(b.bookingCreatedAt)); // FIFO - cũ nhất trước
  }

  /// Tab 1: Sắp Hết Hạn (Cảnh báo)
  ///
  /// **⚠️ BUSINESS LOGIC:**
  /// - isConfirmedByCus == false (khách chưa báo chuyển tiền)
  /// - bookingAge >= 36 giờ (sắp đến hạn 48h)
  /// - paymentStatus == pending_deposit
  /// - Sắp xếp theo thời gian tạo (gần hết hạn nhất trước)
  List<Booking> get expiringSoonBookings {
    final now = DateTime.now();
    final threshold36h = now.subtract(const Duration(hours: 36));
    final threshold48h = now.subtract(const Duration(hours: 48));
    
    return allBookings.value
        .where((booking) => 
            booking.isConfirmedByCus == false &&
            booking.paymentStatus == PaymentStatus.pending_deposit &&
            booking.bookingCreatedAt.isBefore(threshold36h) &&
            booking.bookingCreatedAt.isAfter(threshold48h)) // Trong khoảng 36-48h
        .toList()
        ..sort((a, b) => a.bookingCreatedAt.compareTo(b.bookingCreatedAt)); // Gần hết hạn nhất trước
  }

  /// Tab 2: Chờ Đặt Cọc (Tổng quan tất cả đơn chờ xử lý)
  ///
  /// **📋 BUSINESS LOGIC FIXED:**
  /// - bookingStatus == pending_payment (chỉ đơn đang pending, loại trừ canceled)
  /// - paymentStatus == pending_deposit (chờ đặt cọc)
  /// - Bao gồm cả đơn khách đã báo và chưa báo chuyển tiền
  /// - Đây là view tổng quan để Admin xem tất cả đơn cần xử lý
  /// - Sắp xếp: Đã báo chuyển tiền lên trước (ưu tiên), sau đó mới nhất trước
  /// 
  /// **🔄 CONSISTENCY với BookingHistory:**
  /// - Logic tương đồng với Customer pendingBookings getter
  /// - Loại trừ booking đã hủy để tránh nhầm lẫn cho Admin
  List<Booking> get newPendingBookings {
    return allBookings.value
        .where((booking) => 
            booking.bookingStatus == BookingStatus.pending_payment && // Loại trừ canceled
            booking.paymentStatus == PaymentStatus.pending_deposit) // Chỉ pending_deposit
        .toList()
        ..sort((a, b) {
          // Ưu tiên những đơn khách đã báo chuyển tiền lên trước
          if (a.isConfirmedByCus && !b.isConfirmedByCus) return -1;
          if (!a.isConfirmedByCus && b.isConfirmedByCus) return 1;
          // Trong cùng nhóm, sắp xếp mới nhất trước
          return b.bookingCreatedAt.compareTo(a.bookingCreatedAt);
        });
  }

  /// Tab 3: Đã Xác Nhận (Hoạt động bình thường)
  ///
  /// **✅ BUSINESS LOGIC:**
  /// - bookingStatus == confirmed
  /// - paymentStatus == deposit_paid
  /// - Sắp xếp theo ngày khởi hành
  List<Booking> get confirmedBookings {
    return allBookings.value
        .where((booking) => booking.bookingStatus == BookingStatus.confirmed)
        .toList()
        ..sort((a, b) => a.tripStartDate.compareTo(b.tripStartDate)); // Sắp khởi hành trước
  }

  /// Tab 4: Đã Hoàn Thành
  ///
  /// **🎯 BUSINESS LOGIC:**
  /// - bookingStatus == completed
  /// - paymentStatus == fully_paid
  /// - Sắp xếp mới hoàn thành trước
  List<Booking> get completedBookings {
    return allBookings.value
        .where((booking) => booking.bookingStatus == BookingStatus.completed)
        .toList()
        ..sort((a, b) => (b.bookingUpdatedAt ?? b.bookingCreatedAt)
            .compareTo(a.bookingUpdatedAt ?? a.bookingCreatedAt)); // Mới hoàn thành trước
  }

  /// Tab 5: Đã Hủy
  ///
  /// **❌ BUSINESS LOGIC:**
  /// - bookingStatus == canceled
  /// - Hiển thị để review và audit
  /// - Sắp xếp mới hủy trước
  List<Booking> get cancelledBookings {
    return allBookings.value
        .where((booking) => booking.bookingStatus == BookingStatus.canceled)
        .toList()
        ..sort((a, b) => (b.bookingUpdatedAt ?? b.bookingCreatedAt)
            .compareTo(a.bookingUpdatedAt ?? a.bookingCreatedAt)); // Mới hủy trước
  }

  /// Tab 6: Vắng Mặt (No-show bookings)
  ///
  /// **📊 BUSINESS LOGIC CHÍNH XÁC:**
  /// - bookingStatus == confirmed (đã được xác nhận)
  /// - tripEndDate < now (trip đã kết thúc)
  /// - KHÔNG có du khách nào được điểm danh (hasAnyCheckedInTourist == false)
  /// - Trái ngược với auto-complete logic (có điểm danh → auto complete)
  /// 
  /// **⚡ PERFORMANCE:**
  /// - Sử dụng checkedInStatusCache để tránh N+1 queries
  /// - Preload tourist check-in status trong _preloadCheckedInStatus()
  List<Booking> get noShowBookings {
    final now = DateTime.now();
    
    return allBookings.value
        .where((booking) => 
            booking.bookingStatus == BookingStatus.confirmed &&
            booking.tripEndDate.isBefore(now) && // Trip đã kết thúc
            _isNoShowFromCache(booking.bookingId)) // KHÔNG có ai điểm danh
        .toList()
        ..sort((a, b) => a.tripEndDate.compareTo(b.tripEndDate)); // Cũ nhất trước
  }

  /// Kiểm tra no-show từ cache (synchronous)
  /// 
  /// **Logic:**
  /// - true: Booking là no-show (không có ai điểm danh)
  /// - false: Booking có người điểm danh (sẽ được auto-complete)
  /// - default false nếu chưa có cache (safe fallback)
  bool _isNoShowFromCache(String bookingId) {
    // Nếu chưa có trong cache, mặc định false (không hiển thị)
    // Sẽ được cập nhật sau khi preload xong
    if (!checkedInStatusCache.containsKey(bookingId)) {
      return false;
    }
    
    // true = có người điểm danh → false (không phải no-show)
    // false = không có ai điểm danh → true (là no-show)
    final hasCheckedIn = checkedInStatusCache[bookingId] ?? false;
    return !hasCheckedIn;
  }

  // === TAB COUNT HELPERS ===

  /// Lấy số lượng booking cho từng tab
  int getTabCount(int tabIndex) {
    switch (tabIndex) {
      case 0: return priorityBookings.length;
      case 1: return expiringSoonBookings.length;
      case 2: return newPendingBookings.length;
      case 3: return confirmedBookings.length;
      case 4: return completedBookings.length;
      case 5: return cancelledBookings.length;
      case 6: return noShowBookings.length;
      default: return 0;
    }
  }

  /// Lấy danh sách bookings hiển thị cho tab hiện tại
  List<Booking> get displayedBookings {
    switch (currentTabIndex.value) {
      case 0: return priorityBookings;
      case 1: return expiringSoonBookings;
      case 2: return newPendingBookings;
      case 3: return confirmedBookings;
      case 4: return completedBookings;
      case 5: return cancelledBookings;
      case 6: return noShowBookings;
      default: return allBookings.value;
    }
  }

  // === CACHE HELPERS FOR UI ===

  /// Lấy Trip từ cache (tối ưu performance)
  Trip? getTripFromCache(String tripId) {
    return tripCache[tripId];
  }

  /// Lấy Tour từ cache (tối ưu performance)  
  Tour? getTourFromCache(String tourId) {
    return tourCache[tourId];
  }

  /// Lấy Customer từ cache (tối ưu performance)
  BaseUserModel? getCustomerFromCache(String customerId) {
    return customerCache[customerId];
  }

  /// Load tour image và cache kết quả
  Future<void> _loadTourImage(String tourId) async {
    try {
      if (!tourImageCache.containsKey(tourId)) {
        final tourImage = await _tourImageRepository.getDefaultImageForTour(tourId);
        if (tourImage != null) {
          tourImageCache[tourId] = tourImage.tourImageUrl;
        } else {
          tourImageCache[tourId] = ''; // Cache empty string để tránh reload
        }
      }
    } catch (e) {
      developer.log('Lỗi load tour image cho $tourId: $e', name: 'AdminBookingManagementController');
      tourImageCache[tourId] = ''; // Cache empty string on error
    }
  }

  /// Lấy tour image URL từ cache (cho UI sử dụng)
  String getTourImageUrl(String tourId) {
    // Nếu chưa có trong cache, trigger load ngầm
    if (!tourImageCache.containsKey(tourId)) {
      _loadTourImage(tourId);
      return ''; // Return empty until loaded
    }
    return tourImageCache[tourId] ?? '';
  }

  /// Kiểm tra booking có review hay chưa (cho nút "Xem đánh giá")
  Future<bool> hasReview(String bookingId) async {
    try {
      // Kiểm tra cache trước
      if (reviewExistsCache.containsKey(bookingId)) {
        return reviewExistsCache[bookingId]!;
      }

      // Nếu chưa có trong cache, query review
      final review = await _reviewRepository.findReviewByBookingId(bookingId);
      final exists = review != null;
      
      // Cache kết quả
      reviewExistsCache[bookingId] = exists;
      
      developer.log(
        'Kiểm tra review cho booking $bookingId: ${exists ? "có" : "không có"}',
        name: 'AdminBookingManagementController',
      );
      
      return exists;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra review cho booking $bookingId: $e',
        name: 'AdminBookingManagementController',
      );
      return false; // Mặc định là false nếu có lỗi
    }
  }

  // === ADMIN ACTIONS ===

  /// Xác nhận thanh toán đặt cọc
  ///
  /// **🎯 BUSINESS FLOW:**
  /// 1. Cập nhật paymentStatus = deposit_paid
  /// 2. Cập nhật bookingStatus = confirmed  
  /// 3. Cập nhật trip capacity và tour booking count
  /// 4. Gửi notification cho khách hàng
  Future<void> confirmPayment(String bookingId) async {
    try {
      developer.log(
        'Admin xác nhận thanh toán cho booking: $bookingId',
        name: 'AdminBookingManagementController',
      );

      // Gọi repository method để cập nhật
      await _bookingRepository.updatePaymentStatus(
        bookingId: bookingId,
        newPaymentStatus: PaymentStatus.deposit_paid,
      );

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã xác nhận thanh toán đặt cọc',
      );

      developer.log(
        '✅ Xác nhận thanh toán thành công: $bookingId',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi xác nhận thanh toán: $e',
        name: 'AdminBookingManagementController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xác nhận thanh toán: ${e.toString()}',
      );
    }
  }

  /// Hủy booking thủ công
  ///
  /// **🎯 USE CASES:**
  /// - Khách hàng gọi điện yêu cầu hủy
  /// - Admin phát hiện booking gian lận
  /// - Công ty hủy trip do không đủ khách
  Future<void> cancelBooking(String bookingId) async {
    try {
      developer.log(
        'Admin hủy booking: $bookingId',
        name: 'AdminBookingManagementController',
      );

      await _bookingRepository.cancelBooking(bookingId: bookingId);

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã hủy đơn đặt tour',
      );

      developer.log(
        '✅ Hủy booking thành công: $bookingId',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi hủy booking: $e',
        name: 'AdminBookingManagementController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể hủy đơn đặt tour: ${e.toString()}',
      );
    }
  }

  /// Đánh dấu booking vắng mặt thành hoàn thành
  ///
  /// **🎯 USE CASE:**
  /// - Khách hàng vắng mặt nhưng Admin xác nhận đã tham gia thực tế
  /// - Sửa lỗi check-in muộn của hướng dẫn viên
  /// - Xử lý trường hợp đặc biệt
  Future<void> markBookingAsCompleted(String bookingId) async {
    try {
      developer.log(
        'Admin đánh dấu booking vắng mặt thành hoàn thành: $bookingId',
        name: 'AdminBookingManagementController',
      );

      await _bookingRepository.updateBookingStatus(
        bookingId: bookingId,
        newBookingStatus: BookingStatus.completed,
      );

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã đánh dấu booking hoàn thành',
      );

      developer.log(
        '✅ Đánh dấu booking hoàn thành: $bookingId',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi đánh dấu booking hoàn thành: $e',
        name: 'AdminBookingManagementController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể đánh dấu booking hoàn thành: ${e.toString()}',
      );
    }
  }

  /// Hủy hàng loạt các booking quá hạn (Legacy method)
  ///
  /// **⚠️ DEPRECATED:**
  /// - Method này được giữ lại để backward compatibility
  /// - Tab "Quá Hạn" đã được thay bằng tab "Vắng Mặt"
  /// - Thay vào đó sử dụng markBookingAsCompleted() cho no-show bookings
  Future<void> batchCancelOverdueBookings() async {
    try {
      final overdueList = noShowBookings; // Updated to use noShowBookings
      
      if (overdueList.isEmpty) {
        SnackbarHelper.showInfo(
          title: 'Thông báo',
          message: 'Không có đơn hàng quá hạn để hủy',
        );
        return;
      }

      developer.log(
        'Bắt đầu hủy hàng loạt ${overdueList.length} booking quá hạn',
        name: 'AdminBookingManagementController',
      );

      // Hiển thị progress
      SnackbarHelper.showInfo(
        title: 'Đang xử lý',
        message: 'Đang hủy ${overdueList.length} đơn hàng quá hạn...',
      );

      int successCount = 0;
      int failedCount = 0;

      for (final booking in overdueList) {
        try {
          await _bookingRepository.cancelBooking(bookingId: booking.bookingId);
          successCount++;
        } catch (e) {
          developer.log(
            'Lỗi hủy booking ${booking.bookingId}: $e',
            name: 'AdminBookingManagementController',
          );
          failedCount++;
        }
      }

      // Báo cáo kết quả
      if (successCount > 0) {
        SnackbarHelper.showSuccess(
          title: 'Hoàn thành',
          message: 'Đã hủy $successCount/${ overdueList.length} đơn hàng',
        );
      }

      if (failedCount > 0) {
        SnackbarHelper.showWarning(
          title: 'Có lỗi xảy ra',
          message: '$failedCount đơn hàng không thể hủy',
        );
      }

      developer.log(
        '📊 Batch cancel hoàn thành: $successCount thành công, $failedCount thất bại',
        name: 'AdminBookingManagementController',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi batch cancel: $e',
        name: 'AdminBookingManagementController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể thực hiện hủy hàng loạt',
      );
    }
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    try {
      developer.log(
        'Refresh dữ liệu Admin booking management',
        name: 'AdminBookingManagementController',
      );
      
      isLoading.value = true;
      
      // Clear cache để force reload
      tripCache.clear();
      tourCache.clear();
      customerCache.clear();
      tourImageCache.clear();
      reviewExistsCache.clear();
      checkedInStatusCache.clear();
      
      // Trigger reload bằng cách restart stream
      _bookingSubscription?.cancel();
      _loadAllBookings();
    } catch (e) {
      developer.log(
        'Lỗi refresh: $e',
        name: 'AdminBookingManagementController',
      );
      isLoading.value = false;
    }
  }
}