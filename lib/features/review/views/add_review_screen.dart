// file: lib/features/review/views/add_review_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'dart:io';

import '../controllers/add_review_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_dimensions.dart';

/// Màn hình thêm đánh giá tour
///
/// **Chức năng:**
/// - Form nhập đánh giá với rating stars
/// - TextFormField cho comment (không bắt buộc)
/// - Image picker cho chọn nhiều ảnh
/// - Preview ảnh đã chọn
/// - Submit button với loading state
///
/// **Tuân thủ:**
/// - Design System với AppColors, AppTextStyles, AppDimensions
/// - GetX reactive state management
/// - Vietnamese UI text
class AddReviewScreen extends GetView<AddReviewController> {
  const AddReviewScreen({super.key});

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

        return SingleChildScrollView(
          padding: AppDimensions.defaultPadding,
          child: Form(
            key: controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRatingSection(context),
                SizedBox(height: AppDimensions.spacingLarge),
                _buildCommentSection(context),
                SizedBox(height: AppDimensions.spacingLarge),
                _buildImageSection(context),
                SizedBox(height: AppDimensions.spacingExtraLarge),
                _buildSubmitButton(context),
                SizedBox(height: AppDimensions.spacingMedium),
              ],
            ),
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
        'Đánh giá chuyến đi',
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

  /// Build rating section với stars
  Widget _buildRatingSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Đánh giá của bạn',
          style: AppTextStyles.sectionTitle(context),
        ),
        SizedBox(height: AppDimensions.spacingMedium),
        Center(
          child: Obx(() => Column(
                children: [
                  RatingBar.builder(
                    initialRating: controller.rating.value.toDouble(),
                    minRating: 1,
                    direction: Axis.horizontal,
                    allowHalfRating: false,
                    itemCount: 5,
                    itemSize: 40,
                    itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                    itemBuilder: (context, index) => const Icon(
                      Icons.star,
                      color: AppColors.ratingStarActive,
                    ),
                    unratedColor: AppColors.ratingStarInactive,
                    onRatingUpdate: controller.updateRating,
                  ),
                  SizedBox(height: AppDimensions.spacingSmall),
                  Text(
                    _getRatingText(controller.rating.value),
                    style: AppTextStyles.bodyMedium(context).copyWith(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              )),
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

  /// Build comment section
  Widget _buildCommentSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nhận xét của bạn',
          style: AppTextStyles.sectionTitle(context),
        ),
        Text(
          '(Không bắt buộc)',
          style: AppTextStyles.bodySmall(context).copyWith(
            color: AppColors.textSecondary,
            fontStyle: FontStyle.italic,
          ),
        ),
        SizedBox(height: AppDimensions.spacingMedium),
        TextFormField(
          controller: controller.commentController,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: 'Chia sẻ trải nghiệm của bạn về chuyến đi...',
            hintStyle: TextStyle(color: AppColors.textSecondary),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppDimensions.borderRadiusMedium),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppDimensions.borderRadiusMedium),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppDimensions.borderRadiusMedium),
              borderSide:
                  const BorderSide(color: AppColors.primaryOrange, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(AppDimensions.borderRadiusMedium),
              borderSide: const BorderSide(color: AppColors.error),
            ),
            contentPadding: AppDimensions.inputContentPadding,
          ),
          validator: controller.validateComment,
        ),
      ],
    );
  }

  /// Build image section với picker và preview
  Widget _buildImageSection(BuildContext context) {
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
            Obx(() => Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: controller.selectedImages.length ==
                            AddReviewController.maxImages
                        ? AppColors.error.withOpacity(0.1)
                        : AppColors.primaryOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${controller.selectedImages.length}/${AddReviewController.maxImages}',
                    style: AppTextStyles.bodyMedium(context).copyWith(
                      color: controller.selectedImages.length ==
                              AddReviewController.maxImages
                          ? AppColors.error
                          : AppColors.primaryOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )),
          ],
        ),
        Text(
          '(Không bắt buộc - Tối đa ${AddReviewController.maxImages} ảnh)',
          style: AppTextStyles.bodySmall(context).copyWith(
            color: AppColors.textSecondary,
            fontStyle: FontStyle.italic,
          ),
        ),
        // SizedBox(height: AppDimensions.spacingExtraSmall),
        SizedBox(height: AppDimensions.spacingMedium),

        // Image picker buttons
        Row(
          children: [
            Expanded(
              child: _buildImagePickerButton(
                context,
                icon: Icons.photo_library,
                label: 'Chọn ảnh từ thư viện',
                onTap: controller.pickImages,
              ),
            ),
            SizedBox(width: AppDimensions.spacingMedium),
            Expanded(
              child: _buildImagePickerButton(
                context,
                icon: Icons.camera_alt,
                label: 'Chụp ảnh',
                onTap: controller.takePhoto,
              ),
            ),
          ],
        ),

        // Preview selected images
        Obx(() {
          if (controller.selectedImages.isEmpty) {
            return const SizedBox.shrink();
          }

          return Column(
            children: [
              SizedBox(height: AppDimensions.spacingMedium),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.selectedImages.length,
                  separatorBuilder: (_, __) =>
                      SizedBox(width: AppDimensions.spacingSmall),
                  itemBuilder: (context, index) {
                    return _buildImagePreview(
                      context,
                      controller.selectedImages[index],
                      () => controller.removeImage(index),
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  /// Build image picker button
  Widget _buildImagePickerButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: AppDimensions.spacingMedium * 1.2,
          horizontal: AppDimensions.spacingSmall,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
          border: Border.all(color: AppColors.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primaryOrange, size: 32),
            SizedBox(height: AppDimensions.spacingSmall),
            Text(
              label,
              style: AppTextStyles.bodySmall(context).copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  /// Build image preview với remove button
  Widget _buildImagePreview(
    BuildContext context,
    File imageFile,
    VoidCallback onRemove,
  ) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            image: DecorationImage(
              image: FileImage(imageFile),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Build submit button
  Widget _buildSubmitButton(BuildContext context) {
    return Obx(() => Center(
          child: SizedBox(
            width: 150,
            height: AppDimensions.buttonHeight,
            child: ElevatedButton(
              onPressed: controller.isSubmitting.value
                  ? null
                  : controller.submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                disabledBackgroundColor:
                    AppColors.primaryOrange.withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                elevation: 2,
              ),
              child: controller.isSubmitting.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Gửi đánh giá',
                      style: AppTextStyles.buttonText(context).copyWith(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ));
  }
}
