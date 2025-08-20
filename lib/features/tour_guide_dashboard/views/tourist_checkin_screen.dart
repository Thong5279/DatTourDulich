import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/data/models/tourist_model.dart';
import '../controllers/tourist_checkin_controller.dart';

/// Màn hình điểm danh Tourist cho HDV
///
/// **🎨 DESIGN HIGHLIGHTS:**
/// - Trip info header với tour name và dates
/// - Tourist list với check-in toggles
/// - Smart enable/disable logic dựa trên trip status
/// - Mobile-optimized cho HDV điểm danh tại địa điểm tour
///
/// **📊 FEATURES:**
/// - Real-time tourist data display
/// - Check-in functionality chỉ khi trip = on_going (or debug mode)
/// - Visual feedback cho checked-in tourists
/// - Automatic UI updates sau khi toggle
///
/// **🔧 TECH SPECS:**
/// - Tuân thủ Design System hoàn toàn
/// - Repository-based check-in operations
/// - Error handling với user-friendly messages
/// - Business Rules compliance
class TouristCheckInScreen extends GetView<TouristCheckInController> {
  const TouristCheckInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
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
          return _buildEmptyState(context);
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
                _buildTripInfoHeader(context, trip),

                // Tourist list
                _buildTouristList(context),

                const SizedBox(height: AppDimensions.pageBottomSpacing),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Header thông tin chuyến đi
  Widget _buildTripInfoHeader(BuildContext context, dynamic trip) {
    final tourName = controller.getTourName();
    final isCheckInEnabled = controller.isCheckInEnabled();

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
              Icon(Icons.calendar_today, size: 16, color: Colors.white),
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
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.people, size: 16, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                '${trip.currentCapacity} khách',
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
          ),

          // Check-in status hint
          if (!isCheckInEnabled) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber[100]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chỉ có thể điểm danh khi chuyến đi đang diễn ra',
                      style: AppTextStyles.bodySmall(context).copyWith(
                        color: Colors.amber[100],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Danh sách tourist với check-in toggles
  Widget _buildTouristList(BuildContext context) {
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

          // Tourist cards
          ...controller.tourists
              .map((tourist) => _buildTouristCard(context, tourist)),
        ],
      ),
    );
  }

  /// Tourist card với check-in toggle
  Widget _buildTouristCard(BuildContext context, Tourist tourist) {
    final isCheckedIn = tourist.isCheckedIn;
    final isCheckInEnabled = controller.isCheckInEnabled();

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.spacingMedium),
      padding: AppDimensions.headerPadding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: AppDimensions.searchBarShadow,
        border: Border.all(
          color: isCheckedIn
              ? AppColors.success.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          width: isCheckedIn ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // Check-in indicator
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isCheckedIn ? AppColors.success : Colors.grey,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 12),

          // Tourist info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name
                Text(
                  tourist.touristFullname,
                  style: AppTextStyles.tourCardTitle(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: isCheckedIn ? AppColors.success : null,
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

          // Check-in toggle
          Switch(
            value: isCheckedIn,
            onChanged: isCheckInEnabled
                ? (value) => controller.toggleCheckIn(tourist)
                : null,
            activeColor: AppColors.success,
            inactiveThumbColor: Colors.grey,
            inactiveTrackColor: Colors.grey.withOpacity(0.3),
          ),
        ],
      ),
    );
  }

  /// Empty state khi không có tourist
  Widget _buildEmptyState(BuildContext context) {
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
              'Danh sách hành khách sẽ được hiển thị \nkhi có đơn đặt tour được xác nhận',
              style: AppTextStyles.bodySmall(context).copyWith(
                color: AppColors.textGrey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: controller.refreshData,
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
