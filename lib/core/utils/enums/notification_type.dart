import 'package:flutter/material.dart';

/// Các loại thông báo nghiệp vụ trong hệ thống.
enum NotificationType {
  // --- Luồng Booking ---
  /// Khách hàng vừa tạo yêu cầu đặt tour
  booking_pending('booking_pending'),

  /// Admin đã xác nhận đặt cọc
  booking_confirmation('booking_confirmation'),

  /// Booking đã bị hủy
  booking_canceled('booking_canceled'),

  /// Tour/Booking đã hoàn thành
  booking_completed('booking_completed'),

  // --- Luồng Thanh toán ---
  /// Nhắc nhở thanh toán cọc
  payment_reminder('payment_reminder'),

  /// Đã hoàn tiền thành công
  payment_refunded('payment_refunded'),

  // --- Luồng Tour/Trip ---
  /// Nhắc nhở trước ngày đi
  tour_reminder('tour_reminder'),

  /// Thông báo cho HDV khi được gán tour
  tour_guide_assignment('tour_guide_assignment'),

  // --- Luồng Tương tác ---
  /// Nhắc nhở viết đánh giá
  review_reminder('review_reminder'),

  // --- Hệ thống ---
  /// Cảnh báo Admin về booking sắp hết hạn  
  admin_warning('admin_warning'),
  
  /// Thông báo chung từ hệ thống
  system_update('system_update');

  const NotificationType(this.value);

  /// Giá trị string tương ứng với enum
  final String value;

  /// Chuyển đổi từ string sang enum
  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationType.booking_pending, // Default fallback
    );
  }

  /// Kiểm tra xem có phải thông báo đặt tour không
  bool get isBookingRelated =>
      this == NotificationType.booking_pending ||
      this == NotificationType.booking_confirmation ||
      this == NotificationType.booking_canceled ||
      this == NotificationType.booking_completed;

  /// Kiểm tra xem có phải thông báo thanh toán không
  bool get isPaymentRelated =>
      this == NotificationType.payment_reminder ||
      this == NotificationType.payment_refunded;

  /// Kiểm tra xem có phải thông báo tour không
  bool get isTourRelated =>
      this == NotificationType.tour_reminder ||
      this == NotificationType.tour_guide_assignment;

  /// Kiểm tra xem có phải thông báo khẩn cấp không
  bool get isUrgent =>
      this == NotificationType.payment_reminder ||
      this == NotificationType.tour_reminder ||
      this == NotificationType.admin_warning;

  /// Lấy tên hiển thị tiếng Việt
  String get displayName {
    switch (this) {
      case NotificationType.booking_pending:
        return 'Đã nhận yêu cầu đặt tour';
      case NotificationType.booking_confirmation:
        return 'Đặt cọc thành công';
      case NotificationType.booking_canceled:
        return 'Đơn đặt tour đã được hủy';
      case NotificationType.booking_completed:
        return 'Chuyến đi của bạn đã hoàn thành!';
      case NotificationType.payment_reminder:
        return 'Nhắc nhở thanh toán cọc';
      case NotificationType.payment_refunded:
        return 'Hoàn tiền thành công';
      case NotificationType.tour_reminder:
        return 'Nhắc nhở trước ngày đi';
      case NotificationType.tour_guide_assignment:
        return 'Phân công tour mới';
      case NotificationType.review_reminder:
        return 'Nhắc nhở viết đánh giá';
      case NotificationType.admin_warning:
        return 'Cảnh báo đơn hàng sắp hết hạn';
      case NotificationType.system_update:
        return 'Thông báo hệ thống';
    }
  }

  /// Lấy mô tả chi tiết loại thông báo
  String get description {
    switch (this) {
      case NotificationType.booking_pending:
        return 'Yêu cầu đặt tour đã được ghi nhận';
      case NotificationType.booking_confirmation:
        return 'Đơn đặt tour đã được xác nhận thành công';
      case NotificationType.booking_canceled:
        return 'Đơn đặt tour đã bị hủy';
      case NotificationType.booking_completed:
        return 'Chuyến đi của bạn đã kết thúc thành công';
      case NotificationType.payment_reminder:
        return 'Nhắc nhở thanh toán cọc cho đơn đặt tour';
      case NotificationType.payment_refunded:
        return 'Tiền đã được hoàn trả thành công';
      case NotificationType.tour_reminder:
        return 'Nhắc nhở chuẩn bị cho chuyến đi';
      case NotificationType.tour_guide_assignment:
        return 'Bạn được phân công hướng dẫn tour mới';
      case NotificationType.review_reminder:
        return 'Hãy chia sẻ trải nghiệm của bạn';
      case NotificationType.admin_warning:
        return 'Đơn hàng sắp hết hạn cần xử lý khẩn cấp';
      case NotificationType.system_update:
        return 'Thông báo cập nhật từ hệ thống';
    }
  }

  /// Lấy màu sắc tương ứng với loại thông báo
  String get colorHex {
    switch (this) {
      case NotificationType.booking_pending:
        return '#FF9800'; // Orange
      case NotificationType.booking_confirmation:
        return '#4CAF50'; // Green
      case NotificationType.booking_canceled:
        return '#F44336'; // Red
      case NotificationType.booking_completed:
        return '#2E7D32'; // Dark Green - Hoàn thành (khác với confirmation)
      case NotificationType.payment_reminder:
        return '#FF6F00'; // Amber - Nhắc nhở (khác với pending)
      case NotificationType.payment_refunded:
        return '#00796B'; // Teal - Hoàn tiền (khác với success)
      case NotificationType.tour_reminder:
        return '#2196F3'; // Blue
      case NotificationType.tour_guide_assignment:
        return '#9C27B0'; // Purple
      case NotificationType.review_reminder:
        return '#E65100'; // Deep Orange - Đánh giá (khác với removed full_payment)
      case NotificationType.admin_warning:
        return '#D32F2F'; // Red - Cảnh báo khẩn cấp
      case NotificationType.system_update:
        return '#607D8B'; // Blue Grey
    }
  }

  /// Lấy IconData tương ứng với loại thông báo
  IconData get icon {
    switch (this) {
      case NotificationType.booking_pending:
        return Icons.pending_actions;
      case NotificationType.booking_confirmation:
        return Icons.check_circle;
      case NotificationType.booking_canceled:
        return Icons.cancel;
      case NotificationType.booking_completed:
        return Icons.check_circle_outline;
      case NotificationType.payment_reminder:
        return Icons.payment;
      case NotificationType.payment_refunded:
        return Icons.attach_money;
      case NotificationType.tour_reminder:
        return Icons.schedule;
      case NotificationType.tour_guide_assignment:
        return Icons.assignment;
      case NotificationType.review_reminder:
        return Icons.rate_review;
      case NotificationType.admin_warning:
        return Icons.warning;
      case NotificationType.system_update:
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }

  @override
  String toString() => value;
}
