//file: lib/data/models/tour_guide_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import '../../core/utils/enums/user_status.dart';
import '../../core/utils/enums/user_role.dart';
import 'base/base_user_model.dart';

@immutable
class TourGuide implements BaseUserModel {
  final String tgId; // VD: HDV0001
  final String tgUsername;
  final String tgPassword;
  final String tgFullname;
  final bool tgGender;
  final DateTime tgDateOfBirth;
  final String tgNationalId;
  final String tgPhone;
  final String tgEmail;
  final DateTime tgHireDate;
  final String? tgAvatar;
  final String tgAddress;
  final UserStatus tgStatus;
  final String? tgLockReason;
  final DateTime tgCreatedAt; // Bắt buộc, không nullable
  final DateTime? tgUpdatedAt;

  /// Constructor chính, dùng để khởi tạo một đối tượng TourGuide.
  const TourGuide({
    required this.tgId,
    required this.tgUsername,
    required this.tgPassword,
    required this.tgFullname,
    required this.tgGender,
    required this.tgDateOfBirth,
    required this.tgNationalId,
    required this.tgPhone,
    required this.tgEmail,
    required this.tgHireDate,
    this.tgAvatar,
    required this.tgAddress,
    required this.tgStatus,
    this.tgLockReason,
    required this.tgCreatedAt,
    this.tgUpdatedAt,
  });

  /// Tạo một đối tượng TourGuide rỗng (dùng cho khởi tạo mặc định).
  factory TourGuide.empty() => TourGuide(
        tgId: '',
        tgUsername: '',
        tgPassword: '',
        tgFullname: '',
        tgGender: true, // Mặc định là true (true: Nam, false: Nữ)
        tgDateOfBirth: DateTime(2000, 1, 1), // do DateTime không nullable
        tgNationalId: '',
        tgPhone: '',
        tgEmail: '',
        tgHireDate: DateTime(2020, 1, 1), // do DateTime không nullable
        tgAvatar: null,
        tgAddress: '',
        tgStatus: UserStatus.active, // Mặc định là active
        tgLockReason: null,
        tgCreatedAt: DateTime.now(),
        tgUpdatedAt: null,
      );

  /// Hàm tiện ích chuyển đổi Timestamp của Firestore sang DateTime.
  /// Nếu truyền vào null thì trả về null.
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    // Firestore lưu ngày giờ dạng Timestamp, cần chuyển sang DateTime
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo một đối tượng TourGuide từ Map (dữ liệu lấy từ Firestore hoặc API).
  /// - map: Map<String, dynamic> lấy từ Firestore.
  /// - documentId: id của document (Firestore không lưu id trong map).
  factory TourGuide.fromMap(Map<String, dynamic> map, String documentId) {
    final dob = _toDateTime(map['tour_guide_date_of_birth']);
    final hireDate = _toDateTime(map['tour_guide_hire_date']);
    if (dob == null || hireDate == null) {
      throw ArgumentError(
          'Ngày sinh và ngày vào làm là bắt buộc, không được để trống!');
    }

    return TourGuide(
      tgId: documentId,
      tgUsername: map['tour_guide_username'] ?? '',
      tgPassword: map['tour_guide_password'] ?? '',
      tgFullname: map['tour_guide_fullname'] ?? '',
      tgGender: map['tour_guide_gender'] ?? true,
      tgDateOfBirth: dob,
      tgNationalId: map['tour_guide_national_id'] ?? '',
      tgPhone: map['tour_guide_phone'] ?? '',
      tgEmail: map['tour_guide_email'] ?? '',
      tgHireDate: hireDate,
      tgAvatar: map['tour_guide_avatar'],
      tgAddress: map['tour_guide_address'],
      tgStatus: UserStatus.fromString(
          map['tour_guide_status'] as String? ?? 'active'),
      tgLockReason: map['tour_guide_lock_reason'],
      tgCreatedAt: _toDateTime(map['tour_guide_created_at']) ?? DateTime.now(),
      tgUpdatedAt: _toDateTime(map['tour_guide_updated_at']),
    );
  }

