import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../data/repositories/tour_guide_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/enums/user_status.dart';

/// Controller quản lý màn hình Thống kê Tài khoản Người dùng
///
/// **🎯 CHỨC NĂNG CHÍNH:**
/// - Thống kê khách hàng: trạng thái, giới tính, top customers
/// - Thống kê hướng dẫn viên: trạng thái, giới tính, top guides, performance
/// - 2 tabs: "Khách Hàng" và "Hướng Dẫn Viên"
/// - Navigation đến management screens
///
/// **🔧 DEPENDENCIES:**
/// - CustomerRepository: Cung cấp customer statistics methods
/// - TourGuideRepository: Cung cấp tour guide statistics methods
///
/// **🎨 UI STRUCTURE:**
/// - TabController với 2 tabs
/// - Summary cards với stats overview
/// - Pie charts cho phân bố trạng thái và giới tính  
/// - Lists hiển thị top users
class UserStatisticsController extends GetxController with GetSingleTickerProviderStateMixin {
  // Dependencies
  late final CustomerRepository _customerRepository;
  late final TourGuideRepository _tourGuideRepository;

  // Tab Controller
  late TabController tabController;

  // === REACTIVE STATE ===

  /// Trạng thái loading chung
  final RxBool isLoading = false.obs;

  /// Tab hiện tại (0: Khách Hàng, 1: Hướng Dẫn Viên)
  final RxInt currentTabIndex = 0.obs;

  // === CUSTOMER STATISTICS STATE ===

  /// Số lượng khách hàng theo trạng thái
  final RxInt activeCustomers = 0.obs;
  final RxInt inactiveCustomers = 0.obs;
  final RxInt lockedCustomers = 0.obs;
  final RxInt totalCustomers = 0.obs;

  /// Khách hàng mới trong tháng
  final RxInt newCustomersThisMonth = 0.obs;

  /// Thống kê giới tính khách hàng
  final Rx<Map<String, int>> customerGenderStats = Rx<Map<String, int>>({});

  /// Top khách hàng
  final RxList<Map<String, dynamic>> topCustomers = <Map<String, dynamic>>[].obs;

  // === TOUR GUIDE STATISTICS STATE ===

  /// Số lượng hướng dẫn viên theo trạng thái
  final RxInt activeTourGuides = 0.obs;
  final RxInt inactiveTourGuides = 0.obs;
  final RxInt lockedTourGuides = 0.obs;
  final RxInt totalTourGuides = 0.obs;

  /// Thống kê giới tính hướng dẫn viên
  final Rx<Map<String, int>> tourGuideGenderStats = Rx<Map<String, int>>({});

  /// Top hướng dẫn viên
  final RxList<Map<String, dynamic>> topTourGuides = <Map<String, dynamic>>[].obs;

  /// Thống kê tổng quan hướng dẫn viên
  final RxInt totalTrips = 0.obs;
  final RxDouble averageRating = 0.0.obs;

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies
    _customerRepository = Get.find<CustomerRepository>();
    _tourGuideRepository = Get.find<TourGuideRepository>();

    // Setup TabController
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(_onTabChanged);

    // Initial data load
    _initializeData();

