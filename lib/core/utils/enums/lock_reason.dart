/// Enum định nghĩa các lý do khóa tài khoản trong hệ thống
enum LockReason {
  /// Vấn đề thanh toán
  payment_issue(
    'payment_issue',
    'Vấn đề Thanh toán',
    'Tài khoản bị khóa do các vấn đề liên quan đến thanh toán (ví dụ: gian lận, nợ phí).',
  ),

  /// Vi phạm hành vi
  behavior_violation(
    'behavior_violation',
    'Vi phạm Hành vi',
    'Tài khoản bị khóa do hành vi không phù hợp (ví dụ: spam, quấy rối, ngôn ngữ không phù hợp).',
  ),

  /// Vi phạm chính sách
  policy_violation(
    'policy_violation',
    'Vi phạm Chính sách',
    'Tài khoản bị khóa do vi phạm các điều khoản dịch vụ hoặc nội quy của công ty.',
  ),

  /// Lo ngại bảo mật
  security_concern(
    'security_concern',
    'Lo ngại Bảo mật',
    'Tài khoản bị khóa do phát hiện hoạt động đáng ngờ hoặc có dấu hiệu giả mạo.',
  ),

  /// Vấn đề giấy tờ
  document_issue(
    'document_issue',
    'Vấn đề Giấy tờ',
    'Tài khoản bị khóa do các vấn đề về giấy tờ (ví dụ: giấy phép hành nghề của HDV hết hạn).',
  ),

  /// Lý do khác
  other(
    'other',
    'Lý do khác',
    'Tài khoản bị khóa vì các lý do khác không được liệt kê.',
  );

  const LockReason(this.value, this.displayName, this.description);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Tên hiển thị tiếng Việt
  final String displayName;

  /// Mô tả chi tiết lý do khóa
  final String description;

  /// Chuyển đổi từ string sang enum
  static LockReason fromString(String value) {
    return LockReason.values.firstWhere(
      (reason) => reason.value == value,
      orElse: () => LockReason.other, // Default fallback
    );
  }

  /// Kiểm tra xem có phải lý do liên quan đến thanh toán không
  bool get isPaymentRelated => this == LockReason.payment_issue;

  /// Kiểm tra xem có phải lý do liên quan đến vi phạm không
  bool get isViolationRelated => 
      this == LockReason.behavior_violation || this == LockReason.policy_violation;

  /// Kiểm tra xem có phải lý do liên quan đến bảo mật không
  bool get isSecurityRelated => this == LockReason.security_concern;

  /// Kiểm tra xem có phải lý do liên quan đến giấy tờ không
  bool get isDocumentRelated => this == LockReason.document_issue;

  /// Lấy mức độ nghiêm trọng của lý do khóa (1-5, 5 là nghiêm trọng nhất)
  int get severityLevel {
    switch (this) {
      case LockReason.security_concern:
        return 5; // Nghiêm trọng nhất
      case LockReason.policy_violation:
        return 4;
      case LockReason.behavior_violation:
        return 3;
      case LockReason.document_issue:
        return 2;
      case LockReason.payment_issue:
        return 2;
      case LockReason.other:
        return 1; // Ít nghiêm trọng nhất
    }
  }

  /// Lấy màu sắc tương ứng với mức độ nghiêm trọng
  String get colorHex {
    switch (severityLevel) {
      case 5:
        return '#D32F2F'; // Red 700 - Nghiêm trọng nhất
      case 4:
        return '#F44336'; // Red 500 - Nghiêm trọng
      case 3:
        return '#FF9800'; // Orange 500 - Trung bình
      case 2:
        return '#FFC107'; // Amber 500 - Nhẹ
      case 1:
      default:
        return '#9E9E9E'; // Grey 500 - Ít nghiêm trọng
    }
  }

  @override
  String toString() => value;
}