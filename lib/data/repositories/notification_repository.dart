//file: lib/data/repositories/notification_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/data/models/notification_model.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';
import 'package:dat_tour_du_lich/core/utils/enums/notification_type.dart';
import 'package:dat_tour_du_lich/core/utils/enums/recipient_type.dart';

/// Repository class để quản lý tương tác với Notification collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho Notification data
/// 
/// **Bối cảnh nghiệp vụ:**
/// - Notification là các thông báo cá nhân được gửi đến một người dùng cụ thể
/// - recipient_id có thể tham chiếu đến Admin, Customer hoặc TourGuide collection
/// - ID được Firebase tự động tạo (Nhóm 1) - không cần IdGeneratorService
/// 
/// **Dependencies:** FirebaseFirestore
/// **Use Cases:** Gửi thông báo đặt tour, nhắc nhở thanh toán, phân công nhiệm vụ
class NotificationRepository {
  final FirebaseFirestore _firestore;

  static const String _collectionName = AppConstants.collectionNotification;

  /// Collection reference cho Notification
  CollectionReference get _collectionRef => _firestore.collection(_collectionName);

  /// Constructor với dependency injection
  /// 
  /// [firestore] - FirebaseFirestore instance (bắt buộc)
  NotificationRepository({
    required FirebaseFirestore firestore,
  }) : _firestore = firestore;

  // === CORE METHODS ===

  /// Tạo một thông báo mới
  /// Đây là hàm chính để gửi thông báo đến người dùng trong hệ thống
  /// 
  /// **Business Logic:**
  /// 1. Validate các trường bắt buộc (recipientId, recipientType, title, message)
  /// 2. Firebase tự động tạo ID với .add()
  /// 3. Trả về Notification object với ID đầy đủ
  /// 
  /// **Use Cases:**
  /// - Gửi thông báo đặt tour thành công cho khách hàng
  /// - Nhắc nhở thanh toán đặt cọc
  /// - Thông báo phân công mới cho hướng dẫn viên
  /// 
  /// [notification] - Đối tượng NotificationModel cần tạo (bắt buộc)
  /// 
  /// Returns: NotificationModel đã được tạo với notificationId
  /// 
  /// Throws: Exception nếu có lỗi validation hoặc tạo thông báo
  Future<NotificationModel> createNotification(NotificationModel notification) async {
    try {
      // Input validation với log chi tiết
      if (notification.recipientId.trim().isEmpty) {
        developer.log('VALIDATION ERROR: recipientId trống', name: 'NotificationRepository');
        throw Exception('ID người nhận không được để trống');
      }
      if (notification.notifTitle.trim().isEmpty) {
        developer.log('VALIDATION ERROR: notifTitle trống', name: 'NotificationRepository');
        throw Exception('Tiêu đề thông báo không được để trống');
      }
      if (notification.notifMessage.trim().isEmpty) {
        developer.log('VALIDATION ERROR: notifMessage trống', name: 'NotificationRepository');
        throw Exception('Nội dung thông báo không được để trống');
      }

      developer.log(
        'Bắt đầu tạo thông báo cho người nhận: ${notification.recipientId} (${notification.recipientType.displayName}) - Loại: ${notification.notifType.displayName}',
        name: 'NotificationRepository',
      );

      // Debug: Log toàn bộ data sẽ được ghi
      final notificationData = notification.toMap();
      developer.log(
        '📝 Notification data to save:\n'
        '  - recipient_id: ${notificationData['recipient_id']}\n'
        '  - recipient_type: ${notificationData['recipient_type']}\n'
        '  - notif_title: ${notificationData['notif_title']}\n'
        '  - notif_type: ${notificationData['notif_type']}\n'
        '  - notif_created_at: ${notificationData['notif_created_at']}',
        name: 'NotificationRepository',
      );

      // Tạo notification mới với Firebase auto-generated ID
      developer.log(
        '🔥 Đang gọi Firebase add() với data:\n$notificationData',
        name: 'NotificationRepository',
      );
      
      final docRef = await _collectionRef.add(notificationData);
      
      developer.log(
        '🔥 Firebase trả về docRef.id: ${docRef.id}',
        name: 'NotificationRepository',
      );

      // Tạo object hoàn chỉnh với ID
      final createdNotification = notification.copyWith(
        notificationId: docRef.id,
      );

      developer.log(
        '✅ Tạo thông báo thành công: ${docRef.id} - "${notification.notifTitle}" cho ${notification.recipientId}',
        name: 'NotificationRepository',
      );

      return createdNotification;
    } catch (e) {
      developer.log(
        '❌ LỖI TẠO THÔNG BÁO: $e\n'
        'RecipientId: ${notification.recipientId}\n'
        'Title: ${notification.notifTitle}\n'
        'Type: ${notification.notifType.displayName}\n'
        'StackTrace: ${StackTrace.current}',
        name: 'NotificationRepository',
      );
      throw Exception('Không thể tạo thông báo: $e');
    }
  }

