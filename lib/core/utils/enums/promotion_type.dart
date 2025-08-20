/// Enum định nghĩa các loại khuyến mãi
/// 
/// Hệ thống hỗ trợ 2 loại khuyến mãi:
/// - percentage: Giảm giá theo phần trăm (VD: giảm 15%)
/// - fixed_amount: Giảm giá theo số tiền cố định (VD: giảm 500.000đ)
enum PromotionType {
  /// Giảm giá theo phần trăm
  percentage('percentage'),
  
  /// Giảm giá theo số tiền cố định
  fixedAmount('fixed_amount');

  /// Giá trị string được lưu trong database
  final String value;

  const PromotionType(this.value);

  /// Chuyển từ string sang enum
  /// 
  /// Throws [ArgumentError] nếu value không hợp lệ
  static PromotionType fromString(String value) {
    return PromotionType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw ArgumentError(
        'Không tìm thấy PromotionType với giá trị: $value',
      ),
    );
  }

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case PromotionType.percentage:
        return 'Giảm theo phần trăm';
      case PromotionType.fixedAmount:
        return 'Giảm theo số tiền';
    }
  }

  /// Lấy ký hiệu hiển thị
  String get symbol {
    switch (this) {
      case PromotionType.percentage:
        return '%';
      case PromotionType.fixedAmount:
        return 'đ';
    }
  }
}