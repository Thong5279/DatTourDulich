import 'package:flutter/material.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';

/// Reusable Section Header Widget
/// Dùng cho các tiêu đề section như "Tour Nổi Bật", "Tour Mới Nhất"...
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onActionTap;
  final bool showAction;
  final IconData? icon;
  final Color? iconColor;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.actionText = 'Xem tất cả >>',
    this.onActionTap,
    this.showAction = true,
    this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppDimensions.sectionTitlePadding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 24,
                  color: iconColor ?? AppColors.primaryOrange,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: AppTextStyles.sectionTitle(context),
              ),
            ],
          ),
          if (showAction && actionText != null)
            TextButton(
              onPressed: onActionTap,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.transparent,
                overlayColor: AppColors.buttonOverlayColor,
              ),
              child: Text(
                actionText!,
                style: AppTextStyles.viewAllButton,
              ),
            ),
        ],
      ),
    );
  }
}