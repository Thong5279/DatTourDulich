//file: lib/data/models/applied_promotion_model.dart
import 'package:cloud_firestore/cloud_firestore.dart'; //import thư viện cloud firestore để làm việc với firebase (Timestamp)
import 'package:flutter/foundation.dart';

@immutable
class AppliedPromotion {
  final String id; // Document ID của Firebase
  final String promotionId;
  final String tourId;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;

  /// isActive cho biết khuyến mãi này có đang được áp dụng cho tour không.
  /// - true: đang áp dụng (mặc định nếu không có trường này trong dữ liệu)
  /// - false: không áp dụng
  /// Nếu dữ liệu không có trường này hoặc null, mặc định là true.

  const AppliedPromotion({
    required this.id,
    required this.promotionId,
    required this.tourId,
    required this.startDate,
    required this.endDate,
    required this.isActive,
  });

  /// Tạo một AppliedPromotion rỗng (dùng cho khởi tạo mặc định)
  factory AppliedPromotion.empty() => AppliedPromotion(
        id: '',
        promotionId: '',
        tourId: '',
        startDate: DateTime
            .now(), // KHÔNG thể dùng const vì now chỉ biết tại thời điểm runtime
        endDate: DateTime.now(),
        isActive: true, // Mặc định là true
      );

  /// Chuyển đổi Timestamp Firebase sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory AppliedPromotion.fromMap(
      Map<String, dynamic> map, String documentId) {
    return AppliedPromotion(
      id: documentId,
      promotionId: map['promotion_id'] ?? '',
      tourId: map['tour_id'] ?? '',
      startDate: _toDateTime(map['start_date']) ?? DateTime.now(),
      endDate: _toDateTime(map['end_date']) ?? DateTime.now(),
      isActive: map['is_active'] == null
          ? true
          : (map['is_active'] is bool
              ? map['is_active']
              : (map['is_active'] == 1 || map['is_active'] == true)),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu id)
  Map<String, dynamic> toMap() {
    return {
      'promotion_id': promotionId,
      'tour_id': tourId,
      'start_date': startDate,
      'end_date': endDate,
      'is_active': isActive,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  AppliedPromotion copyWith({
    String? id,
    String? promotionId,
    String? tourId,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
  }) {
    return AppliedPromotion(
      id: id ?? this.id,
      promotionId: promotionId ?? this.promotionId,
      tourId: tourId ?? this.tourId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() =>
      'AppliedPromotion(id: $id, promotionId: $promotionId, tourId: $tourId, isActive: $isActive)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AppliedPromotion && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
