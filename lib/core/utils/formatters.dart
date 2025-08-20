// file: lib/core/utils/formatters.dart
import 'package:intl/intl.dart';

/// Lớp tiện ích chứa các hàm format dữ liệu cho ứng dụng du lịch
class Formatters {
  /// Format giá tiền theo định dạng Việt Nam
  ///
  /// Ví dụ: 1500000 -> "1.500.000 ₫"
  static String formatPrice(double price) {
    final formatter = NumberFormat('#,##0', 'vi_VN');
    return '${formatter.format(price)} ₫';
  }

  /// Format giá tiền cho input field (chỉ số, không có ký hiệu)
  ///
  /// Ví dụ: 1500000.0 -> "1500000"
  static String formatPriceForInput(double price) {
    // Trả về giá trị số nguyên (loại bỏ .0 nếu có)
    if (price == price.toInt()) {
      return price.toInt().toString();
    }
    return price.toString();
  }

  /// Format số điện thoại Việt Nam
  ///
  /// Ví dụ: "0987654321" -> "098 765 4321"
  static String formatPhoneNumber(String phone) {
    if (phone.length != 10 || !phone.startsWith('0')) {
      return phone;
    }
    return '${phone.substring(0, 3)} ${phone.substring(3, 6)} ${phone.substring(6)}';
  }

