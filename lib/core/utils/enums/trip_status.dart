/// Enum định nghĩa các trạng thái chuyến đi trong hệ thống
enum TripStatus {
  /// Chuyến đi sắp diễn ra và đang nhận khách.
  ///
  /// **Hành vi hệ thống:**
  /// - Hiển thị trong danh sách chuyến đi sắp tới
  /// - Khách hàng có thể đặt chỗ và thanh toán
  /// - Admin có thể quản lý danh sách khách hàng
  /// - Hiển thị số chỗ còn trống
  /// - Có thể gửi thông báo nhắc nhở cho khách hàng
  upcoming('upcoming'),

  /// Đã đủ số lượng khách tối đa, không nhận thêm.
  ///
  /// **Hành vi hệ thống:**
  /// - Hiển thị "Hết chỗ" hoặc "Đã đầy"
  /// - Khách hàng KHÔNG thể đặt chỗ mới
  /// - Vẫn hiển thị trong danh sách nhưng với trạng thái đầy
  /// - Có thể có danh sách chờ (waiting list)
  /// - Admin có thể quản lý danh sách khách hàng hiện tại
  full('full'),

  /// Chuyến đi đang trong quá trình diễn ra.
  ///
  /// **Hành vi hệ thống:**
  /// - Không cho phép đặt chỗ mới
  /// - Hiển thị thông tin real-time về chuyến đi
  /// - Có thể gửi thông báo cập nhật cho khách hàng
  /// - Tour guide có thể cập nhật trạng thái và ghi chú
  /// - Khách hàng có thể xem lịch trình thực tế
  on_going('on_going'),

  /// Chuyến đi đã kết thúc thành công.
  ///
  /// **Hành vi hệ thống:**
  /// - Hiển thị trong lịch sử chuyến đi
  /// - Khách hàng có thể đánh giá và viết review
  /// - Có thể gửi email cảm ơn và khuyến mãi cho chuyến đi tiếp theo
  /// - Dữ liệu được lưu trữ cho báo cáo và thống kê
  /// - Tour guide có thể upload ảnh và ghi chú cuối chuyến
  completed('completed'),

  /// Chuyến đi đã bị hủy bởi công ty.
  ///
  /// **Hành vi hệ thống:**
  /// - Hiển thị thông báo hủy chuyến cho khách hàng
  /// - Tự động hoàn tiền hoặc chuyển đổi sang chuyến đi khác
  /// - Gửi email thông báo hủy và hướng dẫn hoàn tiền
  /// - Lưu trữ lý do hủy chuyến
  /// - Có thể áp dụng chính sách bồi thường
  cancelled('cancelled');

  const TripStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static TripStatus fromString(String value) {
    return TripStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => TripStatus.upcoming, // Default fallback
    );
  }

  /// Kiểm tra xem chuyến đi có sắp diễn ra không
  bool get isUpcoming => this == TripStatus.upcoming;

  /// Kiểm tra xem chuyến đi có đầy khách không
  bool get isFull => this == TripStatus.full;

  /// Kiểm tra xem chuyến đi có đang diễn ra không
  bool get isOnGoing => this == TripStatus.on_going;

  /// Kiểm tra xem chuyến đi có đã hoàn thành không
  bool get isCompleted => this == TripStatus.completed;

  /// Kiểm tra xem chuyến đi có bị hủy không
  bool get isCancelled => this == TripStatus.cancelled;

  /// Kiểm tra xem chuyến đi có thể đặt chỗ không
  bool get canBook => this == TripStatus.upcoming;

  /// Kiểm tra xem chuyến đi có thể hủy không (bởi khách hàng)
  bool get canCancel => this == TripStatus.upcoming;

  /// Kiểm tra xem chuyến đi có thể chỉnh sửa không (bởi Admin)
  bool get canEdit => this == TripStatus.upcoming || this == TripStatus.full;

  /// Kiểm tra xem chuyến đi có thể đánh giá không
  bool get canReview => this == TripStatus.completed;

  /// Kiểm tra xem chuyến đi có đang hoạt động không (upcoming hoặc full)
  bool get isActive => this == TripStatus.upcoming || this == TripStatus.full;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case TripStatus.upcoming:
        return 'Sắp diễn ra';
      case TripStatus.full:
        return 'Đã hết chỗ';
      case TripStatus.on_going:
        return 'Đang diễn ra';
      case TripStatus.completed:
        return 'Đã hoàn thành';
      case TripStatus.cancelled:
        return 'Đã hủy';
    }
  }

  /// Lấy mô tả chi tiết trạng thái
  String get description {
    switch (this) {
      case TripStatus.upcoming:
        return 'Chuyến đi sắp diễn ra và đang nhận khách';
      case TripStatus.full:
        return 'Đã đủ số lượng khách tối đa, không nhận thêm';
      case TripStatus.on_going:
        return 'Chuyến đi đang trong quá trình diễn ra';
      case TripStatus.completed:
        return 'Chuyến đi đã kết thúc thành công';
      case TripStatus.cancelled:
        return 'Chuyến đi đã bị hủy bởi công ty';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case TripStatus.upcoming:
        return '#2196F3'; // Blue
      case TripStatus.full:
        return '#FF9800'; // Orange
      case TripStatus.on_going:
        return '#4CAF50'; // Green
      case TripStatus.completed:
        return '#9E9E9E'; // Grey
      case TripStatus.cancelled:
        return '#F44336'; // Red
    }
  }

  /// Lấy icon tương ứng với trạng thái
  String get iconName {
    switch (this) {
      case TripStatus.upcoming:
        return 'schedule';
      case TripStatus.full:
        return 'event_busy';
      case TripStatus.on_going:
        return 'directions_walk';
      case TripStatus.completed:
        return 'check_circle';
      case TripStatus.cancelled:
        return 'cancel';
    }
  }

  /// Lấy badge text để hiển thị trạng thái
  String? get statusBadge {
    switch (this) {
      case TripStatus.upcoming:
        return null; // Không cần badge
      case TripStatus.full:
        return 'Hết chỗ';
      case TripStatus.on_going:
        return 'Đang diễn ra';
      case TripStatus.completed:
        return 'Hoàn thành';
      case TripStatus.cancelled:
        return 'Đã hủy';
    }
  }

  @override
  String toString() => value;
}
