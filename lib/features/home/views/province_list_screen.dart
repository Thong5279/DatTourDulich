import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/data/models/province_model.dart';
import '../controllers/province_list_controller.dart';

/// Màn hình hiển thị danh sách tất cả tỉnh thành
///
/// **Chức năng:**
/// - Hiển thị danh sách tất cả tỉnh dạng Grid 2 cột
/// - Hiển thị số lượng tour cho mỗi tỉnh
/// - Pull to refresh
/// - Click tỉnh → Navigate to TourListScreen
class ProvinceListScreen extends GetView<ProvinceListController> {
  const ProvinceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _buildAppBar(context),
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState();
        }

        if (controller.provinces.isEmpty) {
          return _buildEmptyState(context);
        }

        return _buildProvinceGrid(context);
      }),
    );
  }

  /// Build AppBar
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nơi Đến Phổ Biến',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (!controller.isLoading.value &&
                  controller.provinces.isNotEmpty)
                Text(
                  '${controller.provinceCount} tỉnh thành',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                    color: Colors.white70,
                  ),
                ),
            ],
          )),
      backgroundColor: AppColors.primaryBlue,
      elevation: 2,
      shadowColor: AppColors.primaryBlue.withOpacity(0.3),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  /// Build loading state
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryOrange),
          ),
          SizedBox(height: 16),
          Text(
            'Đang tải danh sách nơi đến...',
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Build empty state
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 80,
              color: AppColors.grey400,
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có nơi đến nào',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy quay lại sau để khám phá thêm',
              style: AppTextStyles.tourCardInfo(context).copyWith(
                color: AppColors.grey500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusLarge),
                ),
              ),
              child: const Text(
                'Quay lại',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build grid của provinces
  Widget _buildProvinceGrid(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshProvinces,
      color: AppColors.primaryOrange,
      child: GridView.builder(
        padding: AppDimensions.gridPagePadding,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppDimensions.gridTourCardCrossSpacing,
          mainAxisSpacing: AppDimensions.gridTourCardMainSpacing,
          childAspectRatio: 0.86, // Taller cards cho province với ảnh lớn hơn
        ),
        itemCount: controller.provinces.length,
        itemBuilder: (context, index) {
          final province = controller.provinces[index];
          return _buildProvinceCard(context, province);
        },
      ),
    );
  }

  /// Build province card
  Widget _buildProvinceCard(BuildContext context, Province province) {
    return GestureDetector(
      onTap: () => controller.onProvinceTap(province),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: AppDimensions.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image section
            _buildProvinceImage(province),

            // Content section
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    8.0, 6.0, 8.0, 6.0), // Tăng bottom padding từ 4 → 12
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Province name
                    Text(
                      province.provinceName,
                      style: AppTextStyles.tourCardTitle(context).copyWith(
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(
                        height: 4), // Khoảng cách nhỏ giữa name và stats

                    // Tour count và Booking count
                    Obx(() {
                      final tourCount =
                          controller.getTourCount(province.provinceId);
                      final bookingCount =
                          controller.getBookingCount(province.provinceId);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Tour count row
                          Row(
                            children: [
                              Icon(
                                Icons.tour,
                                size: 13,
                                color: AppColors.primaryOrange,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$tourCount tour',
                                style: AppTextStyles.tourCardInfo(context)
                                    .copyWith(
                                  fontSize: 12,
                                  color: AppColors.primaryOrange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 4),

                          // Booking count badge (if > 0)
                          if (bookingCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.tourCardSoldBackground,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Đã bán $bookingCount',
                                style: AppTextStyles.tourCardBadge(context)
                                    .copyWith(
                                  fontSize: 10,
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build image cho province
  Widget _buildProvinceImage(Province province) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppDimensions.tourCardBorderRadius),
      ),
      child: province.provinceImageUrl != null
          ? CachedNetworkImage(
              imageUrl: province.provinceImageUrl!,
              height: 140.0, // Tăng height cho ảnh province lớn hơn
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: 140.0,
                color: AppColors.grey200,
                child: const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primaryOrange,
                    ),
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                height: 150.0,
                color: AppColors.grey200,
                child: const Center(
                  // Căn giữa icon
                  child: Icon(
                    Icons.location_on,
                    color: AppColors.textGrey,
                    size: 40, // Tăng size icon
                  ),
                ),
              ),
            )
          : Container(
              height: 140.0,
              color: AppColors.avatarBackground,
              child: const Center(
                // Căn giữa icon
                child: Icon(
                  Icons.location_on,
                  color: AppColors.textGrey,
                  size: 40, // Tăng size icon
                ),
              ),
            ),
    );
  }
}
