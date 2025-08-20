import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/promotions_controller.dart';
import 'widgets/promotion_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';

/// Màn hình danh sách khuyến mãi
///
/// **Features:**
/// - Hiển thị danh sách promotion active
/// - Pull to refresh
/// - Real-time update
/// - Empty state và error handling
class PromotionsScreen extends GetView<PromotionsController> {
  const PromotionsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'Khuyến Mãi',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.blue,
        elevation: 2.0,
        shadowColor: Colors.blue.withOpacity(0.3),
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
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
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppColors.error,
                ),
                SizedBox(height: AppDimensions.paddingMedium),
                Text(
                  controller.errorMessage.value,
                  style: AppTextStyles.bodyLarge(context),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppDimensions.paddingLarge),
                ElevatedButton(
                  onPressed: controller.refreshPromotions,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingLarge,
                      vertical: AppDimensions.paddingMedium,
                    ),
                  ),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          );
        }

        // Empty state
        if (controller.activePromotions.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  size: 80,
                  color: AppColors.grey400,
                ),
                SizedBox(height: AppDimensions.paddingLarge),
                Text(
                  'Chưa có khuyến mãi nào',
                  style: AppTextStyles.titleMedium(context).copyWith(
                    color: AppColors.grey600,
                  ),
                ),
                SizedBox(height: AppDimensions.paddingSmall),
                Text(
                  'Hãy quay lại sau để xem\ncác ưu đãi hấp dẫn nhé!',
                  style: AppTextStyles.bodyMedium(context).copyWith(
                    color: AppColors.grey500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        // List of promotions
        return RefreshIndicator(
          onRefresh: controller.refreshPromotions,
          color: AppColors.primaryOrange,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(
              vertical: AppDimensions.paddingMedium,
            ),
            itemCount: controller.activePromotions.length,
            itemBuilder: (context, index) {
              final promotionWithCount = controller.activePromotions[index];
              return PromotionCard(
                promotionWithCount: promotionWithCount,
                onTap: () => controller
                    .navigateToPromotionDetail(promotionWithCount.promotion),
                timeRemaining: controller.getTimeRemaining(
                  promotionWithCount.promotion.promotionEndDate,
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
