import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../../../data/models/trip_model.dart';
import '../../../../data/models/tour_model.dart';
import '../../../../data/models/tour_guide_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/enums/trip_status.dart';

/// Widget card hiển thị thông tin Trip với hybrid design
///
/// **Style kết hợp:**
/// - Gradient header từ BookingCard
/// - Shadow effect 2 lớp
/// - Action buttons từ TourCard
/// - Visual capacity indicator
/// - Guide section với avatar
class TripCard extends StatelessWidget {
  final Trip trip;
  final Tour tour;
  final TourGuide? guide;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  const TripCard({
    Key? key,
    required this.trip,
    required this.tour,
    this.guide,
    this.onEdit,
    this.onCancel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: [
          // Shadow chính - tạo độ nổi khối
          BoxShadow(
            color: Colors.grey.withOpacity(0.25),
            blurRadius: 8,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
          // Shadow phụ - tạo chiều sâu
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 12,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. HEADER - Gradient với Trip ID và Status Badge
          _buildTripHeader(),

          // 2. TOUR INFO SECTION - Tên tour và thông tin cơ bản
          _buildTourInfoSection(),

          // 3. GUIDE SECTION - HDV với avatar nhỏ
          _buildGuideSection(),

          // 4. CAPACITY INDICATOR - Visual bar
          _buildCapacityIndicator(),

          // 5. ACTIONS - Buttons ở footer
          _buildTripActions(),
        ],
      ),
    );
  }

  /// Header với gradient và status badge
  Widget _buildTripHeader() {
    return Container(
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getTripStatusColor(trip.tripStatus),
            _getTripStatusColor(trip.tripStatus).withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimensions.tourCardBorderRadius),
          topRight: Radius.circular(AppDimensions.tourCardBorderRadius),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Trip ID
          Flexible(
            flex: 2,
            child: Text(
              'Chuyến đi: ${trip.tripId}',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          // Status badge với background trắng
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppDimensions.spacingSmall,
              vertical: AppDimensions.spacingXSmall,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(
                AppDimensions.tourCardBorderRadius / 2,
              ),
            ),
            child: Text(
              trip.tripStatus.displayName,
              style: TextStyle(
                color: _getTripStatusColor(trip.tripStatus),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tour info section
  Widget _buildTourInfoSection() {
    return Padding(
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tour name
          Text(
            tour.tourName,
            style: AppTextStyles.tourCardTitle(Get.context!),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          SizedBox(height: AppDimensions.spacingSmall),

          // Date info với icon
          _buildInfoRow(
            icon: Icons.calendar_today,
            label: 'Khởi hành',
            value: DateFormat('dd/MM/yyyy').format(trip.tripStartDate),
            iconColor: AppColors.primaryBlue,
          ),

          SizedBox(height: AppDimensions.spacingXSmall),

          // Duration
          _buildInfoRow(
            icon: Icons.access_time,
            label: 'Thời gian',
            value: '${tour.numberOfDays}N${tour.numberOfNights}Đ',
            iconColor: AppColors.primaryBlue,
          ),
        ],
      ),
    );
  }

  /// Guide section với conditional styling
  Widget _buildGuideSection() {
    final hasGuide = guide != null;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDimensions.spacingMedium),
      padding: EdgeInsets.all(AppDimensions.spacingSmall),
      decoration: BoxDecoration(
        color: hasGuide ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasGuide ? Colors.green.shade200 : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          // Avatar HDV hoặc icon placeholder
          CircleAvatar(
            radius: 16,
            backgroundColor: hasGuide ? AppColors.success : AppColors.warning,
            child: hasGuide &&
                    guide!.tgAvatar != null &&
                    guide!.tgAvatar!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(
                      imageUrl: guide!.tgAvatar!,
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Icon(
                        Icons.person,
                        size: 16,
                        color: Colors.white,
                      ),
                      errorWidget: (context, url, error) => Icon(
                        Icons.person,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.white,
                  ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              hasGuide ? 'HDV: ${guide!.tgFullname}' : 'Chưa phân công HDV',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color:
                    hasGuide ? Colors.green.shade700 : Colors.orange.shade700,
                fontSize: 14,
              ),
            ),
          ),
          if (hasGuide) Icon(Icons.check_circle, color: Colors.green, size: 16),
        ],
      ),
    );
  }

  /// Capacity indicator với progress bar và sync button
  Widget _buildCapacityIndicator() {
    final capacity = trip.currentCapacity;
    final maxCapacity = tour.maxCapacity;
    final percentage = maxCapacity > 0 ? (capacity / maxCapacity) : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingMedium,
        vertical: AppDimensions.spacingSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Số chỗ: $capacity/$maxCapacity',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(percentage * 100).round()}%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getCapacityColor(capacity, maxCapacity),
                  fontSize: 14,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getCapacityColor(capacity, maxCapacity),
              ),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  /// Actions section với buttons
  Widget _buildTripActions() {
    return Container(
      margin: EdgeInsets.only(top: AppDimensions.spacingSmall),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.grey200, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Edit button (chỉ cho upcoming trips)
          if (trip.tripStatus == TripStatus.upcoming && onEdit != null)
            Expanded(
              child: TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Sửa'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                ),
              ),
            ),

          // Cancel button (chỉ cho upcoming trips)
          if (trip.tripStatus == TripStatus.upcoming && onCancel != null)
            Expanded(
              child: TextButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Hủy'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Build info row helper
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? iconColor,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: iconColor ?? AppColors.primaryOrange,
        ),
        SizedBox(width: AppDimensions.spacingSmall),
        Text(
          '$label: ',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// Màu sắc cho Trip Status
  Color _getTripStatusColor(TripStatus status) {
    switch (status) {
      case TripStatus.upcoming:
        return Colors.blue.shade600; // Sắp diễn ra
      case TripStatus.full:
        return Colors.orange.shade600; // Đã đầy
      case TripStatus.on_going:
        return Colors.green.shade600; // Đang diễn ra
      case TripStatus.completed:
        return Colors.indigoAccent; // Đã hoàn thành
      case TripStatus.cancelled:
        return Colors.red.shade600; // Đã hủy
    }
  }

  /// Màu sắc cho capacity indicator
  Color _getCapacityColor(int current, int max) {
    if (max == 0) return Colors.grey;

    final percentage = current / max;
    if (percentage >= 0.9) return Colors.red; // Đầy
    if (percentage >= 0.7) return Colors.orange; // Gần đầy
    if (percentage >= 0.5) return Colors.yellow; // Một nửa
    return Colors.green; // Còn nhiều chỗ
  }
}
