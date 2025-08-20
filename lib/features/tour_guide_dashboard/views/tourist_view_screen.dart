import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/data/models/tourist_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import '../controllers/tourist_view_controller.dart';

/// Màn hình xem danh sách Tourist (view-only) cho HDV
///
/// **🎨 DESIGN HIGHLIGHTS:**
/// - Trip info header với tour name và dates
/// - Clean tourist list (read-only, NO check-in functionality)
/// - Mobile-optimized cho HDV xem thông tin khách hàng
///
/// **📊 FEATURES:**
/// - Real-time tourist data display
/// - Trip information display
/// - Read-only tourist cards
/// - No check-in switches (view-only purpose)
///
/// **🔧 TECH SPECS:**
/// - Tuân thủ Design System hoàn toàn
/// - Repository-based data loading
/// - Error handling với user-friendly messages
/// - Business Rules compliance (view-only)
class TouristViewScreen extends StatelessWidget {
  const TouristViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TouristViewController>();

    return Scaffold(
      backgroundColor: AppColors.homeBackground ?? Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          'Danh Sách Hành Khách',
          style: AppTextStyles.headerGreeting(context).copyWith(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false, // Canh trái
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryOrange,
            ),
          );
        }

        final trip = controller.currentTrip.value;
        if (trip == null) {
          return _buildErrorState(
              context, 'Không tìm thấy thông tin chuyến đi');
        }

        if (controller.tourists.isEmpty) {
          return _buildEmptyState(context, controller);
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
                // Trip info header
                _buildTripInfoHeader(context, trip, controller),

                // Tourist list
                _buildTouristList(context, controller),

                const SizedBox(height: AppDimensions.pageBottomSpacing),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Header thông tin chuyến đi (simplified - no check-in status)
  Widget _buildTripInfoHeader(
      BuildContext context, Trip trip, TouristViewController controller) {
    final tourName = controller.getTourName();

    return Container(
      width: double.infinity,
      margin: AppDimensions.headerPadding,
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryBlue,
            AppColors.primaryBlue.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tour name
          Text(
            tourName,
            style: AppTextStyles.headerGreeting(context).copyWith(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 8),

          // Trip dates
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                '${_formatDate(trip.tripStartDate)} - ${_formatDate(trip.tripEndDate)}',
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          // Trip status và capacity
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getTripStatusText(trip.tripStatus),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.people, size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                '${trip.currentCapacity} khách',
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Danh sách tourist (read-only, no switches)
  Widget _buildTouristList(
      BuildContext context, TouristViewController controller) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Row(
            children: [
              Icon(Icons.people_alt, color: AppColors.primaryBlue, size: 24),
              const SizedBox(width: 8),
              Text(
                'Danh Sách Hành Khách',
                style: AppTextStyles.sectionTitle(context),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${controller.tourists.length}',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingMedium),

          // Tourist cards (read-only)
          ...controller.tourists
              .map((tourist) => _buildTouristCard(context, tourist)),
        ],
      ),
    );
  }

  /// Tourist card với contextual attendance status
  /// 
  /// **🎯 ENHANCED SEMANTIC LOGIC:**
  /// - Upcoming trips: No attendance badge (clean display)
  /// - Ongoing trips: "Đã điểm danh" / "Chưa điểm danh" 
  /// - Completed trips: "Có mặt" / "Vắng mặt" (final attendance record)
  Widget _buildTouristCard(BuildContext context, Tourist tourist) {
    final controller = Get.find<TouristViewController>();
    final isCheckedIn = tourist.isCheckedIn;
    
    // 🎯 NEW: Get contextual status text and color
    final statusText = controller.getAttendanceStatusText(isCheckedIn);
    final statusColor = controller.getAttendanceStatusColor(isCheckedIn);
    final shouldShowStatus = controller.shouldShowAttendanceStatus();

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingMedium),
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
        border: Border.all(
          color: shouldShowStatus && statusColor != null
              ? statusColor.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          width: shouldShowStatus && isCheckedIn ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // 🎯 CONDITIONAL: Check-in indicator (only when status should be shown)
          if (shouldShowStatus) ...[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: statusColor ?? Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Tourist info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name với conditional color
                Text(
                  tourist.touristFullname,
                  style: AppTextStyles.tourCardTitle(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: shouldShowStatus && isCheckedIn ? statusColor : null,
                  ),
                ),

                const SizedBox(height: 4),

                // Phone (if available)
                if (tourist.touristPhone.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.phone, size: 14, color: AppColors.textGrey),
                      const SizedBox(width: 4),
                      Text(
                        tourist.touristPhone,
                        style: AppTextStyles.bodySmall(context).copyWith(
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                ],

                // Date of birth
                Row(
                  children: [
                    Icon(Icons.cake, size: 14, color: AppColors.textGrey),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(tourist.touristDateOfBirth),
                      style: AppTextStyles.bodySmall(context).copyWith(
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 🎯 CONDITIONAL: Status badge (only when should be shown)
          if (shouldShowStatus && statusText != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor ?? Colors.grey,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                statusText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Empty state khi không có tourist
  Widget _buildEmptyState(
      BuildContext context, TouristViewController controller) {
    return Center(
      child: Padding(
        padding: AppDimensions.headerPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 80,
              color: AppColors.textGrey.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có hành khách nào',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Danh sách hành khách sẽ hiển thị \nkhi có đơn đặt tour được xác nhận',
              style: AppTextStyles.bodySmall(context).copyWith(
                color: AppColors.textGrey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => controller.refreshData(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Làm mới'),
            ),
          ],
        ),
      ),
    );
  }

  /// Error state
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: AppDimensions.headerPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: AppColors.iconRed.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Đã xảy ra lỗi',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.iconRed,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.bodySmall(context).copyWith(
                color: AppColors.textGrey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    );
  }

  /// Format ngày tháng
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  /// Lấy text hiển thị theo trạng thái trip
  String _getTripStatusText(TripStatus status) {
    switch (status) {
      case TripStatus.upcoming:
        return 'Sắp diễn ra';
      case TripStatus.on_going:
        return 'Đang diễn ra';
      case TripStatus.completed:
        return 'Đã hoàn thành';
      case TripStatus.full:
        return 'Đã đầy';
      case TripStatus.cancelled:
        return 'Đã hủy';
    }
  }
}