  /// Chuyển đối tượng TourGuide thành Map (để lưu lên Firestore hoặc gửi API).
  /// Lưu ý: các trường DateTime sẽ được lưu dạng DateTime, Firestore sẽ tự chuyển thành Timestamp.
  Map<String, dynamic> toMap() {
    return {
      'tour_guide_username': tgUsername,
      'tour_guide_password': tgPassword,
      'tour_guide_fullname': tgFullname,
      'tour_guide_gender': tgGender,
      'tour_guide_date_of_birth': tgDateOfBirth,
      'tour_guide_national_id': tgNationalId,
      'tour_guide_phone': tgPhone,
      'tour_guide_email': tgEmail,
      'tour_guide_hire_date': tgHireDate,
      'tour_guide_avatar': tgAvatar,
      'tour_guide_address': tgAddress,
      'tour_guide_status': tgStatus.value,
      'tour_guide_lock_reason': tgLockReason,
      'tour_guide_created_at': tgCreatedAt,
      'tour_guide_updated_at': tgUpdatedAt,
    };
  }

  /// Tạo một bản sao của TourGuide, cho phép thay đổi một số trường.
  /// Ví dụ: tourGuide.copyWith(tourGuideFullname: 'Tên mới')
  TourGuide copyWith({
    String? tgId,
    String? tgUsername,
    String? tgPassword,
    String? tgFullname,
    bool? tgGender,
    DateTime? tgDateOfBirth,
    String? tgNationalId,
    String? tgPhone,
    String? tgEmail,
    DateTime? tgHireDate,
    String? tgAvatar,
    String? tgAddress,
    UserStatus? tgStatus,
    String? tgLockReason,
    DateTime? tgCreatedAt,
    DateTime? tgUpdatedAt,
  }) {
    return TourGuide(
      tgId: tgId ?? this.tgId,
      tgUsername: tgUsername ?? this.tgUsername,
      tgPassword: tgPassword ?? this.tgPassword,
      tgFullname: tgFullname ?? this.tgFullname,
      tgGender: tgGender ?? this.tgGender,
      tgDateOfBirth: tgDateOfBirth ?? this.tgDateOfBirth,
      tgNationalId: tgNationalId ?? this.tgNationalId,
      tgPhone: tgPhone ?? this.tgPhone,
      tgEmail: tgEmail ?? this.tgEmail,
      tgHireDate: tgHireDate ?? this.tgHireDate,
      tgAvatar: tgAvatar ?? this.tgAvatar,
      tgAddress: tgAddress ?? this.tgAddress,
      tgStatus: tgStatus ?? this.tgStatus,
      tgLockReason: tgLockReason ?? this.tgLockReason,
      tgCreatedAt: tgCreatedAt ?? this.tgCreatedAt,
      tgUpdatedAt: tgUpdatedAt ?? this.tgUpdatedAt,
    );
  }

  /// Kiểm tra hợp lệ
  void validate() {
    final dobError = Validators.validateDateOfBirth(tgDateOfBirth, minAge: 18);
    if (dobError != null) {
      throw Exception(dobError);
    }

    final hireDateError = Validators.validateHireDate(
      dob: tgDateOfBirth,
      hireDate: tgHireDate,
    );
    if (hireDateError != null) {
      throw Exception(hireDateError);
    }

    final phoneError = Validators.validatePhone(tgPhone);
    if (phoneError != null) {
      throw Exception(phoneError);
    }

    final emailError = Validators.validateEmail(tgEmail);
    if (emailError != null) {
      throw Exception(emailError);
    }

    final cccdError = Validators.validateCCCD(
      cccd: tgNationalId,
      dateOfBirth: tgDateOfBirth,
      isRequiredByDefault: true,
    );
    if (cccdError != null) {
      throw Exception(cccdError);
    }
  }

  /// Hiển thị thông tin cơ bản của hướng dẫn viên (dùng cho debug/log).
  @override
  String toString() => 'TourGuide(tgId: $tgId, tgUsername: $tgUsername)';

