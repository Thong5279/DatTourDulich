import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/widgets/shared_notification_icon.dart';
import 'package:dat_tour_du_lich/core/widgets/shared_user_avatar.dart';
import '../controllers/tour_guide_dashboard_controller.dart';

/// Màn hình Tour Guide Dashboard - Thiết kế hiện đại cho HDV
///
/// **🎨 DESIGN HIGHLIGHTS:**
/// - Hero header với gradient và pattern background (tương tự AdminDashboard)
/// - 2x2 grid overview cards với animated counters
/// - 2x1 quick actions grid với 2 tính năng chính
/// - Tính năng refresh với pull-to-refresh
/// - Modern design nhưng đơn giản hơn AdminDashboard
///
/// **📊 FEATURES:**
/// - Real-time statistics từ TripRepository
/// - Trip status tracking (upcoming, ongoing, completed)
/// - Navigation đến assigned trips và customer list
/// - Professional HDV experience
///
/// **🔧 TECH SPECS:**
/// - Single page scrollable (không tabs)
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
/// - Repository-based data loading
class TourGuideDashboardScreen extends GetView<TourGuideDashboardController> {
  const TourGuideDashboardScreen({super.key});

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

                  // Overview Statistics Cards (2x2 grid)
                  _buildOverviewSection(context),

                  // Quick Actions Grid (2x1)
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
              Icons.tour_outlined,
              size: 200,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          Positioned(
            left: -30,
            bottom: -30,
            child: Icon(
              Icons.people_outline,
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
                        'HDV Dashboard',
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
                          tooltip: 'Thông báo chuyến đi',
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
                  'Quản lý các chuyến đi được phân công',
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

  /// Overview Statistics Section với 2x2 grid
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
                'Thống Kê Chuyến Đi',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // 2x2 Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            childAspectRatio: 1.3,
            children: [
              _buildAnimatedStatCard(
                context,
                'Chuyến Đi Sắp Tới',
                controller.upcomingTripsCount.value,
                Icons.schedule_outlined,
                AppColors.primaryBlue,
                'Cần chuẩn bị',
              ),
              _buildAnimatedStatCard(
                context,
                'Đang Diễn Ra',
                controller.ongoingTripsCount.value,
                Icons.directions_bus_outlined,
                AppColors.primaryOrange,
                'Đang hướng dẫn',
              ),
              _buildAnimatedStatCard(
                context,
                'Đã Hoàn Thành',
                controller.completedTripsCount.value,
                Icons.check_circle_outline,
                AppColors.success,
                'Thành công',
              ),
              _buildAnimatedStatCard(
                context,
                'Tổng Chuyến Đi',
                controller.assignedTrips.value.length,
                Icons.tour_outlined,
                Colors.purple,
                'Được phân công',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Quick Actions Section với 2x1 grid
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
                'Chức Năng Nhanh',
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // 2x1 Grid (2 tính năng chính)
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppDimensions.spacingMedium,
            mainAxisSpacing: AppDimensions.spacingMedium,
            childAspectRatio: 1.3,
            children: [
              _buildQuickActionCard(
                context,
                'Danh Sách\nChuyến Đi',
                Icons.directions_bus_outlined,
                AppColors.primaryBlue,
                controller.navigateToAssignedTrips,
              ),
              _buildQuickActionCard(
                context,
                'Điểm Danh\nHành Khách',
                Icons.fact_check_outlined,
                AppColors.success,
                controller.navigateToCheckIn,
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
    int value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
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
            '$value',
            style: AppTextStyles.tourCardTitle(context).copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 24,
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
          Text(
            subtitle,
            style: AppTextStyles.bodySmall(context).copyWith(
              color: AppColors.textGrey,
              fontSize: 11,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
}