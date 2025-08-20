/// Helper class để format thời gian hiển thị cho thông báo
/// Sử dụng cache để tối ưu performance
/// 
/// **Chức năng:**
/// - Format thời gian dạng tương đối (vừa xong, X phút trước...)
/// - Cache kết quả để tránh tính toán lại
/// - Tự động clear cache sau 1 phút
import 'package:intl/intl.dart';

class TimeFormatHelper {
  // Cache để lưu formatted time strings
  static final Map<String, String> _cache = {};
  static DateTime? _lastCacheClear;

  /// Format thời gian hiển thị cho thông báo
  /// Sử dụng cache để tránh tính toán lại mỗi frame
  static String formatNotificationTime(DateTime dateTime) {
    // Clear cache mỗi phút để cập nhật thời gian tương đối
    _clearCacheIfNeeded();

    // Tạo cache key từ timestamp
    final cacheKey = '${dateTime.millisecondsSinceEpoch}';
    
    // Kiểm tra cache
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    // Tính toán format time
    final formattedTime = _calculateFormattedTime(dateTime);
    
    // Lưu vào cache
    _cache[cacheKey] = formattedTime;
    
    // Giới hạn kích thước cache (tối đa 100 entries)
    if (_cache.length > 100) {
      // Xóa entry cũ nhất
      _cache.remove(_cache.keys.first);
    }
    
    return formattedTime;
  }

  /// Tính toán formatted time string
  static String _calculateFormattedTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    // < 1 phút: "Vừa xong"
    if (difference.inMinutes < 1) {
      return 'Vừa xong';
    }
    // < 1 giờ: "X phút trước"
    else if (difference.inHours < 1) {
      return '${difference.inMinutes} phút trước';
    }
    // < 24 giờ: "X giờ trước"
    else if (difference.inDays < 1) {
      return '${difference.inHours} giờ trước';
    }
    // < 48 giờ: "Hôm qua lúc HH:mm"
    else if (difference.inDays == 1) {
      return 'Hôm qua lúc ${DateFormat('HH:mm').format(dateTime)}';
    }
    // 2-7 ngày: "X ngày trước lúc HH:mm"
    else if (difference.inDays <= 7) {
      return '${difference.inDays} ngày trước lúc ${DateFormat('HH:mm').format(dateTime)}';
    }
    // > 7 ngày: Hiển thị ngày giờ cụ thể
    else {
      return DateFormat('HH:mm dd/MM/yyyy').format(dateTime);
    }
  }

  /// Clear cache nếu đã quá 1 phút từ lần clear trước
  static void _clearCacheIfNeeded() {
    final now = DateTime.now();
    
    if (_lastCacheClear == null || 
        now.difference(_lastCacheClear!).inMinutes >= 1) {
      _cache.clear();
      _lastCacheClear = now;
    }
  }

  /// Force clear cache (dùng khi cần refresh ngay lập tức)
  static void clearCache() {
    _cache.clear();
    _lastCacheClear = DateTime.now();
  }
}