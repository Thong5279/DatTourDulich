import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:intl/intl.dart';

/// Widget card hiển thị thông tin tóm tắt của một booking
class BookingCard extends StatelessWidget {
  final Booking booking;
  final String tourName;
  final String? tourImageUrl;
  final DateTime tripStartDate;
  final VoidCallback? onTap;

  const BookingCard({
    Key? key,
    required this.booking,
    required this.tourName,
    this.tourImageUrl,
    required this.tripStartDate,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: AppDimensions.spacingMedium),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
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
            // Header với trạng thái
            Container(
              padding: EdgeInsets.all(AppDimensions.spacingMedium),
              decoration: BoxDecoration(
                color: _getStatusColor().withOpacity(0.1),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppDimensions.tourCardBorderRadius),
                  topRight: Radius.circular(AppDimensions.tourCardBorderRadius),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Mã booking - Flexible để tránh overflow
                  Flexible(
                    flex: 2,
                    child: Text(
                      'Mã đặt tour: ${booking.bookingId}',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Badge trạng thái
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingSmall,
                      vertical: AppDimensions.spacingXSmall,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(),
                      borderRadius: BorderRadius.circular(
                          AppDimensions.tourCardBorderRadius / 2),
                    ),
                    child: Text(
                      booking.bookingStatus.displayName,
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Nội dung chính
            Padding(
              padding: EdgeInsets.all(AppDimensions.spacingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row chứa avatar và tên tour
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Avatar tour
                      Container(
                        width: 50,
                        height: 50,
                        margin:
                            EdgeInsets.only(right: AppDimensions.spacingSmall),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                              AppDimensions.borderRadiusSmall),
                          color: AppColors.grey400,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                              AppDimensions.borderRadiusSmall),
                          child: tourImageUrl != null &&
                                  tourImageUrl!.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: tourImageUrl!,
                                  fit: BoxFit.cover,
                                  // Enhanced placeholder với shimmer effect
                                  placeholder: (context, url) =>
                                      _buildShimmerPlaceholder(),
                                  // Enhanced error handling với fallback
                                  errorWidget: (context, url, error) =>
                                      _buildErrorPlaceholder(),
                                  // Performance optimizations
                                  fadeInDuration:
                                      const Duration(milliseconds: 200),
                                  fadeOutDuration:
                                      const Duration(milliseconds: 200),
                                  memCacheWidth: 150, // Optimize memory usage
                                  memCacheHeight: 150,
                                )
                              : _buildDefaultPlaceholder(),
                        ),
                      ),
                      // Tên tour
                      Expanded(
                        child: Text(
                          tourName,
                          style: AppTextStyles.tourCardTitle(context),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppDimensions.spacingSmall),

                  // Thông tin chi tiết
                  _buildInfoRow(
                    context,
                    icon: Icons.calendar_today,
                    label: 'Ngày khởi hành',
                    value: DateFormat('dd/MM/yyyy').format(tripStartDate),
                    iconColor: AppColors.primaryBlue,
                  ),
                  SizedBox(height: AppDimensions.spacingSmall),

                  _buildInfoRow(
                    context,
                    icon: Icons.people,
                    label: 'Số hành khách',
                    value:
                        '${booking.numberOfAdults + booking.numberOfChildren + booking.numberOfBabies} người',
                    iconColor: AppColors.primaryBlue,
                  ),
                  SizedBox(height: AppDimensions.spacingSmall),

                  _buildInfoRow(
                    context,
                    icon: Icons.payment,
                    label: 'Trạng thái thanh toán',
                    value: booking.paymentStatus.displayName,
                    valueColor: _getPaymentStatusColor(),
                    iconColor: AppColors.primaryBlue,
                  ),

                  // Giá trị đơn đặt tour
                  Padding(
                    padding: EdgeInsets.only(top: AppDimensions.spacingMedium),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Giá trị đơn đặt tour:',
                          style: AppTextStyles.sectionTitle(context),
                        ),
                        Flexible(
                          child: Text(
                            NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                                .format(booking.finalTotalAmount),
                            style:
                                AppTextStyles.tourCardPrice(context).copyWith(
                              color: AppColors.primaryBlue,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build shimmer placeholder cho loading state
  ///
  /// **🎨 UX Enhancement:**
  /// - Shimmer effect để thể hiện đang loading
  /// - Gradient animation để user biết content đang tải
  /// - Tối ưu cho image size 50x50
  Widget _buildShimmerPlaceholder() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1.0, -0.3),
          end: Alignment(1.0, 0.3),
          stops: const [0.0, 0.5, 1.0],
          colors: [
            AppColors.grey400,
            AppColors.grey200,
            AppColors.grey400,
          ],
        ),
      ),
      child: Center(
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              AppColors.primaryOrange.withOpacity(0.6),
            ),
          ),
        ),
      ),
    );
  }

  /// Build error placeholder khi image load failed
  ///
  /// **🚫 Error Handling:**
  /// - Fallback icon với màu sắc consistent với design system
  /// - Subtle background để maintain visual balance
  Widget _buildErrorPlaceholder() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.grey200,
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
      ),
      child: Icon(
        Icons.broken_image_outlined,
        color: AppColors.textGrey.withOpacity(0.7),
        size: 20,
      ),
    );
  }

  /// Build default placeholder khi không có image URL
  ///
  /// **🖼️ Default State:**
  /// - Landscape icon để represent tour image
  /// - Consistent với error state nhưng khác icon để phân biệt
  Widget _buildDefaultPlaceholder() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.grey200,
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
      ),
      child: Icon(
        Icons.landscape_outlined,
        color: AppColors.textGrey.withOpacity(0.7),
        size: 20,
      ),
    );
  }

  /// Build một dòng thông tin
  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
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
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// Lấy màu sắc cho trạng thái booking
  Color _getStatusColor() {
    switch (booking.bookingStatus) {
      case BookingStatus.pending_payment:
        return AppColors.warning;
      case BookingStatus.confirmed:
        return AppColors.success;
      case BookingStatus.completed:
        return Colors.indigoAccent;
      case BookingStatus.canceled:
        return AppColors.error;
      default:
        return AppColors.textGrey;
    }
  }

  /// Lấy màu sắc cho trạng thái thanh toán
  Color _getPaymentStatusColor() {
    switch (booking.paymentStatus) {
      case PaymentStatus.pending_deposit:
        return AppColors.pendingDeposit; // 🟠 Dark Orange - Chờ đặt cọc
      case PaymentStatus.deposit_paid:
        return AppColors.depositPaid; // 🟢 Green Success - Đã đặt cọc
      case PaymentStatus.fully_paid:
        return AppColors.fullyPaid; // 🔵 Blue Stable - Đã thanh toán đủ
      case PaymentStatus.refund_required:
        return AppColors.refundRequired; // 🟡 Yellow Caution - Cần hoàn tiền
      case PaymentStatus.refunded:
        return AppColors.refunded; // 🟣 Purple Special - Đã hoàn tiền
      default:
        return AppColors.textGrey;
    }
  }
}