    developer.log(
      'UserStatisticsController khởi tạo thành công',
      name: 'UserStatisticsController',
    );
  }

  @override
  void onClose() {
    tabController.removeListener(_onTabChanged);
    tabController.dispose();
    super.onClose();
  }

  /// Listener cho tab thay đổi
  void _onTabChanged() {
    currentTabIndex.value = tabController.index;
    developer.log(
      'Tab thay đổi: ${currentTabIndex.value}',
      name: 'UserStatisticsController',
    );
  }

  /// Khởi tạo dữ liệu ban đầu
  Future<void> _initializeData() async {
    await fetchAllStatistics();
  }

  /// Fetch tất cả thống kê
  Future<void> fetchAllStatistics() async {
    try {
      isLoading.value = true;

      developer.log(
        'Bắt đầu fetch tất cả thống kê user',
        name: 'UserStatisticsController',
      );

      // Load song song customer và tour guide statistics để tối ưu thời gian
      await Future.wait([
        _fetchCustomerStatistics(),
        _fetchTourGuideStatistics(),
      ]);

      developer.log(
        'Hoàn tất fetch thống kê user',
        name: 'UserStatisticsController',
      );
    } catch (e) {
      developer.log(
        'Lỗi fetch thống kê user: $e',
        name: 'UserStatisticsController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải dữ liệu thống kê người dùng',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Fetch thống kê khách hàng
  Future<void> _fetchCustomerStatistics() async {
    try {
      developer.log(
        'Fetch thống kê khách hàng',
        name: 'UserStatisticsController',
      );

      // Fetch song song tất cả customer stats
      final results = await Future.wait([
        _customerRepository.getCountByStatus(UserStatus.active),
        _customerRepository.getCountByStatus(UserStatus.inactive),
        _customerRepository.getCountByStatus(UserStatus.locked),
        _customerRepository.getNewUsersThisMonth(),
        _customerRepository.getGenderStatistics(),
        _customerRepository.getTopCustomers(limit: 10),
      ]);

      // Update reactive variables
      activeCustomers.value = results[0] as int;
      inactiveCustomers.value = results[1] as int;
      lockedCustomers.value = results[2] as int;
      totalCustomers.value = activeCustomers.value + inactiveCustomers.value + lockedCustomers.value;
      
      newCustomersThisMonth.value = results[3] as int;
      customerGenderStats.value = results[4] as Map<String, int>;
      topCustomers.value = results[5] as List<Map<String, dynamic>>;

      developer.log(
        'Customer stats - Active: ${activeCustomers.value}, Inactive: ${inactiveCustomers.value}, Locked: ${lockedCustomers.value}, New: ${newCustomersThisMonth.value}',
        name: 'UserStatisticsController',
      );
    } catch (e) {
      developer.log(
        'Lỗi fetch customer stats: $e',
        name: 'UserStatisticsController',
      );
      rethrow;
    }
  }

  /// Fetch thống kê hướng dẫn viên  
  Future<void> _fetchTourGuideStatistics() async {
    try {
      developer.log(
        'Fetch thống kê hướng dẫn viên',
        name: 'UserStatisticsController',
      );

      // Fetch song song tất cả tour guide stats
      final results = await Future.wait([
        _tourGuideRepository.getCountByStatus(UserStatus.active),
        _tourGuideRepository.getCountByStatus(UserStatus.inactive),
        _tourGuideRepository.getCountByStatus(UserStatus.locked),
        _tourGuideRepository.getGenderStatistics(),
        _tourGuideRepository.getTopTourGuides(limit: 10),
        _tourGuideRepository.getGuideStatistics(),
      ]);

      // Update reactive variables
      activeTourGuides.value = results[0] as int;
      inactiveTourGuides.value = results[1] as int;
      lockedTourGuides.value = results[2] as int;
      totalTourGuides.value = activeTourGuides.value + inactiveTourGuides.value + lockedTourGuides.value;
      
      tourGuideGenderStats.value = results[3] as Map<String, int>;
      topTourGuides.value = results[4] as List<Map<String, dynamic>>;

      final guideStats = results[5] as Map<String, dynamic>;
      totalTrips.value = guideStats['totalTrips'] ?? 0;
      averageRating.value = guideStats['averageRating'] ?? 0.0;

      developer.log(
        'Guide stats - Active: ${activeTourGuides.value}, Inactive: ${inactiveTourGuides.value}, Locked: ${lockedTourGuides.value}, Total trips: ${totalTrips.value}',
        name: 'UserStatisticsController',
      );
    } catch (e) {
      developer.log(
        'Lỗi fetch tour guide stats: $e',
        name: 'UserStatisticsController',
      );
      rethrow;
    }
  }

  /// Refresh dữ liệu thống kê
  Future<void> refreshStatistics() async {
    await fetchAllStatistics();
  }

  /// Refresh riêng customer statistics
  Future<void> refreshCustomerStats() async {
    try {
      await _fetchCustomerStatistics();
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã cập nhật thống kê khách hàng',
      );
    } catch (e) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể cập nhật thống kê khách hàng',
      );
    }
  }

  /// Refresh riêng tour guide statistics
  Future<void> refreshTourGuideStats() async {
    try {
      await _fetchTourGuideStatistics();
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã cập nhật thống kê hướng dẫn viên',
      );
    } catch (e) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể cập nhật thống kê hướng dẫn viên',
      );
    }
  }

  // === NAVIGATION METHODS ===

  /// Điều hướng đến quản lý khách hàng
  void navigateToCustomerManagement() {
    developer.log(
      'Điều hướng đến quản lý khách hàng',
      name: 'UserStatisticsController',
    );
    // TODO: Implement customer management navigation
    SnackbarHelper.showInfo(
      title: 'Thông báo',
      message: 'Chức năng quản lý khách hàng đang phát triển',
    );
  }

  /// Điều hướng đến quản lý hướng dẫn viên
  void navigateToTourGuideManagement() {
    developer.log(
      'Điều hướng đến quản lý hướng dẫn viên',
      name: 'UserStatisticsController',
    );
    // TODO: Implement tour guide management navigation
    SnackbarHelper.showInfo(
      title: 'Thông báo',
      message: 'Chức năng quản lý hướng dẫn viên đang phát triển',
    );
  }

  // === UTILITY METHODS ===

  /// Tính phần trăm của một giá trị so với tổng
  double calculatePercentage(int value, int total) {
    if (total == 0) return 0.0;
    return (value / total) * 100;
  }

  /// Format rating để hiển thị
  String formatRating(double rating) {
    return rating.toStringAsFixed(1);
  }

  /// Format số người dùng
  String formatUserCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  /// Format tiền tệ Việt Nam với phân cách hàng nghìn
  String formatCurrency(double amount) {
    if (amount >= 1000000000) {
      // Tỷ
      double billions = amount / 1000000000;
      return '${billions.toStringAsFixed(1)} Tỷ VNĐ';
    } else if (amount >= 1000000) {
      // Triệu
      double millions = amount / 1000000;
      if (millions == millions.roundToDouble()) {
        return '${millions.round()} Triệu VNĐ';
      }
      return '${millions.toStringAsFixed(1)} Triệu VNĐ';
    } else if (amount >= 1000) {
      // Nghìn - sử dụng định dạng phân cách
      final formatted = amount.toStringAsFixed(0).replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );
      return '$formatted VNĐ';
    } else {
      // Dưới 1000
      return '${amount.toStringAsFixed(0)} VNĐ';
    }
  }
}