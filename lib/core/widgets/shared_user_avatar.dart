import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_colors.dart';
import '../../features/main/main_controller.dart';
import '../../routes/app_routes.dart';

/// SharedUserAvatar - Widget reusable cho user avatar
///
/// **Chức năng:**
/// - Hiển thị avatar từ BaseUserModel interface
/// - Fallback icon khi không có avatar
/// - Navigate đến Profile khi click
/// - Customizable size và border
///
/// **Sử dụng:**
/// - AdminDashboard, TourGuideDashboard, HomeScreen
/// - Support cho tất cả user types (Customer, TourGuide, Admin)
class SharedUserAvatar extends StatelessWidget {
  final double radius;
  final bool showBorder;
  final Color? borderColor;
  final VoidCallback? onTap;
  
  const SharedUserAvatar({
    super.key,
    this.radius = 24,
    this.showBorder = true,
    this.borderColor,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    final mainController = Get.find<MainController>();
    
    return Obx(() {
      final user = mainController.currentUser.value;
      final avatarUrl = user?.avatarUrl;
      
      return GestureDetector(
        onTap: onTap ?? () {
          // Default navigation to profile
          Get.toNamed(AppRoutes.PROFILE);
        },
        child: Container(
          decoration: showBorder
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor ?? Colors.white.withOpacity(0.3),
                    width: 2,
                  ),
                )
              : null,
          child: CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.avatarBackground,
            backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            onBackgroundImageError: avatarUrl != null && avatarUrl.isNotEmpty
                ? (error, stackTrace) {
                    // Log lỗi nhưng không crash UI
                    print('Avatar loading error: $error');
                  }
                : null,
            child: avatarUrl == null || avatarUrl.isEmpty
                ? Icon(
                    Icons.person,
                    size: radius * 0.8,
                    color: Colors.white.withOpacity(0.7),
                  )
                : null,
          ),
        ),
      );
    });
  }
}