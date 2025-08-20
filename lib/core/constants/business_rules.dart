// file: lib/core/constants/business_rules.dart
// Các hằng số Quy tắc Nghiệp vụ (Business Rules Constants)
// Mục tiêu: Tập trung hóa mọi ngưỡng thời gian/tỷ lệ để đảm bảo nhất quán toàn hệ thống.
//
// **⚡ SIMPLIFIED PAYMENT SYSTEM:**
// - Loại bỏ yêu cầu thanh toán 100%
// - Chỉ duy trì đặt cọc 50%

class BusinessRules {
  // ===================== Thanh toán =====================
  /// Tỷ lệ đặt cọc duy nhất cho tất cả booking.
  static const double depositRatio = 0.5; // 50%

  // ===================== Hủy & Hoàn tiền =====================
  /// Mốc thời gian để xác định tỷ lệ hoàn tiền (trước X ngày).
  static const int refundThresholdDays = 5;

  /// Tỷ lệ hoàn tiền nếu khách hủy sớm (trước >= refundThresholdDays).
  /// Tính trên tổng số tiền đã thanh toán.
  static const double customerCancelRefundRatio = 0.7; // 70%

  /// Tỷ lệ hoàn tiền nếu công ty hủy.
  static const double companyCancelRefundRatio = 1.0; // 100%

  // ===================== Quản lý Booking Tự động =====================
  /// Thời gian giữ chỗ cho một booking chưa thanh toán cọc (48 giờ).
  static const int bookingHoldingHours = 48;
  
  /// Thời gian bắt đầu gửi cảnh báo cho Admin trước khi đơn hàng hết hạn (12 giờ).
  /// Tức là sau 36 giờ từ khi tạo booking (48 - 12 = 36).
  static const int adminWarningHoursBeforeExpiry = 12;
  
  /// Thời gian bắt đầu gửi nhắc nhở cho khách hàng (24 giờ sau khi tạo booking).
  static const int customerReminderHoursAfterCreation = 24;

  // ===================== FEATURE FLAGS =====================
  /// Bật/tắt tính năng tự động hoàn thành booking khi trip kết thúc.
  static const bool enableAutoComplete = true;
  
  /// Bật/tắt tính năng gửi nhắc nhở tour 3 ngày trước khởi hành.
  static const bool enableTourReminder = true;
  
  /// Bật/tắt tính năng gửi thông báo nhắc nhở thanh toán cho khách hàng.
  static const bool enablePaymentReminder = true;
  
  /// Bật/tắt tính năng gửi cảnh báo cho Admin về các đơn sắp hết hạn.
  static const bool enableAdminWarning = true;
  
  /// Bật/tắt tính năng tự động hủy đơn hàng quá hạn.
  static const bool enableAutoCancel = true;
}
