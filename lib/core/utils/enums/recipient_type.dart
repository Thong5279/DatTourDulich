/// Loại người dùng nhận thông báo.
enum RecipientType {
  /// Khách hàng
  customer('customer'),

  /// Quản trị viên
  admin('admin'),

  /// Hướng dẫn viên
  tour_guide('tour_guide');

  const RecipientType(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static RecipientType fromString(String value) {
    return RecipientType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => RecipientType.customer, // Default fallback
    );
  }

  /// Kiểm tra xem có phải khách hàng không
  bool get isCustomer => this == RecipientType.customer;

  /// Kiểm tra xem có phải admin không
  bool get isAdmin => this == RecipientType.admin;

  /// Kiểm tra xem có phải hướng dẫn viên không
  bool get isTourGuide => this == RecipientType.tour_guide;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case RecipientType.customer:
        return 'Khách hàng';
      case RecipientType.admin:
        return 'Quản trị viên';
      case RecipientType.tour_guide:
        return 'Hướng dẫn viên';
    }
  }

  /// Lấy màu sắc tương ứng với loại người dùng
  String get colorHex {
    switch (this) {
      case RecipientType.customer:
        return '#2196F3'; // Blue
      case RecipientType.admin:
        return '#F44336'; // Red
      case RecipientType.tour_guide:
        return '#4CAF50'; // Green
    }
  }

  /// Lấy icon tương ứng với loại người dùng
  String get iconName {
    switch (this) {
      case RecipientType.customer:
        return 'person';
      case RecipientType.admin:
        return 'admin_panel_settings';
      case RecipientType.tour_guide:
        return 'support_agent';
    }
  }

  @override
  String toString() => value;
}
