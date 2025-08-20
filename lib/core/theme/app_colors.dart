// file: lib/core/theme/app_colors.dart
import 'package:flutter/material.dart';

/// Lưu trữ tất cả colors đã được sử dụng trong HomeScreen
class AppColors {
  // Primary colors
  static const Color primaryBlue = Colors.blue;
  static const Color primaryOrange = Colors.orangeAccent;
  static const Color primaryOrange700 =
      Color(0xFFE64A19); // Orange 700 - vừa phải
  static const Color primaryOrange800 =
      Color(0xFFEF6C00); // Orange 800 - hơi đậm
  static const Color primaryOrangeDark =
      Color(0xFFE65100); // Orange 900 - đậm nhất

  // Background colors
  static Color? get homeBackground => Colors.grey[100];
  static const Color cardBackground = Colors.white;
  static const Color transparent = Colors.transparent;

  // Text colors
  static Color? get textSecondary => Colors.grey[600];
  static Color? get textHint => Colors.grey[400];
  static const Color textWhite = Colors.white;
  static Color get textGreen => Colors.green.shade600;
  static const Color textGrey = Colors.grey;

  // Grey scale colors for UI components
  static Color get grey200 => Colors.grey.shade200;
  static Color get grey400 => Colors.grey.shade400;
  static Color get grey500 => Colors.grey.shade500;
  static Color get grey600 => Colors.grey.shade600;
  static Color get grey700 => Colors.grey.shade700;

  // Province avatar colors
  static const Color provinceAvatarBackground = Colors.purple;

  // Tour card colors
  static const Color tourCardPrice = Colors.orange;
  static Color get tourCardSoldBackground => Colors.green.shade50;
  static const Color starRating = Colors.amber;
  static const Color starActive = Colors.amber;

  // Rating colors
  static const Color ratingStarActive = Colors.amber;
  static Color get ratingStarInactive => Colors.grey.shade300;

  // Icon colors
  static Color? get iconSecondary => Colors.grey[600];
  static Color? get iconHint => Colors.grey[400];
  static const Color iconRed = Colors.red;

  // Status colors
  static const Color success = Colors.green;
  static const Color error = Colors.red;
  static const Color warning = Colors.orange;
  static const Color info = Colors.blue;

  // Border colors
  static Color borderLight = Colors.grey.shade300;

  // Payment Status colors - Màu theo enum PaymentStatus
  static const Color pendingDeposit =
      Color(0xFFFF8C00); // 🟠 Dark Orange - Chờ đặt cọc
  static const Color pendingFullPayment =
      Color(0xFFE53E3E); // 🔴 Red Intense - Chờ thanh toán 100%
  static const Color depositPaid =
      Color(0xFF38A169); // 🟢 Green Success - Đã đặt cọc
  static const Color fullyPaid =
      Color(0xFF3182CE); // 🔵 Blue Stable - Đã thanh toán đủ
  static const Color refundRequired =
      Color(0xFFD69E2E); // 🟡 Yellow Caution - Cần hoàn tiền
  static const Color refunded =
      Color(0xFF805AD5); // 🟣 Purple Special - Đã hoàn tiền

  // Button colors
  static const Color buttonOverlayColor = Colors.grey;

  // Avatar colors
  static Color? get avatarBackground => Colors.grey[300];

  // Additional colors for Tour Detail
  static const Color borderColor = Color(0xFFE0E0E0);
  static const Color ratingYellow = Colors.amber;
  static const Color textPrimary = Color(0xFF212121);
  static const Color background = Colors.white;

  // Notification Screen colors
  static const Color notificationScreenBackground =
      Color(0xFFFAFAFA); // Grey[50]
  static const Color notificationUnreadBackground =
      Color(0xFFE3F2FD); // Blue.shade50 - xanh nhạt
  static const Color notificationCardBackground = Colors.white;
  static const Color notificationAppBarBackground = Colors.blue;
  static const Color notificationIconRed = Colors.red;
  static const Color notificationDeletedBackground =
      Color(0xFFF5F5F5); // Grey.shade100 - xám nhạt
  static const Color notificationDeletedText =
      Color(0xFF757575); // Grey.shade600
  static const Color notificationShadow =
      Color(0x2E000000); // Black with 18% opacity
}
