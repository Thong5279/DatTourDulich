/// Enum định nghĩa các trạng thái tour trong hệ thống
enum TourStatus {
  /// Tour đang hoạt động
  active('active'),

  /// Tour không hoạt động
  inactive('inactive'),

  /// Tour đang soạn thảo
  draft('draft');

  const TourStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static TourStatus fromString(String value) {
    return TourStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => TourStatus.draft, // Default fallback
    );
  }

  /// Kiểm tra xem tour có đang hoạt động không
  bool get isActive => this == TourStatus.active;

  /// Kiểm tra xem tour có không hoạt động không
  bool get isInactive => this == TourStatus.inactive;

  /// Kiểm tra xem tour có đang soạn thảo không
  bool get isDraft => this == TourStatus.draft;

  /// Kiểm tra xem tour có thể đặt không
  bool get canBook => this == TourStatus.active;

  /// Kiểm tra xem tour có thể chỉnh sửa không
  bool get canEdit => this == TourStatus.draft || this == TourStatus.inactive;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case TourStatus.active:
        return 'Hoạt động';
      case TourStatus.inactive:
        return 'Tạm dừng';
      case TourStatus.draft:
        return 'Bản nháp';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case TourStatus.active:
        return '#4CAF50'; // Green
      case TourStatus.inactive:
        return '#9E9E9E'; // Grey
      case TourStatus.draft:
        return '#FF9800'; // Orange
    }
  }

  /// Lấy icon tương ứng với trạng thái
  String get iconName {
    switch (this) {
      case TourStatus.active:
        return 'check_circle';
      case TourStatus.inactive:
        return 'pause_circle';
      case TourStatus.draft:
        return 'edit';
    }
  }

  @override
  String toString() => value;
}
