import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/features/booking_history/controllers/booking_detail_controller.dart';
//import 'package:dat_tour_du_lich/data/models/booking_model.dart';
//import 'package:dat_tour_du_lich/data/models/tour_model.dart';
//import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import 'package:intl/intl.dart';

class BookingDetailScreen extends GetView<BookingDetailController> {
  const BookingDetailScreen({Key? key}) : super(key: key);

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
        backgroundColor: Colors.blue,
        elevation: 2.0,
        shadowColor: Colors.blue.withOpacity(0.3),
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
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
                // Header với trạng thái
                _buildStatusHeader(context),

                // Thông tin tour
                _buildTourInfo(context),

                // Thông tin thanh toán
                _buildPaymentInfo(context),

                // Danh sách hành khách
                _buildTouristList(context),

                // Các nút hành động
                _buildActionButtons(context),

                SizedBox(height: AppDimensions.spacingLarge),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Build header hiển thị trạng thái booking
  Widget _buildStatusHeader(BuildContext context) {
    return Obx(() {
      final booking = controller.booking.value!;
      final currentStatus =
          controller.displayBookingStatus ?? booking.bookingStatus;
      final statusColor = _getStatusColor(currentStatus);

      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        color: statusColor.withOpacity(0.1),
        child: Column(
          children: [
            Icon(
              _getStatusIcon(currentStatus),
              size: 48,
              color: statusColor,
            ),
            SizedBox(height: AppDimensions.spacingSmall),
            Text(
              currentStatus.displayName,
              style: TextStyle(
                color: statusColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Mã đặt tour: ${booking.bookingId}',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Build thông tin tour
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
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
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

  /// Build thông tin thanh toán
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
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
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
                  //fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                    .format(booking.totalAmount),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  //color: AppColors.primaryOrange,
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
                  //fontWeight: FontWeight.bold,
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

          // Số tiền đặt cọc (hiển thị khi đang chờ cọc hoặc đã đặt cọc)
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

  /// Build danh sách hành khách
  Widget _buildTouristList(BuildContext context) {
    final tourists = controller.tourists.value;

    if (tourists.isEmpty) {
      return const SizedBox.shrink();
    }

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
            'Danh sách hành khách',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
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
  }

  /// Build các nút hành động
  Widget _buildActionButtons(BuildContext context) {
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
            // Hai nút trên cùng một dòng, canh phải
            if (currentStatus.canCancel &&
                booking.paymentStatus == PaymentStatus.pending_deposit)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 140,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: controller.cancelBooking,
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
                  Container(
                    width: 140,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: controller.navigateToPayment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.lightGreen,
                        elevation: 2,
                        shadowColor: Colors.lightGreen.withOpacity(0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: const Text(
                        'Thanh toán',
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

            // Nếu chỉ có nút hủy tour (không cần thanh toán - đã thanh toán cọc hoặc hoàn tiền)
            if (currentStatus.canCancel &&
                booking.paymentStatus != PaymentStatus.pending_deposit)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 140,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: controller.cancelBooking,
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
                ],
              ),

            // Nút viết đánh giá
            if (currentStatus == BookingStatus.completed)
              Obx(() => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: controller.hasExistingReview.value
                              ? controller.navigateToViewReview
                              : controller.navigateToReview,
                          // icon: Icon(
                          //   controller.hasExistingReview.value
                          //       ? Icons.visibility
                          //       : Icons.rate_review,
                          //   color: AppColors.textWhite,
                          //   size: 20,
                          // ),
                          label: Text(
                            controller.hasExistingReview.value
                                ? 'Xem đánh giá'
                                : 'Viết đánh giá',
                            style: TextStyle(
                              color: AppColors.textWhite,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: controller.hasExistingReview.value
                                ? Colors.blue
                                : AppColors.primaryOrange,
                            elevation: 2,
                            shadowColor: controller.hasExistingReview.value
                                ? Colors.blue.withOpacity(0.3)
                                : AppColors.primaryOrange.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 20, vertical: 0),
                          ),
                        ),
                      ),
                    ],
                  )),
          ],
        ),
      );
    });
  }

  /// Build một dòng thông tin
  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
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

  /// Kiểm tra booking có phải là vắng mặt (no-show) không
  ///
  /// **🎯 BUSINESS LOGIC:**
  /// - confirmed: Booking đã được xác nhận
  /// - tripEndDate < now: Trip đã kết thúc
  /// - Logic: Confirmed + Ended = Không thể hủy nữa (trip đã qua)
  bool _isNoShowBooking(dynamic booking) {
    final now = DateTime.now();

    return booking.bookingStatus == BookingStatus.confirmed &&
        booking.tripEndDate.isBefore(now);
  }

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
