import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:d_chart/d_chart.dart';
import '../controllers/revenue_statistics_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// Màn hình Thống kê Doanh thu cho Admin
///
/// **🎯 CHỨC NĂNG:**
/// - Tab 1: Thống kê doanh thu theo tháng (Bar Chart + DataTable)
/// - Tab 2: Thống kê doanh thu theo tour (Pie Chart + Top Ranking)
/// - Filter theo năm và khoảng thời gian
/// - Export data (future enhancement)
///
/// **🎨 UI DESIGN:**
/// - Material Design với AppBar + TabBar
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
/// - Responsive layout với scrollable content
/// - Loading states và empty states
class RevenueStatisticsScreen extends GetView<RevenueStatisticsController> {
  const RevenueStatisticsScreen({super.key});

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
                  _buildMonthlyTab(context),
                  _buildTourTab(context),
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
      title: const Text(
        'Thống Kê Doanh Thu',
        style: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: AppColors.primaryBlue,
      elevation: 2,
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: controller.refreshAllData,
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
        labelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
        tabs: const [
          Tab(
            icon: Icon(Icons.bar_chart),
            text: 'Theo Tháng',
          ),
          Tab(
            icon: Icon(Icons.pie_chart),
            text: 'Theo Tour',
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
        children: const [
          CircularProgressIndicator(color: AppColors.primaryOrange),
          SizedBox(height: 16),
          Text(
            'Đang tải dữ liệu thống kê...',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  // === TAB 1: MONTHLY STATISTICS ===

  /// Tab thống kê theo tháng
  Widget _buildMonthlyTab(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () =>
          controller.fetchMonthlyStats(controller.selectedYear.value),
      color: AppColors.primaryOrange,
      child: SingleChildScrollView(
        padding: AppDimensions.headerPadding,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với year picker
            _buildMonthlyHeader(context),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Summary cards
            _buildMonthlySummaryCards(),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Bar chart
            _buildMonthlyChart(),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Data table
            _buildMonthlyDataTable(),
          ],
        ),
      ),
    );
  }

  /// Header với year picker cho tab tháng
  Widget _buildMonthlyHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Doanh Thu Theo Tháng',
              style: AppTextStyles.sectionTitle(context),
            ),
            const SizedBox(height: 4),
            Obx(() => Text(
                  'Năm ${controller.selectedYear.value}',
                  style: AppTextStyles.bodySmall(context).copyWith(
                    color: AppColors.textGrey,
                  ),
                )),
          ],
        ),
        // Year picker dropdown
        Obx(() => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: controller.selectedYear.value,
                  icon: const Icon(Icons.arrow_drop_down,
                      color: AppColors.primaryBlue),
                  style: AppTextStyles.bodyMedium(context).copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w600,
                  ),
                  items: controller.getAvailableYears().map((year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year'),
                    );
                  }).toList(),
                  onChanged: (newYear) {
                    if (newYear != null) {
                      controller.changeYear(newYear);
                    }
                  },
                ),
              ),
            )),
      ],
    );
  }

  /// Summary cards cho thống kê tháng
  Widget _buildMonthlySummaryCards() {
    return Obx(() => Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Tổng Doanh Thu',
                value: 'Cả năm ${controller.selectedYear.value}\n${controller.formatCurrency(controller.yearlyTotalRevenue.value)}',
                icon: Icons.trending_up,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: AppDimensions.spacingMedium),
            Expanded(
              child: _buildSummaryCard(
                title: 'Tháng Cao Nhất',
                value: controller.highestRevenueMonth.value.isNotEmpty
                    ? '${controller.highestRevenueMonth.value}\n${controller.formatCurrency(controller.highestRevenueAmount.value)}'
                    : 'Chưa có dữ liệu',
                icon: Icons.emoji_events,
                color: AppColors.primaryOrange,
              ),
            ),
          ],
        ));
  }

  /// Summary card component
  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Bar chart cho thống kê tháng
  Widget _buildMonthlyChart() {
    return Obx(() {
      final data = controller.monthlyRevenueData.value;
      if (data.isEmpty) {
        return _buildEmptyChart('Chưa có dữ liệu doanh thu cho năm này');
      }

      // Prepare chart data - convert to millions for better display
      final List<OrdinalData> chartData = data.entries.map((entry) {
        return OrdinalData(
          domain: 'T${entry.key}',
          measure: entry.value / 1000000, // Convert to millions for display
        );
      }).toList();

      return Container(
        height: 300,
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biểu Đồ Doanh Thu Theo Tháng',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '(Đơn vị: Triệu VNĐ)',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Expanded(
              child: DChartBarO(
                groupList: [
                  OrdinalGroup(
                    id: 'revenue',
                    data: chartData,
                    color: AppColors.primaryBlue,
                  ),
                ],
                animate: true,
                configRenderBar: ConfigRenderBar(
                  radius: 4,
                  strokeWidthPx: 1,
                ),
                domainAxis: DomainAxis(
                  labelStyle: LabelStyle(fontSize: 10),
                ),
                measureAxis: MeasureAxis(
                  labelStyle: LabelStyle(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Data table cho thống kê tháng
  Widget _buildMonthlyDataTable() {
    return Obx(() {
      final data = controller.monthlyRevenueData.value;
      if (data.isEmpty) {
        return _buildEmptyState('Chưa có dữ liệu chi tiết');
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
              'Chi Tiết Doanh Thu Theo Tháng',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text('Tháng')),
                  DataColumn(label: Text('Doanh Thu')),
                  DataColumn(label: Text('% Tổng')),
                ],
                rows: data.entries.map((entry) {
                  final percentage = controller.yearlyTotalRevenue.value > 0
                      ? (entry.value /
                              controller.yearlyTotalRevenue.value *
                              100)
                          .toStringAsFixed(1)
                      : '0.0';

                  return DataRow(
                    cells: [
                      DataCell(Text('Tháng ${entry.key}')),
                      DataCell(Text(controller.formatCurrency(entry.value))),
                      DataCell(Text('$percentage%')),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      );
    });
  }

  // === TAB 2: TOUR STATISTICS ===

  /// Tab thống kê theo tour
  Widget _buildTourTab(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => controller.selectedDateRange.value != null
          ? controller.fetchTourStats(controller.selectedDateRange.value!)
          : Future.value(),
      color: AppColors.primaryOrange,
      child: SingleChildScrollView(
        padding: AppDimensions.headerPadding,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với date picker
            _buildTourHeader(context),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Summary cards
            _buildTourSummaryCards(),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Pie chart
            _buildTourChart(),
            const SizedBox(height: AppDimensions.spacingLarge),

            // Top tours list
            _buildTopToursList(),
          ],
        ),
      ),
    );
  }

  /// Header với date picker cho tab tour
  Widget _buildTourHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Doanh Thu Theo Tour',
              style: AppTextStyles.sectionTitle(context),
            ),
            ElevatedButton.icon(
              onPressed: () => controller.pickDateRange(context),
              icon: const Icon(Icons.date_range, size: 16),
              label: const Text('Chọn Thời Gian'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Obx(() {
          final dateRange = controller.selectedDateRange.value;
          return Text(
            dateRange != null
                ? 'Từ ${controller.formatDateRange(dateRange)}'
                : 'Chưa chọn khoảng thời gian',
            style: AppTextStyles.bodySmall(context).copyWith(
              color: AppColors.textGrey,
            ),
          );
        }),
      ],
    );
  }

  /// Summary cards cho thống kê tour
  Widget _buildTourSummaryCards() {
    return Obx(() => Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                title: 'Tổng Doanh Thu',
                value: controller
                    .formatCurrency(controller.periodTotalRevenue.value),
                icon: Icons.attach_money,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: AppDimensions.spacingMedium),
            Expanded(
              child: _buildSummaryCard(
                title: 'Số Tour Có Doanh Thu',
                value: '${controller.tourRevenueData.value.length} tour',
                icon: Icons.tour,
                color: AppColors.primaryOrange,
              ),
            ),
          ],
        ));
  }

  /// Pie chart cho thống kê tour
  Widget _buildTourChart() {
    return Obx(() {
      final topTours =
          controller.topToursList.take(5).toList(); // Top 5 cho pie chart
      if (topTours.isEmpty) {
        return _buildEmptyChart(
            'Chưa có dữ liệu doanh thu cho khoảng thời gian này');
      }

      // Prepare chart data
      final List<OrdinalData> chartData = topTours.map((tour) {
        return OrdinalData(
          domain: tour['tourName'].toString().length > 15
              ? '${tour['tourName'].toString().substring(0, 15)}...'
              : tour['tourName'].toString(),
          measure: tour['revenue'] as double,
        );
      }).toList();

      return Container(
        height: 300,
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
              'Top 5 Tour Doanh Thu Cao Nhất',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: DChartPieO(
                data: chartData,
                animate: true,
                configRenderPie: const ConfigRenderPie(
                  arcWidth: 60,
                  strokeWidthPx: 2,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Top tours list
  Widget _buildTopToursList() {
    return Obx(() {
      final topTours = controller.topToursList;
      if (topTours.isEmpty) {
        return _buildEmptyState('Chưa có dữ liệu xếp hạng tour');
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
              'Xếp Hạng Tour Theo Doanh Thu',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topTours.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tour = topTours[index];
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
                    tour['tourName'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${tour['bookingCount']} booking',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                  trailing: Text(
                    controller.formatCurrency(tour['revenue']),
                    style: TextStyle(
                      color: _getRankColor(rank),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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

  // === HELPER WIDGETS ===

  /// Empty chart state
  Widget _buildEmptyChart(String message) {
    return Container(
      height: 300,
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
              Icons.bar_chart,
              size: 48,
              color: AppColors.grey400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.grey600,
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
              color: AppColors.grey400,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.grey600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