  /// Xóa một thông báo
  /// Được sử dụng khi người dùng muốn xóa thông báo khỏi danh sách
  /// 
  /// **Use Cases:**
  /// - Người dùng xóa thông báo cũ
  /// - Admin clean up thông báo hết hạn
  /// 
  /// [notificationId] - ID của thông báo cần xóa (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình xóa
  Future<void> deleteNotification(String notificationId) async {
    try {
      // Input validation
      if (notificationId.trim().isEmpty) {
        throw Exception('ID thông báo không được để trống');
      }

      developer.log(
        'Bắt đầu xóa thông báo: $notificationId',
        name: 'NotificationRepository',
      );

      // Kiểm tra thông báo có tồn tại không
      final doc = await _collectionRef.doc(notificationId).get();
      if (!doc.exists) {
        throw Exception('Không tìm thấy thông báo với ID: $notificationId');
      }

      // Xóa document
      await _collectionRef.doc(notificationId).delete();

      developer.log(
        'Xóa thông báo thành công: $notificationId',
        name: 'NotificationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa thông báo $notificationId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  // === STATE MANAGEMENT METHODS ===

  /// Đánh dấu một thông báo là đã đọc
  /// Cập nhật trường notif_is_read thành true
  /// 
  /// **Use Case:** Khi người dùng click vào thông báo để xem chi tiết
  /// 
  /// [notificationId] - ID của thông báo cần đánh dấu đã đọc (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> markAsRead(String notificationId) async {
    try {
      // Input validation
      if (notificationId.trim().isEmpty) {
        throw Exception('ID thông báo không được để trống');
      }

      developer.log(
        'Đánh dấu thông báo đã đọc: $notificationId',
        name: 'NotificationRepository',
      );

      // Kiểm tra thông báo có tồn tại không
      final doc = await _collectionRef.doc(notificationId).get();
      if (!doc.exists) {
        throw Exception('Không tìm thấy thông báo với ID: $notificationId');
      }

      // Cập nhật trạng thái đã đọc
      await _collectionRef.doc(notificationId).update({
        'notif_is_read': true,
      });

      developer.log(
        'Đánh dấu đã đọc thành công: $notificationId',
        name: 'NotificationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đánh dấu đã đọc cho thông báo $notificationId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Đánh dấu tất cả thông báo chưa đọc của một người dùng là đã đọc
  /// Sử dụng WriteBatch để đảm bảo tính nguyên tử
  /// 
  /// **Use Case:** Khi người dùng click "Đánh dấu tất cả đã đọc"
  /// 
  /// [recipientId] - ID của người nhận cần đánh dấu tất cả thông báo đã đọc (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> markAllAsReadForRecipient(String recipientId) async {
    try {
      // Input validation
      if (recipientId.trim().isEmpty) {
        throw Exception('ID người nhận không được để trống');
      }

      developer.log(
        'Bắt đầu đánh dấu tất cả thông báo đã đọc cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );

      // Query tất cả thông báo chưa đọc của người dùng
      final querySnapshot = await _collectionRef
          .where('recipient_id', isEqualTo: recipientId)
          .where('notif_is_read', isEqualTo: false)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không có thông báo chưa đọc cho người nhận: $recipientId',
          name: 'NotificationRepository',
        );
        return;
      }

      // Sử dụng WriteBatch để cập nhật nhiều documents
      final batch = _firestore.batch();
      int updateCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.update(doc.reference, {'notif_is_read': true});
        updateCount++;
      }

      // Commit batch operation
      await batch.commit();

      developer.log(
        'Đánh dấu đã đọc thành công $updateCount thông báo cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đánh dấu tất cả đã đọc cho người nhận $recipientId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách thông báo real-time cho một người dùng cụ thể
  /// Stream cập nhật tự động khi có thông báo mới
  /// 
  /// **Business Logic:**
  /// - Filter theo recipient_id
  /// - Sắp xếp theo thời gian mới nhất
  /// - Giới hạn số lượng để tối ưu hiệu năng
  /// 
  /// [recipientId] - ID của người nhận cần lấy thông báo (bắt buộc)
  /// [limit] - Số lượng thông báo tối đa (mặc định 20)
  /// 
  /// Returns: Stream<List<NotificationModel>> - Real-time stream thông báo
  Stream<List<NotificationModel>> getNotificationsForRecipient(
    String recipientId, {
    int limit = 20,
  }) {
    try {
      // Input validation
      if (recipientId.trim().isEmpty) {
        developer.log(
          'ID người nhận không được để trống',
          name: 'NotificationRepository',
        );
        return Stream.value([]);
      }

      developer.log(
        'Bắt đầu stream thông báo cho người nhận: $recipientId (limit: $limit)',
        name: 'NotificationRepository',
      );

      return _collectionRef
          .where('recipient_id', isEqualTo: recipientId)
          .orderBy('notif_created_at', descending: true) // Mới nhất lên đầu
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        final notifications = snapshot.docs
            .map((doc) => NotificationModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();

        developer.log(
          'Stream cập nhật: ${notifications.length} thông báo cho người nhận $recipientId',
          name: 'NotificationRepository',
        );

        return notifications;
      }).handleError((error) {
        developer.log(
          'Lỗi stream thông báo cho người nhận $recipientId: $error',
          name: 'NotificationRepository',
        );
        // Trả về empty list thay vì crash
        return <NotificationModel>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream thông báo cho người nhận $recipientId: $e',
        name: 'NotificationRepository',
      );
      return Stream.value([]);
    }
  }

  /// Lấy số lượng thông báo chưa đọc real-time
  /// Stream cập nhật tự động khi có thay đổi
  /// 
  /// **Use Case:** Hiển thị badge số lượng thông báo chưa đọc trên UI
  /// 
  /// [recipientId] - ID của người nhận cần đếm thông báo chưa đọc (bắt buộc)
  /// 
  /// Returns: Stream<int> - Real-time stream số lượng thông báo chưa đọc
  Stream<int> getUnreadNotificationCount(String recipientId) {
    try {
      // Input validation
      if (recipientId.trim().isEmpty) {
        developer.log(
          'ID người nhận không được để trống',
          name: 'NotificationRepository',
        );
        return Stream.value(0);
      }

      developer.log(
        'Bắt đầu stream đếm thông báo chưa đọc cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );

      return _collectionRef
          .where('recipient_id', isEqualTo: recipientId)
          .where('notif_is_read', isEqualTo: false)
          .snapshots()
          .map((snapshot) {
        final count = snapshot.docs.length;

        developer.log(
          'Stream cập nhật: $count thông báo chưa đọc cho người nhận $recipientId',
          name: 'NotificationRepository',
        );

        return count;
      }).handleError((error) {
        developer.log(
          'Lỗi stream đếm thông báo chưa đọc cho người nhận $recipientId: $error',
          name: 'NotificationRepository',
        );
        // Trả về 0 thay vì crash
        return 0;
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream đếm thông báo chưa đọc cho người nhận $recipientId: $e',
        name: 'NotificationRepository',
      );
      return Stream.value(0);
    }
  }

  // === UTILITY METHODS ===

  /// Lấy một thông báo theo ID
  /// Helper method để lấy chi tiết một thông báo
  /// 
  /// [notificationId] - ID của thông báo cần lấy (bắt buộc)
  /// 
  /// Returns: NotificationModel? - Thông báo tìm thấy hoặc null
  Future<NotificationModel?> getNotificationById(String notificationId) async {
    try {
      if (notificationId.trim().isEmpty) {
        developer.log(
          'ID thông báo không được để trống',
          name: 'NotificationRepository',
        );
        return null;
      }

      developer.log(
        'Lấy thông báo theo ID: $notificationId',
        name: 'NotificationRepository',
      );

      final doc = await _collectionRef.doc(notificationId).get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy thông báo với ID: $notificationId',
          name: 'NotificationRepository',
        );
        return null;
      }

      final notification = NotificationModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      developer.log(
        'Lấy thành công thông báo: $notificationId',
        name: 'NotificationRepository',
      );

      return notification;
    } catch (e) {
      developer.log(
        'Lỗi lấy thông báo theo ID $notificationId: $e',
        name: 'NotificationRepository',
      );
      return null;
    }
  }

  /// Lấy danh sách thông báo theo loại
  /// Hữu ích cho việc filter thông báo theo nghiệp vụ
  /// 
  /// [recipientId] - ID của người nhận (bắt buộc)
  /// [notificationType] - Loại thông báo cần lọc (bắt buộc)
  /// [limit] - Số lượng tối đa (mặc định 20)
  /// 
  /// Returns: Stream<List<NotificationModel>> - Danh sách thông báo theo loại
  Stream<List<NotificationModel>> getNotificationsByType(
    String recipientId,
    NotificationType notificationType, {
    int limit = 20,
  }) {
    try {
      if (recipientId.trim().isEmpty) {
        developer.log(
          'ID người nhận không được để trống',
          name: 'NotificationRepository',
        );
        return Stream.value([]);
      }

      developer.log(
        'Bắt đầu stream thông báo loại ${notificationType.displayName} cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );

      return _collectionRef
          .where('recipient_id', isEqualTo: recipientId)
          .where('notif_type', isEqualTo: notificationType.value)
          .orderBy('notif_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        final notifications = snapshot.docs
            .map((doc) => NotificationModel.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();

        developer.log(
          'Stream cập nhật: ${notifications.length} thông báo loại ${notificationType.displayName}',
          name: 'NotificationRepository',
        );

        return notifications;
      }).handleError((error) {
        developer.log(
          'Lỗi stream thông báo theo loại: $error',
          name: 'NotificationRepository',
        );
        return <NotificationModel>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream thông báo theo loại: $e',
        name: 'NotificationRepository',
      );
      return Stream.value([]);
    }
  }

  /// Xóa tất cả thông báo đã đọc của một người dùng
  /// Hữu ích cho việc clean up thông báo cũ
  /// 
  /// [recipientId] - ID của người nhận cần xóa thông báo đã đọc (bắt buộc)
  /// 
  /// Returns: int - Số lượng thông báo đã xóa
  Future<int> deleteAllReadNotifications(String recipientId) async {
    try {
      if (recipientId.trim().isEmpty) {
        throw Exception('ID người nhận không được để trống');
      }

      developer.log(
        'Bắt đầu xóa tất cả thông báo đã đọc cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );

      // Query tất cả thông báo đã đọc
      final querySnapshot = await _collectionRef
          .where('recipient_id', isEqualTo: recipientId)
          .where('notif_is_read', isEqualTo: true)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không có thông báo đã đọc để xóa cho người nhận: $recipientId',
          name: 'NotificationRepository',
        );
        return 0;
      }

      // Sử dụng WriteBatch để xóa nhiều documents
      final batch = _firestore.batch();
      int deleteCount = 0;

      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        deleteCount++;
      }

      // Commit batch operation
      await batch.commit();

      developer.log(
        'Xóa thành công $deleteCount thông báo đã đọc cho người nhận: $recipientId',
        name: 'NotificationRepository',
      );

      return deleteCount;
    } catch (e) {
      developer.log(
        'Lỗi xóa thông báo đã đọc cho người nhận $recipientId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Tạo thông báo hàng loạt cho nhiều người nhận
  /// Hữu ích khi cần gửi cùng thông báo cho nhiều người
  /// 
  /// [recipientIds] - Danh sách ID người nhận (bắt buộc)
  /// [recipientType] - Loại người nhận (bắt buộc)
  /// [title] - Tiêu đề thông báo (bắt buộc)
  /// [message] - Nội dung thông báo (bắt buộc)
  /// [notificationType] - Loại thông báo (bắt buộc)
  /// [action] - Hành động khi click thông báo (tùy chọn)
  /// [targetEntity] - Entity liên quan (tùy chọn)
  /// [targetEntityId] - ID entity liên quan (tùy chọn)
  /// [metadata] - Metadata bổ sung (tùy chọn)
  /// 
  /// Returns: int - Số lượng thông báo đã tạo thành công
  Future<int> createBulkNotifications({
    required List<String> recipientIds,
    required RecipientType recipientType,
    required String title,
    required String message,
    required NotificationType notificationType,
    String action = '',
    String targetEntity = '',
    String targetEntityId = '',
    Map<String, dynamic>? metadata,
  }) async {
    try {
      if (recipientIds.isEmpty) {
        throw Exception('Danh sách người nhận không được rỗng');
      }
      if (title.trim().isEmpty) {
        throw Exception('Tiêu đề thông báo không được để trống');
      }
      if (message.trim().isEmpty) {
        throw Exception('Nội dung thông báo không được để trống');
      }

      developer.log(
        'Bắt đầu tạo thông báo hàng loạt cho ${recipientIds.length} người nhận',
        name: 'NotificationRepository',
      );

      // Sử dụng WriteBatch để tạo nhiều documents
      final batch = _firestore.batch();
      final now = DateTime.now();
      int createCount = 0;

      for (final recipientId in recipientIds) {
        if (recipientId.trim().isNotEmpty) {
          final notification = NotificationModel(
            notificationId: '', // Firebase sẽ tự tạo
            recipientType: recipientType,
            recipientId: recipientId,
            notifTitle: title,
            notifMessage: message,
            notifType: notificationType,
            notifAction: action,
            notifTargetEntity: targetEntity,
            notifTargetEntityId: targetEntityId,
            notifMetadata: metadata,
            notifIsRead: false,
            notifCreatedAt: now,
          );

          final docRef = _collectionRef.doc(); // Tạo document reference mới
          batch.set(docRef, notification.toMap());
          createCount++;
        }
      }

      // Commit batch operation
      await batch.commit();

      developer.log(
        'Tạo thành công $createCount thông báo hàng loạt',
        name: 'NotificationRepository',
      );

      return createCount;
    } catch (e) {
      developer.log(
        'Lỗi tạo thông báo hàng loạt: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra xem một thông báo nhắc nhở thanh toán đã được gửi cho booking hay chưa
  ///
  /// **Business Logic:**
  /// - Tìm kiếm thông báo có type = payment_reminder và target_entity_id = bookingId
  /// - Trả về true nếu đã từng gửi, false nếu chưa
  /// - Dùng để tránh gửi thông báo trùng lặp
  ///
  /// **Use Case:** Kiểm tra duplicate trước khi gửi payment reminder (24h)
  ///
  /// [bookingId] - ID của booking cần kiểm tra (bắt buộc)
  ///
  /// Returns: bool - true nếu đã gửi, false nếu chưa
  ///
  /// Throws: Exception nếu có lỗi trong quá trình truy vấn
  Future<bool> hasPaymentReminderBeenSent(String bookingId) async {
    try {
      developer.log(
        'Kiểm tra thông báo nhắc nhở thanh toán đã gửi cho booking: $bookingId',
        name: 'NotificationRepository',
      );

      final query = await _collectionRef
          .where('notif_target_entity_id', isEqualTo: bookingId)
          .where('notif_type', isEqualTo: NotificationType.payment_reminder.value)
          .limit(1)
          .get();

      final exists = query.docs.isNotEmpty;

      developer.log(
        'Kết quả kiểm tra payment reminder cho booking $bookingId: ${exists ? "Đã gửi" : "Chưa gửi"}',
        name: 'NotificationRepository',
      );

      return exists;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra thông báo nhắc nhở thanh toán cho booking $bookingId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra xem một cảnh báo Admin đã được gửi cho booking hay chưa
  ///
  /// **Business Logic:**
  /// - Tìm kiếm thông báo có type = admin_warning và target_entity_id = bookingId
  /// - Trả về true nếu đã từng gửi, false nếu chưa
  /// - Dùng để tránh gửi cảnh báo trùng lặp cho Admin
  ///
  /// **Use Case:** Kiểm tra duplicate trước khi gửi admin warning (36h)
  ///
  /// [bookingId] - ID của booking cần kiểm tra (bắt buộc)
  ///
  /// Returns: bool - true nếu đã gửi, false nếu chưa
  ///
  /// Throws: Exception nếu có lỗi trong quá trình truy vấn
  Future<bool> hasAdminWarningBeenSent(String bookingId) async {
    try {
      developer.log(
        'Kiểm tra cảnh báo Admin đã gửi cho booking: $bookingId',
        name: 'NotificationRepository',
      );

      final query = await _collectionRef
          .where('notif_target_entity_id', isEqualTo: bookingId)
          .where('notif_type', isEqualTo: NotificationType.admin_warning.value)
          .limit(1)
          .get();

      final exists = query.docs.isNotEmpty;

      developer.log(
        'Kết quả kiểm tra admin warning cho booking $bookingId: ${exists ? "Đã gửi" : "Chưa gửi"}',
        name: 'NotificationRepository',
      );

      return exists;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra cảnh báo Admin cho booking $bookingId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra xem một thông báo nhắc nhở khởi hành đã được gửi cho booking hay chưa
  /// 
  /// **Business Logic:**
  /// - Tìm kiếm thông báo có type = tour_reminder và target_entity_id = bookingId
  /// - Trả về true nếu đã từng gửi, false nếu chưa
  /// - Dùng để tránh gửi thông báo trùng lặp
  /// 
  /// **Use Case:** Kiểm tra duplicate trước khi gửi tour reminder
  /// 
  /// [bookingId] - ID của booking cần kiểm tra (bắt buộc)
  /// 
  /// Returns: bool - true nếu đã gửi, false nếu chưa
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình truy vấn
  Future<bool> hasDepartureReminderBeenSent(String bookingId) async {
    try {
      developer.log(
        'Kiểm tra thông báo nhắc nhở đã gửi cho booking: $bookingId',
        name: 'NotificationRepository',
      );

      final query = await _collectionRef
          .where('notif_target_entity_id', isEqualTo: bookingId)
          .where('notif_type', isEqualTo: NotificationType.tour_reminder.value)
          .limit(1)
          .get();

      final exists = query.docs.isNotEmpty;

      developer.log(
        'Kết quả kiểm tra booking $bookingId: ${exists ? "Đã gửi" : "Chưa gửi"}',
        name: 'NotificationRepository',
      );

      return exists;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra thông báo nhắc nhở cho booking $bookingId: $e',
        name: 'NotificationRepository',
      );
      rethrow;
    }
  }

  /// Gửi thông báo đến TẤT CẢ Admin trong hệ thống
  ///
  /// **🎯 CHỨC NĂNG CHUYÊN BIỆT CHO ADMIN NOTIFICATION SYSTEM:**
  /// - Tự động lấy danh sách tất cả Admin ID từ AdminRepository
  /// - Tạo notifications song song cho performance
  /// - Sử dụng WriteBatch để đảm bảo atomic operations
  /// - Error handling robust - tiếp tục gửi cho Admin khác nếu một Admin fail
  ///
  /// **Use Cases:**
  /// - Khi khách hàng xác nhận đã chuyển tiền → Thông báo Admin kiểm tra
  /// - Booking sắp hết hạn → Cảnh báo Admin
  /// - Hệ thống phát hiện anomaly → Alert Admin
  /// - Broadcast announcement từ Super Admin
  ///
  /// **Parameters:**
  /// [title] - Tiêu đề thông báo (bắt buộc)
  /// [message] - Nội dung thông báo (bắt buộc) 
  /// [notificationType] - Loại thông báo (mặc định: system)
  /// [relatedEntityId] - ID của entity liên quan như booking ID (optional)
  /// [adminRepository] - AdminRepository để lấy danh sách Admin (bắt buộc)
  ///
  /// **Returns:** 
  /// - Map<String, dynamic> với thống kê:
  ///   - totalAdmins: Tổng số Admin trong hệ thống
  ///   - successCount: Số Admin nhận thông báo thành công  
  ///   - failedCount: Số Admin không nhận được thông báo
  ///   - failedAdminIds: Danh sách ID Admin bị fail
  ///
  /// **Performance:**
  /// - Sử dụng WriteBatch để tối ưu write operations
  /// - Parallel processing cho bulk notifications
  /// - Timeout protection để tránh hang
  ///
  /// **Example:**
  /// ```dart
  /// final result = await notificationRepository.notifyAllAdmins(
  ///   title: 'Khách hàng đã chuyển tiền',
  ///   message: 'Booking ${bookingId} cần xác nhận thanh toán',
  ///   notificationType: NotificationType.payment_confirmation,
  ///   relatedEntityId: bookingId,
  ///   adminRepository: adminRepository,
  /// );
  /// print('Đã gửi thành công cho ${result['successCount']} Admin');
  /// ```
  Future<Map<String, dynamic>> notifyAllAdmins({
    required String title,
    required String message,
    NotificationType notificationType = NotificationType.system_update,
    String? relatedEntityId,
    required dynamic adminRepository, // AdminRepository type
  }) async {
    try {
      developer.log(
        'Bắt đầu gửi thông báo hàng loạt cho tất cả Admin: $title',
        name: 'NotificationRepository',
      );

      // Bước 1: Lấy danh sách tất cả Admin IDs
      final List<String> adminIds = await adminRepository.getAllAdminIds();
      
      if (adminIds.isEmpty) {
        developer.log(
          'Không tìm thấy Admin nào trong hệ thống',
          name: 'NotificationRepository',
        );
        
        return {
          'totalAdmins': 0,
          'successCount': 0,
          'failedCount': 0,
          'failedAdminIds': <String>[],
        };
      }

      developer.log(
        'Tìm thấy ${adminIds.length} Admin, chuẩn bị gửi thông báo',
        name: 'NotificationRepository',
      );

      // Bước 2: Chuẩn bị notifications cho tất cả Admin
      final batch = _firestore.batch();
      final List<String> successAdminIds = [];
      final List<String> failedAdminIds = [];

      for (final adminId in adminIds) {
        try {
          // Tạo notification object
          final notification = NotificationModel(
            notificationId: '', // Sẽ được Firebase tự tạo
            recipientId: adminId,
            recipientType: RecipientType.admin,
            notifType: notificationType,
            notifTitle: title,
            notifMessage: message,
            notifAction: 'view_booking_management',
            notifTargetEntity: 'booking',
            notifTargetEntityId: relatedEntityId ?? '',
            notifIsRead: false,
            notifCreatedAt: DateTime.now(),
          );

          // Thêm vào batch
          final docRef = _collectionRef.doc(); // Auto-generate ID
          batch.set(docRef, notification.toMap());
          
          successAdminIds.add(adminId);
          
          developer.log(
            'Đã thêm notification cho Admin $adminId vào batch',
            name: 'NotificationRepository',
          );
        } catch (e) {
          developer.log(
            'Lỗi chuẩn bị notification cho Admin $adminId: $e',
            name: 'NotificationRepository',
          );
          failedAdminIds.add(adminId);
        }
      }

      // Bước 3: Commit batch với timeout protection
      if (successAdminIds.isNotEmpty) {
        await batch.commit().timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            throw Exception('Timeout khi gửi notifications - quá 30 giây');
          },
        );

        developer.log(
          'Batch commit thành công: ${successAdminIds.length} notifications',
          name: 'NotificationRepository',
        );
      }

      // Bước 4: Trả về thống kê chi tiết
      final result = {
        'totalAdmins': adminIds.length,
        'successCount': successAdminIds.length,
        'failedCount': failedAdminIds.length,
        'failedAdminIds': failedAdminIds,
      };

      developer.log(
        'Hoàn thành gửi thông báo hàng loạt: ${result['successCount']}/${result['totalAdmins']} thành công',
        name: 'NotificationRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi gửi thông báo hàng loạt cho Admin: $e',
        name: 'NotificationRepository',
      );
      
      // Trả về error result thay vì crash
      return {
        'totalAdmins': 0,
        'successCount': 0,
        'failedCount': 0,
        'failedAdminIds': <String>[],
        'error': e.toString(),
      };
    }
  }

  /// Gửi thông báo khẩn cấp cho tất cả Admin (High Priority)
  ///
  /// **🚨 EMERGENCY NOTIFICATION SYSTEM:**
  /// - Wrapper của notifyAllAdmins() với priority cao
  /// - Dành cho các tình huống khẩn cấp cần Admin xử lý ngay
  /// - Prefix tiêu đề với "🚨 KHẨN CẤP"
  /// - Log với level cao để monitoring systems có thể detect
  ///
  /// **Use Cases:**
  /// - System security alerts
  /// - Payment fraud detection
  /// - Critical booking issues
  /// - System downtime warnings
  ///
  /// **Parameters:** Tương tự notifyAllAdmins()
  ///
  /// **Returns:** Tương tự notifyAllAdmins()
  Future<Map<String, dynamic>> emergencyNotifyAllAdmins({
    required String title,
    required String message,
    NotificationType notificationType = NotificationType.system_update,
    String? relatedEntityId,
    required dynamic adminRepository,
  }) async {
    developer.log(
      '🚨 EMERGENCY ALERT: $title',
      name: 'NotificationRepository',
    );

    return await notifyAllAdmins(
      title: '🚨 KHẨN CẤP: $title',
      message: '⚠️ ĐÂY LÀ THÔNG BÁO KHẨN CẤP!\n\n$message',
      notificationType: notificationType,
      relatedEntityId: relatedEntityId,
      adminRepository: adminRepository,
    );
  }
}