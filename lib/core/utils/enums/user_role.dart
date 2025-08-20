/// Enum định nghĩa các vai trò người dùng trong hệ thống
enum UserRole {
  /// Khách vãng lai (chưa đăng nhập)
  guest('guest'),

  /// Quản trị viên hệ thống
  admin('admin'),

  /// Khách hàng
  customer('customer'),

  /// Hướng dẫn viên du lịch
  guide('guide');

  const UserRole(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => UserRole.guest, // Default fallback cho khách vãng lai
    );
  }

  /// Kiểm tra xem có phải guest không
  bool get isGuest => this == UserRole.guest;

  /// Kiểm tra xem có phải admin không
  bool get isAdmin => this == UserRole.admin;

  /// Kiểm tra xem có phải customer không
  bool get isCustomer => this == UserRole.customer;

  /// Kiểm tra xem có phải guide không
  bool get isGuide => this == UserRole.guide;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case UserRole.guest:
        return 'Khách vãng lai';
      case UserRole.admin:
        return 'Quản trị viên';
      case UserRole.customer:
        return 'Khách hàng';
      case UserRole.guide:
        return 'Hướng dẫn viên';
    }
  }

  @override
  String toString() => value;
}
