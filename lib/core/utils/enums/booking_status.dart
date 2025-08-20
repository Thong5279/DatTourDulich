//file: lib/core/utils/enums/booking_status.dart
/// Enum quản lý trạng thái xử lý của một đơn đặt tour.
/// 
/// **⚡ SIMPLIFIED BOOKING FLOW:**
/// - pending_payment → confirmed → completed/canceled
/// - Không có trạng thái chờ thanh toán 100% nữa
enum BookingStatus {
  /// Chờ thanh toán - Khách hàng đã tạo booking nhưng chưa thanh toán cọc
  pending_payment('pending_payment'),

  /// Xác nhận đã đặt cọc - Admin đã xác nhận nhận được tiền cọc
  confirmed('confirmed'),

  /// Đã hoàn thành - Tour đã kết thúc thành công
  completed('completed'),

  /// Đã hủy - Booking bị hủy bởi khách hàng hoặc admin
  canceled('canceled');

  const BookingStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static BookingStatus fromString(String value) {
    return BookingStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => BookingStatus.pending_payment, // Default fallback
    );
  }

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case BookingStatus.pending_payment:
        return 'Chờ thanh toán';
      case BookingStatus.confirmed:
        return 'Đã xác nhận';
      case BookingStatus.completed:
        return 'Đã hoàn thành';
      case BookingStatus.canceled:
        return 'Đã hủy';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case BookingStatus.pending_payment:
        return '#FF9800'; // Orange - chờ xử lý
      case BookingStatus.confirmed:
        return '#4CAF50'; // Green - đã xác nhận
      case BookingStatus.completed:
        return '#2196F3'; // Blue - hoàn thành
      case BookingStatus.canceled:
        return '#F44336'; // Red - đã hủy
    }
  }

  /// Lấy icon tương ứng với trạng thái
  String get iconName {
    switch (this) {
      case BookingStatus.pending_payment:
        return 'payment';
      case BookingStatus.confirmed:
        return 'check_circle';
      case BookingStatus.completed:
        return 'done_all';
      case BookingStatus.canceled:
        return 'cancel';
    }
  }

  /// Kiểm tra xem có đang chờ thanh toán không
  bool get isPendingPayment => this == BookingStatus.pending_payment;

  /// Kiểm tra xem có xác nhận đã đặt cọc không
  bool get isConfirmed => this == BookingStatus.confirmed;

  /// Kiểm tra xem có đã hoàn thành không
  bool get isCompleted => this == BookingStatus.completed;

  /// Kiểm tra xem có đã hủy không
  bool get isCanceled => this == BookingStatus.canceled;

  /// Kiểm tra xem có thể hủy không
  bool get canCancel =>
      this == BookingStatus.pending_payment || this == BookingStatus.confirmed;

  /// Kiểm tra xem có thể hoàn thành không
  bool get canComplete => this == BookingStatus.confirmed;

  /// Mô tả chi tiết về trạng thái
  String get description {
    switch (this) {
      case BookingStatus.pending_payment:
        return 'Đang chờ khách hàng thanh toán tiền đặt cọc 50%';
      case BookingStatus.confirmed:
        return 'Admin đã xác nhận nhận được tiền cọc 50%, booking được xác nhận';
      case BookingStatus.completed:
        return 'Tour đã hoàn thành thành công';
      case BookingStatus.canceled:
        return 'Booking đã bị hủy bởi khách hàng hoặc admin';
    }
  }

  @override
  String toString() => value;
}
