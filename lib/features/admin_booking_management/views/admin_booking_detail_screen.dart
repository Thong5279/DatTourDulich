import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/features/admin_booking_management/controllers/admin_booking_detail_controller.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import 'package:dat_tour_du_lich/core/widgets/dialog_templates.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'package:intl/intl.dart';

/// Màn hình chi tiết booking dành cho Admin
///
/// **🎯 FEATURES:**
/// - Hiển thị đầy đủ thông tin booking như BookingDetailScreen
/// - Thêm thông tin khách hàng cho Admin
/// - Admin actions: Confirm Payment, Cancel Booking, Contact Customer
/// - Real-time status updates
/// - Enhanced UI với Admin-specific indicators
///
/// **🔄 BASED ON BookingDetailScreen:**
/// - Tái sử dụng UI components và layout patterns
/// - Mở rộng với Admin-specific sections và actions
/// - Thêm customer info section và contact features
class AdminBookingDetailScreen extends GetView<AdminBookingDetailController> {
  const AdminBookingDetailScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'Chi Tiết Đặt Tour',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        elevation: 2.0,
        shadowColor: AppColors.primaryBlue.withOpacity(0.3),
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
        actions: [
          // Contact customer button
          Obx(() => controller.customer.value != null
              ? IconButton(
                  icon: const Icon(Icons.phone),
                  onPressed: controller.contactCustomer,
                  tooltip: 'Liên hệ khách hàng',
                )
              : const SizedBox.shrink()),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: controller.refreshData,
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryOrange,
            ),
          );
        }

        final booking = controller.booking.value;
        final tour = controller.tour.value;
        final trip = controller.trip.value;
        final customer = controller.customer.value;

        if (booking == null || tour == null || trip == null) {
          return Center(
            child: Text(
              'Không tìm thấy thông tin booking',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refreshData,
          color: AppColors.primaryOrange,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                // Header với trạng thái và Admin badges
                _buildAdminStatusHeader(context),

                // Thông tin khách hàng (Admin-specific)
                if (customer != null) _buildCustomerInfo(context),

                // Thông tin tour
                _buildTourInfo(context),

                // Thông tin thanh toán
                _buildPaymentInfo(context),

                // Danh sách hành khách
                _buildTouristList(context),

                // Admin action buttons
                _buildAdminActionButtons(context),

                SizedBox(height: AppDimensions.spacingLarge),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Build header với trạng thái và Admin indicators
  Widget _buildAdminStatusHeader(BuildContext context) {
    return Obx(() {
      final booking = controller.booking.value!;
      final currentStatus =
          controller.displayBookingStatus ?? booking.bookingStatus;
      final statusColor = _getStatusColor(currentStatus);

      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        decoration: BoxDecoration(
          color: statusColor.withOpacity(0.1),
          border: Border(
            bottom: BorderSide(
              color: statusColor.withOpacity(0.3),
              width: 2,
            ),
          ),
        ),
        child: Column(
          children: [
            // Status icon và tên
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getStatusIcon(currentStatus),
                  size: 32,
                  color: statusColor,
                ),
                SizedBox(width: AppDimensions.spacingSmall),
                Flexible(
                  child: Text(
                    currentStatus.displayName,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingSmall),

            // Booking ID
            Text(
              'Mã đặt tour: ${booking.bookingId}',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            // Admin priority indicators
            if (_shouldHighlightPriority(booking)) ...[
              SizedBox(height: AppDimensions.spacingSmall),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingMedium,
                  vertical: AppDimensions.spacingXSmall,
                ),
                decoration: BoxDecoration(
                  color: _getPriorityColor(booking),
                  borderRadius:
                      BorderRadius.circular(AppDimensions.borderRadiusLarge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getPriorityIcon(booking),
                      size: 16,
                      color: AppColors.textWhite,
                    ),
                    SizedBox(width: AppDimensions.spacingXSmall),
                    Text(
                      _getPriorityText(booking),
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  /// Build thông tin khách hàng (Admin-specific)
  Widget _buildCustomerInfo(BuildContext context) {
    return Obx(() {
      final customer = controller.customer.value!;
      final booking = controller.booking.value!;

      return Container(
        margin: EdgeInsets.all(AppDimensions.spacingMedium),
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          border: Border.all(
            color: AppColors.primaryBlue.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thông tin khách hàng',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.primaryBlue,
              ),
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Avatar và tên khách hàng
            Row(
              children: [
                // Customer avatar
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.borderRadiusMedium),
                    color: AppColors.primaryBlue.withOpacity(0.1),
                  ),
                  child: customer.avatarUrl != null &&
                          customer.avatarUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(
                              AppDimensions.borderRadiusMedium),
                          child: CachedNetworkImage(
                            imageUrl: customer.avatarUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.person,
                              color: AppColors.primaryBlue,
                              size: 30,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.person,
                          color: AppColors.primaryBlue,
                          size: 30,
                        ),
                ),
                SizedBox(width: AppDimensions.spacingMedium),

                // Customer info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.fullName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'ID: ${customer.id}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      // Chỉ hiện trạng thái "báo chuyển tiền" khi cần thiết
                      if (_shouldShowPaymentConfirmationStatus(booking)) ...[
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              booking.isConfirmedByCus
                                  ? Icons.check_circle
                                  : Icons.pending,
                              size: 16,
                              color: booking.isConfirmedByCus
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                            SizedBox(width: 4),
                            Text(
                              booking.isConfirmedByCus
                                  ? 'Đã báo chuyển tiền'
                                  : 'Chưa báo chuyển tiền',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: booking.isConfirmedByCus
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: AppDimensions.spacingMedium),

            // Customer contact info
            _buildInfoRow(
              context,
              icon: Icons.email,
              label: 'Email',
              value: customer.email,
              iconColor: AppColors.primaryBlue,
            ),
            SizedBox(height: AppDimensions.spacingSmall),

            _buildInfoRow(
              context,
              icon: Icons.phone,
              label: 'Số điện thoại',
              value: customer.phone,
              iconColor: AppColors.primaryBlue,
            ),
          ],
        ),
      );
    });
  }

  /// Build thông tin tour (tương tự BookingDetailScreen)
  Widget _buildTourInfo(BuildContext context) {
    final booking = controller.booking.value!;
    final tour = controller.tour.value!;
    final trip = controller.trip.value!;

    return Container(
      margin: EdgeInsets.all(AppDimensions.spacingMedium),
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thông tin tour',
            style: AppTextStyles.sectionTitle(context),
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Tên tour với avatar - có thể click
          InkWell(
            onTap: controller.navigateToTourDetail,
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar tour
                  Obx(() => Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                        ),
                        child: controller.tourDefaultImageUrl.value.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl:
                                      controller.tourDefaultImageUrl.value,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryOrange,
                                    ),
                                  ),
                                  errorWidget: (context, url, error) => Icon(
                                    Icons.image_not_supported,
                                    color: Colors.grey[400],
                                    size: 30,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.tour,
                                color: Colors.grey[400],
                                size: 30,
                              ),
                      )),
                  SizedBox(width: AppDimensions.spacingMedium),

                  // Tên tour
                  Expanded(
                    child: Text(
                      tour.tourName,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: AppDimensions.spacingSmall),

          // Chi tiết tour
          _buildInfoRow(
            context,
            icon: Icons.calendar_today,
            label: 'Ngày khởi hành',
            value: DateFormat('dd/MM/yyyy').format(trip.tripStartDate),
            iconColor: AppColors.primaryBlue,
          ),
          SizedBox(height: 4),

          _buildInfoRow(
            context,
            icon: Icons.event_available,
            label: 'Ngày kết thúc',
            value: DateFormat('dd/MM/yyyy').format(trip.tripEndDate),
            iconColor: AppColors.primaryBlue,
          ),
          SizedBox(height: 4),

          _buildInfoRow(
            context,
            icon: Icons.timer,
            label: 'Thời gian',
            value: '${tour.numberOfDays} ngày ${tour.numberOfNights} đêm',
            iconColor: AppColors.primaryBlue,
          ),
          SizedBox(height: 4),

          // Thời gian đặt tour
          _buildInfoRow(
            context,
            icon: Icons.access_time,
            label: 'Thời gian đặt tour',
            value:
                DateFormat('dd/MM/yyyy HH:mm').format(booking.bookingCreatedAt),
            iconColor: AppColors.primaryBlue,
          ),
          SizedBox(height: 4),

          // Phương thức thanh toán
          _buildInfoRow(
            context,
            icon: Icons.credit_card,
            label: 'Phương thức thanh toán',
            value: booking.paymentMethod.displayName,
            iconColor: AppColors.primaryBlue,
          ),
        ],
      ),
    );
  }

  /// Build thông tin thanh toán (tương tự BookingDetailScreen)
  Widget _buildPaymentInfo(BuildContext context) {
    final booking = controller.booking.value!;
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDimensions.spacingMedium),
      padding: EdgeInsets.all(AppDimensions.spacingMedium),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thông tin thanh toán',
            style: AppTextStyles.sectionTitle(context),
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Chi tiết số lượng và giá
          _buildPriceRow(
            context,
            label: 'Người lớn',
            quantity: booking.numberOfAdults,
            price: booking.adultPrice,
          ),

          if (booking.numberOfChildren > 0)
            _buildPriceRow(
              context,
              label: 'Trẻ em',
              quantity: booking.numberOfChildren,
              price: booking.childPrice,
            ),

          if (booking.numberOfBabies > 0)
            _buildPriceRow(
              context,
              label: 'Em bé',
              quantity: booking.numberOfBabies,
              price: booking.babyPrice,
            ),

          Divider(height: AppDimensions.spacingLarge),

          // Tổng tiền
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tổng tiền:',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                    .format(booking.totalAmount),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          // Giảm giá
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Giảm giá:',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '-${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(booking.discountAmount)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
            ],
          ),

          // Thành tiền
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Thành tiền:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                    .format(booking.finalTotalAmount),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),

          // Số tiền đặt cọc
          if (booking.paymentStatus == PaymentStatus.pending_deposit ||
              booking.paymentStatus == PaymentStatus.deposit_paid)
            Padding(
              padding: EdgeInsets.only(top: AppDimensions.spacingXSmall),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    booking.paymentStatus == PaymentStatus.pending_deposit
                        ? 'Đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}%:'
                        : 'Đã đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}%:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color:
                          booking.paymentStatus == PaymentStatus.pending_deposit
                              ? AppColors.pendingDeposit
                              : AppColors.depositPaid,
                    ),
                  ),
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(
                        booking.finalTotalAmount * BusinessRules.depositRatio),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color:
                          booking.paymentStatus == PaymentStatus.pending_deposit
                              ? AppColors.pendingDeposit
                              : AppColors.depositPaid,
                    ),
                  ),
                ],
              ),
            ),

          SizedBox(height: AppDimensions.spacingSmall),

          // Trạng thái thanh toán
          Container(
            padding: EdgeInsets.all(AppDimensions.spacingSmall),
            decoration: BoxDecoration(
              color: _getPaymentStatusColor(booking.paymentStatus)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: _getPaymentStatusColor(booking.paymentStatus),
                ),
                SizedBox(width: 4),
                Text(
                  'Trạng thái: ${booking.paymentStatus.displayName}',
                  style: TextStyle(
                    color: _getPaymentStatusColor(booking.paymentStatus),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build danh sách hành khách (tương tự BookingDetailScreen)
  Widget _buildTouristList(BuildContext context) {
    return Obx(() {
      final tourists = controller.tourists;

      if (tourists.isEmpty) {
        return const SizedBox.shrink();
      }

      return Container(
        margin: EdgeInsets.all(AppDimensions.spacingMedium),
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Danh sách hành khách',
              style: AppTextStyles.sectionTitle(context),
            ),
            SizedBox(height: AppDimensions.spacingMedium),
            ...tourists.asMap().entries.map((entry) {
              final index = entry.key;
              final tourist = entry.value;

              return Container(
                padding:
                    EdgeInsets.symmetric(vertical: AppDimensions.spacingSmall),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primaryOrange.withOpacity(0.1),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tourist.touristFullname,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Ngày sinh: ${DateFormat('dd/MM/yyyy').format(tourist.touristDateOfBirth)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      );
    });
  }

  /// Build Admin action buttons
  Widget _buildAdminActionButtons(BuildContext context) {
    return Obx(() {
      final booking = controller.booking.value!;
      final currentStatus =
          controller.displayBookingStatus ?? booking.bookingStatus;

      // Nếu trạng thái là canceled thì không hiển thị bất kỳ nút nào
      if (currentStatus == BookingStatus.canceled) {
        return const SizedBox.shrink();
      }

      // Nếu là booking vắng mặt (no-show) thì không hiển thị action buttons
      if (_isNoShowBooking(booking)) {
        return const SizedBox.shrink();
      }

      return Padding(
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        child: Column(
          children: [
            // Action buttons
            Column(
              children: [
                // Row 1: Cancel và Confirm Payment (đổi thứ tự: Hủy - Xác nhận)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Cancel button - Match BookingDetailScreen style (moved first)
                    if (_canCancel(booking)) ...[
                      Container(
                        width: 140,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () => _showCancelBookingDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.error,
                            elevation: 2,
                            shadowColor: AppColors.error.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Hủy tour',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],

                    // Confirm Payment button - Match BookingDetailScreen style (moved second)
                    if (_canConfirmPayment(booking)) ...[
                      Container(
                        width: 140,
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () => _showConfirmPaymentDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            elevation: 2,
                            shadowColor: AppColors.success.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Xác nhận',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                // Row 2: View Review button (for completed bookings) - Match BookingDetailScreen style
                if (_canViewReview(booking)) ...[
                  SizedBox(height: AppDimensions.spacingMedium),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () => _navigateToViewReview(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            elevation: 2,
                            shadowColor: AppColors.primaryBlue.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 0,
                            ),
                          ),
                          child: const Text(
                            'Xem đánh giá',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    });
  }

  // === HELPER METHODS ===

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
          size: 18,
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

  /// Build dòng giá tiền
  Widget _buildPriceRow(
    BuildContext context, {
    required String label,
    required int quantity,
    required double price,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label ($quantity x ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(price)})',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
          Text(
            NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                .format(quantity * price),
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // === STATUS & PRIORITY HELPERS ===

  /// Lấy màu sắc cho trạng thái booking
  Color _getStatusColor(BookingStatus status) {
    switch (status) {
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

  /// Lấy icon cho trạng thái booking
  IconData _getStatusIcon(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending_payment:
        return Icons.payment;
      case BookingStatus.confirmed:
        return Icons.check_circle;
      case BookingStatus.completed:
        return Icons.star;
      case BookingStatus.canceled:
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  /// Lấy màu sắc cho trạng thái thanh toán
  Color _getPaymentStatusColor(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.pending_deposit:
        return AppColors.pendingDeposit;
      case PaymentStatus.deposit_paid:
        return AppColors.depositPaid;
      case PaymentStatus.fully_paid:
        return AppColors.fullyPaid;
      case PaymentStatus.refund_required:
        return AppColors.refundRequired;
      case PaymentStatus.refunded:
        return AppColors.refunded;
      default:
        return AppColors.textGrey;
    }
  }

  /// Kiểm tra có nên highlight priority không
  bool _shouldHighlightPriority(dynamic booking) {
    return booking.isConfirmedByCus == true ||
        _isExpiringSoon(booking) ||
        _isOverdue(booking);
  }

  /// Lấy màu priority
  Color _getPriorityColor(dynamic booking) {
    if (booking.isConfirmedByCus == true) {
      return Colors.red.shade600; // Cần xác nhận ngay
    } else if (_isExpiringSoon(booking)) {
      return Colors.orange.shade600; // Sắp hết hạn
    } else if (_isOverdue(booking)) {
      return Colors.grey.shade600; // Quá hạn
    }
    return AppColors.primaryBlue;
  }

  /// Lấy icon priority
  IconData _getPriorityIcon(dynamic booking) {
    if (booking.isConfirmedByCus == true) {
      return Icons.priority_high;
    } else if (_isExpiringSoon(booking)) {
      return Icons.warning_amber;
    } else if (_isOverdue(booking)) {
      return Icons.history;
    }
    return Icons.info;
  }

  /// Lấy text priority
  String _getPriorityText(dynamic booking) {
    if (booking.isConfirmedByCus == true) {
      return 'CẦN XÁC NHẬN NGAY';
    } else if (_isExpiringSoon(booking)) {
      return 'SẮP HẾT HẠN';
    } else if (_isOverdue(booking)) {
      return 'QUÁ HẠN';
    }
    return '';
  }

  /// Kiểm tra booking sắp hết hạn
  bool _isExpiringSoon(dynamic booking) {
    final now = DateTime.now();
    final threshold36h = now.subtract(const Duration(hours: 36));
    final threshold48h = now.subtract(const Duration(hours: 48));

    return booking.isConfirmedByCus == false &&
        booking.paymentStatus == PaymentStatus.pending_deposit &&
        booking.bookingCreatedAt.isBefore(threshold36h) &&
        booking.bookingCreatedAt.isAfter(threshold48h);
  }

  /// Kiểm tra booking quá hạn
  bool _isOverdue(dynamic booking) {
    final now = DateTime.now();
    final threshold48h = now.subtract(const Duration(hours: 48));

    return booking.isConfirmedByCus == false &&
        booking.paymentStatus == PaymentStatus.pending_deposit &&
        booking.bookingCreatedAt.isBefore(threshold48h);
  }

  // === BUSINESS LOGIC HELPERS ===

  /// Kiểm tra có thể xác nhận thanh toán không
  /// UPDATED: Show cho TẤT CẢ pending_deposit (không check isConfirmedByCus)
  bool _canConfirmPayment(dynamic booking) {
    return booking.paymentStatus == PaymentStatus.pending_deposit;
  }

  /// Kiểm tra có thể hủy booking không
  /// UPDATED: Show cho cả pending_payment và confirmed status
  bool _canCancel(dynamic booking) {
    return booking.bookingStatus == BookingStatus.pending_payment ||
        booking.bookingStatus == BookingStatus.confirmed;
  }

  /// Kiểm tra có thể xem review không
  bool _canViewReview(dynamic booking) {
    return booking.bookingStatus == BookingStatus.completed;
  }

  /// Kiểm tra có nên hiển thị trạng thái "Báo chuyển tiền" không
  ///
  /// **🎯 BUSINESS LOGIC:**
  /// - Ẩn khi booking đã confirmed hoặc completed (không cần theo dõi nữa)
  /// - Ẩn khi payment method là cash (khách trả tiền mặt)
  /// - Chỉ hiển thị cho pending payment qua bank transfer
  bool _shouldShowPaymentConfirmationStatus(dynamic booking) {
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

  /// Kiểm tra booking có phải là vắng mặt (no-show) không
  ///
  /// **🎯 BUSINESS LOGIC:**
  /// - confirmed: Booking đã được xác nhận
  /// - tripEndDate < now: Trip đã kết thúc
  /// - Logic: Confirmed + Ended = Không cần action buttons nữa
  bool _isNoShowBooking(dynamic booking) {
    final now = DateTime.now();

    return booking.bookingStatus == BookingStatus.confirmed &&
        booking.tripEndDate.isBefore(now);
  }

  // === DIALOG HELPERS ===

  /// Hiển thị dialog xác nhận thanh toán với Modern Dialog (giống AdminBookingListScreen)
  Future<void> _showConfirmPaymentDialog(BuildContext context) async {
    final booking = controller.booking.value!;

    final confirmed = await DialogTemplates.showConfirmation(
      title: 'Xác nhận đặt cọc',
      message:
          'Bạn có chắc chắn đã nhận được tiền cọc cho đơn đặt tour ${booking.bookingId}?\n\nThao tác này sẽ xác nhận đơn đặt tour đã được cọc và sẽ được hoàn tiền nếu bị huỷ tour bởi Công ty.',
      confirmText: 'Xác nhận',
      cancelText: 'Hủy bỏ',
      headerColors: [
        Colors.green.shade500,
        Colors.green.shade700,
      ],
      headerIcon: Icons.monetization_on_rounded,
    );

    if (confirmed) {
      controller.confirmPayment();
    }
  }

  /// Hiển thị ModernDialog hủy booking với logic refund chính xác theo PaymentStatus
  Future<void> _showCancelBookingDialog(BuildContext context) async {
    final booking = controller.booking.value!;

    // LOGIC ĐÚNG: Tính refund dựa trên PaymentStatus thực tế
    double refundAmount = 0.0;
    String refundMessage = '';

    switch (booking.paymentStatus) {
      case PaymentStatus.pending_deposit:
        refundAmount = 0.0;
        refundMessage =
            'Do đơn hàng này chưa được đặt cọc nên không có khoản tiền nào cần hoàn trả. Tuy nhiên hãy kiểm tra kỹ tài khoản trước khi huỷ để tránh sai sót.';
        break;
      case PaymentStatus.deposit_paid:
        refundAmount = booking.finalTotalAmount * BusinessRules.depositRatio;
        refundMessage =
            'Khách hàng sẽ được hoàn lại số tiền đặt cọc đã thanh toán vì đây là hủy do công ty.\n\n'
            'Mã đơn hàng: ${booking.bookingId}\n'
            'Khách hàng: ${controller.customer.value?.fullName ?? "Không xác định"}';
        break;
      case PaymentStatus.fully_paid:
        refundAmount = booking.finalTotalAmount;
        refundMessage =
            'Khách hàng sẽ được hoàn lại 100% số tiền đã thanh toán vì đây là hủy do công ty.\n\n'
            'Mã đơn hàng: ${booking.bookingId}\n'
            'Khách hàng: ${controller.customer.value?.fullName ?? "Không xác định"}';
        break;
      default:
        refundAmount = 0.0;
        refundMessage =
            'Không có khoản tiền nào cần hoàn trả cho đơn hàng này.\n\n'
            'Mã đơn hàng: ${booking.bookingId}\n'
            'Khách hàng: ${controller.customer.value?.fullName ?? "Không xác định"}';
    }

    // Sử dụng DialogTemplates.showCancelBookingConfirmation với logic chính xác
    final confirmed = await DialogTemplates.showCancelBookingConfirmation(
      refundMessage: refundMessage,
      refundAmount: refundAmount,
    );

    if (confirmed) {
      // Thực hiện hủy booking
      await controller.cancelBooking();
    }
  }

  /// Navigate to review screen
  void _navigateToViewReview(BuildContext context) {
    final booking = controller.booking.value!;
    // Navigate to ViewReviewScreen với bookingId
    Get.toNamed(
      AppRoutes.VIEW_REVIEW,
      arguments: booking.bookingId,
    );
  }
}
