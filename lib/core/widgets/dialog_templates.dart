import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../utils/formatters.dart';
import '../constants/business_rules.dart';
import 'modern_dialog.dart';

/// Helper class chứa các dialog templates thường dùng
class DialogTemplates {
  /// Dialog 2 bước cho yêu cầu thanh toán 100%
  static Future<bool> showFullPaymentRequirement({
    required String requirementMessage,
    required double totalAmount,
  }) async {
    return await ModernDialog.showTwoStepDialog(
      step1Config: ModernDialogConfig(
        title: 'Yêu cầu thanh toán 100%',
        headerIcon: Icons.warning_amber_rounded,
        headerGradientColors: DialogColorSchemes.warning,
        contentWidgets: [
          // Thông tin chi tiết
          ModernDialog.createInfoBox(
            title: 'Chi tiết',
            message: requirementMessage,
            icon: Icons.info_outline,
            color: Colors.orange.shade600,
            backgroundColor: Colors.orange.shade50,
            borderColor: Colors.orange.shade200,
          ),

          const SizedBox(height: 16),

          // Lưu ý chính sách hoàn tiền - Custom để có title màu đỏ
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.red.shade50,
                  Colors.pink.shade50,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.red.shade200,
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Cảnh báo',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade500, // Màu đỏ cho title
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Bạn sẽ không được hoàn tiền \nnếu hủy tour trong vòng < ${BusinessRules.refundThresholdDays} ngày trước ngày khởi hành',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy bỏ',
            onPressed: () {
              // Đóng dialog đầu tiên và trả về false
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Đã hiểu',
            onPressed: () {
              // Đóng dialog đầu tiên và tiếp tục sang dialog thứ 2
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: DialogColorSchemes.warning,
          ),
        ],
      ),
      step2Config: ModernDialogConfig(
        title: 'Xác nhận đặt tour',
        headerIcon: Icons.confirmation_number_rounded,
        headerGradientColors: DialogColorSchemes.info,
        maxWidth: 400,
        contentWidgets: [
          // Câu hỏi xác nhận
          const Text(
            'Bạn có chắc chắn \nmuốn đặt tour này không?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          // Thông tin tổng tiền
          ModernDialog.createHighlightBox(
            title: 'Tổng tiền cần thanh toán',
            value: Formatters.formatPrice(totalAmount),
            icon: Icons.monetization_on,
            iconColor: Colors.blue.shade700,
            gradientColors: DialogColorSchemes.infoBackground,
            borderColor: Colors.blue.shade200,
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy bỏ',
            onPressed: () {
              // Đóng dialog thứ 2 và trả về false
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Đồng ý đặt tour',
            onPressed: () {
              // Đóng dialog thứ 2 và trả về true
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: DialogColorSchemes.info,
          ),
        ],
      ),
    );
  }

  /// Dialog 2 bước cho xác nhận hủy tour (đã có sẵn trong booking_detail_controller)
  static Future<bool> showCancelBookingConfirmation({
    required String refundMessage,
    required double refundAmount,
  }) async {
    return await ModernDialog.showTwoStepDialog(
      step1Config: ModernDialogConfig(
        title: 'Thông tin hoàn tiền',
        headerIcon: Icons.attach_money_rounded,
        headerGradientColors: DialogColorSchemes.info,
        contentWidgets: [
          // Số tiền hoàn trả highlight (nếu có)
          if (refundAmount > 0) ...[
            ModernDialog.createHighlightBox(
              title: 'Số tiền được hoàn trả',
              value: Formatters.formatPrice(refundAmount),
              icon: Icons.monetization_on,
              iconColor: Colors.green.shade700,
              gradientColors: DialogColorSchemes.successBackground,
              borderColor: Colors.green.shade200,
            ),
            const SizedBox(height: 20),
          ],

          // Thông tin chi tiết
          ModernDialog.createInfoBox(
            title: 'Chính sách hoàn tiền',
            message: refundMessage,
            icon: refundAmount > 0 ? Icons.info_outline : Icons.error_outline,
            color: refundAmount > 0
                ? Colors.blue.shade600
                : Colors.orange.shade600,
            backgroundColor:
                refundAmount > 0 ? Colors.blue.shade50 : Colors.grey.shade50,
            borderColor:
                refundAmount > 0 ? Colors.blue.shade200 : Colors.grey.shade300,
          ),
        ],
        buttons: [
          ModernDialog.createGradientButton(
            text: 'Đã hiểu',
            onPressed: () {
              // Đóng dialog đầu tiên và tiếp tục sang dialog thứ 2
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: DialogColorSchemes.info,
          ),
        ],
      ),
      step2Config: ModernDialogConfig(
        title: 'Xác nhận hủy tour',
        headerIcon: Icons.warning_rounded,
        headerGradientColors: [
          Colors.orange.shade500,
          Colors.red.shade600,
        ],
        maxWidth: 400,
        contentWidgets: [
          // Warning message - Custom để có title màu đen
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.red.shade50,
                  Colors.orange.shade50,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.orange.shade200,
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade700.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.error_outline,
                    color: Colors.orange.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Bạn có chắc chắn \nmuốn hủy đơn đặt tour này?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87, // Màu đen cho title
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Cảnh báo: \nHành động này không thể hoàn tác',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy bỏ',
            onPressed: () {
              // Đóng dialog thứ 2 và trả về false
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Xác nhận hủy',
            onPressed: () {
              // Đóng dialog thứ 2 và trả về true
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: [
              Colors.orange.shade500,
              Colors.red.shade600,
            ],
          ),
        ],
      ),
    );
  }

  /// Dialog xác nhận thay đổi trạng thái tour (Tạm dừng/Kích hoạt)
  static Future<bool> showToggleTourStatusDialog({
    required String tourName,
    required bool isCurrentlyActive,
  }) async {
    final action = isCurrentlyActive ? 'tạm dừng' : 'kích hoạt';
    final actionTitle = isCurrentlyActive ? 'Tạm dừng tour' : 'Kích hoạt tour';
    final consequence = isCurrentlyActive
        ? 'Tour sẽ không hiển thị cho khách hàng và không thể đặt mới.'
        : 'Tour sẽ hiển thị trở lại và khách hàng có thể đặt tour.';

    return await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: 'Xác nhận $action tour',
        headerIcon: isCurrentlyActive ? Icons.pause_circle : Icons.play_circle,
        headerGradientColors: isCurrentlyActive
            ? [
                Colors.orange.shade500,
                Colors.red.shade600
              ] // Tạm dừng - Warning
            : [
                Colors.green.shade500,
                Colors.green.shade700
              ], // Kích hoạt - Success
        maxWidth: 400,
        contentWidgets: [
          // Tour info container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isCurrentlyActive
                    ? [Colors.orange.shade50, Colors.red.shade50]
                    : [Colors.green.shade50, Colors.blue.shade50],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isCurrentlyActive
                    ? Colors.orange.shade200
                    : Colors.green.shade200,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.tour,
                      size: 20,
                      color: isCurrentlyActive
                          ? Colors.orange.shade700
                          : Colors.green.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tourName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  consequence,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Bạn có chắc chắn \nmuốn $action tour này?',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: '${action[0].toUpperCase()}${action.substring(1)}',
            //text: 'Xác nhận ${action[0].toUpperCase()}${action.substring(1)}',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: isCurrentlyActive
                ? [Colors.orange.shade500, Colors.red.shade600]
                : [Colors.green.shade500, Colors.green.shade700],
          ),
        ],
      ),
    );
  }

  /// Dialog đơn giản cho thông báo thành công
  static Future<bool> showSuccess({
    required String title,
    required String message,
    String buttonText = 'Đóng',
  }) async {
    return await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: title,
        headerIcon: Icons.check_circle,
        headerGradientColors: DialogColorSchemes.success,
        maxWidth: 350,
        contentWidgets: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        buttons: [
          ModernDialog.createGradientButton(
            text: buttonText,
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: DialogColorSchemes.success,
          ),
        ],
      ),
    );
  }

  /// Dialog đơn giản cho lỗi
  static Future<bool> showError({
    required String title,
    required String message,
    String buttonText = 'Đóng',
  }) async {
    return await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: title,
        headerIcon: Icons.error,
        headerGradientColors: DialogColorSchemes.error,
        maxWidth: 350,
        contentWidgets: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        buttons: [
          ModernDialog.createGradientButton(
            text: buttonText,
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: DialogColorSchemes.error,
          ),
        ],
      ),
    );
  }

  /// Dialog xác nhận xóa hoạt động trong lịch trình tour
  static Future<bool> showDeleteActivityDialog({
    required String activityName,
  }) async {
    return await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: 'Xóa hoạt động',
        headerIcon: Icons.delete_outline,
        headerGradientColors: [
          Colors.orange.shade500,
          Colors.red.shade600,
        ],
        maxWidth: 400,
        contentWidgets: [
          // Activity info container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.orange.shade50,
                  Colors.red.shade50,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.orange.shade200,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.event_note,
                      size: 20,
                      color: Colors.orange.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        activityName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Hoạt động này sẽ bị xóa khỏi lịch trình tour.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Bạn có chắc chắn muốn xóa hoạt động này?',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: 'Xóa',
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: [
              Colors.orange.shade500,
              Colors.red.shade600,
            ],
          ),
        ],
      ),
    );
  }

  /// Dialog xác nhận đơn giản
  static Future<bool> showConfirmation({
    required String title,
    required String message,
    String confirmText = 'Xác nhận',
    String cancelText = 'Hủy bỏ',
    List<Color>? headerColors,
    IconData headerIcon = Icons.help_outline,
  }) async {
    return await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: title,
        headerIcon: headerIcon,
        headerGradientColors: headerColors ?? DialogColorSchemes.info,
        maxWidth: 380,
        contentWidgets: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: cancelText,
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(false);
            },
            borderColor: Colors.grey.shade400,
            textColor: Colors.grey.shade700,
          ),
          ModernDialog.createGradientButton(
            text: confirmText,
            onPressed: () {
              Navigator.of(Get.overlayContext!).pop(true);
            },
            gradientColors: headerColors ?? DialogColorSchemes.info,
          ),
        ],
      ),
    );
  }

  /// Dialog thông tin với input field (có thể mở rộng sau)
  static Future<String?> showInputDialog({
    required String title,
    required String message,
    String? hintText,
    String? initialValue,
    String confirmText = 'Xác nhận',
    String cancelText = 'Hủy bỏ',
  }) async {
    final TextEditingController controller =
        TextEditingController(text: initialValue);

    final result = await Get.dialog<String>(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        elevation: 16,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: DialogColorSchemes.info,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      message,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        hintText: hintText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: Colors.blue.shade600, width: 2),
                        ),
                      ),
                      autofocus: true,
                    ),

                    const SizedBox(height: 24),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ModernDialog.createOutlineButton(
                            text: cancelText,
                            onPressed: () {
                              Navigator.of(Get.overlayContext!).pop();
                            },
                            borderColor: Colors.grey.shade400,
                            textColor: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ModernDialog.createGradientButton(
                            text: confirmText,
                            onPressed: () {
                              Navigator.of(Get.overlayContext!)
                                  .pop(controller.text.trim());
                            },
                            gradientColors: DialogColorSchemes.info,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    return result;
  }
}
