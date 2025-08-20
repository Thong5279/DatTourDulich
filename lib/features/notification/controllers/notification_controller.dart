//file: lib/features/notification/controllers/notification_controller.dart
import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/enums/user_role.dart';

import '../../../data/models/notification_model.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../main/main_controller.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../routes/app_routes.dart';

/// Controller cho màn hình thông báo
///
/// **Chức năng:**
/// - Quản lý danh sách thông báo real-time
/// - Đánh dấu đã đọc/chưa đọc
/// - Xử lý navigation khi click thông báo
/// - Đếm số thông báo chưa đọc
///
/// **Dependencies:** NotificationRepository, MainController
class NotificationController extends GetxController {
  // Dependencies
  final NotificationRepository _notificationRepository;
  final MainController _mainController;

  /// Constructor với dependency injection
  NotificationController({
    required NotificationRepository notificationRepository,
    required MainController mainController,
  })  : _notificationRepository = notificationRepository,
        _mainController = mainController {
    developer.log(
      '🆕 NotificationController CONSTRUCTOR được gọi',
      name: 'NotificationController',
    );
    print('🆕 NotificationController CONSTRUCTOR được gọi');
    
    // QUAN TRỌNG: Khởi tạo streams ngay từ constructor
    // vì GetX onInit() có thể không được gọi
    Future.delayed(Duration.zero, () {
      developer.log(
        '🚀 NotificationController: Khởi tạo từ constructor',
        name: 'NotificationController',
      );
      
      // Setup streams nếu user đã login
      if (_mainController.isLoggedIn.value && 
          _mainController.currentUser.value != null) {
        developer.log(
          '✅ User đã login, khởi tạo notification streams',
          name: 'NotificationController',
        );
        _initializeNotificationStreams();
      }
      
      // Lắng nghe thay đổi login state
      _mainController.isLoggedIn.listen((isLoggedIn) {
        developer.log(
          '🔔 Login state changed to: $isLoggedIn',
          name: 'NotificationController',
        );
        onUserLoginStateChanged();
      });
    });
  }

  // State Management
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxInt unreadCount = 0.obs;
  final RxBool isMarkingAllAsRead = false.obs;
  
  // Theo dõi các thông báo đang pending delete (không bị override bởi stream)
  final Map<String, NotificationModel> _pendingDeleteNotifications = {};
  // Theo dõi các thông báo đã được user click Hoàn tác
  final Set<String> _undoClickedIds = {};
  // Flag để track controller disposed state
  bool _isDisposed = false;

  @override
  void onInit() {
    super.onInit();
    
    developer.log(
      '🎯 NotificationController.onInit() được gọi bởi GetX',
      name: 'NotificationController',
    );
    
    // Nếu onInit được gọi, cũng khởi tạo streams
    // (phòng trường hợp constructor chưa chạy xong)
    if (_mainController.isLoggedIn.value && 
        _mainController.currentUser.value != null) {
      developer.log(
        '✅ onInit: User đã login, khởi tạo streams',
        name: 'NotificationController',
      );
      _initializeNotificationStreams();
    }
  }

  @override
  void onClose() {
    // Set disposed flag trước khi cleanup
    _isDisposed = true;
    
    // Cleanup: Close all reactive streams để tránh memory leaks
    notifications.close();
    unreadCount.close();
    isLoading.close();
    isMarkingAllAsRead.close();

    developer.log(
      'Đã cleanup tất cả streams trong NotificationController',
      name: 'NotificationController',
    );

    super.onClose();
  }

