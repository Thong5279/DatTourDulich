import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../data/models/promotion_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/enums/promotion_type.dart';
import '../../controllers/promotions_controller.dart';

/// Widget hiển thị card khuyến mãi trong danh sách
///
/// **Enhanced Features:**
/// - Hiển thị ảnh, tiêu đề, mô tả khuyến mãi
/// - Hiển thị giá trị giảm và thời hạn
/// - Badge loại khuyến mãi (% hoặc VNĐ)
/// - **NEW**: Số lượng tour được áp dụng (tour count)
/// - **NEW**: Hỗ trợ PromotionWithTourCount data structure
class PromotionCard extends StatelessWidget {
  final PromotionWithTourCount promotionWithCount;
  final VoidCallback onTap;
  final String timeRemaining;

  const PromotionCard({
    Key? key,
    required this.promotionWithCount,
    required this.onTap,
    required this.timeRemaining,
  }) : super(key: key);

  // Getter để dễ access promotion
  Promotion get promotion => promotionWithCount.promotion;
  int get tourCount => promotionWithCount.tourCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingMedium,
        vertical: AppDimensions.paddingSmall,
      ),
      elevation: 2,
      color: const Color(0xFFFFFFFF), // Trắng thuần
      surfaceTintColor: Colors.transparent, // Loại bỏ tint color
      shadowColor: Colors.grey.withOpacity(0.2), // Shadow nhẹ hơn
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
        child: Column(
          children: [
            // Phần ảnh và badge
            Stack(
              children: [
                // Ảnh khuyến mãi
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(AppDimensions.borderRadiusMedium),
                    topRight: Radius.circular(AppDimensions.borderRadiusMedium),
                  ),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: promotion.promotionImageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: promotion.promotionImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppColors.grey200,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primaryOrange,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppColors.grey200,
                              child: Icon(
                                Icons.local_offer,
                                size: 50,
                                color: AppColors.grey500,
                              ),
                            ),
                          )
                        : Container(
                            color: AppColors.textGreen.withOpacity(0.1),
                            child: Center(
                              child: Icon(
                                Icons.local_offer,
                                size: 50,
                                color: AppColors.textGreen,
                              ),
                            ),
                          ),
                  ),
                ),

                // Badge giá trị giảm
                Positioned(
                  top: AppDimensions.paddingSmall,
                  right: AppDimensions.paddingSmall,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingMedium,
                      vertical: AppDimensions.paddingSmall,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange,
                      borderRadius: BorderRadius.circular(
                          AppDimensions.borderRadiusLarge),
                    ),
                    child: Text(
                      promotion.displayDescription,
                      style: AppTextStyles.bodySmall(context).copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Badge thời gian còn lại
                Positioned(
                  bottom: AppDimensions.paddingSmall,
                  left: AppDimensions.paddingSmall,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingMedium,
                      vertical: AppDimensions.paddingSmall,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(
                          AppDimensions.borderRadiusSmall),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: AppDimensions.paddingSmall),
                        Text(
                          timeRemaining,
                          style: AppTextStyles.bodySmall(context).copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Phần thông tin
            Padding(
              padding: EdgeInsets.all(AppDimensions.paddingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tiêu đề
                  Text(
                    promotion.promotionTitle,
                    style: AppTextStyles.titleMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: AppDimensions.paddingXSmall),

                  // Mô tả
                  Text(
                    promotion.promotionContent,
                    style: AppTextStyles.bodyMedium(context).copyWith(
                      color: AppColors.grey700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  SizedBox(height: AppDimensions.paddingSmall),

                  // Promotion chips: Max discount và Tour count
                  _buildPromotionChips(),

                  // Spacing conditional - chỉ thêm spacing nếu có chips
                  if (_hasPromotionChips())
                    SizedBox(height: AppDimensions.paddingSmall),

                  // Footer với thông tin thời gian
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: AppColors.grey600,
                      ),
                      SizedBox(width: AppDimensions.paddingSmall),
                      Expanded(
                        child: Text(
                          'Hết hạn: ${_formatDate(promotion.promotionEndDate)}',
                          style: AppTextStyles.bodySmall(context).copyWith(
                            color: AppColors.grey600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: AppColors.textGreen,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  /// Kiểm tra xem có chips để hiển thị không
  bool _hasPromotionChips() {
    bool hasMaxDiscountChip =
        promotion.promotionType == PromotionType.percentage &&
            promotion.maxDiscountAmount != null &&
            promotion.maxDiscountAmount! > 0;
    bool hasTourCountChip = tourCount > 0;

    return hasMaxDiscountChip || hasTourCountChip;
  }

  /// Build promotion chips: Max discount và Tour count
  Widget _buildPromotionChips() {
    final List<Widget> chips = [];

    // Chip "Giảm tối đa" - chỉ hiển thị cho percentage promotion có maxDiscountAmount
    if (promotion.promotionType == PromotionType.percentage &&
        promotion.maxDiscountAmount != null &&
        promotion.maxDiscountAmount! > 0) {
      chips.add(_buildMaxDiscountChip());
    }

    // Chip "Áp dụng cho X tour" - chỉ hiển thị khi tourCount > 0
    if (tourCount > 0) {
      chips.add(_buildTourCountChip());
    }

    // Nếu không có chips nào, trả về empty container
    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 6, // Giảm từ paddingSmall xuống 6
      runSpacing: 6, // Giảm từ paddingSmall xuống 6
      children: chips,
    );
  }

  /// Chip hiển thị giảm tối đa (màu cam nhạt với viền)
  Widget _buildMaxDiscountChip() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingMedium,
        vertical: AppDimensions.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryOrange.withOpacity(0.1), // Background nhạt
        border: Border.all(
          color: AppColors.primaryOrange, // Viền cam
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_offer,
            size: 14,
            color: AppColors.primaryOrange, // Icon màu cam
          ),
          SizedBox(width: AppDimensions.paddingSmall),
          Text(
            'Giảm tối đa ${_formatCurrency(promotion.maxDiscountAmount!)}',
            style: TextStyle(
              color: AppColors.primaryOrange, // Text màu cam
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Chip hiển thị số lượng tour (màu xanh nhạt với viền)
  Widget _buildTourCountChip() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingMedium,
        vertical: AppDimensions.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: AppColors.textGreen.withOpacity(0.1), // Background nhạt
        border: Border.all(
          color: AppColors.textGreen, // Viền xanh
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.flag,
            size: 14,
            color: AppColors.textGreen, // Icon màu xanh
          ),
          SizedBox(width: AppDimensions.paddingSmall),
          Text(
            'Áp dụng cho $tourCount tour',
            style: TextStyle(
              color: AppColors.textGreen, // Text màu xanh
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Format currency (VNĐ)
  String _formatCurrency(double amount) {
    if (amount >= 1000000) {
      double millions = amount / 1000000;
      if (millions == millions.roundToDouble()) {
        return '${millions.toInt()}.000.000đ';
      } else {
        return '${millions.toStringAsFixed(1)}.000.000đ';
      }
    } else if (amount >= 1000) {
      double thousands = amount / 1000;
      if (thousands == thousands.roundToDouble()) {
        return '${thousands.toInt()}.000đ';
      } else {
        return '${thousands.toStringAsFixed(1)}.000đ';
      }
    } else {
      return '${amount.toInt()}đ';
    }
  }
}
