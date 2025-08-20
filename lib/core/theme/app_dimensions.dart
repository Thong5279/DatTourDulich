// file: lib/core/theme/app_dimensions.dart
import 'package:flutter/material.dart';

/// Lưu trữ tất cả dimensions đã được tinh chỉnh cho HomeScreen
class AppDimensions {
  // TourCard dimensions
  static const double tourCardWidth = 200.0;
  static const double tourCardImageHeight = 120.0;
  static const double tourCardBorderRadius = 15.0;
  static const EdgeInsets tourCardPadding =
      EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0);
  static const EdgeInsets tourCardMargin = EdgeInsets.only(right: 16);

  // Section spacing
  static const double sectionHeight = 250.0;
  static const EdgeInsets sectionPadding = EdgeInsets.symmetric(horizontal: 12);
  static const EdgeInsets sectionTitlePadding =
      EdgeInsets.fromLTRB(16, 8, 8, 4);

  // Header dimensions
  static const EdgeInsets headerPadding = EdgeInsets.all(12.0);
  static const double headerSpacing = 2.0;

  // Search bar dimensions
  static const EdgeInsets searchBarPadding =
      EdgeInsets.symmetric(horizontal: 12.0);
  static const double searchBarBorderRadius = 30.0;
  static const EdgeInsets searchBarContentPadding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 10,
  );

  // Province card dimensions
  static const double provinceCardWidth = 85.0;
  static const double provinceCardHeight = 120.0;
  static const double provinceAvatarSize = 65.0;
  static const EdgeInsets provinceCardMargin = EdgeInsets.only(right: 10);
  static const double provinceCardSpacing = 6.0;

  // Featured tours dimensions
  static const double featuredTourHeight = 200.0;
  static const EdgeInsets featuredTourMargin = EdgeInsets.all(5.0);
  static const EdgeInsets featuredTourPadding =
      EdgeInsets.symmetric(vertical: 10.0, horizontal: 20.0);

  // Icon sizes
  static const double smallIconSize = 12.0;
  static const double mediumIconSize = 14.0;
  static const double largeIconSize = 16.0;

  // Standard padding values
  static const double paddingXSmall = 4.0;
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;
  static const double paddingExtraLarge = 40.0;

  // Additional spacing values
  static const double spacingExtraSmall = 4.0;
  static const double spacingXSmall = 2.0;
  static const double spacingSmall = 4.0;
  static const double spacingMedium = 6.0;
  static const double spacingLarge = 8.0;
  static const double spacingXLarge = 12.0;
  static const double spacingXXLarge = 16.0;
  static const double spacingExtraLarge = 24.0;

  // Additional radius values
  static const double radiusSmall = 3.0;
  static const double radiusMedium = 4.0;
  static const double radiusLarge = 5.0;
  static const double radiusXLarge = 10.0;
  static const double radiusXXLarge = 15.0;

  // Border radius values for components
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusLarge = 16.0;

  // Page bottom spacing
  static const double pageBottomSpacing = 8.0;

  // Grid tour card dimensions (cho màn hình danh sách tour)
  static const double gridTourCardImageHeight = 120.0; // Tăng từ 90 lên 120
  static const EdgeInsets gridTourCardPadding = EdgeInsets.fromLTRB(
      8.0, 6.0, 8.0, 4.0); // Giảm padding bottom từ 6 xuống 4
  static const double gridTourCardCrossSpacing = 10.0;
  static const double gridTourCardMainSpacing = 10.0; // Giảm từ 14 xuống 10
  static const double gridTourCardAspectRatio =
      0.80; // Tăng từ 0.75 lên 0.80 để card ngắn hơn
  static const double gridTourCardProvinceRowHeight =
      15.0; // Reserved height cho province row để fix jumping
  static const EdgeInsets gridPagePadding = EdgeInsets.all(12.0);

  // Button dimensions
  static const double buttonHeight = 50.0;
  static const double buttonBorderRadius = 12.0;

  // Input field dimensions
  static const EdgeInsets inputContentPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );
  static const EdgeInsets defaultPadding = EdgeInsets.all(16.0);

  // Admin screen dimensions
  static const EdgeInsets screenPadding = EdgeInsets.all(16.0);
  static const double sectionSpacing = 16.0;
  static const double cardElevation = 2.0;
  static const double cardBorderRadius = 12.0;
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const double borderRadius = 8.0;
  static const double bottomSafeArea = 80.0;
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );

  // Image grid dimensions
  static const double imageGridSpacing = 8.0;
  static const double imageGridItemHeight = 100.0;
  static const double imageGridBorderRadius = 8.0;

  // Shadow configurations
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withOpacity(0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get searchBarShadow => [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get provinceCardShadow => [
        BoxShadow(
          color: Colors.black.withOpacity(0.1),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ];
}
