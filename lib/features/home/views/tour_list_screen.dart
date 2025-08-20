import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import '../controllers/tour_list_controller.dart';

/// Màn hình hiển thị danh sách tour dạng Grid
///
/// **Chức năng:**
/// - Hiển thị danh sách tour theo 4 loại khác nhau
/// - Grid layout 2 cột responsive
/// - Pull to refresh
/// - Sort options
class TourListScreen extends GetView<TourListController> {
  const TourListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _buildAppBar(context),
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState();
        }

        if (controller.tours.isEmpty) {
          return _buildEmptyState(context);
        }

        return _buildTourGrid(context);
      }),
    );
  }

  /// Build AppBar với title động và số lượng tour
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (!controller.isLoading.value && controller.tours.isNotEmpty)
                Text(
                  '${controller.tourCount} tour',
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
      actions: [
        // Sort button
        if (!controller.isLoading.value && controller.tours.isNotEmpty)
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort, color: Colors.white),
            onSelected: controller.sortTours,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'popular',
                child: Text('Phổ biến nhất'),
              ),
              const PopupMenuItem(
                value: 'newest',
                child: Text('Mới nhất'),
              ),
              const PopupMenuItem(
                value: 'rating',
                child: Text('Đánh giá cao'),
              ),
              const PopupMenuItem(
                value: 'price_asc',
                child: Text('Giá thấp đến cao'),
              ),
              const PopupMenuItem(
                value: 'price_desc',
                child: Text('Giá cao đến thấp'),
              ),
            ],
          ),
      ],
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
            'Đang tải danh sách tour...',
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
              Icons.tour_outlined,
              size: 80,
              color: AppColors.grey400,
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có tour nào',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy quay lại sau hoặc thử tìm kiếm khác',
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

  /// Build grid của tours
  Widget _buildTourGrid(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshTours,
      color: AppColors.primaryOrange,
      child: GridView.builder(
        padding: AppDimensions.gridPagePadding,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppDimensions.gridTourCardCrossSpacing,
          mainAxisSpacing: AppDimensions.gridTourCardMainSpacing,
          childAspectRatio: AppDimensions.gridTourCardAspectRatio,
        ),
        itemCount: controller.tours.length,
        itemBuilder: (context, index) {
          final tour = controller.tours[index];
          return _buildGridTourCard(context, tour);
        },
      ),
    );
  }

  /// Build tour card cho grid layout
  Widget _buildGridTourCard(BuildContext context, Tour tour) {
    return GestureDetector(
      onTap: () => controller.onTourTap(tour),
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
            _buildCardImage(tour),

            // Content section
            Padding(
              padding: AppDimensions.gridTourCardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title - maxLines: 2 để hiển thị đầy đủ
                  Text(
                    tour.tourName,
                    style: AppTextStyles.tourCardTitle(context).copyWith(
                      fontSize: 13, // Giảm nhẹ font size
                    ),
                    maxLines: 2, // QUAN TRỌNG: maxLines = 2
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Info section
                  _buildCardInfo(context, tour),

                  const SizedBox(height: 2), // Khoảng cách cố định trước price

                  // Price section ở dưới cùng
                  _buildCardPrice(context, tour),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build image cho card
  Widget _buildCardImage(Tour tour) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppDimensions.tourCardBorderRadius),
      ),
      child: tour.defaultImageUrl != null
          ? CachedNetworkImage(
              imageUrl: tour.defaultImageUrl!,
              height: AppDimensions.gridTourCardImageHeight,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: AppDimensions.gridTourCardImageHeight,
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
                height: AppDimensions.gridTourCardImageHeight,
                color: AppColors.grey200,
                child: Icon(
                  Icons.image_not_supported,
                  color: AppColors.grey400,
                  size: 30,
                ),
              ),
            )
          : Container(
              height: AppDimensions.gridTourCardImageHeight,
              color: AppColors.grey200,
              child: Icon(
                Icons.tour,
                color: AppColors.grey400,
                size: 30,
              ),
            ),
    );
  }

  /// Build info section cho card
  Widget _buildCardInfo(BuildContext context, Tour tour) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Days and Rating row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Số ngày số đêm
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.schedule,
                  size: 12,
                  color: AppColors.grey600,
                ),
                const SizedBox(width: 2),
                Text(
                  '${tour.numberOfDays}N${tour.numberOfNights}Đ',
                  style: AppTextStyles.tourCardInfo(context).copyWith(
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            // Rating (chỉ hiển thị nếu có đánh giá)
            if (tour.tourRatingAvg > 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star,
                    color: AppColors.starRating,
                    size: 13,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    tour.tourRatingAvg.toStringAsFixed(1),
                    style: AppTextStyles.tourCardInfo(context).copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ' (${tour.ratingCount})',
                    style: AppTextStyles.tourCardInfo(context).copyWith(
                      fontSize: 10,
                      color: AppColors.grey500,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 2),

        // Province row - Fixed height và synchronous loading
        SizedBox(
          height: AppDimensions.gridTourCardProvinceRowHeight,
          child: Obx(() {
            final provinceName = controller.getProvinceName(tour.arrivalProvinceId);
            if (provinceName.isEmpty) {
              // Reserved space thay vì SizedBox.shrink để tránh jumping
              return const SizedBox.shrink();
            }
            return Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 12,
                  color: AppColors.grey600,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    provinceName,
                    style: AppTextStyles.tourCardInfo(context).copyWith(
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }

  /// Build price section cho card
  Widget _buildCardPrice(BuildContext context, Tour tour) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Price
        Text(
          Formatters.formatPrice(tour.tourPrice),
          style: AppTextStyles.tourCardPrice(context).copyWith(
            fontSize: 14,
          ),
        ),
        // Sold count badge
        if (tour.bookingCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.tourCardSoldBackground,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Đã bán ${tour.bookingCount}',
              style: AppTextStyles.tourCardBadge(context).copyWith(
                fontSize: 10,
              ),
            ),
          ),
      ],
    );
  }
}
