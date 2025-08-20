import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/base/base_user_model.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:intl/intl.dart';

/// Widget card hiển thị thông tin booking dành cho Admin với action buttons
///
/// **🎯 FEATURES:**
/// - Hiển thị đầy đủ thông tin booking như BookingCard gốc
/// - Thêm thông tin khách hàng cho Admin
/// - Action buttons dựa theo tab: Confirm Payment, Cancel Booking
/// - Priority visual indicators cho từng loại booking
/// - Support cho cả touch và action callbacks
///
/// **🔄 INHERITANCE STRATEGY:**
/// - Không kế thừa trực tiếp BookingCard để tránh tight coupling
/// - Tái sử dụng logic và styling patterns từ BookingCard
/// - Mở rộng với Admin-specific features và layout
class AdminBookingCard extends StatelessWidget {
  final Booking booking;
  final Trip? trip;
  final Tour? tour;
  final BaseUserModel? customer;
  final String? tourImageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onConfirmPayment;
  final VoidCallback? onCancel;
  final VoidCallback? onViewReview;
  final bool showActions;
  final Future<bool> Function(String)? hasReviewChecker;

  const AdminBookingCard({
    Key? key,
    required this.booking,
    this.trip,
    this.tour,
    this.customer,
    this.tourImageUrl,
    this.onTap,
    this.onConfirmPayment,
    this.onCancel,
    this.onViewReview,
    this.showActions = true,
    this.hasReviewChecker,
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
          border: Border.all(
            color: _getPriorityBorderColor(),
            width: _shouldHighlightPriority() ? 2.0 : 0.5,
          ),
          boxShadow: [
            // Enhanced shadow cho priority bookings
            BoxShadow(
              color: _shouldHighlightPriority()
                  ? _getPriorityBorderColor().withOpacity(0.3)
                  : Colors.grey.withOpacity(0.15),
              blurRadius: _shouldHighlightPriority() ? 12 : 8,
              spreadRadius: _shouldHighlightPriority() ? 3 : 2,
              offset: const Offset(0, 4),
            ),
            // Secondary shadow
            BoxShadow(
              color: Colors.grey.withOpacity(0.08),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với priority indicator và trạng thái
            _buildHeader(context),

            // Nội dung chính
            _buildMainContent(context),

            // Action buttons (nếu showActions = true)
            if (showActions && _shouldShowActionButtons())
              _buildActionButtons(context),
          ],
        ),
      ),
    );
  }

  /// Build header với priority indicator
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        color: _getStatusColor().withOpacity(0.1),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimensions.tourCardBorderRadius),
          topRight: Radius.circular(AppDimensions.tourCardBorderRadius),
        ),
        // Thêm subtle border bottom để tách biệt với content
        border: Border(
          bottom: BorderSide(
            color: _getStatusColor().withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Row đầu: Booking ID và Status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Mã booking với priority icon
              Flexible(
                flex: 2,
                child: Row(
                  children: [
                    // Priority indicator icon
                    if (_shouldHighlightPriority()) ...[
                      Icon(
                        _getPriorityIcon(),
                        size: 16,
                        color: _getPriorityBorderColor(),
                      ),
                      SizedBox(width: AppDimensions.spacingXSmall),
                    ],
                    Flexible(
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
                  ],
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
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          // Row thứ hai: Thông tin khách hàng (dành cho Admin)
          if (customer != null) ...[
            SizedBox(height: AppDimensions.spacingSmall),
            Row(
              children: [
                Icon(
                  Icons.person,
                  size: 14,
                  color: AppColors.primaryBlue,
                ),
                SizedBox(width: AppDimensions.spacingXSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KH: ${customer!.fullName}',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.phone,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              customer!.phone,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Customer status indicator (chỉ hiện cho pending payment với bank transfer)
                if (_shouldShowPaymentConfirmationStatus())
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingXSmall,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(
                          AppDimensions.borderRadiusSmall),
                    ),
                    child: Text(
                      booking.isConfirmedByCus
                          ? 'Báo đã chuyển tiền'
                          : 'Chưa báo chuyển tiền',
                      style: TextStyle(
                        color: booking.isConfirmedByCus
                            ? AppColors.success
                            : AppColors.warning,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Build nội dung chính
  Widget _buildMainContent(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row chứa avatar và tên tour
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar tour
              _buildTourAvatar(),

              // Tên tour và thông tin trip
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tour?.tourName ?? 'Đang tải tên tour...',
                      style: AppTextStyles.tourCardTitle(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (trip != null) ...[
                      SizedBox(height: AppDimensions.spacingXSmall),
                      Text(
                        'Chuyến: ${trip!.tripId}',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Thông tin chi tiết
          _buildInfoRow(
            context,
            icon: Icons.calendar_today,
            label: 'Ngày khởi hành',
            value: DateFormat('dd/MM/yyyy').format(booking.tripStartDate),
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
          SizedBox(height: AppDimensions.spacingSmall),

          // Thời gian tạo booking (quan trọng cho Admin)
          _buildInfoRow(
            context,
            icon: Icons.schedule,
            label: 'Thời gian đặt',
            value: DateFormat('dd/MM HH:mm').format(booking.bookingCreatedAt),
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
                    style: AppTextStyles.tourCardPrice(context).copyWith(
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
    );
  }

  /// Build tour avatar với fallback logic
  Widget _buildTourAvatar() {
    return Container(
      width: 50,
      height: 50,
      margin: EdgeInsets.only(right: AppDimensions.spacingSmall),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
        color: AppColors.grey400,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
        child: tourImageUrl != null && tourImageUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: tourImageUrl!,
                fit: BoxFit.cover,
                placeholder: (context, url) => _buildShimmerPlaceholder(),
                errorWidget: (context, url, error) => _buildErrorPlaceholder(),
                fadeInDuration: const Duration(milliseconds: 200),
                fadeOutDuration: const Duration(milliseconds: 200),
                memCacheWidth: 150,
                memCacheHeight: 150,
              )
            : _buildDefaultPlaceholder(),
      ),
    );
  }

  /// Build action buttons cho Admin (theo pattern TripCard)
  Widget _buildActionButtons(BuildContext context) {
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
          // Cancel button (TextButton.icon style như TripCard) - moved first
          if (_canCancel()) ...[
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

          // Confirm Payment button (TextButton.icon style như TripCard) - moved second
          if (_canConfirmPayment()) ...[
            Expanded(
              child: TextButton.icon(
                onPressed: onConfirmPayment,
                icon: const Icon(Icons.check_circle, size: 18),
                label: const Text('Xác nhận'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.success,
                ),
              ),
            ),
          ],

          // View Review button (cho completed bookings với review)
          if (_canViewReview())
            FutureBuilder<bool>(
              future: hasReviewChecker?.call(booking.bookingId) ?? Future.value(false),
              builder: (context, snapshot) {
                final hasReview = snapshot.data ?? false;
                if (!hasReview) return const SizedBox.shrink();
                
                return Expanded(
                  child: TextButton.icon(
                    onPressed: onViewReview,
                    icon: const Icon(Icons.rate_review, size: 18),
                    label: const Text('Đánh giá'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryBlue,
                    ),
                  ),
                );
              },
            ),
        ],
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
            fontSize: 13,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  // === PLACEHOLDER WIDGETS (Tái sử dụng từ BookingCard) ===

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

  // === BUSINESS LOGIC HELPERS ===

  /// Kiểm tra có nên highlight priority không
  bool _shouldHighlightPriority() {
    // Priority cao cho booking cần xác nhận ngay
    return booking.isConfirmedByCus == true &&
        booking.paymentStatus == PaymentStatus.pending_deposit;
  }

  /// Kiểm tra có nên hiển thị action buttons không
  bool _shouldShowActionButtons() {
    // Chỉ hiển thị action cho bookings chưa completed hoặc canceled
    return booking.bookingStatus != BookingStatus.completed &&
        booking.bookingStatus != BookingStatus.canceled;
  }

  /// Kiểm tra có thể confirm payment không
  /// UPDATED: Show cho TẤT CẢ pending_deposit (không check isConfirmedByCus)
  bool _canConfirmPayment() {
    return booking.paymentStatus == PaymentStatus.pending_deposit;
  }

  /// Kiểm tra có thể cancel không
  /// UPDATED: Show cho cả pending_payment và confirmed status
  bool _canCancel() {
    return booking.bookingStatus == BookingStatus.pending_payment ||
        booking.bookingStatus == BookingStatus.confirmed;
  }

  /// Kiểm tra có thể xem review không
  /// Chỉ hiển thị cho completed bookings
  bool _canViewReview() {
    return booking.bookingStatus == BookingStatus.completed;
  }

  /// Kiểm tra có nên hiển thị trạng thái "Báo chuyển tiền" không
  ///
  /// **🎯 BUSINESS LOGIC:**
  /// - Ẩn khi booking đã confirmed hoặc completed (không cần theo dõi nữa)
  /// - Ẩn khi payment method là cash (khách trả tiền mặt)
  /// - Chỉ hiển thị cho pending payment qua bank transfer
  bool _shouldShowPaymentConfirmationStatus() {
    // Ẩn cho booking đã xử lý xong
    if (booking.bookingStatus == BookingStatus.confirmed ||
        booking.bookingStatus == BookingStatus.completed) {
      return false;
    }

    // Ẩn cho thanh toán tiền mặt (không cần báo chuyển tiền)
    if (booking.paymentMethod == PaymentMethod.cash) {
      return false;
    }

    // Chỉ hiển thị cho bank transfer trong trạng thái pending
    return booking.paymentMethod == PaymentMethod.bankTransfer &&
        (booking.bookingStatus == BookingStatus.pending_payment ||
            booking.paymentStatus == PaymentStatus.pending_deposit);
  }

  /// Lấy màu border dựa trên priority
  Color _getPriorityBorderColor() {
    if (_shouldHighlightPriority()) {
      return Colors.red.shade600; // Cần xác nhận ngay
    }

    // Kiểm tra booking age để xác định priority
    final bookingAge = DateTime.now().difference(booking.bookingCreatedAt);

    if (booking.paymentStatus == PaymentStatus.pending_deposit) {
      if (bookingAge.inHours >= 36) {
        return Colors.orange.shade600; // Sắp hết hạn
      } else if (bookingAge.inHours < 24) {
        return Colors.amber.shade600; // Chờ thanh toán
      }
    }

    return AppColors.grey200; // Default
  }

  /// Lấy icon dựa trên priority
  IconData _getPriorityIcon() {
    if (_shouldHighlightPriority()) {
      return Icons.priority_high;
    }

    final bookingAge = DateTime.now().difference(booking.bookingCreatedAt);
    if (booking.paymentStatus == PaymentStatus.pending_deposit &&
        bookingAge.inHours >= 36) {
      return Icons.warning_amber;
    }

    return Icons.info;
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
