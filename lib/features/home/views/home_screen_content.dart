// file: lib/features/home/views/home_screen_content.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/widgets/app_tour_card.dart';
import 'package:dat_tour_du_lich/core/widgets/app_section_header.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import '../controllers/home_controller.dart';

/// Widget chứa nội dung của tab Trang chủ
/// Đây là phần nội dung được tách ra từ HomeScreen cũ
class HomeScreenContent extends GetView<HomeController> {
  const HomeScreenContent({super.key});

  /// Helper function để lấy 2 chữ cái đầu từ tên tỉnh
  String getInitials(String text) {
    if (text.isEmpty) return '?';
    List<String> words = text.split(' ');
    if (words.length >= 2) {
      return (words[0][0] + words[1][0]).toUpperCase();
    } else {
      return text.substring(0, min(2, text.length)).toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    // TODO: Kết nối với PromotionRepository để hiển thị banner và hot deals

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryOrange,
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: controller.refreshData,
        color: AppColors.primaryOrange,
        backgroundColor: AppColors.homeBackground,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              _buildSearchBar(context),

              // Ẩn banner khám phá Việt Nam
              // if (showPromoBanner) _buildPromoBanner(context),

              // Section Tour nổi bật
              AppSectionHeader(
                title: 'Tour Nổi Bật ⭐',
                onActionTap: () =>
                    Get.toNamed('/tours', arguments: {'filter': 'featured'}),
              ),
              _buildFeaturedToursSection(context),

              // Section Tour bán chạy nhất (di chuyển lên)
              AppSectionHeader(
                title: 'Tour Bán Chạy Nhất 🔥',
                onActionTap: () =>
                    Get.toNamed('/tours', arguments: {'filter': 'best-seller'}),
              ),
              _buildBestSellerToursSection(context),

              // Section Tỉnh Đến Phổ Biến (di chuyển lên)
              AppSectionHeader(
                title: 'Nơi Đến Phổ Biến 🏝️',
                onActionTap: () => Get.toNamed('/provinces'),
              ),
              _buildPopularProvincesSection(context),

              // Section Tour mới nhất (di chuyển xuống cuối)
              AppSectionHeader(
                title: 'Tour Mới Nhất 🆕',
                onActionTap: () =>
                    Get.toNamed('/tours', arguments: {'filter': 'newest'}),
              ),
              _buildNewestToursSection(context),

              // TODO: Kết nối với PromotionRepository để lấy dữ liệu thật
              // if (showHotDeals) ...[
              //   AppSectionHeader(
              //     title: 'Khuyến mãi Hot 🔥',
              //     onActionTap: () => Get.toNamed('/promotions'),
              //   ),
              //   _buildHotDealsSection(context),
              // ],

              const SizedBox(height: AppDimensions.paddingXLarge),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: AppDimensions.headerPadding,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppDimensions.radiusLarge),
          bottomRight: Radius.circular(AppDimensions.radiusLarge),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDimensions.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.primaryOrange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Image.asset(
              'assets/image/app_icon.png',
              width: 32,
              height: 32,
            ),
          ),
          const SizedBox(width: AppDimensions.spacingMedium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Du lịch Việt',
                      style: AppTextStyles.appName(context),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified,
                      color: AppColors.primaryBlue,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Obx(() {
                  final user = controller.currentUser;
                  final isLoggedIn = controller.isLoggedIn;

                  return Text(
                    isLoggedIn && user != null
                        ? 'Xin chào, ${user.fullName}!'
                        : 'Khám phá cùng chúng tôi!',
                    style: AppTextStyles.greeting(context),
                  );
                }),
              ],
            ),
          ),
          IconButton(
            icon: Stack(
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.textPrimary,
                  size: 28,
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 8,
                      minHeight: 8,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: () {
              Get.toNamed(AppRoutes.NOTIFICATIONS);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingLarge,
        vertical: AppDimensions.paddingMedium,
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: AppDimensions.paddingLarge),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(
          Radius.circular(AppDimensions.searchBarBorderRadius),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.search,
              color: Colors.grey,
              size: 24,
            ),
            onPressed: () {
              // Trigger search khi click vào icon search
              final query = controller.searchController.text;
              controller.onSearch(query);
            },
          ),
          const SizedBox(width: AppDimensions.spacingMedium),
          Expanded(
            child: TextField(
              controller: controller.searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm tour, điểm đến...',
                hintStyle: AppTextStyles.searchHint(context),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.paddingLarge,
                ),
              ),
              onSubmitted: controller.onSearch,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.mic_none,
              color: AppColors.primaryBlue,
              size: 24,
            ),
            onPressed: controller.showListeningDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildPromoBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingLarge,
        vertical: AppDimensions.paddingMedium,
      ),
      height: 160,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A90E2), Color(0xFF50E3C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -20,
            child: Icon(
              Icons.flight_takeoff,
              size: 120,
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Khám phá Việt Nam',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Giảm đến 50% cho tour nội địa',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Get.toNamed('/promotions'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF4A90E2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Xem ngay',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedToursSection(BuildContext context) {
    return Obx(() {
      final tours = controller.featuredTours.value.toList();
      if (tours.isEmpty) {
        return Container(
          height: 180,
          padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
          child: Center(
            child: Text(
              'Chưa có tour nổi bật',
              style: AppTextStyles.emptyState(context),
            ),
          ),
        );
      }

      return Column(
        children: [
          CarouselSlider(
            options: CarouselOptions(
              height: 180,
              viewportFraction: 0.9,
              enlargeCenterPage: true,
              autoPlay: true,
              autoPlayInterval: const Duration(seconds: 5),
              onPageChanged: controller.onFeaturedTourCarouselChanged,
            ),
            items: tours.map((tour) {
              return Builder(
                builder: (BuildContext context) {
                  return GestureDetector(
                    onTap: () => Get.toNamed(
                      AppRoutes.TOUR_DETAIL,
                      arguments: tour.tourId,
                    ),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5.0),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusXLarge),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusXLarge),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: tour.defaultImageUrl ??
                                  'https://via.placeholder.com/400x180',
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[200],
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey[200],
                                child: const Icon(Icons.image_not_supported),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withOpacity(0.7),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              left: 16,
                              right: 16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tour.tourName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  // Rating (chỉ hiển thị nếu có đánh giá)
                                  if (tour.tourRatingAvg > 0)
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star,
                                          color: Colors.amber,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${tour.tourRatingAvg.toStringAsFixed(1)} (${tour.ratingCount})',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: tours.asMap().entries.map((entry) {
              return Container(
                width: 8.0,
                height: 8.0,
                margin: const EdgeInsets.symmetric(horizontal: 4.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: controller.featuredTourCarouselIndex.value == entry.key
                      ? AppColors.primaryOrange
                      : AppColors.primaryOrange.withOpacity(0.3),
                ),
              );
            }).toList(),
          ),
        ],
      );
    });
  }

  Widget _buildPopularProvincesSection(BuildContext context) {
    return Container(
      height: 120,
      child: Obx(() {
        final provinces = controller.popularProvinces.value.toList();
        if (provinces.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có dữ liệu tỉnh phổ biến',
                style: AppTextStyles.emptyState(context),
              ),
            ),
          );
        }

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: AppDimensions.sectionPadding,
          itemCount: provinces.length,
          itemBuilder: (context, index) {
            final province = provinces[index];
            return GestureDetector(
              onTap: () => controller.onProvinceTap(province),
              child: Container(
                width: 100,
                margin:
                    const EdgeInsets.only(right: AppDimensions.spacingLarge),
                child: Column(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: province.provinceImageUrl != null &&
                                province.provinceImageUrl!.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: province.provinceImageUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: AppColors.homeBackground,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color:
                                      AppColors.primaryOrange.withOpacity(0.1),
                                  child: Center(
                                    child: Text(
                                      getInitials(province.provinceName),
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryOrange,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                color: AppColors.primaryOrange.withOpacity(0.1),
                                child: Center(
                                  child: Text(
                                    getInitials(province.provinceName),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryOrange,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      province.provinceName,
                      style: AppTextStyles.provinceTitle(context),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildBestSellerToursSection(BuildContext context) {
    return Container(
      height: 280,
      child: Obx(() {
        final tours = controller.bestSellerTours.value.toList();
        if (tours.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có tour bán chạy',
                style: AppTextStyles.emptyState(context),
              ),
            ),
          );
        }

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: AppDimensions.sectionPadding,
          itemCount: tours.length,
          itemBuilder: (context, index) {
            final tour = tours[index];
            return AppTourCard(
              tour: tour,
              onTap: () => controller.onTourTap(tour),
              getProvinceName: controller.getProvinceName,
            );
          },
        );
      }),
    );
  }

  Widget _buildNewestToursSection(BuildContext context) {
    return Container(
      height: 280,
      child: Obx(() {
        final tours = controller.newestTours.value.toList();
        if (tours.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có tour mới',
                style: AppTextStyles.emptyState(context),
              ),
            ),
          );
        }

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: AppDimensions.sectionPadding,
          itemCount: tours.length,
          itemBuilder: (context, index) {
            final tour = tours[index];
            return AppTourCard(
              tour: tour,
              onTap: () => controller.onTourTap(tour),
              getProvinceName: controller.getProvinceName,
            );
          },
        );
      }),
    );
  }

  Widget _buildHotDealsSection(BuildContext context) {
    // TODO: Implement khi có PromotionRepository
    return Container(
      height: 150,
      padding: const EdgeInsets.all(AppDimensions.paddingLarge),
      child: Center(
        child: Text(
          'Đang cập nhật khuyến mãi...',
          style: AppTextStyles.emptyState(context),
        ),
      ),
    );
  }
}
