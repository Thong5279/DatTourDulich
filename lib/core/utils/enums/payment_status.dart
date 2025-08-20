//file: lib/core/utils/enums/payment_status.dart
/// Enum quản lý trạng thái thanh toán đặt cọc của một đơn đặt tour.
///
/// **⚡ SIMPLIFIED PAYMENT SYSTEM:**
/// - Chỉ duy trì logic đặt cọc 50%, bỏ yêu cầu thanh toán 100%
/// - Đơn giản hóa từ 6 status xuống 4 status
enum PaymentStatus {
  /// Đơn đặt tour đang chờ khách hàng thanh toán tiền đặt cọc.
  /// Admin chưa xác nhận.
  pending_deposit('pending_deposit'),

  /// Admin đã xác nhận khách hàng đã thanh toán tiền đặt cọc thành công.
  deposit_paid('deposit_paid'),

  /// Khách hàng đã thanh toán toàn bộ tiền tour (100%).
  /// Trạng thái này được tự động cập nhật khi booking completed.
  fully_paid('fully_paid'),

  /// Đơn đặt tour cần hoàn tiền (do hủy tour).
  refund_required('refund_required'),

  /// Đã hoàn tiền cho khách hàng thành công.
  refunded('refunded');

  const PaymentStatus(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static PaymentStatus fromString(String value) {
    return PaymentStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => PaymentStatus.pending_deposit, // Mặc định
    );
  }

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case PaymentStatus.pending_deposit:
        return 'Chờ đặt cọc';
      case PaymentStatus.deposit_paid:
        return 'Đã đặt cọc';
      case PaymentStatus.fully_paid:
        return 'Đã thanh toán đủ';
      case PaymentStatus.refund_required:
        return 'Cần hoàn tiền';
      case PaymentStatus.refunded:
        return 'Đã hoàn tiền';
    }
  }

  /// Lấy màu sắc tương ứng với trạng thái
  String get colorHex {
    switch (this) {
      case PaymentStatus.pending_deposit:
        return '#FF9800'; // Orange - chờ xử lý
      case PaymentStatus.deposit_paid:
        return '#4CAF50'; // Green - đã hoàn thành
      case PaymentStatus.fully_paid:
        return '#2E7D32'; // Dark Green - đã thanh toán đủ
      case PaymentStatus.refund_required:
        return '#E91E63'; // Pink - cần hoàn tiền
      case PaymentStatus.refunded:
        return '#9C27B0'; // Purple - đã hoàn tiền
    }
  }

  /// Kiểm tra xem có đang chờ thanh toán không
  bool get isPending => this == PaymentStatus.pending_deposit;

  /// Kiểm tra xem đã thanh toán cọc chưa
  bool get isPaid =>
      this == PaymentStatus.deposit_paid || this == PaymentStatus.fully_paid;

  /// Kiểm tra xem có cần hoàn tiền không
  bool get needsRefund => this == PaymentStatus.refund_required;

  /// Kiểm tra xem đã hoàn tiền chưa
  bool get isRefunded => this == PaymentStatus.refunded;

  /// Mô tả chi tiết về trạng thái
  String get description {
    switch (this) {
      case PaymentStatus.pending_deposit:
        return 'Đang chờ khách hàng thanh toán tiền đặt cọc 50%';
      case PaymentStatus.deposit_paid:
        return 'Khách hàng đã thanh toán đủ tiền đặt cọc 50%';
      case PaymentStatus.fully_paid:
        return 'Khách hàng đã thanh toán toàn bộ tiền tour (100%)';
      case PaymentStatus.refund_required:
        return 'Đơn đặt tour đã bị hủy, cần hoàn tiền cho khách hàng';
      case PaymentStatus.refunded:
        return 'Đã hoàn tiền thành công cho khách hàng';
    }
  }

  @override
  String toString() => value;
}
