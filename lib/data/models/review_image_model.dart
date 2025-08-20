//file: lib/data/models/review_image_model.dart
import 'package:flutter/foundation.dart';

// Giải thích:
// - Một review có thể không có ảnh kèm theo, khi đó sẽ không tạo object ReviewImage nào cho review đó.
// - Nếu khách hàng upload ảnh khi review, mỗi ảnh sẽ tương ứng với một object ReviewImage.
// - Các trường trong model đều là required vì nếu đã có object ReviewImage thì các trường này phải có giá trị.
// - Khi lấy danh sách ảnh cho một review, nếu không có ảnh thì trả về list rỗng.

@immutable
class ReviewImage {
  final String reviewImageId; // Lưu documentId ngẫu nhiên của Firestore
  final String reviewId;
  final String reviewImageUrl;

  const ReviewImage({
    required this.reviewImageId,
    required this.reviewId,
    required this.reviewImageUrl,
  });

  /// Tạo một ReviewImage rỗng (dùng cho khởi tạo mặc định)
  factory ReviewImage.empty() => const ReviewImage(
        reviewImageId: '',
        reviewId: '',
        reviewImageUrl: '',
      );

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory ReviewImage.fromMap(Map<String, dynamic> map, String documentId) {
    return ReviewImage(
      reviewImageId: documentId,
      reviewId: map['review_id'] ?? '',
      reviewImageUrl: map['review_image_url'] ?? '',
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu reviewImageId)
  Map<String, dynamic> toMap() {
    return {
      'review_id': reviewId,
      'review_image_url': reviewImageUrl,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  ReviewImage copyWith({
    String? reviewImageId,
    String? reviewId,
    String? reviewImageUrl,
  }) {
    return ReviewImage(
      reviewImageId: reviewImageId ?? this.reviewImageId,
      reviewId: reviewId ?? this.reviewId,
      reviewImageUrl: reviewImageUrl ?? this.reviewImageUrl,
    );
  }

  @override
  String toString() =>
      'ReviewImage(reviewImageId: $reviewImageId, reviewId: $reviewId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewImage && other.reviewImageId == reviewImageId);

  @override
  int get hashCode => reviewImageId.hashCode;
}
