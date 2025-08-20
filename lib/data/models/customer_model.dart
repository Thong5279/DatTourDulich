// file: lib/data/models/customer_model.dart
import 'package:cloud_firestore/cloud_firestore.dart'; // Cần import để dùng kiểu Timestamp
import 'package:flutter/foundation.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import '../../core/utils/enums/user_status.dart';
import '../../core/utils/enums/lock_reason.dart';
import '../../core/utils/enums/user_role.dart';
import 'base/base_user_model.dart';

@immutable
class Customer implements BaseUserModel {
  final String cusId; // VD: KH000001
  final String cusUsername;
  final String cusPassword;
  final String cusFullname;
  final bool cusGender;
  final String cusPhone;
  final String cusEmail;
  final String? cusAvatar; // Avatar có thể null, nên dùng String?
  final UserStatus cusStatus;
  final String? cusLockReason; // Lý do khóa tài khoản (có thể null)
  final DateTime cusCreatedAt; // Các trường timestamp có thể null khi tạo mới
  final DateTime? cusUpdatedAt;
  final DateTime? cusDateOfBirth; // Ngày sinh
  final String? cusNationalId; // Số CCCD

  // Thuộc tính mới, không được lưu vào CSDL
  @Deprecated('includeFromJson and includeToJson not supported, use custom logic')
  final LockReason lockReasonCategory; // Luôn trả về một enum

  @Deprecated('includeFromJson and includeToJson not supported, use custom logic') 
  final String? customLockReason; // Chỉ có giá trị khi reason là 'other'

  const Customer({
    required this.cusId,
    required this.cusUsername,
    required this.cusPassword,
    required this.cusFullname,
    required this.cusGender,
    required this.cusPhone,
    required this.cusEmail,
    this.cusAvatar,
    required this.cusStatus,
    this.cusLockReason,
    required this.cusCreatedAt,
    this.cusUpdatedAt,
    this.cusDateOfBirth,
    this.cusNationalId,
    this.lockReasonCategory = LockReason.other,
    this.customLockReason,
  });

  factory Customer.empty() => Customer(
        cusId: '',
        cusUsername: '',
        cusPassword: '',
        cusFullname: '',
        cusGender: true, // Mặc định là true (true: Nam, false: Nữ)
        cusPhone: '',
        cusEmail: '',
        cusAvatar: null,
        cusStatus: UserStatus.active, // Có thể gán một giá trị mặc định
        cusLockReason: null,
        cusCreatedAt: DateTime.now(),
        cusUpdatedAt: null,
        cusDateOfBirth: null,
        cusNationalId: null,
        lockReasonCategory: LockReason.other,
        customLockReason: null,
      );

