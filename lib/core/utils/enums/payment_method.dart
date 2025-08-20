//file: lib/core/utils/enums/payment_method.dart
/// Enum định nghĩa các phương thức thanh toán trong hệ thống
///
/// **Phạm vi demo:** Hệ thống chỉ hỗ trợ 2 phương thức thanh toán cơ bản:
/// - Chuyển khoản ngân hàng (quét mã QR)
/// - Thanh toán tiền mặt tại văn phòng công ty
///
/// Admin sẽ xác nhận các giao dịch thủ công thay vì tích hợp cổng thanh toán tự động.
enum PaymentMethod {
  /// Chuyển khoản ngân hàng - Khách hàng chuyển khoản qua QR code
  bankTransfer('bank_transfer'),

  /// Thanh toán tiền mặt - Khách hàng đến văn phòng thanh toán trực tiếp
  cash('cash');

  const PaymentMethod(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static PaymentMethod fromString(String value) {
    return PaymentMethod.values.firstWhere(
      (method) => method.value == value,
      orElse: () => PaymentMethod.bankTransfer, // Default fallback
    );
  }

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case PaymentMethod.bankTransfer:
        return 'Chuyển khoản';
      case PaymentMethod.cash:
        return 'Tiền mặt';
    }
  }

  /// Lấy màu sắc tương ứng với phương thức
  String get colorHex {
    switch (this) {
      case PaymentMethod.bankTransfer:
        return '#2196F3'; // Blue - chuyển khoản
      case PaymentMethod.cash:
        return '#4CAF50'; // Green - tiền mặt
    }
  }

  /// Lấy icon tương ứng với phương thức
  String get iconName {
    switch (this) {
      case PaymentMethod.bankTransfer:
        return 'account_balance';
      case PaymentMethod.cash:
        return 'payments';
    }
  }

  /// Kiểm tra xem có phải chuyển khoản không
  bool get isBankTransfer => this == PaymentMethod.bankTransfer;

  /// Kiểm tra xem có phải tiền mặt không
  bool get isCash => this == PaymentMethod.cash;

  /// Mô tả chi tiết về phương thức thanh toán
  String get description {
    switch (this) {
      case PaymentMethod.bankTransfer:
        return 'Chuyển khoản qua ngân hàng bằng cách quét mã QR';
      case PaymentMethod.cash:
        return 'Thanh toán bằng tiền mặt tại văn phòng công ty';
    }
  }

  @override
  String toString() => value;

  // --- [ĐỂ PHÁT TRIỂN TRONG TƯƠNG LAI] ---
  // Các phương thức thanh toán online sẽ được thêm vào sau khi tích hợp cổng thanh toán
  //
  // /// Thẻ tín dụng
  // creditCard('credit_card'),
  //
  // /// Ví MoMo
  // momo('momo'),
  //
  // /// Ví ZaloPay
  // zalopay('zalopay'),
  //
  // /// Ví VNPay
  // vnpay('vnpay'),
}
