//file: lib/data/models/notification_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/notification_type.dart';
import '../../core/utils/enums/recipient_type.dart';

@immutable
class NotificationModel {
  final String notificationId; // Lưu documentId ngẫu nhiên của Firestore
  final RecipientType recipientType;
  final String recipientId;
  final String notifTitle;
  final String notifMessage;
  final NotificationType notifType;
  final String notifAction;
  final String notifTargetEntity;
  final String notifTargetEntityId;
  final Map<String, dynamic>? notifMetadata;
  final bool notifIsRead;
  final DateTime notifCreatedAt;

  const NotificationModel({
    required this.notificationId,
    required this.recipientType,
    required this.recipientId,
    required this.notifTitle,
    required this.notifMessage,
    required this.notifType,
    required this.notifAction,
    required this.notifTargetEntity,
    required this.notifTargetEntityId,
    this.notifMetadata,
    required this.notifIsRead,
    required this.notifCreatedAt,
  });

  /// Tạo một NotificationModel rỗng (dùng cho khởi tạo mặc định)
  factory NotificationModel.empty() => NotificationModel(
        notificationId: '',
        recipientType: RecipientType.customer,
        recipientId: '',
        notifTitle: '',
        notifMessage: '',
        notifType: NotificationType.booking_pending,
        notifAction: '',
        notifTargetEntity: '',
        notifTargetEntityId: '',
        notifMetadata: null,
        notifIsRead: false, // Mặc định là false
        notifCreatedAt: DateTime.now(),
      );

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory NotificationModel.fromMap(
      Map<String, dynamic> map, String documentId) {
    return NotificationModel(
      notificationId: documentId,
      recipientType: RecipientType.fromString(
          map['recipient_type'] as String? ?? 'customer'),
      recipientId: map['recipient_id'] ?? '',
      notifTitle: map['notif_title'] ?? '',
      notifMessage: map['notif_message'] ?? '',
      notifType: NotificationType.fromString(
          map['notif_type'] as String? ?? 'booking_pending'),
      notifAction: map['notif_action'] ?? '',
      notifTargetEntity: map['notif_target_entity'] ?? '',
      notifTargetEntityId: map['notif_target_entity_id'] ?? '',
      notifMetadata: map['notif_metadata'] != null
          ? Map<String, dynamic>.from(map['notif_metadata'])
          : null,
      notifIsRead: map['notif_is_read'] == 1 || map['notif_is_read'] == true,
      notifCreatedAt: _toDateTime(map['notif_created_at']) ?? DateTime.now(),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu notificationId)
  Map<String, dynamic> toMap() {
    return {
      'recipient_type': recipientType.value,
      'recipient_id': recipientId,
      'notif_title': notifTitle,
      'notif_message': notifMessage,
      'notif_type': notifType.value,
      'notif_action': notifAction,
      'notif_target_entity': notifTargetEntity,
      'notif_target_entity_id': notifTargetEntityId,
      'notif_metadata': notifMetadata,
      'notif_is_read': notifIsRead,
      'notif_created_at': notifCreatedAt, // Giữ nguyên DateTime như lib_old
    };
  }

  /// Tạo bản sao với các trường thay đổi
  NotificationModel copyWith({
    String? notificationId,
    RecipientType? recipientType,
    String? recipientId,
    String? notifTitle,
    String? notifMessage,
    NotificationType? notifType,
    String? notifAction,
    String? notifTargetEntity,
    String? notifTargetEntityId,
    Map<String, dynamic>? notifMetadata,
    bool? notifIsRead,
    DateTime? notifCreatedAt,
  }) {
    return NotificationModel(
      notificationId: notificationId ?? this.notificationId,
      recipientType: recipientType ?? this.recipientType,
      recipientId: recipientId ?? this.recipientId,
      notifTitle: notifTitle ?? this.notifTitle,
      notifMessage: notifMessage ?? this.notifMessage,
      notifType: notifType ?? this.notifType,
      notifAction: notifAction ?? this.notifAction,
      notifTargetEntity: notifTargetEntity ?? this.notifTargetEntity,
      notifTargetEntityId: notifTargetEntityId ?? this.notifTargetEntityId,
      notifMetadata: notifMetadata ?? this.notifMetadata,
      notifIsRead: notifIsRead ?? this.notifIsRead,
      notifCreatedAt: notifCreatedAt ?? this.notifCreatedAt,
    );
  }

  @override
  String toString() =>
      'NotificationModel(notificationId: $notificationId, notifTitle: $notifTitle, notifType: $notifType, notifIsRead: $notifIsRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationModel && other.notificationId == notificationId);

  @override
  int get hashCode => notificationId.hashCode;
}
