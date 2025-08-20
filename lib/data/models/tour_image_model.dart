//file: lib/data/models/tour_image_model.dart
import 'package:flutter/foundation.dart';

@immutable
class TourImage {
  final String tourImageId; // Lưu documentId ngẫu nhiên của Firestore
  final String tourId;
  final String tourImageUrl;
  final bool isDefault;

  /// isDefault cho biết ảnh này có phải là ảnh mặc định của tour không.
  /// - true: là ảnh mặc định
  /// - false: không phải ảnh mặc định
  /// Nếu dữ liệu không có trường này hoặc null, mặc định là false.

  const TourImage({
    required this.tourImageId,
    required this.tourId,
    required this.tourImageUrl,
    required this.isDefault,
  });

  /// Tạo một TourImage rỗng (dùng cho khởi tạo mặc định)
  factory TourImage.empty() => const TourImage(
        tourImageId: '',
        tourId: '',
        tourImageUrl: '',
        isDefault: false, // Mặc định là false
      );

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory TourImage.fromMap(Map<String, dynamic> map, String documentId) {
    return TourImage(
      tourImageId: documentId,
      tourId: map['tour_id'] ?? '',
      tourImageUrl: map['tour_image_url'] ?? '',
      isDefault: map['is_default'] == null
          ? false
          : (map['is_default'] is bool
              ? map['is_default']
              : (map['is_default'] == 1 || map['is_default'] == true)),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu tourImageId)
  Map<String, dynamic> toMap() {
    return {
      'tour_id': tourId,
      'tour_image_url': tourImageUrl,
      'is_default': isDefault,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  TourImage copyWith({
    String? tourImageId,
    String? tourId,
    String? tourImageUrl,
    bool? isDefault,
  }) {
    return TourImage(
      tourImageId: tourImageId ?? this.tourImageId,
      tourId: tourId ?? this.tourId,
      tourImageUrl: tourImageUrl ?? this.tourImageUrl,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  String toString() =>
      'TourImage(tourImageId: $tourImageId, tourId: $tourId, isDefault: $isDefault)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TourImage && other.tourImageId == tourImageId);

  @override
  int get hashCode => tourImageId.hashCode;
}
