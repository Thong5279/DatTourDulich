import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../core/utils/snackbar_helper.dart';

/// Controller quản lý màn hình Thống kê Doanh thu
///
/// **🎯 CHỨC NĂNG CHÍNH:**
/// - Thống kê doanh thu theo tháng (bar chart)
/// - Thống kê doanh thu theo tour (pie chart + ranking)
/// - Filter theo năm và khoảng thời gian
/// - Cache data để tối ưu performance
///
/// **🔧 DEPENDENCIES:**
/// - BookingRepository: Cung cấp revenue statistics methods
///
/// **🎨 UI STRUCTURE:**
/// - TabController với 2 tabs: "Theo Tháng" và "Theo Tour"
/// - Year picker cho tab tháng
/// - Date range picker cho tab tour
class RevenueStatisticsController extends GetxController with GetSingleTickerProviderStateMixin {
  // Dependencies
  late final BookingRepository _bookingRepository;

  // Tab Controller
  late TabController tabController;

  // === REACTIVE STATE ===

  /// Trạng thái loading chung
  final RxBool isLoading = false.obs;

  /// Tab hiện tại (0: Theo Tháng, 1: Theo Tour)
  final RxInt currentTabIndex = 0.obs;

  // === MONTHLY STATISTICS STATE ===

  /// Năm được chọn cho thống kê theo tháng
  final RxInt selectedYear = DateTime.now().year.obs;

  /// Dữ liệu doanh thu theo tháng: Map<int, double> (tháng -> doanh thu)
  final Rx<Map<int, double>> monthlyRevenueData = Rx<Map<int, double>>({});

  /// Tổng doanh thu trong năm
  final RxDouble yearlyTotalRevenue = 0.0.obs;

  /// Tháng có doanh thu cao nhất
  final RxString highestRevenueMonth = ''.obs;
  final RxDouble highestRevenueAmount = 0.0.obs;

  /// Tháng có doanh thu thấp nhất (không tính tháng 0)
  final RxString lowestRevenueMonth = ''.obs;
  final RxDouble lowestRevenueAmount = 0.0.obs;

  // === TOUR STATISTICS STATE ===

  /// Khoảng thời gian được chọn cho thống kê theo tour
  final Rxn<DateTimeRange> selectedDateRange = Rxn<DateTimeRange>();

  /// Dữ liệu doanh thu theo tour: Map<String, dynamic>
  final Rx<Map<String, dynamic>> tourRevenueData = Rx<Map<String, dynamic>>({});

  /// Top performing tours list
  final RxList<Map<String, dynamic>> topToursList = <Map<String, dynamic>>[].obs;

  /// Tổng doanh thu trong khoảng thời gian
  final RxDouble periodTotalRevenue = 0.0.obs;

  // === CACHE & PERFORMANCE ===

  /// Cache cho dữ liệu theo năm để tránh query lặp lại
  final Map<int, Map<int, double>> _monthlyCache = {};

  /// Constructor
  RevenueStatisticsController();

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies
    _bookingRepository = Get.find<BookingRepository>();

    // Setup TabController
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(_onTabChanged);

    // Set default date range (last 30 days)
    final now = DateTime.now();
    selectedDateRange.value = DateTimeRange(
      start: now.subtract(const Duration(days: 30)),
      end: now,
    );

    // Initial data load
    _initializeData();

