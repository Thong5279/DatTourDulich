import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Helper class để hiển thị thông báo chuẩn hóa trong toàn bộ ứng dụng
/// Đảm bảo tính nhất quán về màu sắc, icon và style
class SnackbarHelper {
  /// Thông báo thành công (màu xanh lá)
  static void showSuccess({
    required String title,
    required String message,
    Duration? duration,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.green.shade100,
      colorText: Colors.green.shade900,
      icon: const Icon(Icons.check_circle, color: Colors.green),
      duration: duration ?? const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo lỗi (màu đỏ)
  static void showError({
    required String title,
    required String message,
    Duration? duration,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.red.shade100,
      colorText: Colors.red.shade900,
      icon: const Icon(Icons.error, color: Colors.red),
      duration: duration ?? const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo cảnh báo (màu cam)
  static void showWarning({
    required String title,
    required String message,
    Duration? duration,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.orange.shade100,
      colorText: Colors.orange.shade900,
      icon: const Icon(Icons.warning, color: Colors.orange),
      duration: duration ?? const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo thông tin (màu xanh dương)
  static void showInfo({
    required String title,
    required String message,
    Duration? duration,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.blue.shade100,
      colorText: Colors.blue.shade900,
      icon: const Icon(Icons.info, color: Colors.blue),
      duration: duration ?? const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo sao chép (màu xanh lá nhạt)
  static void showCopySuccess({
    required String label,
    required String value,
    Duration? duration,
  }) {
    Get.snackbar(
      'Đã sao chép',
      '$label $value',
      backgroundColor: Colors.green.shade400.withOpacity(1),
      colorText: Colors.white,
      icon: Icon(Icons.check_circle_outline, color: Colors.green.shade700),
      duration: duration ?? const Duration(seconds: 1),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo đang phát triển (màu xám)
  static void showDevelopmentMessage({
    String title = 'Thông báo',
    String message = 'Tính năng đang phát triển',
    Duration? duration,
  }) {
    Get.snackbar(
      title,
      message,
      backgroundColor: Colors.grey.shade200,
      colorText: Colors.grey.shade800,
      icon: const Icon(Icons.construction, color: Colors.grey),
      duration: duration ?? const Duration(seconds: 2),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }

  /// Thông báo số tiền được sao chép (tùy chỉnh đặc biệt)
  static void showAmountCopySuccess({
    required int amount,
    Duration? duration,
  }) {
    Get.snackbar(
      'Đã sao chép số tiền',
      'Số tiền thuần: $amount \n(không có dấu chấm)',
      backgroundColor: Colors.green.shade100,
      colorText: Colors.green.shade900,
      icon: Icon(Icons.check_circle_outline, color: Colors.green.shade700),
      duration: duration ?? const Duration(seconds: 3),
      margin: const EdgeInsets.all(16),
      snackPosition: SnackPosition.TOP,
      borderRadius: 12,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
    );
  }
}
