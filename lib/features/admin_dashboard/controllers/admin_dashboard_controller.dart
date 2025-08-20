import 'dart:developer' as developer;
import 'package:get/get.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/tour_guide_repository.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../main/main_controller.dart';
import '../../../core/utils/enums/payment_status.dart';
import '../../../core/utils/enums/tour_status.dart';
import '../../../routes/app_routes.dart';

/// Controller quản lý Admin Dashboard - bảng điều khiển dành cho Admin
///
/// **Business Logic theo BUSINESS_RULES.md:**
/// - Admin có quyền cao nhất trong hệ thống
/// - Hiển thị thống kê tổng quan: users, tours, bookings, revenue
/// - Menu điều hướng đến các chức năng quản lý
/// - Dashboard là trung tâm điều khiển của Admin
///
/// **Tuân thủ:**
/// - Dependency resolution từ InitialBinding
/// - Async data loading với Future.wait
/// - Error handling và logging đầy đủ
class AdminDashboardController extends GetxController {
  // Dependencies - Sử dụng Get.find() để resolve từ InitialBinding
  late final CustomerRepository _customerRepository;
  late final TourRepository _tourRepository;
  late final BookingRepository _bookingRepository;
  late final TourGuideRepository _tourGuideRepository;
  late final MainController _mainController;

  /// Constructor mặc định - dependencies được resolve tự động
  AdminDashboardController();

  // === REACTIVE STATE ===

  /// Trạng thái loading của dashboard
  final RxBool isLoading = true.obs;

  /// Dữ liệu thống kê tổng quan
  final RxInt totalUsers = 0.obs;
  final RxInt totalTours = 0.obs;
  final RxInt totalBookings = 0.obs;
  final RxDouble totalRevenue = 0.0.obs;

  // Chi tiết users
  final RxInt totalCustomers = 0.obs;
  final RxInt totalTourGuides = 0.obs;

  // Chi tiết tours
  final RxInt activeTours = 0.obs;
  final RxInt draftTours = 0.obs;

  // Chi tiết bookings - thống kê mới
  final RxInt pendingDepositBookings = 0.obs;
  final RxInt depositPaidBookings = 0.obs;
  final RxInt fullyPaidBookings = 0.obs;
  final RxInt noShowBookings = 0.obs;
  final RxInt refundRequiredBookings = 0.obs;
  final RxInt refundedBookings = 0.obs;
  final RxInt confirmedBookings = 0.obs;

  // Thống kê tháng hiện tại
  final RxInt monthlyBookings = 0.obs;
  final RxDouble monthlyRevenue = 0.0.obs;
  final RxInt monthlyTours = 0.obs;
  final RxInt monthlyCustomers = 0.obs;

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies từ InitialBinding
    _customerRepository = Get.find<CustomerRepository>();
    _tourRepository = Get.find<TourRepository>();
    _bookingRepository = Get.find<BookingRepository>();
    _tourGuideRepository = Get.find<TourGuideRepository>();
    _mainController = Get.find<MainController>();