    developer.log(
      'RevenueStatisticsController khởi tạo thành công',
      name: 'RevenueStatisticsController',
    );
  }

  @override
  void onClose() {
    tabController.removeListener(_onTabChanged);
    tabController.dispose();
    super.onClose();
  }

  /// Khởi tạo dữ liệu ban đầu
  Future<void> _initializeData() async {
    await fetchMonthlyStats(selectedYear.value);
    if (selectedDateRange.value != null) {
      await fetchTourStats(selectedDateRange.value!);
    }
  }

  /// Xử lý khi tab thay đổi
  void _onTabChanged() {
    currentTabIndex.value = tabController.index;
    developer.log(
      'Tab changed to: ${currentTabIndex.value}',
      name: 'RevenueStatisticsController',
    );
  }

  // === MONTHLY STATISTICS METHODS ===

  /// Lấy thống kê doanh thu theo tháng
  Future<void> fetchMonthlyStats(int year) async {
    try {
      isLoading.value = true;
      
      developer.log(
        'Fetching monthly stats for year: $year',
        name: 'RevenueStatisticsController',
      );

      // Check cache first
      if (_monthlyCache.containsKey(year)) {
        monthlyRevenueData.value = _monthlyCache[year]!;
        _calculateMonthlyMetrics();
        return;
      }

      // Fetch from repository
      final revenueData = await _bookingRepository.getYearlyRevenueByMonth(year);
      
      // Cache the result
      _monthlyCache[year] = revenueData;
      monthlyRevenueData.value = revenueData;

      // Calculate metrics
      _calculateMonthlyMetrics();

      developer.log(
        'Monthly stats loaded successfully for $year',
        name: 'RevenueStatisticsController',
      );

    } catch (e) {
      developer.log(
        'Error fetching monthly stats: $e',
        name: 'RevenueStatisticsController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thống kê theo tháng: $e',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Tính toán các metrics cho thống kê tháng
  void _calculateMonthlyMetrics() {
    final data = monthlyRevenueData.value;
    if (data.isEmpty) return;

    // Tính tổng doanh thu năm
    yearlyTotalRevenue.value = data.values.fold(0.0, (sum, revenue) => sum + revenue);

    // Tìm tháng có doanh thu cao nhất
    double maxRevenue = 0.0;
    int maxMonth = 1;
    
    // Tìm tháng có doanh thu thấp nhất (không tính tháng có doanh thu = 0)
    double minRevenue = double.infinity;
    int minMonth = 1;

    data.forEach((month, revenue) {
      if (revenue > maxRevenue) {
        maxRevenue = revenue;
        maxMonth = month;
      }
      
      if (revenue > 0 && revenue < minRevenue) {
        minRevenue = revenue;
        minMonth = month;
      }
    });

    // Update reactive values
    highestRevenueMonth.value = _getMonthName(maxMonth);
    highestRevenueAmount.value = maxRevenue;
    
    if (minRevenue != double.infinity) {
      lowestRevenueMonth.value = _getMonthName(minMonth);
      lowestRevenueAmount.value = minRevenue;
    }
  }

  /// Chuyển đổi số tháng thành tên tháng
  String _getMonthName(int month) {
    const monthNames = [
      '', 'Tháng 1', 'Tháng 2', 'Tháng 3', 'Tháng 4', 'Tháng 5', 'Tháng 6',
      'Tháng 7', 'Tháng 8', 'Tháng 9', 'Tháng 10', 'Tháng 11', 'Tháng 12'
    ];
    return monthNames[month];
  }

  /// Thay đổi năm thống kê
  Future<void> changeYear(int newYear) async {
    if (newYear != selectedYear.value) {
      selectedYear.value = newYear;
      await fetchMonthlyStats(newYear);
    }
  }

  // === TOUR STATISTICS METHODS ===

  /// Lấy thống kê doanh thu theo tour
  Future<void> fetchTourStats(DateTimeRange dateRange) async {
    try {
      isLoading.value = true;
      
      developer.log(
        'Fetching tour stats from ${dateRange.start.day}/${dateRange.start.month}/${dateRange.start.year} to ${dateRange.end.day}/${dateRange.end.month}/${dateRange.end.year}',
        name: 'RevenueStatisticsController',
      );

      // Fetch from repository
      final revenueData = await _bookingRepository.getRevenueByTour(
        startDate: dateRange.start,
        endDate: dateRange.end,
      );

      tourRevenueData.value = revenueData;

      // Calculate metrics và create top tours list
      _calculateTourMetrics();

      developer.log(
        'Tour stats loaded successfully: ${revenueData.length} tours',
        name: 'RevenueStatisticsController',
      );

    } catch (e) {
      developer.log(
        'Error fetching tour stats: $e',
        name: 'RevenueStatisticsController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thống kê theo tour: $e',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Tính toán các metrics cho thống kê tour
  void _calculateTourMetrics() {
    final data = tourRevenueData.value;
    if (data.isEmpty) {
      periodTotalRevenue.value = 0.0;
      topToursList.clear();
      return;
    }

    // Tính tổng doanh thu period
    double totalRevenue = 0.0;
    final List<Map<String, dynamic>> tourList = [];

    data.forEach((tourId, tourData) {
      final revenue = tourData['revenue'] as double;
      totalRevenue += revenue;

      tourList.add({
        'tourId': tourId,
        'tourName': tourData['tourName'],
        'revenue': revenue,
        'bookingCount': tourData['bookingCount'],
      });
    });

    periodTotalRevenue.value = totalRevenue;

    // Sắp xếp theo doanh thu giảm dần và lấy top 10
    tourList.sort((a, b) => (b['revenue'] as double).compareTo(a['revenue'] as double));
    topToursList.value = tourList.take(10).toList();
  }

  /// Thay đổi khoảng thời gian thống kê
  Future<void> changeDateRange(DateTimeRange newDateRange) async {
    selectedDateRange.value = newDateRange;
    await fetchTourStats(newDateRange);
  }

  /// Mở date range picker
  Future<void> pickDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: selectedDateRange.value,
      locale: const Locale('vi', 'VN'),
      helpText: 'Chọn khoảng thời gian',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      fieldStartLabelText: 'Từ ngày',
      fieldEndLabelText: 'Đến ngày',
    );

    if (picked != null && picked != selectedDateRange.value) {
      await changeDateRange(picked);
    }
  }

  // === UTILITY METHODS ===

  /// Refresh tất cả dữ liệu
  Future<void> refreshAllData() async {
    // Clear cache
    _monthlyCache.clear();
    
    // Reload current data
    await fetchMonthlyStats(selectedYear.value);
    if (selectedDateRange.value != null) {
      await fetchTourStats(selectedDateRange.value!);
    }
  }

  /// Format tiền Việt theo chuẩn tương tự AdminDashboard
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
      // Nghìn
      double thousands = amount / 1000;
      return '${thousands.round()} Nghìn VNĐ';
    } else {
      return '${amount.round()} VNĐ';
    }
  }

  /// Format số nguyên với dấu phẩy
  String formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  /// Format tiền cho chart axis (rút gọn để vừa trong biểu đồ)
  String formatCurrencyForChart(double amount) {
    if (amount >= 1000000000) {
      // Tỷ - hiển thị dạng ngắn
      double billions = amount / 1000000000;
      return '${billions.toStringAsFixed(1)}T';
    } else if (amount >= 1000000) {
      // Triệu - hiển thị dạng ngắn  
      double millions = amount / 1000000;
      if (millions == millions.roundToDouble()) {
        return '${millions.round()}M';
      }
      return '${millions.toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      // Nghìn - hiển thị dạng ngắn
      double thousands = amount / 1000;
      return '${thousands.round()}K';
    } else {
      return amount.round().toString();
    }
  }

  /// Get danh sách năm có thể chọn (từ 2020 đến hiện tại)
  List<int> getAvailableYears() {
    final currentYear = DateTime.now().year;
    final List<int> years = [];
    for (int year = 2020; year <= currentYear; year++) {
      years.add(year);
    }
    return years.reversed.toList(); // Năm mới nhất trước
  }

  /// Format date range để hiển thị
  String formatDateRange(DateTimeRange dateRange) {
    return '${dateRange.start.day}/${dateRange.start.month}/${dateRange.start.year} - ${dateRange.end.day}/${dateRange.end.month}/${dateRange.end.year}';
  }
}