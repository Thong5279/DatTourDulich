import '../../../core/utils/enums/user_role.dart';

/// Một lớp trừu tượng (interface) định nghĩa các thuộc tính chung
/// mà tất cả các model người dùng (Admin, Customer, TourGuide) phải có.
/// Giúp cho việc xử lý người dùng ở tầng Controller và View trở nên nhất quán và an toàn.
abstract class BaseUserModel {
  String get id;
  String get username;
  String get fullName;
  String get email;
  String get phone;
  bool get gender;
  String? get avatarUrl;
  UserRole get role;
  DateTime? get dateOfBirth;
  String? get nationalId;
}