    _initializeDashboard();
  }

  /// Khởi tạo dashboard
  Future<void> _initializeDashboard() async {
    await fetchDashboardStats();
  }

  /// Lấy thống kê dashboard từ các repositories
  Future<void> fetchDashboardStats() async {
    try {
      isLoading.value = true;

      developer.log(
        'Bắt đầu tải thống kê dashboard...',
        name: 'AdminDashboardController',
      );

      // Load thống kê tuần tự với fallback values
      await _loadUserStats();
      await _loadTourStats();
      await _loadBookingStats();
      await _loadRevenueStats();
      await _loadMonthlyStats();

      // Tính tổng
      totalUsers.value = totalCustomers.value + totalTourGuides.value;
      totalTours.value = activeTours.value + draftTours.value;
      // totalBookings sẽ được tính từ getDetailedBookingStats()

      developer.log(
        'Hoàn tất tải thống kê - Users: ${totalUsers.value}, Tours: ${totalTours.value}, Bookings: ${totalBookings.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log(
        'Lỗi tải thống kê dashboard: $e',
        name: 'AdminDashboardController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải dữ liệu dashboard',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Load thống kê người dùng qua Repository pattern
  Future<void> _loadUserStats() async {
    try {
      // Sử dụng repository methods thay vì query Firebase trực tiếp
      totalCustomers.value = await _customerRepository.getTotalCount();
      totalTourGuides.value = await _tourGuideRepository.getTotalCount();

      developer.log(
        'Thống kê users - Customers: ${totalCustomers.value}, TourGuides: ${totalTourGuides.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log('Lỗi load user stats: $e',
          name: 'AdminDashboardController');
      totalCustomers.value = 0;
      totalTourGuides.value = 0;
    }
  }

  /// Load thống kê tours qua Repository pattern
  Future<void> _loadTourStats() async {
    try {
      // Sử dụng repository methods với filter status
      activeTours.value = await _tourRepository.getTotalCount(statusFilter: TourStatus.active);
      draftTours.value = await _tourRepository.getTotalCount(statusFilter: TourStatus.draft);

      developer.log(
        'Thống kê tours - Active: ${activeTours.value}, Draft: ${draftTours.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log('Lỗi load tour stats: $e',
          name: 'AdminDashboardController');
      activeTours.value = 0;
      draftTours.value = 0;
    }
  }

  /// Load thống kê bookings chi tiết
  Future<void> _loadBookingStats() async {
    try {
      // Lấy thống kê chi tiết từ repository
      final detailedStats = await _bookingRepository.getDetailedBookingStats();
      
      // Cập nhật từng loại booking
      totalBookings.value = detailedStats['total'] ?? 0;
      pendingDepositBookings.value = detailedStats['pending_deposit'] ?? 0;
      depositPaidBookings.value = detailedStats['deposit_paid'] ?? 0;
      fullyPaidBookings.value = detailedStats['fully_paid'] ?? 0;
      refundRequiredBookings.value = detailedStats['refund_required'] ?? 0;
      refundedBookings.value = detailedStats['refunded'] ?? 0;
      confirmedBookings.value = detailedStats['confirmed'] ?? 0;
      
      // Lấy thống kê booking vắng mặt
      noShowBookings.value = await _bookingRepository.getNoShowBookingCount();

      developer.log(
        'Thống kê bookings chi tiết - Tổng: ${totalBookings.value}, Chờ cọc: ${pendingDepositBookings.value}, Đã cọc: ${depositPaidBookings.value}, Thanh toán đủ: ${fullyPaidBookings.value}, Vắng mặt: ${noShowBookings.value}, Cần hoàn: ${refundRequiredBookings.value}, Đã hoàn: ${refundedBookings.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log('Lỗi load booking stats: $e',
          name: 'AdminDashboardController');
      totalBookings.value = 0;
      pendingDepositBookings.value = 0;
      depositPaidBookings.value = 0;
      fullyPaidBookings.value = 0;
      noShowBookings.value = 0;
      refundRequiredBookings.value = 0;
      refundedBookings.value = 0;
      confirmedBookings.value = 0;
    }
  }

  /// Load thống kê doanh thu
  Future<void> _loadRevenueStats() async {
    try {
      totalRevenue.value = await _calculateTotalRevenue();

      developer.log(
        'Thống kê doanh thu: ${totalRevenue.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log('Lỗi load revenue stats: $e',
          name: 'AdminDashboardController');
      totalRevenue.value = 0.0;
    }
  }

  /// Tính tổng doanh thu từ bookings đã thanh toán (cọc hoặc đủ)
  Future<double> _calculateTotalRevenue() async {
    try {
      // Lấy bookings đã đặt cọc
      final depositPaidBookings =
          await _bookingRepository.getBookingsByPaymentStatus(
        paymentStatus: PaymentStatus.deposit_paid,
        limit: 1000,
      );

      // Lấy bookings đã thanh toán đủ
      final fullyPaidBookings =
          await _bookingRepository.getBookingsByPaymentStatus(
        paymentStatus: PaymentStatus.fully_paid,
        limit: 1000,
      );

      // Tính tổng doanh thu từ cả 2 loại
      double total = 0;
      
      // Cộng doanh thu từ bookings đã đặt cọc
      for (final booking in depositPaidBookings) {
        total += booking.finalTotalAmount;
      }
      
      // Cộng doanh thu từ bookings đã thanh toán đủ
      for (final booking in fullyPaidBookings) {
        total += booking.finalTotalAmount;
      }

      developer.log(
        'Tổng doanh thu: $total (Deposit: ${depositPaidBookings.length}, Fully: ${fullyPaidBookings.length})',
        name: 'AdminDashboardController',
      );

      return total;
    } catch (e) {
      developer.log(
        'Lỗi tính tổng doanh thu: $e',
        name: 'AdminDashboardController',
      );
      return 0.0;
    }
  }

  /// Load thống kê tháng hiện tại qua Repository pattern
  Future<void> _loadMonthlyStats() async {
    try {
      developer.log(
        'Bắt đầu load thống kê tháng hiện tại',
        name: 'AdminDashboardController',
      );

      // Load booking stats cho tháng hiện tại
      final bookingStats = await _bookingRepository.getStatsForCurrentMonth();
      monthlyBookings.value = bookingStats['bookingCount'] ?? 0;
      monthlyRevenue.value = bookingStats['revenue'] ?? 0.0;

      // TODO: Thêm logic load monthly tours và customers khi có methods tương ứng
      // Tạm thời set về 0 để tránh lỗi UI
      monthlyTours.value = 0;
      monthlyCustomers.value = 0;

      developer.log(
        'Thống kê tháng hiện tại - Bookings: ${monthlyBookings.value}, Revenue: ${monthlyRevenue.value}',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log('Lỗi load monthly stats: $e',
          name: 'AdminDashboardController');
      monthlyBookings.value = 0;
      monthlyRevenue.value = 0.0;
      monthlyTours.value = 0;
      monthlyCustomers.value = 0;
    }
  }

  /// Refresh dữ liệu dashboard
  Future<void> refreshData() async {
    await fetchDashboardStats();
  }

  /// Điều hướng đến thống kê người dùng (bước đầu của user management flow)
  void navigateToUserManagement() {
    developer.log(
      'Điều hướng đến thống kê người dùng - bước đầu của user management',
      name: 'AdminDashboardController',
    );
    Get.toNamed(AppRoutes.ADMIN_USER_STATISTICS);
  }

  /// Điều hướng đến quản lý tours (sử dụng existing AdminTourListScreen)
  void navigateToTourManagement() {
    developer.log(
      'Điều hướng đến quản lý tours - sử dụng AdminTourListScreen',
      name: 'AdminDashboardController',
    );
    Get.toNamed(AppRoutes.ADMIN_TOUR_LIST);
  }

  /// Điều hướng đến quản lý chuyến đi
  void navigateToTripManagement() {
    developer.log(
      'Điều hướng đến quản lý chuyến đi - sử dụng AdminTripListScreen',
      name: 'AdminDashboardController',
    );
    developer.log(
      'Route constant: ${AppRoutes.ADMIN_TRIP_LIST}',
      name: 'AdminDashboardController',
    );
    
    try {
      // Pre-check để đảm bảo tất cả dependencies available
      final tripRepo = Get.find<TripRepository>();
      final tourRepo = Get.find<TourRepository>();
      final tourGuideRepo = Get.find<TourGuideRepository>();
      final bookingRepo = Get.find<BookingRepository>();
      
      developer.log(
        'Dependencies verified - TripRepo: ${tripRepo != null}, TourRepo: ${tourRepo != null}, TourGuideRepo: ${tourGuideRepo != null}, BookingRepo: ${bookingRepo != null}',
        name: 'AdminDashboardController',
      );
      
      Get.toNamed(AppRoutes.ADMIN_TRIP_LIST);
      developer.log(
        'Navigation thành công',
        name: 'AdminDashboardController',
      );
    } catch (e) {
      developer.log(
        'Lỗi navigation: $e',
        name: 'AdminDashboardController',
      );
      Get.snackbar('Lỗi', 'Không thể điều hướng đến quản lý chuyến đi: $e');
    }
  }

  /// Điều hướng đến quản lý bookings
  void navigateToBookingManagement() {
    developer.log(
      'Điều hướng đến quản lý bookings',
      name: 'AdminDashboardController',
    );
    Get.toNamed(AppRoutes.ADMIN_BOOKING_MANAGEMENT);
  }

  /// Điều hướng đến quản lý khuyến mãi
  void navigateToPromotionManagement() {
    developer.log(
      'Điều hướng đến quản lý khuyến mãi',
      name: 'AdminDashboardController',
    );
    // TODO: Implement promotion management screen
    Get.snackbar('Thông báo', 'Quản lý khuyến mãi đang phát triển');
  }

  /// Điều hướng đến quản lý địa điểm
  void navigateToDestinationManagement() {
    developer.log(
      'Điều hướng đến quản lý địa điểm',
      name: 'AdminDashboardController',
    );
    // TODO: Implement destination management screen
    Get.snackbar('Thông báo', 'Quản lý địa điểm đang phát triển');
  }

  // === AUTOMATION SYSTEM ===

  /// **🤖 MANUAL TRIGGER AUTOMATION SYSTEM**
  /// Cho phép Admin chạy automation system thủ công
  ///
  /// **Chức năng:**
  /// - Trigger cả Booking và Trip automation
  /// - Hiển thị progress và statistics
  /// - Cập nhật dashboard sau khi hoàn thành
  ///
  /// **Use Cases:**
  /// - Admin muốn kiểm tra và cập nhật status ngay lập tức
  /// - Sau khi import dữ liệu hoặc thay đổi lớn
  /// - Troubleshooting automation issues
  Future<void> triggerManualAutomation() async {
    try {
      developer.log(
        'Admin trigger manual automation system',
        name: 'AdminDashboardController',
      );

      // Hiển thị loading indicator
      isLoading.value = true;
      SnackbarHelper.showInfo(
        title: 'Đang xử lý',
        message: 'Hệ thống đang cập nhật tự động. Vui lòng đợi...',
      );

      // Chạy song song booking và trip automation để tối ưu thời gian
      final results = await Future.wait([
        _mainController.performAutoStatusUpdates(),
        _mainController.performTripAutomation(),
      ]);

      final bookingStats = results[0];
      final tripStats = results[1];

      // Tính tổng updates
      final totalBookingActions = bookingStats['completed']! + 
                                  bookingStats['tourReminders']! + 
                                  bookingStats['paymentReminders']! + 
                                  bookingStats['adminWarnings']! + 
                                  bookingStats['autoCanceled']!;

      final totalTripUpdates = tripStats['dateUpdated']! + tripStats['capacityUpdated']!;
      final totalActions = totalBookingActions + totalTripUpdates;

      // Refresh dashboard data để hiển thị cập nhật mới
      await refreshData();

      // Hiển thị kết quả chi tiết
      SnackbarHelper.showSuccess(
        title: 'Automation hoàn thành',
        message: totalActions > 0 
          ? 'Đã thực hiện $totalActions cập nhật ($totalBookingActions booking + $totalTripUpdates trip)'
          : 'Tất cả dữ liệu đã được cập nhật, không cần thay đổi.',
      );

      developer.log(
        '''Manual automation hoàn thành:
        === BOOKING AUTOMATION ===
        - Processed: ${bookingStats['processed']} bookings
        - Completed: ${bookingStats['completed']} 
        - Tour reminders: ${bookingStats['tourReminders']}
        - Payment reminders: ${bookingStats['paymentReminders']}
        - Admin warnings: ${bookingStats['adminWarnings']}
        - Auto canceled: ${bookingStats['autoCanceled']}
        - Errors: ${bookingStats['errors']}
        
        === TRIP AUTOMATION ===
        - Processed: ${tripStats['processed']} trips
        - Date updated: ${tripStats['dateUpdated']}
        - Capacity updated: ${tripStats['capacityUpdated']}
        - Skipped: ${tripStats['skipped']}
        - Errors: ${tripStats['errors']}
        
        === SUMMARY ===
        - Total actions: $totalActions
        - Booking actions: $totalBookingActions
        - Trip updates: $totalTripUpdates''',
        name: 'AdminDashboardController',
      );

    } catch (e) {
      developer.log(
        'Lỗi manual automation: $e',
        name: 'AdminDashboardController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi automation',
        message: 'Không thể chạy automation system: $e',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Điều hướng đến báo cáo và thống kê doanh thu
  void navigateToReports() {
    developer.log(
      'Điều hướng đến thống kê doanh thu',
      name: 'AdminDashboardController',
    );
    Get.toNamed(AppRoutes.ADMIN_REVENUE_STATISTICS);
  }

  /// Đăng xuất admin
  void logout() {
    _mainController.logout();
  }
}
