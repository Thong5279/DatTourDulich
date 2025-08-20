//file: lib/data/models/admin_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import '../../core/utils/enums/user_role.dart';
import 'base/base_user_model.dart';
// Giải thích:
// Thư viện này được import để sử dụng annotation @immutable.
// @immutable giúp đánh dấu class là bất biến (immutable),
// tức là sau khi khởi tạo, các thuộc tính của object không được thay đổi.
// Điều này giúp code an toàn, dễ debug, dễ maintain và tuân thủ best practice của Flutter/Dart.

@immutable
class Admin implements BaseUserModel {
  final String adId; // VD: AD001
  final String adUsername;
  final String adPassword;
  final String adFullname;
  final bool adGender;
  final String adPhone;
  final String adEmail;
  final String? adAvatar; // avatar có thể null
  final DateTime? adDateOfBirth; // Ngày sinh
  final String? adNationalId; // Số CCCD

  const Admin({
    required this.adId,
    required this.adUsername,
    required this.adPassword,
    required this.adFullname,
    required this.adGender,
    required this.adPhone,
    required this.adEmail,
    this.adAvatar,
    this.adDateOfBirth,
    this.adNationalId,
  });

  factory Admin.empty() => const Admin(
        adId: '',
        adUsername: '',
        adPassword: '',
        adFullname: '',
        adGender: true, // Mặc định là true (true: Nam, false: Nữ)
        adPhone: '',
        adEmail: '',
        adAvatar: null,
        adDateOfBirth: null,
        adNationalId: null,
      );

  // Hàm tiện ích để chuyển đổi từ Timestamp của Firebase sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) {
      return null;
    }
    // Firestore trả về Timestamp, không phải String
    if (timestamp is Timestamp) {
      return timestamp.toDate();
    }
    return null;
  }

  /// Chuyển đổi từ Map (snake_case) của Firebase sang đối tượng Admin (camelCase)
  /// Chuyển đổi từ Map (kiểu dữ liệu giống như JSON) sang đối tượng Admin
  /// Ví dụ: khi lấy dữ liệu từ Firebase, dữ liệu sẽ có dạng Map như sau:
  /// {
  ///   'ad_username': 'admin1',
  ///   'ad_password': '123456',
  ///   'ad_fullname': 'Nguyễn Văn A',
  ///   'ad_gender': 'male',
  ///   'ad_phone': '0123456789',
  ///   'ad_email': 'admin1@email.com',
  ///   'ad_avatar': 'link_avatar.png'
  /// }
  /// Khi đó, dùng Admin.fromMap(map, documentId) để tạo ra đối tượng Admin
  factory Admin.fromMap(Map<String, dynamic> map, String documentId) {
    return Admin(
      adId: documentId,
      adUsername: map['ad_username'] ?? '',
      adPassword: map['ad_password'] ?? '',
      adFullname: map['ad_fullname'] ?? '',
      adGender: map['ad_gender'] == null 
          ? true 
          : (map['ad_gender'] is bool 
              ? map['ad_gender'] 
              : (map['ad_gender'].toString().toLowerCase() == 'male' || 
                 map['ad_gender'].toString().toLowerCase() == 'true')),
      adPhone: map['ad_phone'] ?? '',
      adEmail: map['ad_email'] ?? '',
      adAvatar: map['ad_avatar'],
      adDateOfBirth: _toDateTime(map['ad_date_of_birth']),
      adNationalId: map['ad_national_id'] as String?,
    );
  }

  /// Chuyển đổi từ đối tượng Admin sang Map (để lưu lên Firebase hoặc gửi API)
  /// Ví dụ: admin.toMap() sẽ trả về Map như trên
  Map<String, dynamic> toMap() {
    return {
      'ad_username': adUsername,
      'ad_password': adPassword,
      'ad_fullname': adFullname,
      'ad_gender': adGender,
      'ad_phone': adPhone,
      'ad_email': adEmail,
      'ad_avatar': adAvatar,
      'ad_date_of_birth': adDateOfBirth,
      'ad_national_id': adNationalId,
    };
  }

  /// Tạo một bản sao của Admin, cho phép thay đổi một số trường
  /// Ví dụ: admin.copyWith(adFullname: 'Tên mới') sẽ tạo ra Admin mới với tên mới
  Admin copyWith({
    String? adId,
    String? adUsername,
    String? adPassword,
    String? adFullname,
    bool? adGender,
    String? adPhone,
    String? adEmail,
    String? adAvatar,
    DateTime? adDateOfBirth,
    String? adNationalId,
  }) {
    return Admin(
      adId: adId ?? this.adId,
      adUsername: adUsername ?? this.adUsername,
      adPassword: adPassword ?? this.adPassword,
      adFullname: adFullname ?? this.adFullname,
      adGender: adGender ?? this.adGender,
      adPhone: adPhone ?? this.adPhone,
      adEmail: adEmail ?? this.adEmail,
      adAvatar: adAvatar ?? this.adAvatar,
      adDateOfBirth: adDateOfBirth ?? this.adDateOfBirth,
      adNationalId: adNationalId ?? this.adNationalId,
    );
  }

  /// Kiểm tra số điện thoại và email hợp lệ
  void validatePhoneAndEmail() {
    final phoneError = Validators.validatePhone(adPhone);
    if (phoneError != null) {
      throw Exception(phoneError);
    }
    final emailError = Validators.validateEmail(adEmail);
    if (emailError != null) {
      throw Exception(emailError);
    }
  }

  // ✅ THÊM: Helper methods
  String get displayName => adFullname.isNotEmpty ? adFullname : adUsername;
  String get genderDisplay => adGender ? 'Nam' : 'Nữ';

  // ✅ IMPLEMENT BaseUserModel interface
  @override
  String get id => adId;
  @override
  String get username => adUsername;
  @override
  String get fullName => adFullname;
  @override
  String get email => adEmail;
  @override
  String get phone => adPhone;
  @override
  bool get gender => adGender;
  @override
  String? get avatarUrl => adAvatar;
  @override
  UserRole get role => UserRole.admin;
  @override
  DateTime? get dateOfBirth => adDateOfBirth;
  @override
  String? get nationalId => adNationalId;

  // ✅ THÊM: Validation tổng thể
  List<String> validateAll() {
    final errors = <String>[];

    final emailError = Validators.validateEmail(adEmail);
    if (emailError != null) errors.add(emailError);

    final phoneError = Validators.validatePhone(adPhone);
    if (phoneError != null) errors.add(phoneError);

    if (adFullname.trim().length < 2) {
      errors.add('Họ tên phải có ít nhất 2 ký tự');
    }

    return errors;
  }

  // Các hàm tiện ích khác
  @override
  String toString() =>
      'Admin(adId: $adId, adUsername: $adUsername, adFullname: $adFullname)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Admin && other.adId == adId);

  @override
  int get hashCode => adId.hashCode;
}

