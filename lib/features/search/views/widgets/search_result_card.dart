import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';

/// Widget hiển thị kết quả tìm kiếm tour
///
/// Được thiết kế tối ưu cho danh sách kết quả tìm kiếm với layout ngang
/// hiển thị đầy đủ thông tin tour một cách compact
class SearchResultCard extends StatelessWidget {
  final Tour tour;
  final VoidCallback onTap;
  final Future<String> Function(String)? getProvinceName;

  const SearchResultCard({
    super.key,
    required this.tour,
    required this.onTap,
    this.getProvinceName,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat('#,###', 'vi_VN');

    return Card(
      color: AppColors.cardBackground,
      elevation: 2,
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingMedium,
        vertical: AppDimensions.paddingSmall,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius),
        child: Container(
          height: 160, // Tăng từ 140 lên 160 để có nhiều không gian hơn
          padding: const EdgeInsets.all(AppDimensions.paddingSmall),
          child: Row(
            children: [
              // Ảnh tour bên trái (1/3 chiều rộng)
              _buildTourImage(),
              const SizedBox(width: AppDimensions.paddingMedium),
              // Thông tin tour bên phải
              Expanded(
                child: _buildTourInfo(context, currencyFormatter),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build phần ảnh tour
  Widget _buildTourImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 120,
        height: double.infinity,
        child: tour.defaultImageUrl != null
            ? CachedNetworkImage(
                imageUrl: tour.defaultImageUrl!,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: AppColors.avatarBackground,
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryOrange,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: AppColors.avatarBackground,
                  child: const Icon(
                    Icons.image_not_supported,
                    color: AppColors.textGrey,
                    size: 40,
                  ),
                ),
              )
            : Container(
                color: AppColors.avatarBackground,
                child: const Icon(
                  Icons.tour,
                  color: AppColors.textGrey,
                  size: 40,
                ),
              ),
      ),
    );
  }

  /// Build phần thông tin tour
  Widget _buildTourInfo(BuildContext context, NumberFormat formatter) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Tên tour
        Text(
          tour.tourName,
          style: AppTextStyles.tourCardTitle(context),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4), // Tăng từ 4 lên 6

        // Row 2: Số ngày số đêm + Rating (đổi vị trí)
        Row(
          children: [
            // Số ngày số đêm (đặt trước)
            Icon(
              Icons.schedule,
              color: AppColors.iconSecondary,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              '${tour.numberOfDays} ngày ${tour.numberOfNights} đêm',
              style: AppTextStyles.tourCardInfo(context),
            ),
            // Rating (chỉ hiển thị nếu có đánh giá)
            if (tour.tourRatingAvg > 0) ...[
              const SizedBox(width: 12),
              const Icon(
                Icons.star,
                color: AppColors.starActive,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                tour.tourRatingAvg.toStringAsFixed(1),
                style: AppTextStyles.tourCardRating(context),
              ),
              Text(
                ' (${tour.ratingCount})',
                style: AppTextStyles.tourCardRatingCount(context),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4), // Tăng từ 4 lên 6

        // Row 3: Tỉnh thành đến
        if (getProvinceName != null)
          FutureBuilder<String>(
            future: getProvinceName!(tour.arrivalProvinceId),
            builder: (context, snapshot) {
              final provinceName = snapshot.data;
              if (provinceName == null || provinceName.isEmpty) {
                return const SizedBox.shrink();
              }
              return Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: AppColors.iconSecondary,
                  ),
                  const SizedBox(width: 4),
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
        const SizedBox(height: 4), // Tăng từ 4 lên 6

        // Row 4: Giá tour
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${formatter.format(tour.tourPrice)}đ',
              style: AppTextStyles.tourCardPrice(context),
            ),
            // Icon mũi tên
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.primaryOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),

        // Row 5: Số lượng đã bán
        if (tour.bookingCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.tourCardSoldBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Đã bán ${tour.bookingCount}',
              style: AppTextStyles.tourCardBadge(context),
            ),
          ),
        const SizedBox(height: 0), // Thêm spacing ở cuối để cân đối
      ],
    );
  }
}
