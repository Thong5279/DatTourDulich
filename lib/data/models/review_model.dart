//file: lib/data/models/review_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// Giải thích:
// - Nếu khách hàng nhấn nút review mà không nhập gì thì hệ thống sẽ mặc định rating là 5.
// - Trường comment không bắt buộc nhập (có thể null hoặc rỗng).
// - Khi tạo mới hoặc lấy từ Firestore, luôn đảm bảo đúng quy tắc này trong model.

@immutable
class Review {
  final String reviewId; // Lưu documentId ngẫu nhiên của Firestore
  final String bookingId;
  final String cusId; // DENORMALIZATION: Lưu trực tiếp cusId từ Customer để tối ưu truy vấn
  final String tripId; // DENORMALIZATION: Lưu trực tiếp tripId để tối ưu truy vấn theo chuyến đi
  final String tourId; // DENORMALIZATION: Lưu trực tiếp tourId để tối ưu truy vấn theo tour
  final int rating;
  final String? comment; // comment có thể null
  final DateTime reviewCreatedAt;
  final DateTime? reviewUpdatedAt;

  const Review({
    required this.reviewId,
    required this.bookingId,
    required this.cusId,
    required this.tripId,
    required this.tourId,
    required this.rating,
    this.comment,
    required this.reviewCreatedAt,
    this.reviewUpdatedAt,
  });

  /// Tạo một Review rỗng (dùng cho khởi tạo mặc định)
  factory Review.empty() => Review(
        reviewId: '',
        bookingId: '',
        cusId: '', // Mặc định là chuỗi rỗng
        tripId: '', // Mặc định là chuỗi rỗng
        tourId: '', // Mặc định là chuỗi rỗng
        rating: 5, // Mặc định là 5
        comment: null, // Không bắt buộc nhập
        reviewCreatedAt: DateTime.now(),
        reviewUpdatedAt: null,
      );

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Review.fromMap(Map<String, dynamic> map, String documentId) {
    return Review(
      reviewId: documentId,
      bookingId: map['booking_id'] ?? '',
      cusId: map['cus_id'] ?? '', // DENORMALIZATION: Đọc cusId từ Firebase
      tripId: map['trip_id'] ?? '', // DENORMALIZATION: Đọc tripId từ Firebase
      tourId: map['tour_id'] ?? '', // DENORMALIZATION: Đọc tourId từ Firebase
      rating: (map['rating'] ?? 5) is int
          ? map['rating']
          : int.tryParse(map['rating'].toString()) ?? 5, // Mặc định là 5 nếu không có dữ liệu
      comment: map['comment'], // Có thể null
      reviewCreatedAt: _toDateTime(map['review_created_at']) ?? DateTime.now(),
      reviewUpdatedAt: _toDateTime(map['review_updated_at']),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu reviewId)
  Map<String, dynamic> toMap() {
    return {
      'booking_id': bookingId,
      'cus_id': cusId, // DENORMALIZATION: Lưu cusId để tối ưu truy vấn
      'trip_id': tripId, // DENORMALIZATION: Lưu tripId để tối ưu truy vấn
      'tour_id': tourId, // DENORMALIZATION: Lưu tourId để tối ưu truy vấn
      'rating': rating,
      'comment': comment,
      'review_created_at': reviewCreatedAt,
      'review_updated_at': reviewUpdatedAt,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Review copyWith({
    String? reviewId,
    String? bookingId,
    String? cusId,
    String? tripId,
    String? tourId,
    int? rating,
    String? comment,
    DateTime? reviewCreatedAt,
    DateTime? reviewUpdatedAt,
  }) {
    return Review(
      reviewId: reviewId ?? this.reviewId,
      bookingId: bookingId ?? this.bookingId,
      cusId: cusId ?? this.cusId,
      tripId: tripId ?? this.tripId,
      tourId: tourId ?? this.tourId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      reviewCreatedAt: reviewCreatedAt ?? this.reviewCreatedAt,
      reviewUpdatedAt: reviewUpdatedAt ?? this.reviewUpdatedAt,
    );
  }

  @override
  String toString() =>
      'Review(reviewId: $reviewId, bookingId: $bookingId, cusId: $cusId, tripId: $tripId, tourId: $tourId, rating: $rating)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Review && other.reviewId == reviewId);

  @override
  int get hashCode => reviewId.hashCode;
}
