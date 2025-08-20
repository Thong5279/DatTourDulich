import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Modern Dialog System - Tái sử dụng các giao diện dialog đẹp và hiện đại
class ModernDialog {
  /// Dialog 2 bước với giao diện hiện đại
  /// Trả về true nếu người dùng đồng ý cả 2 bước, false nếu hủy bỏ
  static Future<bool> showTwoStepDialog({
    required ModernDialogConfig step1Config,
    required ModernDialogConfig step2Config,
  }) async {
    // Bước 1
    final step1Result = await Get.dialog<bool>(
      _buildModernDialog(step1Config),
      barrierDismissible: false,
    );

    if (step1Result != true) {
      return false;
    }

    // Bước 2
    final step2Result = await Get.dialog<bool>(
      _buildModernDialog(step2Config),
      barrierDismissible: false,
    );

    return step2Result == true;
  }

  /// Dialog đơn bước với giao diện hiện đại
  static Future<bool> showSingleDialog({
    required ModernDialogConfig config,
  }) async {
    final result = await Get.dialog<bool>(
      _buildModernDialog(config),
      barrierDismissible: config.barrierDismissible,
    );

    return result == true;
  }

  /// Build dialog với cấu hình hiện đại
  static Widget _buildModernDialog(ModernDialogConfig config) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      elevation: 16,
      child: Container(
        constraints: BoxConstraints(maxWidth: config.maxWidth),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header với gradient
              _buildHeader(config),

              // Content area
              Padding(
                padding: EdgeInsets.all(config.contentPadding ?? 24),
                child: Column(
                  children: [
                    // Content widgets
                    ...config.contentWidgets,

                    const SizedBox(height: 24),

                    // Buttons
                    _buildButtons(config),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build header với gradient
  static Widget _buildHeader(ModernDialogConfig config) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: config.headerGradientColors,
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
            child: Icon(
              config.headerIcon,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            config.title,
            style: const TextStyle(
              fontSize: 18, // Giảm từ 22 xuống 18
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Build buttons area
  static Widget _buildButtons(ModernDialogConfig config) {
    if (config.buttons.length == 1) {
      // Single button
      return Center(
        child: SizedBox(
          width: 140,
          child: config.buttons.first,
        ),
      );
    } else {
      // Multiple buttons in row
      return Row(
        children: config.buttons
            .map((button) => Expanded(child: button))
            .expand((widget) sync* {
          yield widget;
          if (widget != config.buttons.last) {
            yield const SizedBox(width: 12);
          }
        }).toList(),
      );
    }
  }

  /// Create standard info box widget
  static Widget createInfoBox({
    required String title,
    required String message,
    required IconData icon,
    required Color color,
    Color? backgroundColor,
    Color? borderColor,
    List<Color>? gradientColors,
    double? titleFontSize,
    double? messageFontSize,
    double? padding,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding ?? 18),
      decoration: BoxDecoration(
        color: backgroundColor,
        gradient: gradientColors != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              )
            : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: titleFontSize ?? 16,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              fontSize: messageFontSize ?? 15,
              color: Colors.grey.shade700,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  /// Create highlighted box với icon centered
  static Widget createHighlightBox({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    List<Color>? gradientColors,
    Color? borderColor,
    double? titleFontSize,
    double? valueFontSize,
    double? padding,
    double? iconSize,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding ?? 20),
      decoration: BoxDecoration(
        gradient: gradientColors != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              )
            : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? iconColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: iconColor,
            size: iconSize ?? 40,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: titleFontSize ?? 14,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: valueFontSize ?? 26,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Create warning box với icon và styling đặc biệt
  static Widget createWarningBox({
    required String title,
    required String message,
    List<Color>? gradientColors,
    Color iconColor = Colors.red,
    IconData icon = Icons.error_outline,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradientColors != null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              )
            : LinearGradient(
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
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: iconColor.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: iconColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Create standard button với gradient
  static Widget createGradientButton({
    required String text,
    required VoidCallback onPressed,
    required List<Color> gradientColors,
    Color textColor = Colors.white,
    FontWeight fontWeight = FontWeight.bold,
    double fontSize = 15,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: textColor,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: fontWeight,
          ),
        ),
      ),
    );
  }

  /// Create standard outline button
  static Widget createOutlineButton({
    required String text,
    required VoidCallback onPressed,
    Color borderColor = Colors.grey,
    Color textColor = Colors.grey,
    FontWeight fontWeight = FontWeight.w600,
    double fontSize = 15,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: textColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14),
        elevation: 1,
        side: BorderSide(
          color: borderColor,
          width: 1.5,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
    );
  }
}

/// Configuration class cho Modern Dialog
class ModernDialogConfig {
  final String title;
  final IconData headerIcon;
  final List<Color> headerGradientColors;
  final List<Widget> contentWidgets;
  final List<Widget> buttons;
  final double maxWidth;
  final bool barrierDismissible;
  final double? contentPadding;

  const ModernDialogConfig({
    required this.title,
    required this.headerIcon,
    required this.headerGradientColors,
    required this.contentWidgets,
    required this.buttons,
    this.maxWidth = 420,
    this.barrierDismissible = false,
    this.contentPadding,
  });
}

/// Predefined color schemes cho các loại dialog khác nhau
class DialogColorSchemes {
  // Warning/Orange scheme
  static const List<Color> warning = [
    Color(0xFFFF8C00), // Orange 500
    Color(0xFFFF7A00), // Orange 600
  ];

  // Success/Green scheme
  static const List<Color> success = [
    Color(0xFF38A169), // Green 500
    Color(0xFF2F855A), // Green 600
  ];

  // Info/Blue scheme
  static const List<Color> info = [
    Color(0xFF3182CE), // Blue 600
    Color(0xFF2B77CB), // Blue 700
  ];

  // Error/Red scheme
  static const List<Color> error = [
    Color(0xFFE53E3E), // Red 500
    Color(0xFFC53030), // Red 600
  ];

  // Purple scheme
  static const List<Color> purple = [
    Color(0xFF805AD5), // Purple 500
    Color(0xFF6B46C1), // Purple 600
  ];

  // Gradient backgrounds cho content
  static const List<Color> warningBackground = [
    Color(0xFFFFF5F5), // Red 50
    Color(0xFFFEF2F2), // Pink 50
  ];

  static const List<Color> successBackground = [
    Color(0xFFF0FFF4), // Green 50
    Color(0xFFE6FFFA), // Green 100
  ];

  static const List<Color> infoBackground = [
    Color(0xFFEBF8FF), // Blue 50
    Color(0xFFE6F3FF), // Blue 100
  ];
}