  /// Khởi tạo các stream theo dõi thông báo
  void _initializeNotificationStreams() {
    // Chỉ khởi tạo stream nếu người dùng đã đăng nhập
    if (_mainController.isLoggedIn.value &&
        _mainController.currentUser.value != null) {
      final currentUser = _mainController.currentUser.value;
      if (currentUser == null) {
        developer.log(
          '❌ CurrentUser is null, không thể khởi tạo notification streams',
          name: 'NotificationController',
        );
        if (!_isDisposed) {
          isLoading.value = false;
        }
        return;
      }

      final userId = currentUser.id;
      final userRole = _mainController.currentUserRole.value.displayName;

      developer.log(
        '🚀 Khởi tạo notification streams cho user: $userId (Role: $userRole)',
        name: 'NotificationController',
      );

      // Debug: Log user object details
      developer.log(
        '👤 User details: ${currentUser.toString()}',
        name: 'NotificationController',
      );

      // Stream danh sách thông báo
      _watchNotifications(userId);

      // Stream số lượng thông báo chưa đọc
      _watchUnreadCount(userId);
      
      developer.log(
        '✅ Đã khởi tạo notification streams thành công cho user: $userId',
        name: 'NotificationController',
      );
    } else {
      final isLoggedIn = _mainController.isLoggedIn.value;
      final hasUser = _mainController.currentUser.value != null;
      
      developer.log(
        '❌ User chưa đăng nhập hoặc thiếu thông tin - isLoggedIn: $isLoggedIn, hasUser: $hasUser',
        name: 'NotificationController',
      );
      
      if (!_isDisposed) {
        isLoading.value = false;
      }
    }
  }

  /// Stream theo dõi danh sách thông báo với enhanced error handling
  void _watchNotifications(String userId) {
    developer.log(
      '📡 Bắt đầu watchNotifications cho userId: $userId',
      name: 'NotificationController',
    );

    _notificationRepository
        .getNotificationsForRecipient(userId, limit: 50)
        .listen(
      (notificationList) {
        developer.log(
          '📨 Stream nhận ${notificationList.length} thông báo từ Firebase',
          name: 'NotificationController',
        );

        // Debug: Log first few notifications for troubleshooting
        if (notificationList.isNotEmpty) {
          for (int i = 0; i < (notificationList.length > 3 ? 3 : notificationList.length); i++) {
            final notif = notificationList[i];
            developer.log(
              '📋 Notification $i: ${notif.notifTitle} - ${notif.notifType.displayName} - Read: ${notif.notifIsRead}',
              name: 'NotificationController',
            );
          }
        }

        _updateNotificationsWithPendingDeletes(notificationList);
        
        if (!_isDisposed) {
          isLoading.value = false;
        }

        developer.log(
          '✅ Cập nhật UI với ${notificationList.length} thông báo, ${_pendingDeleteNotifications.length} pending deletes',
          name: 'NotificationController',
        );
      },
      onError: (error) {
        developer.log(
          '❌ LỖI STREAM NOTIFICATIONS: $error\n'
          'UserId: $userId\n'
          'Stack: ${StackTrace.current}',
          name: 'NotificationController',
        );
        
        if (!_isDisposed) {
          isLoading.value = false;
          // Set empty list để UI không bị stuck
          notifications.value = [];
        }

        // TODO: Implement retry logic nếu cần
      },
      cancelOnError: false, // Không cancel stream khi có lỗi
    );
  }

