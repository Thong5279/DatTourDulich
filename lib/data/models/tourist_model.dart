//file: lib/data/models/tourist_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';

@immutable
class Tourist {
  final String touristId; // [BOOKING_ID]_[SỐ THỨ TỰ] VD: 240722-153045-X4B9_1
  final String bookingId;
  final String touristFullname;
  final bool touristGender;
  final DateTime touristDateOfBirth;
  final String? touristNationalId;
  final String touristPhone;
  final bool isCheckedIn; // Trạng thái điểm danh của hành khách

  const Tourist({
    required this.touristId,
    required this.bookingId,
    required this.touristFullname,
    required this.touristGender,
    required this.touristDateOfBirth,
    this.touristNationalId,
    required this.touristPhone,
    this.isCheckedIn = false, // Mặc định chưa điểm danh
  });

  /// Tạo một Tourist rỗng (dùng cho khởi tạo mặc định)
  factory Tourist.empty() => Tourist(
        touristId: '',
        bookingId: '',
        touristFullname: '',
        touristGender: true, // Mặc định là true (true: Nam, false: Nữ)
        touristDateOfBirth: DateTime.now(), // Mặc định là ngày hiện tại
        touristNationalId: null,
        touristPhone: '',
        isCheckedIn: false, // Mặc định chưa điểm danh
      );

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Tourist.fromMap(Map<String, dynamic> map, String documentId) {
    return Tourist(
      touristId: documentId,
      bookingId: map['booking_id'] ?? '',
      touristFullname: map['tourist_fullname'] ?? '',
      touristGender: map['tourist_gender'] ?? true,
      touristDateOfBirth: _toDateTime(map['tourist_date_of_birth']) ??
          DateTime.now(), // Mặc định là ngày hiện tại
      touristNationalId: map['tourist_national_id'] ?? null,
      touristPhone: map['tourist_phone'] ?? '',
      isCheckedIn: map['is_checked_in'] ?? false, // Mặc định chưa điểm danh
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu touristId)
  Map<String, dynamic> toMap() {
    return {
      'booking_id': bookingId,
      'tourist_fullname': touristFullname,
      'tourist_gender': touristGender,
      'tourist_date_of_birth': touristDateOfBirth,
      'tourist_national_id': touristNationalId ?? '',
      'tourist_phone': touristPhone,
      'is_checked_in': isCheckedIn,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Tourist copyWith({
    String? touristId,
    String? bookingId,
    String? touristFullname,
    bool? touristGender,
    DateTime? touristDateOfBirth,
    String? touristNationalId,
    String? touristPhone,
    bool? isCheckedIn,
  }) {
    return Tourist(
      touristId: touristId ?? this.touristId,
      bookingId: bookingId ?? this.bookingId,
      touristFullname: touristFullname ?? this.touristFullname,
      touristGender: touristGender ?? this.touristGender,
      touristDateOfBirth: touristDateOfBirth ?? this.touristDateOfBirth,
      touristNationalId: touristNationalId ?? this.touristNationalId,
      touristPhone: touristPhone ?? this.touristPhone,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
    );
  }

  /// Kiểm tra ngày sinh, số điện thoại và số CCCD hợp lệ
  void validate() {
    final dobError = Validators.validateDateOfBirth(touristDateOfBirth);
    if (dobError != null) {
      throw Exception(dobError);
    }

    final phoneError = Validators.validatePhone(touristPhone);
    if (phoneError != null) {
      throw Exception(phoneError);
    }

    final cccdError = Validators.validateCCCD(
      cccd: touristNationalId,
      dateOfBirth: touristDateOfBirth,
      isRequiredByDefault: false,
    );
    if (cccdError != null) {
      throw Exception(cccdError);
    }
  }

  @override
  String toString() =>
      'Tourist(touristId: $touristId, bookingId: $bookingId, touristFullname: $touristFullname)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tourist && other.touristId == touristId);

  @override
  int get hashCode => touristId.hashCode;
}
