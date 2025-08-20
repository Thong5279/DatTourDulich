import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import '../controllers/deposit_payment_controller.dart';

class DepositPaymentScreen extends GetView<DepositPaymentController> {
  const DepositPaymentScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'Đặt Cọc',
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
        final booking = controller.currentBooking.value;
        if (booking == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return booking.paymentMethod == PaymentMethod.bankTransfer
            ? _buildBankTransferView(context, booking)
            : _buildCashPaymentView(context, booking);
      }),
    );
  }

  Widget _buildBankTransferView(BuildContext context, Booking booking) {
    // Sử dụng getter từ controller để lấy số tiền cần thanh toán
    final amountToPay = controller.amountToPay;
    final formattedAmount =
        NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(amountToPay);

    // Lấy thông tin customer từ controller
    final customer = controller.currentCustomer;
    if (customer == null) {
      return const Center(child: Text('Không tìm thấy thông tin khách hàng'));
    }

    // BƯỚC 1: Tạo nội dung chuyển khoản thô
    // Thay dấu gạch ngang bằng khoảng trắng để dễ đọc hơn
    final bookingIdForQR = booking.bookingId.replaceAll('-', ' ');
    final rawTransferContent = '${customer.cusPhone} DC \n$bookingIdForQR';

    // BƯỚC 2: Mã hóa nội dung một cách cẩn thận
    // Mã hóa khoảng trắng thành '%20' và xuống dòng thành '%0A'
    final encodedContent =
        rawTransferContent.replaceAll(' ', '%20').replaceAll('\n', '%0A');

    // BƯỚC 3: Tạo URL VietQR đúng format
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final qrData =
        'https://img.vietqr.io/image/970436-0111000300892-compact.png?amount=${amountToPay.toInt()}&addInfo=$encodedContent&v=$timestamp';

    // Debug logs
    developer.log('Payment type: ${controller.paymentLabel}',
        name: 'DepositPaymentScreen');
    developer.log('Amount to pay: $amountToPay', name: 'DepositPaymentScreen');

    // Cập nhật URL QR vào controller để download
    controller.qrImageUrl.value = qrData;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tiêu đề
          Text(
            'Thông tin chuyển khoản',
            style: AppTextStyles.tourDetailTitle(context).copyWith(
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // Card thông tin chuyển khoản
          Card(
            elevation: 2,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              child: Column(
                children: [
                  _buildInfoRowWithCopy('Ngân hàng:', 'Vietcombank'),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRowWithCopy('Số tài khoản:', '0111000300892'),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRowWithCopy(
                      'Chủ tài khoản:', 'CONG TY TNHH DU LICH VIET'),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRowWithAmountCopy(controller.paymentLabel + ':',
                      formattedAmount, amountToPay.toInt()),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRowWithCopy('Nội dung:', rawTransferContent),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingLarge),

          // Tiêu đề mã QR
          const SizedBox(height: AppDimensions.spacingSmall),

          // Mã QR từ VietQR
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppDimensions.cardShadow,
              ),
              child: RepaintBoundary(
                key: controller.qrKey,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Transform.scale(
                    scale: 1.1,
                    child: Image.network(
                      qrData,
                      width: 250.0,
                      height: 270.0,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return SizedBox(
                          width: 250.0,
                          height: 290.0,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 250.0,
                          height: 290.0,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline,
                                  color: Colors.grey[600], size: 32),
                              const SizedBox(height: 8),
                              Text(
                                'Không thể tải mã QR',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXLarge),

          // Các nút hành động
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          spreadRadius: 1,
                          blurRadius: 3,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: () => controller.saveQrCode(),
                      icon: Icon(
                        Icons.file_download_outlined,
                        size: 24,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lưu ảnh',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          spreadRadius: 1,
                          blurRadius: 3,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: () => controller.shareQrCode(),
                      icon: Icon(
                        Icons.share_outlined,
                        size: 24,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Chia sẻ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppDimensions.spacingXXLarge),

          // Nút xác nhận
          Obx(() => Center(
                child: SizedBox(
                  width: 260,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: controller.isConfirmPaymentLoading.value
                        ? null
                        : () => controller.confirmPaymentByUser(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.primaryBlue.withOpacity(0.6),
                      elevation: 2,
                      shadowColor: AppColors.primaryBlue.withOpacity(0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: controller.isConfirmPaymentLoading.value
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Xác nhận đã chuyển tiền',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildCashPaymentView(BuildContext context, Booking booking) {
    // Sử dụng getter từ controller để lấy số tiền cần thanh toán
    final amountToPay = controller.amountToPay;
    final formattedAmount =
        NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(amountToPay);
    final amountLabel = controller.paymentLabel;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tiêu đề
          Text(
            'Thanh toán tiền mặt tại \nvăn phòng Công ty',
            style: AppTextStyles.tourDetailTitle(context),
          ),
          const SizedBox(height: AppDimensions.spacingMedium),

          // Card thông tin công ty
          Card(
            elevation: 2,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.business,
                        color: AppColors.primaryOrange,
                        size: 24,
                      ),
                      const SizedBox(width: AppDimensions.spacingMedium),
                      Text(
                        'Công ty TNHH Du lịch Việt',
                        style: AppTextStyles.tourDetailLabel(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRowWithIcon(
                    Icons.location_on,
                    'Địa chỉ:',
                    'Số 06 Nguyễn Trãi, Phường Ninh Kiều, TP Cần Thơ',
                  ),
                  const SizedBox(height: AppDimensions.spacingSmall),
                  _buildInfoRowWithIcon(
                    Icons.access_time,
                    'Giờ làm việc:',
                    'Buổi sáng: 7h - 11h30 \nBuổi chiều: 13h - 16h30',
                  ),
                  const SizedBox(height: AppDimensions.spacingSmall),
                  _buildInfoRowWithIcon(
                    Icons.phone,
                    'Hotline:',
                    '19001006',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingLarge),

          // Thông tin đơn đặt tour
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              child: Column(
                children: [
                  _buildInfoRow('Mã đơn đặt tour:', booking.bookingId),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRow(
                    'Giá trị đơn đặt tour:',
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
                        .format(booking.finalTotalAmount),
                  ),
                  const SizedBox(height: AppDimensions.spacingMedium),
                  _buildInfoRow(
                    amountLabel + ':',
                    formattedAmount,
                    isHighlight: true,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppDimensions.spacingLarge),

          // Thông báo hướng dẫn
          Container(
            padding: const EdgeInsets.all(AppDimensions.paddingMedium),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.info_outline,
                        color: Colors.green,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spacingMedium),
                    Text(
                      'Hướng dẫn thanh toán',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingMedium),
                Text(
                  '1. Đến văn phòng Công ty trong giờ làm việc',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingSmall),
                Text(
                  '2. Cung cấp số điện thoại đã đặt tour hoặc \nmã đơn đặt tour cho nhân viên',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingSmall),
                Text(
                  '3. Thanh toán tiền mặt tại quầy',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingSmall),
                Text(
                  '4. Nhận biên lai xác nhận đã đặt cọc',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingLarge * 2),

          // Nút quay về
          Center(
            child: Container(
              width: 160,
              height: 56,
              child: ElevatedButton(
                onPressed: () => Get.offAllNamed(AppRoutes.BOOKING_HISTORY),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: AppColors.primaryBlue.withOpacity(0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Đã hiểu',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isHighlight ? 18 : 14,
              color: isHighlight ? AppColors.iconRed : Colors.black87,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithCopy(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  // Copy to clipboard
                  await Clipboard.setData(ClipboardData(text: value));
                  SnackbarHelper.showCopySuccess(
                    label: label,
                    value: value,
                  );
                },
                child: Icon(
                  Icons.copy,
                  size: 16,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithAmountCopy(
      String label, String displayValue, int rawAmount) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      displayValue,
                      style: TextStyle(
                        fontWeight: FontWeight.w800, // Làm đậm hơn
                        fontSize: 18, // Tăng lên 18px
                        color: Colors.red.shade600, // Đổi sang màu đỏ nổi bật
                      ),
                      textAlign: TextAlign.end,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () async {
                      // Copy số tiền thuần (không có dấu chấm, không có ký tự đ)
                      await Clipboard.setData(
                          ClipboardData(text: rawAmount.toString()));
                      SnackbarHelper.showAmountCopySuccess(
                        amount: rawAmount,
                      );
                    },
                    child: Icon(
                      Icons.copy,
                      size: 16,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRowWithIcon(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: AppDimensions.spacingMedium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        side: BorderSide(color: AppColors.primaryBlue),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
      ),
    );
  }
}