  /// Format ngày tháng theo định dạng Việt Nam
  ///
  /// Ví dụ: DateTime(2024, 3, 15) -> "15/03/2024"
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Format ngày tháng với giờ
  ///
  /// Ví dụ: DateTime(2024, 3, 15, 14, 30) -> "15/03/2024 14:30"
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
  }

  /// Format thời gian tương đối
  ///
  /// Ví dụ: "2 giờ trước", "3 ngày trước"
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Vừa xong';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks tuần trước';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months tháng trước';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years năm trước';
    }
  }

  /// Format thời lượng tour
  ///
  /// Ví dụ: formatTourDuration(3, 2) -> "3 ngày 2 đêm"
  static String formatTourDuration(int days, int nights) {
    return '$days ngày $nights đêm';
  }

  /// Format đánh giá sao
  ///
  /// Ví dụ: formatRating(4.5) -> "4.5 ⭐"
  static String formatRating(double rating) {
    return '${rating.toStringAsFixed(1)} ⭐';
  }

  /// Format số lượng booking
  ///
  /// Ví dụ: formatBookingCount(15) -> "15 lượt đặt"
  static String formatBookingCount(int count) {
    if (count > 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K lượt đặt';
    }
    return '$count lượt đặt';
  }

  /// Format trạng thái theo enum value
  ///
  /// Ví dụ: "confirmed" -> "Đã xác nhận"
  static String formatStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending_payment':
        return 'Chờ thanh toán';
      case 'confirmed':
        return 'Đã xác nhận';
      case 'completed':
        return 'Hoàn thành';
      case 'cancelled':
        return 'Đã hủy';
      case 'active':
        return 'Hoạt động';
      case 'inactive':
        return 'Tạm dừng';
      case 'locked':
        return 'Khóa';
      default:
        return status;
    }
  }

  /// Format tỷ lệ phần trăm
  ///
  /// Ví dụ: formatPercentage(0.15) -> "15%"
  static String formatPercentage(double value) {
    return '${(value * 100).toInt()}%';
  }

  /// Rút gọn text dài với dấu "..."
  ///
  /// Ví dụ: truncateText("Đây là một đoạn text rất dài", 20) -> "Đây là một đoạn t..."
  static String truncateText(String text, int maxLength) {
    if (text.length <= maxLength) {
      return text;
    }
    return '${text.substring(0, maxLength)}...';
  }

  /// Chuyển đổi tiếng Việt có dấu thành không dấu
  ///
  /// Ví dụ: "Nguyễn Văn Khám Khá" -> "Nguyen Van Kham Kha"
  static String removeVietnameseDiacritics(String text) {
    const vietnameseMap = {
      'á': 'a',
      'à': 'a',
      'ả': 'a',
      'ã': 'a',
      'ạ': 'a',
      'ă': 'a',
      'ắ': 'a',
      'ằ': 'a',
      'ẳ': 'a',
      'ẵ': 'a',
      'ặ': 'a',
      'â': 'a',
      'ấ': 'a',
      'ầ': 'a',
      'ẩ': 'a',
      'ẫ': 'a',
      'ậ': 'a',
      'é': 'e',
      'è': 'e',
      'ẻ': 'e',
      'ẽ': 'e',
      'ẹ': 'e',
      'ê': 'e',
      'ế': 'e',
      'ề': 'e',
      'ể': 'e',
      'ễ': 'e',
      'ệ': 'e',
      'í': 'i',
      'ì': 'i',
      'ỉ': 'i',
      'ĩ': 'i',
      'ị': 'i',
      'ó': 'o',
      'ò': 'o',
      'ỏ': 'o',
      'õ': 'o',
      'ọ': 'o',
      'ô': 'o',
      'ố': 'o',
      'ồ': 'o',
      'ổ': 'o',
      'ỗ': 'o',
      'ộ': 'o',
      'ơ': 'o',
      'ớ': 'o',
      'ờ': 'o',
      'ở': 'o',
      'ỡ': 'o',
      'ợ': 'o',
      'ú': 'u',
      'ù': 'u',
      'ủ': 'u',
      'ũ': 'u',
      'ụ': 'u',
      'ư': 'u',
      'ứ': 'u',
      'ừ': 'u',
      'ử': 'u',
      'ữ': 'u',
      'ự': 'u',
      'ý': 'y',
      'ỳ': 'y',
      'ỷ': 'y',
      'ỹ': 'y',
      'ỵ': 'y',
      'đ': 'd',
      'Á': 'A',
      'À': 'A',
      'Ả': 'A',
      'Ã': 'A',
      'Ạ': 'A',
      'Ă': 'A',
      'Ắ': 'A',
      'Ằ': 'A',
      'Ẳ': 'A',
      'Ẵ': 'A',
      'Ặ': 'A',
      'Â': 'A',
      'Ấ': 'A',
      'Ầ': 'A',
      'Ẩ': 'A',
      'Ẫ': 'A',
      'Ậ': 'A',
      'É': 'E',
      'È': 'E',
      'Ẻ': 'E',
      'Ẽ': 'E',
      'Ẹ': 'E',
      'Ê': 'E',
      'Ế': 'E',
      'Ề': 'E',
      'Ể': 'E',
      'Ễ': 'E',
      'Ệ': 'E',
      'Í': 'I',
      'Ì': 'I',
      'Ỉ': 'I',
      'Ĩ': 'I',
      'Ị': 'I',
      'Ó': 'O',
      'Ò': 'O',
      'Ỏ': 'O',
      'Õ': 'O',
      'Ọ': 'O',
      'Ô': 'O',
      'Ố': 'O',
      'Ồ': 'O',
      'Ổ': 'O',
      'Ỗ': 'O',
      'Ộ': 'O',
      'Ơ': 'O',
      'Ớ': 'O',
      'Ờ': 'O',
      'Ở': 'O',
      'Ỡ': 'O',
      'Ợ': 'O',
      'Ú': 'U',
      'Ù': 'U',
      'Ủ': 'U',
      'Ũ': 'U',
      'Ụ': 'U',
      'Ư': 'U',
      'Ứ': 'U',
      'Ừ': 'U',
      'Ử': 'U',
      'Ữ': 'U',
      'Ự': 'U',
      'Ý': 'Y',
      'Ỳ': 'Y',
      'Ỷ': 'Y',
      'Ỹ': 'Y',
      'Ỵ': 'Y',
      'Đ': 'D',
    };

    return text.split('').map((char) => vietnameseMap[char] ?? char).join('');
  }
}