  /// Cập nhật danh sách thông báo với việc preserve pending deletes
  void _updateNotificationsWithPendingDeletes(List<NotificationModel> newList) {
    final updatedList = <NotificationModel>[];
    final processedIds = <String>{};
    
    // Xử lý các thông báo từ Firebase
    for (final notification in newList) {
      final notificationId = notification.notificationId;
      processedIds.add(notificationId);
      
      // Nếu thông báo này đang pending delete, giữ placeholder thay vì thông báo thật
      if (_pendingDeleteNotifications.containsKey(notificationId)) {
        // Tạo placeholder
        updatedList.add(NotificationModel(
          notificationId: notificationId,
          notifTitle: '',
          notifMessage: '',
          notifType: notification.notifType,
          notifCreatedAt: notification.notifCreatedAt,
          notifIsRead: true,
          notifAction: '',
          notifTargetEntityId: '',
          recipientType: notification.recipientType,
          recipientId: notification.recipientId,
          notifTargetEntity: notification.notifTargetEntity,
        ));
      } else {
        // Thông báo bình thường
        updatedList.add(notification);
      }
    }
    
    // Thêm các pending deletes mà không có trong newList (trường hợp đã bị xóa trên server)
    for (final entry in _pendingDeleteNotifications.entries) {
      final notificationId = entry.key;
      final originalNotification = entry.value;
      
      // Nếu không tìm thấy trong newList, vẫn giữ placeholder để user có thể hoàn tác
      if (!processedIds.contains(notificationId)) {
        updatedList.add(NotificationModel(
          notificationId: notificationId,
          notifTitle: '',
          notifMessage: '',
          notifType: originalNotification.notifType,
          notifCreatedAt: originalNotification.notifCreatedAt,
          notifIsRead: true,
          notifAction: '',
          notifTargetEntityId: '',
          recipientType: originalNotification.recipientType,
          recipientId: originalNotification.recipientId,
          notifTargetEntity: originalNotification.notifTargetEntity,
        ));
      }
    }
    
    // Sắp xếp theo thời gian tạo
    updatedList.sort((a, b) => b.notifCreatedAt.compareTo(a.notifCreatedAt));
    
    // Check disposed trước khi update
    if (!_isDisposed) {
      notifications.value = updatedList;
    }
  }

  /// Stream theo dõi số lượng thông báo chưa đọc với enhanced logging
  void _watchUnreadCount(String userId) {
    developer.log(
      '📊 Bắt đầu watchUnreadCount cho userId: $userId',
      name: 'NotificationController',
    );

    _notificationRepository.getUnreadNotificationCount(userId).listen(
      (count) {
        // Check disposed trước khi update
        if (!_isDisposed) {
          final oldCount = unreadCount.value;
          unreadCount.value = count;

          developer.log(
            '🔢 Unread count update: $oldCount → $count cho user: $userId',
            name: 'NotificationController',
          );

          // Log badge update
          if (count > oldCount) {
            developer.log(
              '🔴 Badge tăng: Có thông báo mới! Count: $count',
              name: 'NotificationController',
            );
          }
        }
      },
      onError: (error) {
        developer.log(
          '❌ LỖI STREAM UNREAD COUNT: $error\n'
          'UserId: $userId\n'
          'Stack: ${StackTrace.current}',
          name: 'NotificationController',
        );
        
        // Set count về 0 để tránh UI bị stuck
        if (!_isDisposed) {
          unreadCount.value = 0;
        }
      },
      cancelOnError: false, // Không cancel stream khi có lỗi
    );
  }

  /// Đánh dấu một thông báo là đã đọc
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationRepository.markAsRead(notificationId);

