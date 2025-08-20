import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/widgets/shared_notification_icon.dart';
import 'package:dat_tour_du_lich/core/widgets/shared_user_avatar.dart';
import '../controllers/admin_dashboard_controller.dart';

/// Màn hình Admin Dashboard - Thiết kế hiện đại cho Admin
///
/// **🎨 DESIGN HIGHLIGHTS:**
/// - Hero header với gradient và pattern background
/// - 2x3 grid overview cards với animated counters
/// - 2x2 quick actions grid với professional icons
/// - Tính năng refresh với pull-to-refresh
/// - Modern design balanced với app consistency
///
/// **📊 FEATURES:**
/// - Real-time statistics từ repositories
/// - Monthly stats và overall stats
/// - Navigation đến management modules
/// - Professional admin experience
///
/// **🔧 TECH SPECS:**
/// - Single page scrollable (không tabs)
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
/// - Repository-based data loading
class AdminDashboardScreen extends GetView<AdminDashboardController> {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOrange,
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            color: AppColors.primaryOrange,
            backgroundColor: AppColors.homeBackground,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Header với gradient và pattern
                  _buildHeroHeader(context),

                  // Overview Statistics Cards (2x3 grid)
                  _buildOverviewSection(context),

                  // Monthly Stats Section
                  _buildMonthlyStatsSection(context),

                  // Quick Actions Grid (2x2)
                  _buildQuickActionsSection(context),

