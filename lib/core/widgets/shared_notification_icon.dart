import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../theme/app_colors.dart';
import '../../features/notification/controllers/notification_controller.dart';
import '../../routes/app_routes.dart';

/// SharedNotificationIcon - Widget reusable cho notification icon với badge
///
/// **Chức năng:**
/// - Hiển thị notification icon với badge count
/// - Auto-detect NotificationController registration
/// - Fallback icon nếu controller chưa sẵn sàng
/// - Navigate đến NotificationScreen khi click
///
/// **Sử dụng:**
/// - AdminDashboard, TourGuideDashboard, HomeScreen
/// - Customizable icon size và color
class SharedNotificationIcon extends StatelessWidget {
  final double iconSize;
  final Color? iconColor;
  final String? tooltip;
  
  const SharedNotificationIcon({
    super.key,
    this.iconSize = 28,
    this.iconColor,
    this.tooltip = 'Thông báo',
  });
  
  @override
  Widget build(BuildContext context) {
    // Check if NotificationController is registered
    if (!Get.isRegistered<NotificationController>()) {
      developer.log(
        '⚠️ NotificationController not registered - showing fallback icon',
        name: 'SharedNotificationIcon'
      );
      
      // Fallback icon without badge
      return IconButton(
        icon: Icon(
          Icons.notifications_outlined,
          size: iconSize,
          color: iconColor ?? Colors.white,
        ),
        onPressed: () {
          developer.log(
            'Fallback notification icon clicked - navigating to notifications',
            name: 'SharedNotificationIcon'
          );
          Get.toNamed(AppRoutes.NOTIFICATIONS);
        },
        tooltip: tooltip,
      );
    }
    
    return Obx(() {
      try {
        final controller = Get.find<NotificationController>();
        final unreadCount = controller.unreadCount.value;
        
        developer.log(
          'SharedNotificationIcon: unreadCount = $unreadCount',
          name: 'SharedNotificationIcon'
        );
        
        return IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.notifications_outlined,
                size: iconSize,
                color: iconColor ?? Colors.white,
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () {
            developer.log(
              'SharedNotificationIcon clicked - navigating to notifications',
              name: 'SharedNotificationIcon'
            );
            Get.toNamed(AppRoutes.NOTIFICATIONS);
          },
          tooltip: tooltip,
        );
      } catch (e) {
        developer.log(
          '❌ Error in SharedNotificationIcon: $e',
          name: 'SharedNotificationIcon'
        );
        
        // Error fallback - basic icon
        return IconButton(
          icon: Icon(
            Icons.notifications_outlined,
            size: iconSize,
            color: iconColor ?? Colors.white,
          ),
          onPressed: () => Get.toNamed(AppRoutes.NOTIFICATIONS),
          tooltip: '$tooltip (Debug)',
        );
      }
    });
  }
}