/* Giải thích về hashCode:
----------------------
- Dòng code: int get hashCode => adId.hashCode;
- Đây là override thuộc tính hashCode của class Admin.
- hashCode là một số nguyên đại diện duy nhất cho một object, dùng để so sánh nhanh hoặc lưu trữ object trong Set, Map.
- adId.hashCode là mã số nguyên được tính toán từ chuỗi adId (Dart tự động sinh ra).
- Khi ghi như vậy, bạn nói với Dart rằng: “Mỗi object Admin sẽ có hashCode giống nhau nếu cùng adId.”
- Điều này giúp hai object Admin có cùng adId thì được coi là giống nhau khi lưu trong Set hoặc làm key của Map.
- Đảm bảo tính nhất quán với hàm so sánh == (cũng override theo adId).
 Ví dụ:
final a1 = Admin(adId: 'AD001', adUsername: 'admin1', adPassword: '', adFullname: '', adGender: '', adPhone: '', adEmail: '', adAvatar: null);
final a2 = Admin(adId: 'AD001', adUsername: 'admin1', adPassword: '', adFullname: '', adGender: '', adPhone: '', adEmail: '', adAvatar: null);
print(a1 == a2); // true
print(a1.hashCode == a2.hashCode); // true
final set = {a1, a2};
print(set.length); // 1 (vì hashCode giống nhau, coi là 1 object)
*/

/*
Giải thích:
- Đoạn code trên là một "model" đại diện cho tài khoản admin trong ứng dụng.
- Model này giúp bạn dễ dàng chuyển đổi qua lại giữa dữ liệu lấy từ Firebase (hoặc API) và đối tượng trong code.
- Việc dùng immutable (không thay đổi được sau khi tạo) giúp code an toàn, dễ kiểm soát lỗi.

Ví dụ sử dụng:
-----------------
final map = {
  'ad_username': 'admin1',
  'ad_password': '123456',
  'ad_fullname': 'Nguyễn Văn A',
  'ad_gender': 'male',
  'ad_phone': '0123456789',
  'ad_email': 'admin1@email.com',
  'ad_avatar': 'link_avatar.png'
};
final admin = Admin.fromMap(map, 'id123');
print(admin.adFullname); // Kết quả: Nguyễn Văn A

final newAdmin = admin.copyWith(adFullname: 'Nguyễn Văn B');
print(newAdmin.adFullname); // Kết quả: Nguyễn Văn B

final map2 = admin.toMap();
print(map2['ad_username']); // Kết quả: admin1

Lưu ý:
- Nếu dùng cho sản phẩm thực tế, không nên lưu mật khẩu dạng plain text (nên mã hóa).
- Nếu muốn truyền/nhận dữ liệu dạng JSON, có thể bổ sung hàm fromJson/toJson (tương tự fromMap/toMap).
*/