                  const SizedBox(height: AppDimensions.pageBottomSpacing),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Hero Header với gradient hiện đại và logout
  Widget _buildHeroHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryBlue,
            AppColors.primaryBlue.withOpacity(0.8),
            AppColors.primaryOrange.withOpacity(0.6),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Pattern background
          Positioned(
            right: -50,
            top: -50,
            child: Icon(
              Icons.admin_panel_settings_outlined,
              size: 200,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          Positioned(
            left: -30,
            bottom: -30,
            child: Icon(
              Icons.analytics_outlined,
              size: 120,
              color: Colors.white.withOpacity(0.08),
            ),
          ),

          // Content
          Padding(
            padding: AppDimensions.headerPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row với notification, avatar và logout
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title
                    Expanded(
                      child: Text(
                        'Admin Dashboard',
                        style: AppTextStyles.headerGreeting(context).copyWith(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    // Right side: notification, avatar, logout
                    Row(
                      children: [
                        // Notification icon với badge
                        const SharedNotificationIcon(
                          iconColor: Colors.white,
                          iconSize: 26,
                          tooltip: 'Thông báo hệ thống',
                        ),
                        const SizedBox(width: 12),
                        // User avatar
                        const SharedUserAvatar(
                          radius: 20,
                          showBorder: true,
                          borderColor: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        // Logout button
                        IconButton(
                          icon: const Icon(
                            Icons.logout,
                            color: Colors.white,
                            size: 26,
                          ),
                          onPressed: controller.logout,
                          tooltip: 'Đăng xuất',
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  'Chào mừng trở lại! 👋',
                  style: AppTextStyles.headerSubtitle(context).copyWith(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Quản lý và theo dõi hệ thống đặt tour',
                  style: AppTextStyles.headerSubtitle(context).copyWith(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),

                const Spacer(),

                // Current time
                Text(
                  'Cập nhật: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                  style: AppTextStyles.bodySmall(context).copyWith(
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Overview Statistics Section với 2x3 grid
  Widget _buildOverviewSection(BuildContext context) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: AppColors.primaryBlue, size: 24),
              const SizedBox(width: 8),
              Text(
                'Thống Kê Tổng Quan',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // 2x3 Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            childAspectRatio: 1.3, // Trả lại kích thước ban đầu
            children: [
              _buildAnimatedStatCard(
                context,
                'Người Dùng',
                controller.totalUsers.value,
                Icons.people_outline,
                AppColors.primaryBlue,
                '${controller.totalCustomers.value} KH + ${controller.totalTourGuides.value} HDV',
              ),
              _buildAnimatedStatCard(
                context,
                'Tours',
                controller.totalTours.value,
                Icons.tour_outlined,
                AppColors.primaryOrange,
                '${controller.activeTours.value} hoạt động',
              ),
              _buildAnimatedStatCard(
                context,
                'Đơn đặt tour',
                controller.totalBookings.value,
                Icons.book_online_outlined,
                AppColors.success,
                _buildBookingDetails(context),
              ),
              _buildAnimatedStatCard(
                context,
                'Doanh Thu',
                controller.totalRevenue.value,
                Icons.monetization_on_outlined,
                AppColors.iconRed,
                'VNĐ',
                isRevenue: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Monthly Stats Section
  Widget _buildMonthlyStatsSection(BuildContext context) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingLarge),
          Row(
            children: [
              Icon(Icons.calendar_month,
                  color: AppColors.primaryOrange, size: 24),
              const SizedBox(width: 8),
              Text(
                'Thống Kê Tháng ${DateTime.now().month}/${DateTime.now().year}',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingMedium),
          Row(
            children: [
              Expanded(
                child: _buildMonthlyStatCard(
                  context,
                  'Đơn đặt tour được tạo mới trong tháng',
                  controller.monthlyBookings.value,
                  Icons.calendar_today_outlined,
                  AppColors.success,
                ),
              ),
              const SizedBox(width: AppDimensions.spacingMedium),
              Expanded(
                child: _buildMonthlyStatCard(
                  context,
                  'Doanh thu tháng này',
                  controller.monthlyRevenue.value,
                  Icons.trending_up_outlined,
                  AppColors.iconRed,
                  isRevenue: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Quick Actions Section với 2x2 grid
  Widget _buildQuickActionsSection(BuildContext context) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingLarge),
          Row(
            children: [
              Icon(Icons.dashboard_outlined,
                  color: AppColors.primaryBlue, size: 24),
              const SizedBox(width: 8),
              Text(
                'Quản Lý Nhanh',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // 2x4 Grid (8 items total)
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            childAspectRatio: 1.3, // Giảm để có thêm không gian
            children: [
              _buildQuickActionCard(
                context,
                'Quản Lý\nNgười Dùng',
                Icons.people_alt_outlined,
                AppColors.primaryBlue,
                controller.navigateToUserManagement,
              ),
              _buildQuickActionCard(
                context,
                'Quản Lý\nTours',
                Icons.tour_outlined,
                AppColors.primaryOrange,
                controller.navigateToTourManagement,
              ),
              _buildQuickActionCard(
                context,
                'Quản Lý\nChuyến Đi',
                Icons.directions_bus_outlined,
                Colors.teal,
                controller.navigateToTripManagement,
              ),
              _buildQuickActionCard(
                context,
                'Quản Lý\nĐơn Đặt Tour',
                Icons.book_online_outlined,
                AppColors.success,
                controller.navigateToBookingManagement,
              ),
              _buildQuickActionCard(
                context,
                'Quản Lý\nKhuyến Mãi',
                Icons.local_offer_outlined,
                Colors.amber,
                controller.navigateToPromotionManagement,
              ),
              _buildQuickActionCard(
                context,
                'Quản Lý\nĐịa Điểm',
                Icons.place_outlined,
                Colors.green,
                controller.navigateToDestinationManagement,
              ),
              _buildQuickActionCard(
                context,
                'Báo Cáo\n& Thống Kê',
                Icons.analytics_outlined,
                AppColors.iconRed,
                controller.navigateToReports,
              ),
              _buildQuickActionCard(
                context,
                'Hệ Thống\nTự Động',
                Icons.sync_outlined,
                Colors.purple,
                controller.triggerManualAutomation,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Animated Stat Card với counter effect
  Widget _buildAnimatedStatCard(
    BuildContext context,
    String title,
    dynamic value, // Chấp nhận cả int và double
    IconData icon,
    Color color,
    dynamic subtitle, // Chấp nhận cả String và Widget
    {
    String? suffix,
    bool isRevenue = false,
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
              Icon(icon, color: color, size: 28),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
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
            isRevenue
                ? _formatRevenue(value as double)
                : '${value}${suffix ?? ''}',
            style: AppTextStyles.tourCardTitle(context).copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: isRevenue ? 20 : 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTextStyles.tourCardInfo(context).copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          subtitle is Widget
              ? subtitle
              : Text(
                  subtitle.toString(),
                  style: AppTextStyles.bodySmall(context).copyWith(
                    color: AppColors.textGrey,
                    fontSize: 11,
                  ),
                  maxLines: 2, // Cho phép 2 dòng cho subtitle
                  overflow: TextOverflow.ellipsis,
                ),
        ],
      ),
    );
  }

  /// Monthly Stat Card với chiều cao cố định
  Widget _buildMonthlyStatCard(
    BuildContext context,
    String title,
    dynamic value, // Chấp nhận cả int và double
    IconData icon,
    Color color, {
    String? suffix,
    bool isRevenue = false,
  }) {
    return Container(
      height: 120, // Cố định chiều cao để đồng nhất
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Text(
            isRevenue
                ? _formatRevenue(value as double)
                : '${value}${suffix ?? ''}',
            style: AppTextStyles.tourCardTitle(context).copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: isRevenue ? 16 : 20,
            ),
          ),
          Flexible(
            child: Text(
              title,
              style: AppTextStyles.bodySmall(context).copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Quick Action Card
  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppDimensions.headerPadding,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: AppDimensions.searchBarShadow,
          border: Border.all(color: color.withOpacity(0.1), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTextStyles.tourCardInfo(context).copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Format số tiền thành dạng dễ đọc
  String _formatRevenue(double amount) {
    if (amount >= 1000000000) {
      // Tỷ
      double billions = amount / 1000000000;
      return '${billions.toStringAsFixed(1)} Tỷ';
    } else if (amount >= 1000000) {
      // Triệu
      double millions = amount / 1000000;
      if (millions == millions.roundToDouble()) {
        return '${millions.round()} Triệu';
      }
      return '${millions.toStringAsFixed(1)} Triệu';
    } else if (amount >= 1000) {
      // Nghìn
      double thousands = amount / 1000;
      return '${thousands.round()} Nghìn';
    } else {
      return amount.round().toString();
    }
  }

  /// Xây dựng chi tiết breakdown cho booking stats với xuống dòng
  Widget _buildBookingDetails(BuildContext context) {
    return Obx(() {
      final details = <String>[];

      if (controller.pendingDepositBookings.value > 0) {
        details.add('${controller.pendingDepositBookings.value} chờ đặt cọc');
      }
      if (controller.depositPaidBookings.value > 0) {
        details.add('${controller.depositPaidBookings.value} đã đặt cọc');
      }
      if (controller.fullyPaidBookings.value > 0) {
        details.add('${controller.fullyPaidBookings.value} đã thanh toán đủ');
      }
      if (controller.noShowBookings.value > 0) {
        details.add('${controller.noShowBookings.value} vắng mặt');
      }
      if (controller.refundRequiredBookings.value > 0) {
        details.add('${controller.refundRequiredBookings.value} cần hoàn');
      }
      if (controller.refundedBookings.value > 0) {
        details.add('${controller.refundedBookings.value} đã hoàn');
      }

      if (details.isEmpty) {
        return Text(
          'Chưa có dữ liệu',
          style: AppTextStyles.bodySmall(context).copyWith(
            color: AppColors.textGrey,
            fontSize: 11,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );
      }

      // Rút gọn text để vừa với không gian card
      String displayText;
      if (details.length <= 2) {
        displayText = details.join(' | ');
      } else if (details.length <= 4) {
        // Chia làm 2 dòng nếu có 3-4 items
        final firstLine = details.take(2).join(' | ');
        final secondLine = details.skip(2).take(2).join(' | ');
        displayText = '$firstLine\n$secondLine';
      } else {
        // Hiển thị 3 items đầu + "..."
        final firstThree = details.take(3).join(' | ');
        displayText = '$firstThree...';
      }

      return Text(
        displayText,
        style: AppTextStyles.bodySmall(context).copyWith(
          color: AppColors.textGrey,
          fontSize: 10, // Giảm font size để vừa hơn
          height: 1.2, // Giảm line height
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.left,
      );
    });
  }
}
