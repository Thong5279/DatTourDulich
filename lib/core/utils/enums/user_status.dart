/// Enum định nghĩa các trạng thái người dùng trong hệ thống
enum UserStatus {
  /// Hoạt động bình thường
  active('active'),

  /// Không hoạt động
  inactive('inactive'),

  /// Bị khóa
  locked('locked');

  const UserStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static UserStatus fromString(String value) {
    return UserStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => UserStatus.active, // Default fallback
    );
  }

  /// Kiểm tra xem có đang hoạt động không
  bool get isActive => this == UserStatus.active;

  /// Kiểm tra xem có bị khóa không
  bool get isLocked => this == UserStatus.locked;

  /// Kiểm tra xem có thể sử dụng hệ thống không
  bool get canUseSystem => this == UserStatus.active;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case UserStatus.active:
        return 'Đang hoạt động';
      case UserStatus.inactive:
        return 'Không hoạt động';
      case UserStatus.locked:
        return 'Bị khóa';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case UserStatus.active:
        return '#4CAF50'; // Green
      case UserStatus.inactive:
        return '#FF9800'; // Orange
      case UserStatus.locked:
        return '#F44336'; // Red
    }
  }

  @override
  String toString() => value;
}