  // Hàm tiện ích để chuyển đổi từ Timestamp của Firebase sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) {
      return null;
    }
    // Firestore trả về Timestamp, không phải String
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Customer.fromMap(Map<String, dynamic> map, String documentId) {
    final lockReasonString = map['cus_lock_reason'] as String?;
    
    // Xử lý logic hiển thị lockReason
    LockReason lockReasonCategory = LockReason.other;
    String? customLockReason;
    
    if (lockReasonString != null && lockReasonString.isNotEmpty) {
      // Cố gắng chuyển chuỗi thành enum LockReason
      lockReasonCategory = LockReason.fromString(lockReasonString);
      
      // Nếu kết quả là LockReason.other, kiểm tra xem chuỗi gốc có phải là 'other' hay không
      if (lockReasonCategory == LockReason.other && lockReasonString != 'other') {
        // Đây là một lý do tùy chỉnh
        customLockReason = lockReasonString;
      }
    }
    
    return Customer(
      cusId: documentId, // Lưu documentId vào cusId
      cusUsername: map['cus_username'] ?? '',
      cusPassword: map['cus_password'] ?? '',
      cusFullname: map['cus_fullname'] ?? '',
      cusGender: map['cus_gender'] ?? true,
      cusPhone: map['cus_phone'] ?? '',
      cusEmail: map['cus_email'] ?? '',
      cusAvatar: map['cus_avatar'], // Gán thẳng, sẽ là null nếu không có
      // SỬA LẠI: Gọi trực tiếp hàm static `fromString` từ enum
      cusStatus: UserStatus.fromString(map['cus_status'] as String? ?? 'active'),
      cusLockReason: lockReasonString, // Lấy lý do khóa tài khoản
      cusCreatedAt: _toDateTime(map['cus_created_at']) ?? DateTime.now(),
      cusUpdatedAt: _toDateTime(map['cus_updated_at']),
      cusDateOfBirth: _toDateTime(map['cus_date_of_birth']),
      cusNationalId: map['cus_national_id'] as String?,
      lockReasonCategory: lockReasonCategory,
      customLockReason: customLockReason,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      // Bỏ 'cus_id' đi để tránh lưu dư thừa
      'cus_username': cusUsername,
      'cus_password': cusPassword,
      'cus_fullname': cusFullname,
      'cus_gender': cusGender,
      'cus_phone': cusPhone,
      'cus_email': cusEmail,
      'cus_avatar': cusAvatar,
      // SỬA LẠI: Dùng `.value` để lưu chuỗi đã định nghĩa trong enum
      'cus_status': cusStatus.value,
      'cus_lock_reason': cusLockReason, // Lưu lý do khóa tài khoản
      // Khi lưu, có thể dùng FieldValue.serverTimestamp() để Firebase tự điền giờ
      // Hoặc nếu tự quản lý:
      'cus_created_at': cusCreatedAt,
      'cus_updated_at': cusUpdatedAt,
      'cus_date_of_birth': cusDateOfBirth,
      'cus_national_id': cusNationalId,
    };
  }

  // copyWith đã được cập nhật để xử lý các trường nullable
  Customer copyWith({
    String? cusId,
    String? cusUsername,
    String? cusPassword,
    String? cusFullname,
    bool? cusGender,
    String? cusPhone,
    String? cusEmail,
    String? cusAvatar,
    UserStatus? cusStatus,
    String? cusLockReason,
    DateTime? cusCreatedAt,
    DateTime? cusUpdatedAt,
    DateTime? cusDateOfBirth,
    String? cusNationalId,
    LockReason? lockReasonCategory,
    String? customLockReason,
  }) {
    return Customer(
      cusId: cusId ?? this.cusId,
      cusUsername: cusUsername ?? this.cusUsername,
      cusPassword: cusPassword ?? this.cusPassword,
      cusFullname: cusFullname ?? this.cusFullname,
      cusGender: cusGender ?? this.cusGender,
      cusPhone: cusPhone ?? this.cusPhone,
      cusEmail: cusEmail ?? this.cusEmail,
      cusAvatar: cusAvatar ?? this.cusAvatar,
      cusStatus: cusStatus ?? this.cusStatus,
      cusLockReason: cusLockReason ?? this.cusLockReason,
      cusCreatedAt: cusCreatedAt ?? this.cusCreatedAt,
      cusUpdatedAt: cusUpdatedAt ?? this.cusUpdatedAt,
      cusDateOfBirth: cusDateOfBirth ?? this.cusDateOfBirth,
      cusNationalId: cusNationalId ?? this.cusNationalId,
      lockReasonCategory: lockReasonCategory ?? this.lockReasonCategory,
      customLockReason: customLockReason ?? this.customLockReason,
    );
  }

  // ✅ THÊM: Helper methods
  String get displayName => cusFullname.isNotEmpty ? cusFullname : cusUsername;
  String get genderDisplay => cusGender ? 'Nam' : 'Nữ';
  // SỬA LẠI: Gọi trực tiếp các getter đã có sẵn trong enum
  bool get isActive => cusStatus.isActive;
  bool get isLocked => cusStatus.isLocked;

  // ✅ IMPLEMENT BaseUserModel interface
  @override
  String get id => cusId;
  @override
  String get username => cusUsername;
  @override
  String get fullName => cusFullname;
  @override
  String get email => cusEmail;
  @override
  String get phone => cusPhone;
  @override
  bool get gender => cusGender;
  @override
  String? get avatarUrl => cusAvatar;
  @override
  UserRole get role => UserRole.customer;
  @override
  DateTime? get dateOfBirth => cusDateOfBirth;
  @override
  String? get nationalId => cusNationalId;

  /// Kiểm tra số điện thoại và email hợp lệ
  void validatePhoneAndEmail() {
    final phoneError = Validators.validatePhone(cusPhone);
    if (phoneError != null) {
      throw Exception(phoneError);
    }
    final emailError = Validators.validateEmail(cusEmail);
    if (emailError != null) {
      throw Exception(emailError);
    }
  }

  // ✅ THÊM: Validation tổng thể
  List<String> validateAll() {
    final errors = <String>[];

    final emailError = Validators.validateEmail(cusEmail);
    if (emailError != null) errors.add(emailError);

    final phoneError = Validators.validatePhone(cusPhone);
    if (phoneError != null) errors.add(phoneError);

    if (cusFullname.trim().length < 2) {
      errors.add('Họ tên phải có ít nhất 2 ký tự');
    }

    if (cusUsername.length < 3 || cusUsername.length > 20) {
      errors.add('Tên đăng nhập phải từ 3-20 ký tự');
    }

    return errors;
  }

  // Các hàm còn lại giữ nguyên
  @override
  String toString() => 'Customer(cusId: $cusId, cusUsername: $cusUsername)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Customer && other.cusId == cusId);

  @override
  int get hashCode => cusId.hashCode;
}
