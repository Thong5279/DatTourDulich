import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/widgets/app_tour_card.dart';
import 'package:dat_tour_du_lich/core/widgets/app_section_header.dart';

/// Ví dụ cách sử dụng Design System
/// File này demo cách implement các components đã được tối ưu

class ExampleScreen extends StatelessWidget {
  const ExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 1. Sử dụng màu nền chuẩn
      backgroundColor: AppColors.homeBackground,

      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 2. Header với padding chuẩn
              _buildHeader(context),

              // 3. Search bar
              _buildSearchBar(context),

              // 4. Section với AppSectionHeader
              AppSectionHeader(
                title: 'Tour Nổi Bật ⭐',
                onActionTap: () => Get.toNamed('/tours'),
              ),

              // 5. Tour list với AppTourCard
              _buildTourList(),

              // Spacing bottom chuẩn
              const SizedBox(height: AppDimensions.pageBottomSpacing),
            ],
          ),
        ),
      ),
    );
  }

  // Header sử dụng các constants từ theme
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Xin chào!',
            style: AppTextStyles.headerGreeting(context),
          ),
          const SizedBox(height: AppDimensions.headerSpacing),
          Text(
            'Bạn muốn đi đâu hôm nay?',
            style: AppTextStyles.headerSubtitle(context),
          ),
        ],
      ),
    );
  }

  // Search bar với styles chuẩn
  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: AppDimensions.searchBarPadding,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.searchBarBorderRadius),
          boxShadow: AppDimensions.searchBarShadow,
        ),
        child: TextField(
          decoration: InputDecoration(
            hintText: 'Tìm điểm đến, tour du lịch...',
            hintStyle: AppTextStyles.searchHint(context),
            prefixIcon: Icon(Icons.search, color: AppColors.textHint),
            border: InputBorder.none,
            contentPadding: AppDimensions.searchBarContentPadding,
          ),
        ),
      ),
    );
  }

  // Tour list sử dụng AppTourCard
  Widget _buildTourList() {
    return SizedBox(
      height: AppDimensions.sectionHeight,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: AppDimensions.sectionPadding,
        itemCount: 5, // Example count
        itemBuilder: (context, index) {
          // Mock tour data
          final mockTour = _MockTour(
            tourName: 'Tour Đà Lạt 3N2Đ - Thành phố ngàn hoa',
            tourPrice: 2500000,
            numberOfDays: 3,
            numberOfNights: 2,
            tourRatingAvg: 4.5,
            ratingCount: 128,
            bookingCount: 45,
            arrivalProvinceId: 'PROV_LDG',
            defaultImageUrl: 'https://example.com/tour.jpg',
          );

          return AppTourCard(
            tour: mockTour,
            onTap: () => print('Tour tapped'),
            getProvinceName: (id) async => 'Lâm Đồng',
          );
        },
      ),
    );
  }
}

// === QUICK MIGRATION GUIDE ===

/*
HƯỚNG DẪN CHUYỂN ĐỔI NHANH CHO VIEWS CŨ:

1. Thay thế imports:
   Thêm vào đầu file:
   ```dart
   import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
   import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
   import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
   import 'package:dat_tour_du_lich/core/widgets/app_tour_card.dart';
   import 'package:dat_tour_du_lich/core/widgets/app_section_header.dart';
   ```

2. Thay thế _buildTourCard:
   ```dart
   Widget _buildTourCard(BuildContext context, dynamic tour) {
     return AppTourCard(
       tour: tour,
       onTap: () => controller.onTourTap(tour),
       getProvinceName: controller.getProvinceName,
     );
   }
   ```

3. Thay thế _buildSectionTitle:
   ```dart
   Widget _buildSectionTitle(BuildContext context, String title, String actionText) {
     return AppSectionHeader(
       title: title,
       actionText: actionText,
       onActionTap: () {
         // Handle navigation logic
       },
     );
   }
   ```

4. Thay thế màu sắc:
   - Colors.grey[100] → AppColors.homeBackground
   - Colors.orangeAccent → AppColors.primaryOrange
   - Colors.white → AppColors.cardBackground
   - etc...

5. Thay thế padding/spacing:
   - EdgeInsets.all(12) → AppDimensions.headerPadding
   - EdgeInsets.fromLTRB(16, 8, 8, 4) → AppDimensions.sectionTitlePadding
   - SizedBox(height: 8) → SizedBox(height: AppDimensions.spacingLarge)
   - etc...

6. Thay thế text styles:
   - Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
     → AppTextStyles.sectionTitle(context)
   - Custom text styles → Use AppTextStyles methods with context parameter
   
   LƯU Ý: Tất cả AppTextStyles methods đều cần context parameter:
   - AppTextStyles.searchHint(context) ✓
   - AppTextStyles.sectionTitle(context) ✓
   - AppTextStyles.tourCardTitle(context) ✓
*/

// === EXAMPLE: BOOKING CARD ===

class BookingCard extends StatelessWidget {
  final dynamic booking;
  final VoidCallback? onTap;

  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppDimensions.paddingLarge,
          vertical: AppDimensions.paddingMedium,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
          boxShadow: AppDimensions.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booking ID
              Text(
                'Mã đặt tour: ${booking.bookingId}',
                style: AppTextStyles.sectionTitle(context),
              ),
              const SizedBox(height: AppDimensions.spacingMedium),

              // Tour name
              Text(
                booking.tourName,
                style: AppTextStyles.tourCardTitle(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppDimensions.spacingLarge),

              // Status and price
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingMedium,
                      vertical: AppDimensions.paddingSmall,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusSmall),
                    ),
                    child: Text(
                      booking.status,
                      style: TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'VNĐ ${booking.totalPrice}',
                    style: AppTextStyles.tourCardPrice(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Mock classes for examples
class _MockTour {
  final String tourName;
  final double tourPrice;
  final int numberOfDays;
  final int numberOfNights;
  final double tourRatingAvg;
  final int ratingCount;
  final int bookingCount;
  final String arrivalProvinceId;
  final String? defaultImageUrl;

  _MockTour({
    required this.tourName,
    required this.tourPrice,
    required this.numberOfDays,
    required this.numberOfNights,
    required this.tourRatingAvg,
    required this.ratingCount,
    required this.bookingCount,
    required this.arrivalProvinceId,
    this.defaultImageUrl,
  });
}
