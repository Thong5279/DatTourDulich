import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../controllers/promotion_detail_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/promotion_model.dart';
import '../../../core/utils/enums/promotion_type.dart';

/// Màn hình chi tiết khuyến mãi với thiết kế đẹp
///
/// **Features:**
/// - SliverAppBar với promotion banner
/// - Hiển thị thông tin chi tiết promotion
/// - Danh sách tour được áp dụng khuyến mãi với thiết kế gradient
/// - Navigation đến chi tiết tour
class PromotionDetailScreen extends GetView<PromotionDetailController> {
  const PromotionDetailScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return <Widget>[
            SliverAppBar(
              expandedHeight: 280.0,
              floating: false,
              pinned: true,
              backgroundColor: Colors.blue,
              elevation: 0,
              leading: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  onPressed: () => Get.back(),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Chi tiết khuyến mãi',
                  style: AppTextStyles.titleMedium(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
                collapseMode: CollapseMode.parallax,
                background: Obx(() {
                  if (controller.promotion.value != null) {
                    return _buildPromotionImageBanner(
                        context, controller.promotion.value!);
                  }
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.blue.shade300,
                          Colors.blue.shade600,
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ];
        },
        body: Obx(() {
          // Loading state
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOrange,
              ),
            );
          }

          // Error state
          if (controller.errorMessage.value.isNotEmpty) {
            return _buildErrorWidget(context);
          }

          // No promotion found
          if (controller.promotion.value == null) {
            return const Center(
                child: Text('Không tìm thấy thông tin khuyến mãi'));
          }

          return _buildPromotionContent(context);
        }),
      ),
    );
  }

  /// Build promotion image banner for SliverAppBar
  Widget _buildPromotionImageBanner(BuildContext context, Promotion promotion) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.blue.shade300,
            Colors.blue.shade600,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background image if available
          if (promotion.promotionImageUrl != null &&
              promotion.promotionImageUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: promotion.promotionImageUrl!,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.blue.shade400,
                child: const Center(
                    child: CircularProgressIndicator(color: Colors.white)),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.blue.shade400,
                child:
                    const Icon(Icons.image_not_supported, color: Colors.white),
              ),
            ),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.3),
                ],
              ),
            ),
          ),

          // Promotion info overlay at bottom
          Positioned(
            bottom: 80,
            left: 16,
            right: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    controller.getDiscountDisplay(),
                    style: AppTextStyles.bodySmall(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  promotion.promotionTitle,
                  style: AppTextStyles.titleLarge(context).copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        offset: const Offset(0, 1),
                        blurRadius: 3,
                        color: Colors.black.withOpacity(0.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build main promotion content
  Widget _buildPromotionContent(BuildContext context) {
    final promotion = controller.promotion.value!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Promotion Info Card
          _buildPromotionInfoCard(context, promotion),

          const SizedBox(height: 20),

          // Applicable Tours Section
          if (controller.applicableTours.isNotEmpty) ...[
            _buildToursSection(context),
          ] else ...[
            _buildNoToursMessage(context),
          ],
        ],
      ),
    );
  }

  /// Build promotion info card
  Widget _buildPromotionInfoCard(BuildContext context, Promotion promotion) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              'Mô tả',
              style: AppTextStyles.titleMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            // Description
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.textGreen.withOpacity(0.3),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textGreen.withOpacity(0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                promotion.promotionContent,
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: AppColors.textPrimary,
                  height: 1.6,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Validity Period
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 20,
                  color: AppColors.textGreen,
                ),
                const SizedBox(width: 8),
                Text(
                  'Thời gian: ${controller.getValidityPeriod()}',
                  style: AppTextStyles.bodyMedium(context).copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Discount Amount
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryOrange.withOpacity(0.1),
                    AppColors.primaryOrange.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryOrange.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_offer,
                    color: AppColors.primaryOrange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _getDiscountDetailText(promotion),
                      style: AppTextStyles.bodyMedium(context).copyWith(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build tours section
  Widget _buildToursSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section title
        Row(
          children: [
            Icon(
              Icons.tour,
              color: AppColors.textGreen,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'Số tour áp dụng: ${controller.applicableTours.length}',
              style: AppTextStyles.titleMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 4),

        Text(
          'Danh sách tour:',
          style: AppTextStyles.bodyMedium(context).copyWith(
            color: AppColors.textSecondary,
          ),
        ),

        const SizedBox(height: 16),

        // Tours list
        ...controller.applicableTours.map((tour) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.textGreen.withOpacity(0.06),
                    AppColors.textGreen.withOpacity(0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.textGreen.withOpacity(0.25),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textGreen.withOpacity(0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => controller.navigateToTourDetail(tour),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tour.tourName,
                                style:
                                    AppTextStyles.bodyMedium(context).copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Giá: ${_formatCurrency(tour.tourPrice)}',
                                style:
                                    AppTextStyles.bodySmall(context).copyWith(
                                  color: AppColors.textGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 16,
                          color: AppColors.textGreen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }

  /// Build no tours message
  Widget _buildNoToursMessage(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textSecondary?.withOpacity(0.2) ??
              Colors.grey.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: AppColors.textSecondary?.withOpacity(0.5) ??
                  Colors.grey.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Chưa có tour nào áp dụng khuyến mãi này',
              style: AppTextStyles.bodyMedium(context).copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build error widget
  Widget _buildErrorWidget(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Có lỗi xảy ra',
              style: AppTextStyles.titleMedium(context).copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              controller.errorMessage.value.isNotEmpty
                  ? controller.errorMessage.value
                  : 'Không thể tải thông tin khuyến mãi',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium(context).copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: () => Get.back(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary ?? Colors.grey,
                    side: BorderSide(
                        color: AppColors.textSecondary ?? Colors.grey),
                  ),
                  child: const Text('Quay lại'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () => controller.refreshData(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Format currency display
  String _formatCurrency(double amount) {
    return '${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match match) => '${match[1]}.',
        )}đ';
  }

  /// Lấy text hiển thị chi tiết khuyến mãi theo loại
  String _getDiscountDetailText(Promotion promotion) {
    switch (promotion.promotionType) {
      case PromotionType.percentage:
        // Giảm theo %
        final percentageStr = (promotion.discountValue * 100).toStringAsFixed(0);
        if (promotion.maxDiscountAmount != null) {
          // Có giới hạn tối đa
          return 'Giảm $percentageStr%, tối đa: ${_formatCurrency(promotion.maxDiscountAmount!)}';
        } else {
          // Không giới hạn
          return 'Giảm $percentageStr%';
        }
        
      case PromotionType.fixedAmount:
        // Giảm cố định
        return 'Giảm ${_formatCurrency(promotion.discountValue)}';
    }
  }
}
