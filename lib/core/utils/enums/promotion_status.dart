/// Enum định nghĩa các trạng thái khuyến mãi do Admin quản lý trong hệ thống
/// 
/// Chỉ bao gồm 2 trạng thái tĩnh mà Admin có thể điều khiển:
/// - active: Admin cho phép khuyến mãi hoạt động
/// - inactive: Admin tạm dừng khuyến mãi
/// 
/// Trạng thái động (upcoming, expired) được tính toán bởi ComputedPromotionState
enum PromotionStatus {
  /// Admin cho phép khuyến mãi hoạt động
  active('active'),

  /// Admin tạm dừng khuyến mãi (dù vẫn còn hạn)
  inactive('inactive');

  const PromotionStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static PromotionStatus fromString(String value) {
    return PromotionStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => PromotionStatus.inactive, // Default fallback
    );
  }

  /// Kiểm tra xem Admin có cho phép khuyến mãi hoạt động không
  bool get isActive => this == PromotionStatus.active;

  /// Kiểm tra xem khuyến mãi có bị Admin tạm dừng không
  bool get isInactive => this == PromotionStatus.inactive;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case PromotionStatus.active:
        return 'Được phép hoạt động';
      case PromotionStatus.inactive:
        return 'Tạm dừng bởi Admin';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case PromotionStatus.active:
        return '#4CAF50'; // Green - Admin cho phép
      case PromotionStatus.inactive:
        return '#9E9E9E'; // Grey - Admin tạm dừng
    }
  }

  /// Lấy icon tương ứng với trạng thái
  String get iconName {
    switch (this) {
      case PromotionStatus.active:
        return 'local_offer'; // Icon khuyến mãi
      case PromotionStatus.inactive:
        return 'pause_circle'; // Icon tạm dừng
    }
  }

  @override
  String toString() => value;
}
