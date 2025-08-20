import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';

/// Reusable Tour Card Widget
/// Đã được tối ưu dựa trên HomeScreen sau 6 giờ chỉnh sửa
class AppTourCard extends StatelessWidget {
  final dynamic tour;
  final VoidCallback? onTap;
  final Future<String> Function(String)? getProvinceName;

  const AppTourCard({
    super.key,
    required this.tour,
    this.onTap,
    this.getProvinceName,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: AppDimensions.tourCardWidth,
        margin: AppDimensions.tourCardMargin,
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.tourCardBorderRadius),
          boxShadow: AppDimensions.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Phần hình ảnh ---
            _buildImage(),

            // --- Phần nội dung thông tin ---
            Expanded(
              child: Padding(
                padding: AppDimensions.tourCardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // --- Cụm Tên Tour ---
                    _buildTitle(context),

                    // --- Cụm Thông tin phụ (Ngày, Rating, Tỉnh) ---
                    _buildInfoSection(context),

                    // --- Cụm Giá tiền và Đã bán ---
                    _buildPriceSection(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppDimensions.tourCardBorderRadius),
      ),
      child: tour.defaultImageUrl != null
          ? CachedNetworkImage(
              imageUrl: tour.defaultImageUrl!,
              height: AppDimensions.tourCardImageHeight,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                height: AppDimensions.tourCardImageHeight,
                color: Colors.grey,
              ),
              errorWidget: (context, url, error) => Container(
                height: AppDimensions.tourCardImageHeight,
                color: Colors.grey,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            )
          : Container(
              height: AppDimensions.tourCardImageHeight,
              color: Colors.grey,
              child: const Center(
                child: Icon(Icons.image_not_supported, color: Colors.grey),
              ),
            ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Text(
      tour.tourName,
      style: AppTextStyles.tourCardTitle(context),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Days and Rating row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Số ngày số đêm (canh trái)
            Flexible(
              flex: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.schedule,
                    size: AppDimensions.mediumIconSize,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: AppDimensions.spacingSmall),
                  Flexible(
                    child: Text(
                      '${tour.numberOfDays}N${tour.numberOfNights}Đ',
                      style: AppTextStyles.tourCardInfo(context),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Rating (canh phải) - chỉ hiển thị nếu có đánh giá
            if (tour.tourRatingAvg > 0)
              Flexible(
                flex: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.star,
                      color: AppColors.starRating,
                      size: AppDimensions.largeIconSize,
                    ),
                    const SizedBox(width: AppDimensions.spacingXSmall),
                    Flexible(
                      child: Text(
                        '${tour.tourRatingAvg.toStringAsFixed(1)} (${tour.ratingCount})',
                        style: AppTextStyles.tourCardInfo(context),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppDimensions.spacingSmall),

        // Province row
        if (getProvinceName != null)
          FutureBuilder<String>(
            future: getProvinceName!(tour.arrivalProvinceId),
            builder: (context, snapshot) {
              final provinceName = snapshot.data;
              if (provinceName == null || provinceName.isEmpty) {
                return const SizedBox(height: 18);
              }
              return Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: AppDimensions.mediumIconSize,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: AppDimensions.spacingSmall),
                  Expanded(
                    child: Text(
                      provinceName,
                      style: AppTextStyles.tourCardInfo(context),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _buildPriceSection(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          Formatters.formatPrice(tour.tourPrice),
          style: AppTextStyles.tourCardPrice(context),
        ),
        if (tour.bookingCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.tourCardSoldBackground,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            child: Text(
              'Đã bán ${tour.bookingCount}',
              style: AppTextStyles.tourCardBadge(context),
            ),
          ),
      ],
    );
  }
}
