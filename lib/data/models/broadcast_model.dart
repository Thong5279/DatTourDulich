//file: lib/data/models/broadcast_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/recipient_type.dart';
import '../../core/utils/enums/notification_type.dart';

@immutable
class Broadcast {
  final String broadcastId; // Lưu documentId của Firestore
  final String bcTitle;
  final String bcMessage;
  final RecipientType bcTargetGroup;
  final NotificationType bcAction;
  final String bcTargetId;

  /// bcMetadata là một object JSON (Map<String, dynamic>), có thể chứa bất kỳ dữ liệu phụ trợ nào mà backend muốn gửi kèm.
  /// Ví dụ:
  ///   - {}
  ///   - {"trip_id": "TRIP005", "tour_name": "Khám phá Đà Lạt"}
  ///   - {"booking_id": "BK001", "tour_id": "TOUR001"}
  ///   - {"ids": ["ID1", "ID2"]}
  ///   - {"url": "https://example.com/detail/123"}
  /// Lợi ích:
  ///   - Linh hoạt, dễ mở rộng, không cần thay đổi cấu trúc bảng khi có loại thông báo mới.
  ///   - Client có thể đọc trực tiếp các trường trong JSON để điều hướng hoặc hiển thị thông tin mà không cần truy vấn thêm.
  final Map<String, dynamic>? bcMetadata; // Lưu JSON
  final String bcStatus;
  final DateTime bcCreatedAt; // Bắt buộc, không nullable
  final String bcCreatedBy; // Tạo bởi Admin (AdminId)

  const Broadcast({
    required this.broadcastId,
    required this.bcTitle,
    required this.bcMessage,
    required this.bcTargetGroup,
    required this.bcAction,
    required this.bcTargetId,
    this.bcMetadata,
    required this.bcStatus,
    required this.bcCreatedAt,
    required this.bcCreatedBy,
  });

  /// Tạo một Broadcast rỗng (dùng cho khởi tạo mặc định)
  factory Broadcast.empty() => Broadcast(
        broadcastId: '',
        bcTitle: '',
        bcMessage: '',
        bcTargetGroup: RecipientType.customer,
        bcAction: NotificationType.booking_pending,
        bcTargetId: '',
        bcMetadata: null,
        bcStatus: '',
        bcCreatedAt: DateTime.now(),
        bcCreatedBy: '',
      );

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Broadcast.fromMap(Map<String, dynamic> map, String documentId) {
    return Broadcast(
      broadcastId: documentId,
      bcTitle: map['bc_title'] ?? '',
      bcMessage: map['bc_message'] ?? '',
      bcTargetGroup: RecipientType.fromString(
          map['bc_target_group'] as String? ?? 'customer'),
      bcAction: NotificationType.fromString(
          map['bc_action'] as String? ?? 'booking_pending'),
      bcTargetId: map['bc_target_id'] ?? '',
      bcMetadata: map['bc_metadata'] != null
          ? Map<String, dynamic>.from(map['bc_metadata'])
          : null,
      bcStatus: map['bc_status'] ?? '',
      bcCreatedAt: _toDateTime(map['bc_created_at']) ?? DateTime.now(),
      bcCreatedBy: map['bc_created_by'] ?? '',
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu broadcastId)
  Map<String, dynamic> toMap() {
    return {
      'bc_title': bcTitle,
      'bc_message': bcMessage,
      'bc_target_group': bcTargetGroup.value,
      'bc_action': bcAction.value,
      'bc_target_id': bcTargetId,
      'bc_metadata': bcMetadata,
      'bc_status': bcStatus,
      'bc_created_at': bcCreatedAt,
      'bc_created_by': bcCreatedBy,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Broadcast copyWith({
    String? broadcastId,
    String? bcTitle,
    String? bcMessage,
    RecipientType? bcTargetGroup,
    NotificationType? bcAction,
    String? bcTargetId,
    Map<String, dynamic>? bcMetadata,
    String? bcStatus,
    DateTime? bcCreatedAt,
    String? bcCreatedBy,
  }) {
    return Broadcast(
      broadcastId: broadcastId ?? this.broadcastId,
      bcTitle: bcTitle ?? this.bcTitle,
      bcMessage: bcMessage ?? this.bcMessage,
      bcTargetGroup: bcTargetGroup ?? this.bcTargetGroup,
      bcAction: bcAction ?? this.bcAction,
      bcTargetId: bcTargetId ?? this.bcTargetId,
      bcMetadata: bcMetadata ?? this.bcMetadata,
      bcStatus: bcStatus ?? this.bcStatus,
      bcCreatedAt: bcCreatedAt ?? this.bcCreatedAt,
      bcCreatedBy: bcCreatedBy ?? this.bcCreatedBy,
    );
  }

  @override
  String toString() =>
      'Broadcast(broadcastId: $broadcastId, bcTitle: $bcTitle, bcStatus: $bcStatus, bcCreatedBy: $bcCreatedBy)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Broadcast && other.broadcastId == broadcastId);

  @override
  int get hashCode => broadcastId.hashCode;
}
