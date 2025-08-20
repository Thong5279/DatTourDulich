//file: lib/data/models/destination_image_model.dart
import 'package:flutter/foundation.dart';

// Giải thích:
// Thư viện này được import để sử dụng annotation @immutable.
// @immutable giúp đánh dấu class là bất biến (immutable),
// tức là sau khi khởi tạo, các thuộc tính của object không được thay đổi.
// Điều này giúp code an toàn, dễ debug, dễ maintain và tuân thủ best practice của Flutter/Dart.

@immutable
class DestinationImage {
  final String destImageId; // Lưu documentId ngẫu nhiên của Firebase
  final String destId;
  final String destImageUrl;

  const DestinationImage({
    required this.destImageId,
    required this.destId,
    required this.destImageUrl,
  });

  /// Tạo một DestinationImage rỗng (dùng cho khởi tạo mặc định)
  factory DestinationImage.empty() => const DestinationImage(
        destImageId: '',
        destId: '',
        destImageUrl: '',
      );

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory DestinationImage.fromMap(
      Map<String, dynamic> map, String documentId) {
    return DestinationImage(
      destImageId: documentId, // Lưu documentId vào destImageId
      destId: map['dest_id'] ?? '',
      destImageUrl: map['dest_image_url'] ?? '',
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu destImageId)
  Map<String, dynamic> toMap() {
    return {
      'dest_id': destId,
      'dest_image_url': destImageUrl,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  DestinationImage copyWith({
    String? destImageId,
    String? destId,
    String? destImageUrl,
  }) {
    return DestinationImage(
      destImageId: destImageId ?? this.destImageId,
      destId: destId ?? this.destId,
      destImageUrl: destImageUrl ?? this.destImageUrl,
    );
  }

  @override
  String toString() =>
      'DestinationImage(destImageId: $destImageId, destId: $destId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DestinationImage && other.destImageId == destImageId);

  @override
  int get hashCode => destImageId.hashCode;
}
