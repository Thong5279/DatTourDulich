import 'package:flutter/material.dart';

/// Tập trung quản lý tất cả text styles của ứng dụng
/// Đã được tối ưu dựa trên HomeScreen sau 6 giờ chỉnh sửa
class AppTextStyles {
  // Private constructor
  AppTextStyles._();

  // === SECTION TITLES ===
  static TextStyle sectionTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 18, // Tăng font size từ default lên 18
            ) ??
        const TextStyle();
  }

  /// Header title cho AppBar
  static TextStyle headerTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ) ??
        const TextStyle();
  }

  /// Button text style
  static TextStyle buttonText(BuildContext context) {
    return Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ) ??
        const TextStyle();
  }

  /// Body medium style
  static TextStyle bodyMedium(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium ??
        const TextStyle();
  }

  /// Body small style
  static TextStyle bodySmall(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall ??
        const TextStyle();
  }

  // === TOUR CARD STYLES ===

  /// Tiêu đề tour trong card
  static TextStyle tourCardTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.5, // Giãn dòng đã tối ưu
              letterSpacing: 0.2, // Khoảng cách chữ
            ) ??
        const TextStyle();
  }

  /// Text thông tin phụ (ngày, rating, tỉnh)
  static TextStyle tourCardInfo(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey,
            ) ??
        const TextStyle();
  }

  /// Giá tour
  static TextStyle tourCardPrice(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  /// Badge "Đã bán"
  static TextStyle tourCardBadge(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.green.shade600,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ) ??
        const TextStyle();
  }

  /// Rating text trong tour card
  static TextStyle tourCardRating(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.amber[700],
              fontWeight: FontWeight.w600,
            ) ??
        const TextStyle();
  }

  /// Rating count text trong tour card
  static TextStyle tourCardRatingCount(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey[600],
            ) ??
        const TextStyle();
  }

  /// Booking count text trong tour card
  static TextStyle tourCardBookingCount(BuildContext context) {
    return Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey[600],
              fontSize: 12,
            ) ??
        const TextStyle();
  }

  // === HEADER STYLES ===

  /// Tên ứng dụng trong header
  static TextStyle appName(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ) ??
        const TextStyle();
  }

  /// Lời chào trong header
  static TextStyle greeting(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ) ??
        const TextStyle();
  }

  /// Tiêu đề chào mừng
  static TextStyle headerGreeting(BuildContext context) {
    return Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  /// Subtitle header
  static TextStyle headerSubtitle(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
            ) ??
        const TextStyle();
  }

  // === PROVINCE CARD STYLES ===

  /// Tên tỉnh trong card
  static TextStyle provinceCardTitle(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  }

  /// Tiêu đề tỉnh (thường dùng cho danh sách tỉnh)
  static TextStyle provinceTitle(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ) ??
        const TextStyle();
  }

  /// Text initials cho avatar tỉnh
  static TextStyle provinceInitials(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  // === CAROUSEL STYLES ===

  /// Text trong featured carousel
  static const TextStyle featuredTourTitle = TextStyle(
    color: Colors.white,
    fontSize: 18.0,
    fontWeight: FontWeight.bold,
  );

  // === EMPTY STATE STYLES ===

  /// Text khi không có dữ liệu
  static TextStyle emptyState(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
            ) ??
        const TextStyle();
  }

  // === SEARCH BAR STYLES ===

  /// Hint text trong search bar
  static TextStyle searchHint(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[400],
            ) ??
        const TextStyle();
  }

  // === BUTTON STYLES ===

  /// Text cho nút "Xem tất cả"
  static const TextStyle viewAllButton = TextStyle(
    color: Colors.blue,
  );

  // === APP BAR STYLES ===

  /// AppBar title
  static TextStyle appBarTitle(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ) ??
        const TextStyle();
  }

  // === TOUR DETAIL STYLES ===

  /// Tiêu đề tour trong màn hình chi tiết
  static TextStyle tourDetailTitle(BuildContext context) {
    return Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.3,
            ) ??
        const TextStyle();
  }

  /// Label cho thông tin tour (Giá tour:, Số ngày:, etc)
  static TextStyle tourDetailLabel(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ) ??
        const TextStyle();
  }

  /// Giá tour trong màn hình chi tiết
  static TextStyle tourDetailPrice(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  /// Mô tả tour trong màn hình chi tiết
  static TextStyle tourDetailDescription(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: Colors.grey[800],
            ) ??
        const TextStyle();
  }

  // === TAB BAR STYLES ===

  /// Style cho nhãn của Tab đang được chọn (active)
  static TextStyle tabBarLabelActive(BuildContext context) {
    return Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  /// Style cho nhãn của Tab không được chọn (inactive)
  static TextStyle tabBarLabelInactive(BuildContext context) {
    return Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w500,
            ) ??
        const TextStyle();
  }

  // === ADDITIONAL STYLES FOR PROMOTIONS SCREEN ===

  /// Large title style for app bars and headers
  static TextStyle titleLarge(BuildContext context) {
    return Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ) ??
        const TextStyle();
  }

  /// Medium title style for sections and cards
  static TextStyle titleMedium(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ) ??
        const TextStyle();
  }

  /// Large body text for main content
  static TextStyle bodyLarge(BuildContext context) {
    return Theme.of(context).textTheme.bodyLarge ?? const TextStyle();
  }

}
