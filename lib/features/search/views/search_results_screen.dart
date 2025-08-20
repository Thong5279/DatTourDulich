import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import '../controllers/search_controller.dart' as search;
import 'widgets/search_result_card.dart';

/// Màn hình hiển thị kết quả tìm kiếm tour
class SearchResultsScreen extends GetView<search.SearchController> {
  const SearchResultsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: Obx(() => Text(
              'Kết quả cho: "${controller.searchQuery.value}"',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            )),
        backgroundColor: AppColors.primaryBlue,
        elevation: 2.0,
        shadowColor: AppColors.primaryBlue.withOpacity(0.3),
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
      body: Obx(() {
        // Hiển thị loading
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor:
                  AlwaysStoppedAnimation<Color>(AppColors.primaryOrange),
            ),
          );
        }

        // Hiển thị khi không có kết quả
        if (controller.searchResults.value.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off,
                  size: 80,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: AppDimensions.spacingLarge),
                Text(
                  'Không tìm thấy kết quả nào',
                  style: AppTextStyles.tourDetailTitle(context).copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingMedium),
                Text(
                  'Hãy thử tìm kiếm với từ khóa khác',
                  style: AppTextStyles.tourDetailLabel(context).copyWith(
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXLarge),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.paddingXLarge,
                      vertical: AppDimensions.paddingMedium,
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
          );
        }

        // Hiển thị danh sách kết quả
        return RefreshIndicator(
          onRefresh: controller.refreshSearch,
          color: AppColors.primaryOrange,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(
              vertical: AppDimensions.paddingSmall,
            ),
            itemCount: controller.searchResults.value.length,
            itemBuilder: (context, index) {
              final tour = controller.searchResults.value[index];

              // Debug: log tour info
              print(
                  'Rendering tour ${index + 1}/${controller.searchResults.value.length}: ${tour.tourId} - ${tour.tourName}');

              // Kiểm tra tour có hợp lệ không
              if (tour.tourId.isEmpty || tour.tourName.isEmpty) {
                print('Skipping invalid tour at index $index');
                return const SizedBox.shrink();
              }

              return SearchResultCard(
                tour: tour,
                getProvinceName: controller.getProvinceName,
                onTap: () {
                  print('Tour tapped: ${tour.tourId}');
                  Get.toNamed(
                    AppRoutes.TOUR_DETAIL,
                    arguments: tour,
                  );
                },
              );
            },
          ),
        );
      }),
    );
  }
}