  /// So sánh hai đối tượng TourGuide dựa trên tourGuideId.
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is TourGuide && other.tgId == tgId);

  // ✅ THÊM: Helper methods
  String get displayName => tgFullname.isNotEmpty ? tgFullname : tgUsername;
  String get genderDisplay => tgGender ? 'Nam' : 'Nữ';
  bool get isActive => tgStatus.isActive;
  bool get isLocked => tgStatus.isLocked;
  int get age {
    final now = DateTime.now();
    int age = now.year - tgDateOfBirth.year;
    if (now.month < tgDateOfBirth.month ||
        (now.month == tgDateOfBirth.month && now.day < tgDateOfBirth.day)) {
      age--;
    }
    return age;
  }

  // ✅ IMPLEMENT BaseUserModel interface
  @override
  String get id => tgId;
  @override
  String get username => tgUsername;
  @override
  String get fullName => tgFullname;
  @override
  String get email => tgEmail;
  @override
  String get phone => tgPhone;
  @override
  bool get gender => tgGender;
  @override
  String? get avatarUrl => tgAvatar;
  @override
  UserRole get role => UserRole.guide;
  @override
  DateTime? get dateOfBirth => tgDateOfBirth;
  @override
  String? get nationalId => tgNationalId;

  // ✅ THÊM: Validation tổng thể
  List<String> validateAll() {
    final errors = <String>[];

    final emailError = Validators.validateEmail(tgEmail);
    if (emailError != null) errors.add(emailError);

    final phoneError = Validators.validatePhone(tgPhone);
    if (phoneError != null) errors.add(phoneError);

    if (tgFullname.trim().length < 2) {
      errors.add('Họ tên phải có ít nhất 2 ký tự');
    }

    if (tgUsername.length < 3 || tgUsername.length > 20) {
      errors.add('Tên đăng nhập phải từ 3-20 ký tự');
    }

    if (tgAddress.trim().length < 10) {
      errors.add('Địa chỉ phải có ít nhất 10 ký tự');
    }

    final dobError = Validators.validateDateOfBirth(tgDateOfBirth, minAge: 18);
    if (dobError != null) errors.add(dobError);

    final hireDateError = Validators.validateHireDate(
      dob: tgDateOfBirth,
      hireDate: tgHireDate,
    );
    if (hireDateError != null) errors.add(hireDateError);

    final cccdError = Validators.validateCCCD(
      cccd: tgNationalId,
      dateOfBirth: tgDateOfBirth,
      isRequiredByDefault: true,
    );
    if (cccdError != null) errors.add(cccdError);

    return errors;
  }

  /// Hash code dựa trên tourGuideId.
  @override
  int get hashCode => tgId.hashCode;
}

/*
Giải thích thêm:
-----------------
- Model này giúp bạn dễ dàng chuyển đổi qua lại giữa dữ liệu lấy từ Firestore (hoặc API) và đối tượng trong code.
- Việc dùng immutable (không thay đổi được sau khi tạo) giúp code an toàn, dễ kiểm soát lỗi.
- Các trường nullable (có thể null) phù hợp với thực tế khi dữ liệu có thể chưa đầy đủ.
- Hàm fromMap và toMap giúp thao tác với Firestore thuận tiện, tránh lỗi mapping thủ công.
- Hàm copyWith giúp tạo bản sao với một số trường thay đổi, rất hữu ích khi cập nhật dữ liệu.

Ví dụ sử dụng:
-----------------
final map = {
  'tour_guide_username': 'guide1',
  'tour_guide_password': '123456',
  'tour_guide_fullname': 'Nguyễn Văn B',
  'tour_guide_gender': 'male',
  'tour_guide_national_id': '123456789',
  'tour_guide_phone': '0987654321',
  'tour_guide_email': 'guide1@email.com',
  'tour_guide_status': 'active',
};
final guide = TourGuide.fromMap(map, 'id456');
print(guide.tgFullname); // Kết quả: Nguyễn Văn B

final newGuide = guide.copyWith(tgFullname: 'Nguyễn Văn C');
print(newGuide.tgFullname); // Kết quả: Nguyễn Văn C

final map2 = guide.toMap();
print(map2['tour_guide_username']); // Kết quả: guide1
*/