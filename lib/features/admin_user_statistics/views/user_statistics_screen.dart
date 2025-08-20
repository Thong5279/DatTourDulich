import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:d_chart/d_chart.dart';
import '../controllers/user_statistics_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// Màn hình Thống kê Tài khoản Người dùng cho Admin
///
/// **🎯 CHỨC NĂNG:**
/// - Tab 1: Thống kê Khách hàng (pie charts + summary cards + top list)
/// - Tab 2: Thống kê Hướng dẫn viên (pie charts + summary cards + top list)
/// - Navigation buttons đến management screens
/// - Pull-to-refresh cho cả 2 tabs
///
/// **🎨 UI DESIGN:**
/// - Material Design với AppBar + TabBar
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
/// - Responsive layout với scrollable content
/// - Loading states và empty states
class UserStatisticsScreen extends GetView<UserStatisticsController> {
  const UserStatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Tab Bar
          _buildTabBar(),
          // Tab Content
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return _buildLoadingState();
              }

              return TabBarView(
                controller: controller.tabController,
                children: [
                  _buildCustomerTab(context),
                  _buildTourGuideTab(context),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  /// AppBar với refresh action
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        'Thống Kê Tài Khoản',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: AppColors.primaryBlue,
      elevation: 2,
      iconTheme: IconThemeData(color: Colors.white),
      actions: [
        IconButton(
          icon: Icon(Icons.refresh, color: Colors.white),
          onPressed: controller.refreshStatistics,
          tooltip: 'Làm mới dữ liệu',
        ),
      ],
    );
  }

  /// Tab Bar
  Widget _buildTabBar() {
    return Container(
      color: AppColors.cardBackground,
      child: TabBar(
        controller: controller.tabController,
        labelColor: AppColors.primaryBlue,
        unselectedLabelColor: AppColors.textGrey,
        indicatorColor: AppColors.primaryOrange,
        indicatorWeight: 3,
        labelStyle: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
        tabs: [
          Tab(
            icon: Icon(Icons.people_outline),
            text: 'Khách Hàng',
          ),
          Tab(
            icon: Icon(Icons.tour_outlined),
            text: 'Hướng Dẫn Viên',
          ),
        ],
      ),
    );
  }

  /// Loading state
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primaryOrange),
          SizedBox(height: 16),
          Text(
            'Đang tải thống kê người dùng...',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  // === TAB 1: CUSTOMER STATISTICS ===

  /// Tab thống kê khách hàng
  Widget _buildCustomerTab(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshCustomerStats,
      color: AppColors.primaryOrange,
      child: SingleChildScrollView(
        padding: AppDimensions.headerPadding,
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với navigation button
            _buildCustomerHeader(context),
            SizedBox(height: AppDimensions.spacingLarge),

            // Summary cards
            _buildCustomerSummaryCards(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Status pie chart
            _buildCustomerStatusChart(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Gender pie chart
            _buildCustomerGenderChart(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Top customers list
            _buildTopCustomersList(),
          ],
        ),
      ),
    );
  }

  /// Header với navigation button cho tab khách hàng
  Widget _buildCustomerHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thống Kê Khách Hàng',
              style: AppTextStyles.sectionTitle(context),
            ),
            SizedBox(height: 4),
            Obx(() => Text(
                  'Tổng cộng ${controller.totalCustomers.value} tài khoản',
                  style: AppTextStyles.bodySmall(context).copyWith(
                    color: AppColors.textGrey,
                  ),
                )),
          ],
        ),
        ElevatedButton.icon(
          onPressed: controller.navigateToCustomerManagement,
          icon: Icon(Icons.manage_accounts, size: 16),
          label: Text('Quản Lý'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }

  /// Summary cards cho thống kê khách hàng
  Widget _buildCustomerSummaryCards() {
    return Obx(() => Column(
          children: [
            // Row 1: Active và New users
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Đang Hoạt Động',
                    value: controller.activeCustomers.value.toString(),
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    subtitle:
                        '${controller.calculatePercentage(controller.activeCustomers.value, controller.totalCustomers.value).toStringAsFixed(1)}% tổng số',
                  ),
                ),
                SizedBox(width: AppDimensions.spacingMedium),
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Mới Tháng Này',
                    value: controller.newCustomersThisMonth.value.toString(),
                    icon: Icons.person_add_outlined,
                    color: AppColors.primaryBlue,
                    subtitle: 'Tài khoản mới',
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),
            // Row 2: Inactive và Locked
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Không Hoạt Động',
                    value: controller.inactiveCustomers.value.toString(),
                    icon: Icons.pause_circle_outline,
                    color: Colors.orange,
                    subtitle:
                        '${controller.calculatePercentage(controller.inactiveCustomers.value, controller.totalCustomers.value).toStringAsFixed(1)}% tổng số',
                  ),
                ),
                SizedBox(width: AppDimensions.spacingMedium),
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Bị Khóa',
                    value: controller.lockedCustomers.value.toString(),
                    icon: Icons.lock_outline,
                    color: AppColors.iconRed,
                    subtitle:
                        '${controller.calculatePercentage(controller.lockedCustomers.value, controller.totalCustomers.value).toStringAsFixed(1)}% tổng số',
                  ),
                ),
              ],
            ),
          ],
        ));
  }

  /// Pie chart trạng thái khách hàng
  Widget _buildCustomerStatusChart() {
    return Obx(() {
      final total = controller.totalCustomers.value;
      if (total == 0) {
        return _buildEmptyChart('Chưa có dữ liệu khách hàng');
      }

      final List<OrdinalData> chartData = [
        OrdinalData(
            domain: 'Hoạt động',
            measure: controller.activeCustomers.value.toDouble()),
        OrdinalData(
            domain: 'Không hoạt động',
            measure: controller.inactiveCustomers.value.toDouble()),
        OrdinalData(
            domain: 'Bị khóa',
            measure: controller.lockedCustomers.value.toDouble()),
      ];

      return _buildPieChart(
        title: 'Phân Bố Trạng Thái Khách Hàng',
        data: chartData,
      );
    });
  }

  /// Pie chart giới tính khách hàng
  Widget _buildCustomerGenderChart() {
    return Obx(() {
      final genderStats = controller.customerGenderStats.value;
      if (genderStats.isEmpty) {
        return _buildEmptyChart('Chưa có dữ liệu giới tính');
      }

      final List<OrdinalData> chartData = genderStats.entries.map((entry) {
        return OrdinalData(domain: entry.key, measure: entry.value.toDouble());
      }).toList();

      return _buildPieChart(
        title: 'Phân Bố Giới Tính Khách Hàng',
        data: chartData,
      );
    });
  }

  /// Top customers list
  Widget _buildTopCustomersList() {
    return Obx(() {
      final customers = controller.topCustomers;
      if (customers.isEmpty) {
        return _buildEmptyState('Chưa có dữ liệu top khách hàng');
      }

      return Container(
        padding: AppDimensions.headerPadding,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: AppDimensions.searchBarShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Khách Hàng Tích Cực',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: customers.length.clamp(0, 5), // Hiển thị tối đa 5
              separatorBuilder: (context, index) => Divider(height: 1),
              itemBuilder: (context, index) {
                final customer = customers[index];
                final rank = index + 1;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _getRankColor(rank).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        '$rank',
                        style: TextStyle(
                          color: _getRankColor(rank),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    customer['customerName'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${customer['bookingCount']} đơn đặt tour',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  trailing: Text(
                    controller.formatCurrency(customer['totalSpent'] as double),
                    style: TextStyle(
                      color: _getRankColor(rank),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      );
    });
  }

  // === TAB 2: TOUR GUIDE STATISTICS ===

  /// Tab thống kê hướng dẫn viên
  Widget _buildTourGuideTab(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshTourGuideStats,
      color: AppColors.primaryOrange,
      child: SingleChildScrollView(
        padding: AppDimensions.headerPadding,
        physics: AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với navigation button
            _buildTourGuideHeader(context),
            SizedBox(height: AppDimensions.spacingLarge),

            // Summary cards
            _buildTourGuideSummaryCards(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Status pie chart
            _buildTourGuideStatusChart(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Gender pie chart
            _buildTourGuideGenderChart(),
            SizedBox(height: AppDimensions.spacingLarge),

            // Top tour guides list
            _buildTopTourGuidesList(),
          ],
        ),
      ),
    );
  }

  /// Header với navigation button cho tab hướng dẫn viên
  Widget _buildTourGuideHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thống Kê Hướng Dẫn Viên',
              style: AppTextStyles.sectionTitle(context),
            ),
            SizedBox(height: 4),
            Obx(() => Text(
                  'Tổng cộng ${controller.totalTourGuides.value} tài khoản',
                  style: AppTextStyles.bodySmall(context).copyWith(
                    color: AppColors.textGrey,
                  ),
                )),
          ],
        ),
        ElevatedButton.icon(
          onPressed: controller.navigateToTourGuideManagement,
          icon: Icon(Icons.manage_accounts, size: 16),
          label: Text('Quản Lý'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }

  /// Summary cards cho thống kê hướng dẫn viên
  Widget _buildTourGuideSummaryCards() {
    return Obx(() => Column(
          children: [
            // Row 1: Active và Total trips
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Đang Hoạt Động',
                    value: controller.activeTourGuides.value.toString(),
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    subtitle:
                        '${controller.calculatePercentage(controller.activeTourGuides.value, controller.totalTourGuides.value).toStringAsFixed(1)}% tổng số',
                  ),
                ),
                SizedBox(width: AppDimensions.spacingMedium),
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Tổng Chuyến Đi',
                    value: controller.totalTrips.value.toString(),
                    icon: Icons.flight_takeoff,
                    color: AppColors.primaryBlue,
                    subtitle: 'Đã thực hiện',
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),
            // Row 2: Average rating và Locked
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Đánh Giá TB',
                    value:
                        controller.formatRating(controller.averageRating.value),
                    icon: Icons.star_outline,
                    color: Colors.amber,
                    subtitle: '⭐ Trung bình',
                  ),
                ),
                SizedBox(width: AppDimensions.spacingMedium),
                Expanded(
                  child: _buildSummaryCard(
                    title: 'Bị Khóa',
                    value: controller.lockedTourGuides.value.toString(),
                    icon: Icons.lock_outline,
                    color: AppColors.iconRed,
                    subtitle:
                        '${controller.calculatePercentage(controller.lockedTourGuides.value, controller.totalTourGuides.value).toStringAsFixed(1)}% tổng số',
                  ),
                ),
              ],
            ),
          ],
        ));
  }

  /// Pie chart trạng thái hướng dẫn viên
  Widget _buildTourGuideStatusChart() {
    return Obx(() {
      final total = controller.totalTourGuides.value;
      if (total == 0) {
        return _buildEmptyChart('Chưa có dữ liệu hướng dẫn viên');
      }

      final List<OrdinalData> chartData = [
        OrdinalData(
            domain: 'Hoạt động',
            measure: controller.activeTourGuides.value.toDouble()),
        OrdinalData(
            domain: 'Không hoạt động',
            measure: controller.inactiveTourGuides.value.toDouble()),
        OrdinalData(
            domain: 'Bị khóa',
            measure: controller.lockedTourGuides.value.toDouble()),
      ];

      return _buildPieChart(
        title: 'Phân Bố Trạng Thái Hướng Dẫn Viên',
        data: chartData,
      );
    });
  }

  /// Pie chart giới tính hướng dẫn viên
  Widget _buildTourGuideGenderChart() {
    return Obx(() {
      final genderStats = controller.tourGuideGenderStats.value;
      if (genderStats.isEmpty) {
        return _buildEmptyChart('Chưa có dữ liệu giới tính');
      }

      final List<OrdinalData> chartData = genderStats.entries.map((entry) {
        return OrdinalData(domain: entry.key, measure: entry.value.toDouble());
      }).toList();

      return _buildPieChart(
        title: 'Phân Bố Giới Tính Hướng Dẫn Viên',
        data: chartData,
      );
    });
  }

  /// Top tour guides list
  Widget _buildTopTourGuidesList() {
    return Obx(() {
      final guides = controller.topTourGuides;
      if (guides.isEmpty) {
        return _buildEmptyState('Chưa có dữ liệu top hướng dẫn viên');
      }

      return Container(
        padding: AppDimensions.headerPadding,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: AppDimensions.searchBarShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top Hướng Dẫn Viên Xuất Sắc',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: guides.length.clamp(0, 5), // Hiển thị tối đa 5
              separatorBuilder: (context, index) => Divider(height: 1),
              itemBuilder: (context, index) {
                final guide = guides[index];
                final rank = index + 1;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _getRankColor(rank).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        '$rank',
                        style: TextStyle(
                          color: _getRankColor(rank),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    guide['guideName'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${guide['tripCount']} chuyến đi • ${guide['experience']} năm KN',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 14),
                      SizedBox(width: 2),
                      Text(
                        controller.formatRating(guide['averageRating']),
                        style: TextStyle(
                          color: _getRankColor(rank),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      );
    });
  }

  // === HELPER WIDGETS ===

  /// Summary card component
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Container(
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
        border: Border.all(color: color.withOpacity(0.1), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'LIVE',
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textGrey,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  /// Pie chart component
  Widget _buildPieChart({
    required String title,
    required List<OrdinalData> data,
  }) {
    return Container(
      height: 300,
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 16),
          Expanded(
            child: DChartPieO(
              data: data,
              animate: true,
              configRenderPie: ConfigRenderPie(
                arcWidth: 60,
                strokeWidthPx: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Empty chart state
  Widget _buildEmptyChart(String message) {
    return Container(
      height: 200,
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.pie_chart,
              size: 48,
              color: AppColors.textGrey,
            ),
            SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textGrey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Empty state component
  Widget _buildEmptyState(String message) {
    return Container(
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.inbox,
              size: 48,
              color: AppColors.textGrey,
            ),
            SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textGrey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Get color cho rank
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber[700]!; // Gold
      case 2:
        return Colors.grey[600]!; // Silver
      case 3:
        return Colors.brown[600]!; // Bronze
      default:
        return AppColors.primaryBlue;
    }
  }
}