      developer.log(
        'Đã đánh dấu thông báo đã đọc: $notificationId',
        name: 'NotificationController',
      );
    } catch (e) {
      developer.log(
        'Lỗi đánh dấu đã đọc: $e',
        name: 'NotificationController',
      );
    }
  }

  /// Đánh dấu tất cả thông báo là đã đọc
  Future<void> markAllAsRead() async {
    if (!_mainController.isLoggedIn.value ||
        _mainController.currentUser.value == null) {
      return;
    }

    try {
      if (!_isDisposed) {
        isMarkingAllAsRead.value = true;
      }
      final currentUser = _mainController.currentUser.value;
      if (currentUser == null) {
        developer.log(
          'CurrentUser is null, không thể đánh dấu đã đọc',
          name: 'NotificationController',
        );
        return;
      }

      final userId = currentUser.id;

      await _notificationRepository.markAllAsReadForRecipient(userId);

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã đánh dấu tất cả thông báo là đã đọc',
        duration: const Duration(seconds: 2),
      );

      developer.log(
        'Đã đánh dấu tất cả thông báo đã đọc cho user: $userId',
        name: 'NotificationController',
      );
    } catch (e) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể đánh dấu thông báo đã đọc',
      );

      developer.log(
        'Lỗi đánh dấu tất cả đã đọc: $e',
        name: 'NotificationController',
      );
    } finally {
      if (!_isDisposed) {
        isMarkingAllAsRead.value = false;
      }
    }
  }

  /// Xử lý khi click vào một thông báo
  Future<void> onNotificationTap(NotificationModel notification) async {
    try {
      // Debug log notification details
      developer.log(
        'Click notification: ID=${notification.notificationId}, Type=${notification.notifType.value}, TargetEntity=${notification.notifTargetEntity}, TargetID=${notification.notifTargetEntityId}',
        name: 'NotificationController',
      );

      // Xử lý navigation dựa trên role-based logic
      _handleNotificationNavigation(notification);

      developer.log(
        'Hoàn thành xử lý click thông báo: ${notification.notificationId}',
        name: 'NotificationController',
      );
    } catch (e) {
      developer.log(
        'Lỗi xử lý click thông báo: $e',
        name: 'NotificationController',
      );
    }
  }

  /// Xử lý navigation khi click thông báo với role-based logic
  void _handleNotificationNavigation(NotificationModel notification) {
    // Chỉ đánh dấu đã đọc khi thực sự chuẩn bị điều hướng
    if (!notification.notifIsRead) {
      markAsRead(notification.notificationId);
    }
    
    // Ẩn SnackBar hoàn tác nếu còn tồn tại trước khi chuyển route
    if (Get.context != null) {
      ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
    }
    
    // Get current user role
    final userRole = _mainController.currentUserRole.value;
    final notifType = notification.notifType.value;
    
    // Debug detailed notification info
    developer.log(
      '''
📱 NOTIFICATION NAVIGATION DEBUG:
   Role: ${userRole.displayName}
   Type: $notifType
   Title: ${notification.notifTitle}
   Message: ${notification.notifMessage}
   TargetEntity: ${notification.notifTargetEntity}
   TargetEntityId: ${notification.notifTargetEntityId}
   Action: ${notification.notifAction}
      ''',
      name: 'NotificationController'
    );
    
    // Role-specific navigation
    switch (userRole) {
      case UserRole.admin:
        _handleAdminNotification(notification);
        break;
      case UserRole.guide:
        _handleTourGuideNotification(notification);
        break;
      case UserRole.customer:
        _handleCustomerNotification(notification);
        break;
      default:
        // Guest - redirect to login
        developer.log('Guest user clicked notification - redirect to login', 
                     name: 'NotificationController');
        Get.toNamed(AppRoutes.LOGIN);
    }
  }

  /// Admin-specific notification navigation
  void _handleAdminNotification(NotificationModel notification) {
    final notifType = notification.notifType.value;
    final targetEntityId = notification.notifTargetEntityId;
    
    developer.log(
      'Admin navigation for type: $notifType, targetId: $targetEntityId',
      name: 'NotificationController'
    );
    
    // 🎯 UNIVERSAL BOOKING RULE: Nếu có booking ID, luôn đi đến detail trước
    if (targetEntityId.isNotEmpty && 
        (notification.notifTargetEntity?.toLowerCase() == 'booking' ||
         targetEntityId.contains('BOOK') ||
         RegExp(r'^\d{6}-\d{6}-[A-Z0-9]+$').hasMatch(targetEntityId))) {
      developer.log(
        '🎯 UNIVERSAL: Detected booking ID pattern: $targetEntityId - đi thẳng detail',
        name: 'NotificationController'
      );
      Get.toNamed(
        AppRoutes.ADMIN_BOOKING_DETAIL,
        arguments: targetEntityId,
      );
      return; // Exit early
    }
    
    switch (notifType) {
      case 'admin_warning':
        // Admin warnings có thể có booking specific - ưu tiên đi detail nếu có ID
        if (targetEntityId.isNotEmpty) {
          developer.log(
            '⚠️ Admin warning với booking ID: $targetEntityId - đi đến detail',
            name: 'NotificationController'
          );
          Get.toNamed(
            AppRoutes.ADMIN_BOOKING_DETAIL,
            arguments: targetEntityId,
          );
        } else {
          developer.log(
            '⚠️ Admin warning không có booking ID - đi đến management',
            name: 'NotificationController'
          );
          Get.toNamed(AppRoutes.ADMIN_BOOKING_MANAGEMENT);
        }
        break;
        
      case 'system_alert':
        // Stay on dashboard for system alerts
        Get.toNamed(AppRoutes.ADMIN_DASHBOARD);
        break;
        
      case 'booking_confirmation':
      case 'booking_cancelled':
      case 'payment_reminder':
      case 'payment_completed':
      case 'payment_confirmation':
      case 'payment_received':
      case 'deposit_payment':
      case 'full_payment':
        // Tất cả booking-related notifications đều đi đến detail nếu có ID
        if (targetEntityId.isNotEmpty) {
          developer.log(
            '✅ Admin: Navigating to booking detail with ID: $targetEntityId',
            name: 'NotificationController'
          );
          Get.toNamed(
            AppRoutes.ADMIN_BOOKING_DETAIL,
            arguments: targetEntityId,
          );
        } else {
          developer.log(
            '⚠️ Admin: No target ID for type $notifType, navigating to booking management',
            name: 'NotificationController'
          );
          Get.toNamed(AppRoutes.ADMIN_BOOKING_MANAGEMENT);
        }
        break;
        
      case 'tour_guide_assignment':
        // Tour guide assignments go to tour management
        Get.toNamed(AppRoutes.ADMIN_TOUR_LIST);
        break;
        
      default:
        // Smart fallback: Nếu targetEntity là booking thì ưu tiên đi detail
        if (notification.notifTargetEntity?.toLowerCase() == 'booking' && 
            targetEntityId.isNotEmpty) {
          developer.log(
            '🔄 Admin fallback: Booking entity detected, navigating to detail: $targetEntityId',
            name: 'NotificationController'
          );
          Get.toNamed(
            AppRoutes.ADMIN_BOOKING_DETAIL,
            arguments: targetEntityId,
          );
        } else {
          developer.log(
            '🔄 Admin fallback: Using entity navigation for type: $notifType',
            name: 'NotificationController'
          );
          // Enhanced default handling for admin
          _navigateToEntityForAdmin(notification);
        }
    }
  }

  /// Tour Guide-specific notification navigation
  void _handleTourGuideNotification(NotificationModel notification) {
    final notifType = notification.notifType.value;
    
    developer.log(
      'Tour Guide navigation for type: $notifType',
      name: 'NotificationController'
    );
    
    switch (notifType) {
      case 'tour_guide_assignment':
        // Navigate to assigned trips
        Get.toNamed(AppRoutes.TOUR_GUIDE_ASSIGNED_TRIPS);
        break;
      case 'trip_reminder':
        // Navigate to trip detail for check-in
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.TOUR_GUIDE_TOURIST_VIEW,
            arguments: notification.notifTargetEntityId
          );
        } else {
          Get.toNamed(AppRoutes.TOUR_GUIDE_DASHBOARD);
        }
        break;
      default:
        // Default to dashboard
        Get.toNamed(AppRoutes.TOUR_GUIDE_DASHBOARD);
    }
  }

  /// Customer-specific notification navigation (existing logic)
  void _handleCustomerNotification(NotificationModel notification) {
    final notifType = notification.notifType.value;
    
    developer.log(
      'Customer navigation for type: $notifType',
      name: 'NotificationController'
    );
    
    switch (notifType) {
      case 'booking_confirmation':
      case 'booking_cancelled':
        // Navigate đến booking detail
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.BOOKING_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        } else {
          Get.toNamed(AppRoutes.BOOKING_HISTORY);
        }
        break;

      case 'payment_reminder':
        // Navigate đến trang thanh toán
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.DEPOSIT_PAYMENT,
            arguments: notification.notifTargetEntityId,
          );
        }
        break;

      case 'tour_reminder':
        // Navigate đến chi tiết booking để xem thông tin chuyến đi
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.BOOKING_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        }
        break;

      case 'review_reminder':
        // Navigate đến trang tạo review
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.BOOKING_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        }
        break;

      case 'promotion':
        // Navigate đến chi tiết khuyến mãi
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.PROMOTION_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        } else {
          Get.toNamed(AppRoutes.PROMOTIONS);
        }
        break;

      default:
        // Fallback: Xử lý theo action cũ nếu có
        _handleLegacyNotificationAction(notification);
        break;
    }
  }

  /// Navigate to entity for Admin context với enhanced logic
  void _navigateToEntityForAdmin(NotificationModel notification) {
    final targetEntityId = notification.notifTargetEntityId;
    final entityType = notification.notifTargetEntity?.toLowerCase() ?? '';
    
    developer.log(
      'Admin entity navigation - entityType: $entityType, targetId: $targetEntityId',
      name: 'NotificationController'
    );
    
    // Ưu tiên đi đến detail page nếu có targetEntityId
    if (targetEntityId.isNotEmpty) {
      switch (entityType) {
        case 'booking':
          // Booking → Booking Detail
          developer.log('Navigating to Admin Booking Detail', name: 'NotificationController');
          Get.toNamed(
            AppRoutes.ADMIN_BOOKING_DETAIL,
            arguments: targetEntityId,
          );
          break;
        case 'tour':
          // Tour → Tour Management (có thể thêm tour detail sau)
          Get.toNamed(AppRoutes.ADMIN_TOUR_LIST);
          break;
        case 'trip':
          // Trip → Trip Management  
          Get.toNamed(AppRoutes.ADMIN_TRIP_LIST);
          break;
        default:
          // Unknown entity → Default to booking management (safest bet)
          developer.log(
            'Unknown entity type: $entityType, defaulting to booking management',
            name: 'NotificationController'
          );
          Get.toNamed(AppRoutes.ADMIN_BOOKING_MANAGEMENT);
      }
    } else {
      // Không có targetEntityId → Default to dashboard
      developer.log(
        'No target entity ID, navigating to dashboard',
        name: 'NotificationController'
      );
      Get.toNamed(AppRoutes.ADMIN_DASHBOARD);
    }
  }

  /// Xử lý navigation theo action cũ (backward compatibility)
  void _handleLegacyNotificationAction(NotificationModel notification) {
    // Ẩn SnackBar hoàn tác nếu còn tồn tại trước khi chuyển route
    if (Get.context != null) {
      ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar();
    }
    switch (notification.notifAction) {
      case 'view_booking':
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.BOOKING_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        } else {
          Get.toNamed(AppRoutes.BOOKING_HISTORY);
        }
        break;

      case 'view_tour':
        if (notification.notifTargetEntityId.isNotEmpty) {
          Get.toNamed(
            AppRoutes.TOUR_DETAIL,
            arguments: notification.notifTargetEntityId,
          );
        }
        break;

      default:
        developer.log(
          'Không có action cụ thể cho notification: ${notification.notifAction}',
          name: 'NotificationController',
        );
        break;
    }
  }

  /// Xóa một thông báo (chỉ dùng từ notification_screen sau timeout)
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationRepository.deleteNotification(notificationId);

      developer.log(
        'Đã xóa thông báo: $notificationId',
        name: 'NotificationController',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa thông báo: $e',
        name: 'NotificationController',
      );
      rethrow;
    }
  }

  /// Lấy màu sắc cho thông báo dựa trên type
  String getNotificationColor(NotificationModel notification) {
    return notification.notifType.colorHex;
  }

  /// Refresh danh sách thông báo
  Future<void> refreshNotifications() async {
    if (_mainController.isLoggedIn.value &&
        _mainController.currentUser.value != null) {
      if (!_isDisposed) {
        isLoading.value = true;
      }
      // Stream sẽ tự động refresh
      await Future.delayed(const Duration(milliseconds: 500));
      if (!_isDisposed) {
        isLoading.value = false;
      }
    }
  }

  /// Hàm xóa thông báo với tính năng hoàn tác (Hybrid approach - Final version)
  void deleteNotificationWithUndo(NotificationModel notification) {
    final notificationId = notification.notificationId;
    
    // Bỏ qua nếu đang trong quá trình xóa
    if (_pendingDeleteNotifications.containsKey(notificationId)) {
      developer.log(
        'Thông báo $notificationId đang trong quá trình xóa',
        name: 'NotificationController',
      );
      return;
    }
    
    // Bước 1: Cập nhật UI (Optimistic UI)
    _pendingDeleteNotifications[notificationId] = notification;
    
    // Update trực tiếp placeholder vào index
    final index = notifications.indexWhere((n) => n.notificationId == notificationId);
    if (index >= 0) {
      notifications[index] = NotificationModel(
        notificationId: notificationId,
        notifTitle: '',
        notifMessage: '',
        notifType: notification.notifType,
        notifCreatedAt: notification.notifCreatedAt,
        notifIsRead: true,
        notifAction: '',
        notifTargetEntityId: '',
        recipientType: notification.recipientType,
        recipientId: notification.recipientId,
        notifTargetEntity: notification.notifTargetEntity,
      );
    }
    
    developer.log(
      'Đánh dấu pending delete: $notificationId',
      name: 'NotificationController',
    );
    
    // Bước 2: Hiển thị Snackbar với logic callback hoàn chỉnh
    Get.snackbar(
      'Đã xóa thông báo',
      notification.notifTitle.isEmpty ? 'Thông báo' : notification.notifTitle,
      duration: const Duration(seconds: 5), // Giảm thời gian từ 10s xuống 5s
      backgroundColor: AppColors.primaryOrange,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      snackPosition: SnackPosition.BOTTOM,
      isDismissible: true,
      forwardAnimationCurve: Curves.easeOutBack,
      reverseAnimationCurve: Curves.easeInBack,
      animationDuration: const Duration(milliseconds: 300),
      mainButton: TextButton(
        onPressed: () => _undoDelete(notification),
        style: TextButton.styleFrom(
          backgroundColor: Colors.white.withOpacity(0.2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const Text(
          'HOÀN TÁC',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
      snackbarStatus: (status) {
        developer.log(
          'Snackbar status: $status cho notification: $notificationId',
          name: 'NotificationController',
        );
        
        if (status == SnackbarStatus.CLOSED) {
          // Khi snackbar đóng, kiểm tra xem có phải do người dùng đã hoàn tác không
          if (!_undoClickedIds.contains(notificationId)) {
            // Nếu không phải hoàn tác, commit xóa vĩnh viễn
            _commitDelete(notificationId).catchError((e) {
              developer.log(
                'Lỗi khi commit delete: $e',
                name: 'NotificationController',
              );
            });
          }
          // Xóa khỏi danh sách theo dõi hoàn tác
          _undoClickedIds.remove(notificationId);
        }
      },
    );
  }
  
  /// Helper: Hoàn tác xóa thông báo
  void _undoDelete(NotificationModel notification) {
    final notificationId = notification.notificationId;
    
    // Thêm ID vào danh sách đã hoàn tác (quan trọng: phải làm trước)
    _undoClickedIds.add(notificationId);
    
    // Xóa khỏi pending delete
    _pendingDeleteNotifications.remove(notificationId);
    
    // Khôi phục trực tiếp vào index
    final index = notifications.indexWhere((n) => n.notificationId == notificationId);
    if (index >= 0) {
      notifications[index] = notification; // khôi phục original
    }
    
    // Đóng snackbar
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    
    developer.log(
      'Đã hoàn tác xóa: $notificationId',
      name: 'NotificationController',
    );
  }
  
  /// Helper: Commit xóa vĩnh viễn
  Future<void> _commitDelete(String notificationId) async {
    // Vẫn kiểm tra để đảm bảo an toàn
    if (!_pendingDeleteNotifications.containsKey(notificationId)) {
      developer.log(
        'Thông báo $notificationId không trong pending delete',
        name: 'NotificationController',
      );
      return;
    }
    
    try {
      // Xóa trên Firebase
      await _notificationRepository.deleteNotification(notificationId);
      
      // Sau khi xóa thành công trên DB, mới xóa khỏi danh sách tạm
      _pendingDeleteNotifications.remove(notificationId);
      
      // Chỉ cần remove khỏi list
      notifications.removeWhere((n) => n.notificationId == notificationId);
      
      developer.log(
        'Đã xóa vĩnh viễn: $notificationId',
        name: 'NotificationController',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa thông báo $notificationId: $e',
        name: 'NotificationController',
      );
      
      // Nếu lỗi, khôi phục lại thông báo trên UI
      final originalNotification = _pendingDeleteNotifications[notificationId];
      if (originalNotification != null) {
        _undoDelete(originalNotification);
      }
      
      // Hiển thị thông báo lỗi sử dụng SnackbarHelper
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xóa thông báo. Vui lòng thử lại.',
      );
    }
  }

  /// Commit tất cả pending deletes khi user rời màn hình
  Future<void> commitAllPendingDeletes() async {
    final pendingIds = List<String>.from(_pendingDeleteNotifications.keys);
    
    if (pendingIds.isEmpty) return;
    
    developer.log(
      'Commit ${pendingIds.length} pending deletes do rời màn hình',
      name: 'NotificationController',
    );
    
    // Commit từng pending delete mà không hiển thị lỗi
    for (final notificationId in pendingIds) {
      try {
        // Xóa trên Firebase
        await _notificationRepository.deleteNotification(notificationId);
        
        // Xóa khỏi tracking
        _pendingDeleteNotifications.remove(notificationId);
        _undoClickedIds.remove(notificationId);
        
        // Xóa khỏi list UI
        notifications.removeWhere((n) => n.notificationId == notificationId);
        
        developer.log(
          'Đã commit pending delete khi rời màn hình: $notificationId',
          name: 'NotificationController',
        );
      } catch (e) {
        // Chỉ log lỗi, không hiển thị thông báo khi user đã rời màn hình
        developer.log(
          'Lỗi commit pending delete $notificationId khi rời màn hình: $e',
          name: 'NotificationController',
        );
        
        // Vẫn xóa khỏi tracking để tránh lỗi
        _pendingDeleteNotifications.remove(notificationId);
        _undoClickedIds.remove(notificationId);
      }
    }
  }
  
  /// Lắng nghe thay đổi đăng nhập với enhanced debugging
  void onUserLoginStateChanged() {
    final isLoggedIn = _mainController.isLoggedIn.value;
    final currentUser = _mainController.currentUser.value;
    
    developer.log(
      '🔄 Login state changed - isLoggedIn: $isLoggedIn, hasUser: ${currentUser != null}',
      name: 'NotificationController',
    );

    if (isLoggedIn && currentUser != null) {
      // User vừa đăng nhập, khởi tạo streams
      developer.log(
        '🟢 User đăng nhập: ${currentUser.id} - khởi tạo notification streams',
        name: 'NotificationController',
      );
      _initializeNotificationStreams();
    } else {
      // User đăng xuất, clear data
      developer.log(
        '🔴 User đăng xuất hoặc không có thông tin - clear notification data',
        name: 'NotificationController',
      );
      
      notifications.clear();
      if (!_isDisposed) {
        unreadCount.value = 0;
        isLoading.value = false;
      }
      _pendingDeleteNotifications.clear();
      _undoClickedIds.clear();
    }
  }
}
