import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../controllers/view_review_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_dimensions.dart';

/// Màn hình xem chi tiết đánh giá đã viết
class ViewReviewScreen extends GetView<ViewReviewController> {
  const ViewReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryOrange,
            ),
          );
        }

        if (controller.review.value == null) {
          return Center(
            child: Text(
              'Không tìm thấy đánh giá',
              style: AppTextStyles.bodyLarge(context).copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: AppDimensions.defaultPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildReviewerInfo(context),
              SizedBox(height: AppDimensions.spacingLarge),
              _buildRatingSection(context),
              if (controller.review.value!.comment != null) ...[
                SizedBox(height: AppDimensions.spacingLarge),
                _buildCommentSection(context),
              ],
              if (controller.reviewImages.isNotEmpty) ...[
                SizedBox(height: AppDimensions.spacingLarge),
                _buildImagesSection(context),
              ],
              SizedBox(height: AppDimensions.spacingExtraLarge),
            ],
          ),
        );
      }),
    );
  }

  /// Build AppBar
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.blue,
      elevation: 2,
      shadowColor: Colors.blue.withOpacity(0.3),
      title: Text(
        'Đánh giá của bạn',
        style: AppTextStyles.appBarTitle(context).copyWith(
          color: Colors.white,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Get.back(),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  /// Build thông tin người đánh giá
  Widget _buildReviewerInfo(BuildContext context) {
    return Obx(() {
      final reviewer = controller.reviewer.value;

      return Container(
        padding: EdgeInsets.all(AppDimensions.spacingMedium),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 25,
              backgroundColor: AppColors.avatarBackground,
              backgroundImage: (reviewer?.cusAvatar != null &&
                      reviewer!.cusAvatar!.isNotEmpty)
                  ? CachedNetworkImageProvider(reviewer!.cusAvatar!)
                  : null,
              child:
                  (reviewer?.cusAvatar == null || reviewer!.cusAvatar!.isEmpty)
                      ? Icon(
                          Icons.person,
                          color: AppColors.iconSecondary,
                          size: 24,
                        )
                      : null,
            ),
            SizedBox(width: AppDimensions.spacingMedium),

            // Thông tin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reviewer?.cusUsername ?? 'Người dùng',
                    style: AppTextStyles.bodyLarge(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Đã đánh giá ${controller.formattedReviewDate}',
                    style: AppTextStyles.bodySmall(context).copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Build section hiển thị rating
  Widget _buildRatingSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Đánh giá',
          style: AppTextStyles.sectionTitle(context),
        ),
        SizedBox(height: AppDimensions.spacingMedium),
        Center(
          child: Column(
            children: [
              // Rating stars (readonly)
              RatingBarIndicator(
                rating: controller.review.value!.rating.toDouble(),
                itemBuilder: (context, index) => const Icon(
                  Icons.star,
                  color: AppColors.ratingStarActive,
                ),
                itemCount: 5,
                itemSize: 40.0,
                unratedColor: AppColors.ratingStarInactive,
              ),
              SizedBox(height: AppDimensions.spacingSmall),
              Text(
                _getRatingText(controller.review.value!.rating),
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Lấy text mô tả cho rating
  String _getRatingText(int rating) {
    switch (rating) {
      case 1:
        return 'Rất không hài lòng';
      case 2:
        return 'Không hài lòng';
      case 3:
        return 'Bình thường';
      case 4:
        return 'Hài lòng';
      case 5:
        return 'Rất hài lòng';
      default:
        return '';
    }
  }

  /// Build section hiển thị comment
  Widget _buildCommentSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nhận xét',
          style: AppTextStyles.sectionTitle(context),
        ),
        SizedBox(height: AppDimensions.spacingMedium),
        Container(
          width: double.infinity,
          padding: AppDimensions.inputContentPadding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Text(
            controller.review.value!.comment!,
            style: AppTextStyles.bodyMedium(context),
          ),
        ),
      ],
    );
  }

  /// Build section hiển thị ảnh
  Widget _buildImagesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hình ảnh',
              style: AppTextStyles.sectionTitle(context),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${controller.reviewImages.length} ảnh',
                style: AppTextStyles.bodyMedium(context).copyWith(
                  color: AppColors.primaryOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: AppDimensions.spacingMedium),

        // Grid hiển thị ảnh
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: AppDimensions.spacingSmall,
            mainAxisSpacing: AppDimensions.spacingSmall,
            childAspectRatio: 1,
          ),
          itemCount: controller.reviewImages.length,
          itemBuilder: (context, index) {
            final image = controller.reviewImages[index];
            return GestureDetector(
              onTap: () => _showFullImage(context, image.reviewImageUrl, index),
              child: Hero(
                tag: 'review_image_$index',
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.borderRadiusMedium),
                    image: DecorationImage(
                      image: CachedNetworkImageProvider(image.reviewImageUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// Hiển thị ảnh full screen
  void _showFullImage(BuildContext context, String imageUrl, int index) {
    Get.to(
      () => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        body: Center(
          child: Hero(
            tag: 'review_image_$index',
            child: InteractiveViewer(
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.error,
                  color: Colors.white,
                  size: 50,
                ),
              ),
            ),
          ),
        ),
      ),
      transition: Transition.fadeIn,
    );
  }
}
