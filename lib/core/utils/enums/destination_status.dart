/// Enum định nghĩa các trạng thái địa điểm du lịch trong hệ thống
enum DestinationStatus {
  /// Địa điểm đang hoạt động bình thường, mở cửa và đã được xác thực.
  ///
  /// **Hành vi hệ thống:**
  /// - Hiển thị bình thường cho khách hàng trong danh sách địa điểm
  /// - Admin có thể thêm vào các tour mới
  /// - Có thể được tìm kiếm và lọc bình thường
  /// - Hiển thị đầy đủ thông tin và hình ảnh
  active('active'),

  /// Địa điểm đang tạm thời đóng cửa (sửa chữa, lý do mùa vụ...).
  ///
  /// **Hành vi hệ thống:**
  /// - Vẫn hiển thị cho khách hàng nhưng kèm theo cảnh báo "Tạm đóng cửa"
  /// - Admin KHÔNG thể thêm vào các tour mới
  /// - Có thể được tìm kiếm nhưng với cảnh báo trạng thái
  /// - Hiển thị thông tin nhưng với badge cảnh báo màu cam
  inactive('inactive'),

  /// Địa điểm đã bị "xóa mềm" (đóng cửa vĩnh viễn, không còn phù hợp).
  /// Dữ liệu được giữ lại cho mục đích lịch sử.
  ///
  /// **Hành vi hệ thống:**
  /// - Hoàn toàn bị ẩn khỏi khách hàng
  /// - KHÔNG thể được sử dụng trong các tour mới
  /// - Chỉ Admin mới có thể xem trong một bộ lọc riêng
  /// - Dữ liệu được giữ lại cho mục đích báo cáo và lịch sử
  archived('archived');

  const DestinationStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static DestinationStatus fromString(String value) {
    return DestinationStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => DestinationStatus.inactive, // Default fallback
    );
  }

  /// Kiểm tra xem địa điểm có đang hoạt động không
  bool get isActive => this == DestinationStatus.active;

  /// Kiểm tra xem địa điểm có tạm đóng cửa không
  bool get isInactive => this == DestinationStatus.inactive;

  /// Kiểm tra xem địa điểm có bị lưu trữ không
  bool get isArchived => this == DestinationStatus.archived;

  /// Kiểm tra xem địa điểm có thể hiển thị cho khách hàng không
  bool get isVisibleToCustomer =>
      this == DestinationStatus.active || this == DestinationStatus.inactive;

  /// Kiểm tra xem địa điểm có thể thêm vào tour mới không
  bool get canAddToTour => this == DestinationStatus.active;

  /// Kiểm tra xem địa điểm có thể chỉnh sửa không
  bool get canEdit =>
      this == DestinationStatus.active || this == DestinationStatus.inactive;

  /// Kiểm tra xem địa điểm có cần cảnh báo không
  bool get needsWarning => this == DestinationStatus.inactive;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case DestinationStatus.active:
        return 'Đang hoạt động';
      case DestinationStatus.inactive:
        return 'Tạm đóng cửa';
      case DestinationStatus.archived:
        return 'Đã lưu trữ';
    }
  }

  /// Lấy mô tả chi tiết trạng thái
  String get description {
    switch (this) {
      case DestinationStatus.active:
        return 'Địa điểm đang mở cửa và hoạt động bình thường';
      case DestinationStatus.inactive:
        return 'Địa điểm tạm thời đóng cửa (sửa chữa, mùa vụ...)';
      case DestinationStatus.archived:
        return 'Địa điểm đã đóng cửa vĩnh viễn hoặc không còn phù hợp';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case DestinationStatus.active:
        return '#4CAF50'; // Green
      case DestinationStatus.inactive:
        return '#FF9800'; // Orange
      case DestinationStatus.archived:
        return '#9E9E9E'; // Grey
    }
  }

  /// Lấy icon tương ứng với trạng thái
  String get iconName {
    switch (this) {
      case DestinationStatus.active:
        return 'location_on';
      case DestinationStatus.inactive:
        return 'location_off';
      case DestinationStatus.archived:
        return 'archive';
    }
  }

  /// Lấy badge text để hiển thị cảnh báo
  String? get warningBadge {
    switch (this) {
      case DestinationStatus.active:
        return null; // Không có cảnh báo
      case DestinationStatus.inactive:
        return 'Tạm đóng cửa';
      case DestinationStatus.archived:
        return 'Đã lưu trữ';
    }
  }

  @override
  String toString() => value;
}
