// file: lib/features/home/views/home_screen.dart
import 'dart:math';
import 'dart:developer' as developer;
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
import '../../notification/controllers/notification_controller.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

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
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        child: Obx(() {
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

                  // TODO: Uncomment khi cần hiển thị promo banner
                  // if (showPromoBanner) _buildPromoBanner(context),

                  // Section Tour nổi bật
                  AppSectionHeader(
                    title: 'Tour Nổi Bật ⭐',
                    onActionTap: controller.onSeeAllFeaturedTours,
                  ),
                  _buildFeaturedToursSection(context),

                  // Section Tour bán chạy nhất (di chuyển lên)
                  AppSectionHeader(
                    title: 'Tour Bán Chạy Nhất 🔥',
                    onActionTap: controller.onSeeAllBestSellerTours,
                  ),
                  _buildBestSellerToursSection(context),

                  // Section Tỉnh Đến Phổ Biến (di chuyển lên)
                  AppSectionHeader(
                    title: 'Nơi Đến Phổ Biến 🏝️',
                    onActionTap: controller.onSeeAllProvinces,
                  ),
                  _buildPopularProvincesSection(context),

                  // Section Tour mới nhất (di chuyển xuống cuối)
                  AppSectionHeader(
                    title: 'Tour Mới Nhất 🆕',
                    onActionTap: controller.onSeeAllNewestTours,
                  ),
                  _buildNewestToursSection(context),

                  // TODO: Uncomment khi connect với PromotionRepository
                  // if (showHotDeals) ...[
                  //   AppSectionHeader(
                  //     title: 'Khuyến mãi Hot 🔥',
                  //     onActionTap: () => Get.toNamed('/promotions'),
                  //   ),
                  //   _buildHotDealsSection(context),
                  // ],

                  const SizedBox(height: AppDimensions.pageBottomSpacing),
                ],
              ),
            ),
          );
        }),
      ),
      bottomNavigationBar: Obx(() => BottomNavigationBar(
            currentIndex: controller.currentBottomNavIndex.value,
            onTap: controller.changeBottomNav,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.primaryBlue,
            unselectedItemColor: AppColors.textGrey,
            backgroundColor: AppColors.cardBackground,
            elevation: 8,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'Trang chủ',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.airplane_ticket),
                label: 'Khuyến mãi',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.confirmation_number_outlined),
                label: 'Lịch sử',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: 'Tài khoản',
              ),
            ],
          )),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: AppDimensions.headerPadding,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Xin chào!',
                style: AppTextStyles.headerGreeting(context),
              ),
              const SizedBox(height: AppDimensions.headerSpacing),
              Text(
                'Bạn muốn đi đâu hôm nay?',
                style: AppTextStyles.headerSubtitle(context),
              ),
            ],
          ),
          Obx(() {
            // Kiểm tra null safety cho controller trước khi truy cập isLoggedIn
            final isLoggedIn = controller.isLoggedIn;
            if (isLoggedIn) {
              // Hiển thị khi đã đăng nhập: IconButton và CircleAvatar
              return Row(
                children: [
                  // Notification icon với badge (đã phóng to) - Enhanced debugging
                  _buildNotificationIcon(),
                  const SizedBox(
                      width: 6), // Thêm spacing giữa notification và avatar
                  GestureDetector(
                    onTap: () {
                      Get.toNamed('/profile');
                    },
                    child: _buildUserAvatar(),
                  ),
                ],
              );
            } else {
              // Hiển thị khi chưa đăng nhập: ElevatedButton "Đăng nhập"
              return ElevatedButton(
                onPressed: () {
                  // Sử dụng toNamed vì muốn quay lại HomeScreen sau login
                  Get.toNamed(AppRoutes.LOGIN);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: AppColors.cardBackground,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Đăng nhập',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              );
            }
          }),
        ],
      ),
    );
  }

  Widget _buildUserAvatar() {
    final user = controller.currentUser;

    // Xác định URL avatar dựa trên BaseUserModel interface
    String? avatarUrl;
    if (user != null) {
      avatarUrl = user.avatarUrl;
    }

    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      // Hiển thị avatar từ URL
      return CircleAvatar(
        radius: 24, // Tăng kích thước avatar
        backgroundColor: AppColors.avatarBackground,
        backgroundImage: NetworkImage(avatarUrl),
        onBackgroundImageError: (error, stackTrace) {
          // Fallback về icon mặc định nếu ảnh lỗi
        },
        child: null,
      );
    } else {
      // Hiển thị icon mặc định
      return CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.avatarBackground,
        child: Icon(
          Icons.person,
          color: AppColors.iconSecondary,
        ),
      );
    }
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: AppDimensions.searchBarPadding,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius:
              BorderRadius.circular(AppDimensions.searchBarBorderRadius),
          boxShadow: AppDimensions.searchBarShadow,
        ),
        child: TextField(
          controller: controller.searchController,
          onSubmitted: controller.onSearch,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Tìm điểm đến, tour du lịch...',
            hintStyle: AppTextStyles.searchHint(context),
            prefixIcon: IconButton(
              icon: Icon(Icons.search, color: AppColors.iconSecondary),
              onPressed: () {
                // Trigger search khi click vào icon search
                final query = controller.searchController.text;
                controller.onSearch(query);
              },
            ),
            suffixIcon: Obx(() => IconButton(
                  icon: Icon(
                    controller.isListening.value ? Icons.mic : Icons.mic_none,
                    color: controller.isListening.value
                        ? AppColors.iconRed
                        : AppColors.iconSecondary,
                  ),
                  onPressed: () {
                    controller.showListeningDialog();
                  },
                )),
            border: InputBorder.none,
            contentPadding: AppDimensions.searchBarContentPadding,
          ),
        ),
      ),
    );
  }

  Widget _buildPromoBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade600,
            Colors.blue.shade800,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Icon(
              Icons.explore,
              size: 150,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Khám phá Việt Nam',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Hàng ngàn tour du lịch hấp dẫn đang chờ bạn',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                      ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Get.toNamed('/tours');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Khám phá ngay'),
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
      final tours = controller.featuredTours;

      if (tours.isEmpty) {
        return SizedBox(
          height: AppDimensions.featuredTourHeight,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có tour nổi bật',
                style: AppTextStyles.emptyState(context),
              ),
            ),
          ),
        );
      }

      return Column(
        children: [
          CarouselSlider.builder(
            itemCount: tours.length,
            itemBuilder: (context, index, realIndex) {
              final tour = tours[index];
              return GestureDetector(
                onTap: () => controller.onTourTap(tour),
                child: Container(
                  margin: AppDimensions.featuredTourMargin,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(
                        Radius.circular(AppDimensions.tourCardBorderRadius)),
                    child: Stack(
                      children: <Widget>[
                        // Ảnh nền tour
                        tour.defaultImageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: tour.defaultImageUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                placeholder: (context, url) => const Center(
                                    child: CircularProgressIndicator(
                                  color: AppColors.primaryOrange,
                                )),
                                errorWidget: (context, url, error) => Container(
                                  color: AppColors.avatarBackground,
                                  child: const Center(
                                    child: Icon(Icons.image,
                                        size: 50, color: AppColors.textGrey),
                                  ),
                                ),
                              )
                            : Container(
                                width: double.infinity,
                                height: AppDimensions.featuredTourHeight,
                                color: AppColors.avatarBackground,
                                child: const Center(
                                  child: Icon(Icons.image,
                                      size: 50, color: AppColors.textGrey),
                                ),
                              ),
                        // Overlay gradient và text
                        Positioned(
                          bottom: 0.0,
                          left: 0.0,
                          right: 0.0,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color.fromARGB(200, 0, 0, 0),
                                  Color.fromARGB(0, 0, 0, 0)
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                            padding: AppDimensions.featuredTourPadding,
                            child: Text(
                              tour.tourName,
                              style: AppTextStyles.featuredTourTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            options: CarouselOptions(
              autoPlay: true,
              aspectRatio: 2.0,
              enlargeCenterPage: true,
              onPageChanged: (index, reason) {
                controller.onFeaturedTourCarouselChanged(index, reason);
              },
            ),
          ),
          const SizedBox(height: 10),
          // Dot Indicators cho Tour Nổi Bật
          Obx(() => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children:
                    controller.featuredTours.asMap().entries.map((entry) {
                  int index = entry.key;
                  return Container(
                    width: 8.0,
                    height: 8.0,
                    margin: const EdgeInsets.symmetric(
                        vertical: 1.0, horizontal: 2.0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: controller.featuredTourCarouselIndex.value == index
                          ? AppColors.primaryBlue
                          : AppColors.textGrey,
                    ),
                  );
                }).toList(),
              )),
        ],
      );
    });
  }

  Widget _buildNewestToursSection(BuildContext context) {
    return SizedBox(
      height: AppDimensions.sectionHeight,
      child: Obx(() {
        final tours = controller.newestTours;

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
    // TODO: Sẽ được implement khi kết nối với PromotionRepository
    return Container(
      height: AppDimensions.featuredTourHeight,
      padding:
          const EdgeInsets.symmetric(horizontal: AppDimensions.paddingXLarge),
      child: Center(
        child: Text(
          'Khuyến mãi sắp ra mắt',
          style: AppTextStyles.emptyState(context),
        ),
      ),
    );
  }

  Widget _buildPopularProvincesSection(BuildContext context) {
    return SizedBox(
      height: AppDimensions.provinceCardHeight,
      child: Obx(() {
        final provinces = controller.popularProvinces;

        if (provinces.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có dữ liệu tỉnh thành',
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
            return _buildProvinceCard(context, province);
          },
        );
      }),
    );
  }

  Widget _buildProvinceCard(BuildContext context, dynamic province) {
    return GestureDetector(
      onTap: () => controller.onProvinceTap(province),
      child: Container(
        width: AppDimensions.provinceCardWidth,
        margin: AppDimensions.provinceCardMargin,
        child: Column(
          children: [
            Container(
              height: AppDimensions.provinceAvatarSize,
              width: AppDimensions.provinceAvatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: AppDimensions.provinceCardShadow,
              ),
              child: _buildProvinceAvatar(context, province),
            ),
            const SizedBox(height: AppDimensions.provinceCardSpacing),
            Text(
              province.provinceName,
              style: AppTextStyles.provinceCardTitle(context),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProvinceAvatar(BuildContext context, dynamic province) {
    // Lấy provinceImageUrl từ model (đã được cập nhật)
    final String? imageUrl = province.provinceImageUrl;

    // Text initials cho fallback
    final initialsText = Text(
      getInitials(province.provinceName ?? 'Unknown'),
      style: AppTextStyles.provinceInitials(context),
    );

    // Nếu có URL ảnh hợp lệ
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipOval(
        child: Container(
          width: AppDimensions.provinceAvatarSize,
          height: AppDimensions.provinceAvatarSize,
          color: AppColors
              .provinceAvatarBackground, // Background color khi loading
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // Fallback về text initials khi ảnh lỗi
              return Container(
                color: AppColors.provinceAvatarBackground,
                child: Center(child: initialsText),
              );
            },
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              // Hiển thị initials khi đang loading
              return Container(
                color: AppColors.provinceAvatarBackground,
                child: Center(child: initialsText),
              );
            },
          ),
        ),
      );
    }

    // Không có ảnh - hiển thị text initials
    return ClipOval(
      child: Container(
        width: AppDimensions.provinceAvatarSize,
        height: AppDimensions.provinceAvatarSize,
        color: AppColors.provinceAvatarBackground,
        child: Center(child: initialsText),
      ),
    );
  }

  Widget _buildBestSellerToursSection(BuildContext context) {
    return SizedBox(
      height: AppDimensions.sectionHeight,
      child: Obx(() {
        final tours = controller.bestSellerTours;

        if (tours.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingXLarge),
              child: Text(
                'Chưa có tour nào',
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

  /// Build notification icon với enhanced debugging và error handling
  Widget _buildNotificationIcon() {
    return Builder(
      builder: (context) {
        final isRegistered = Get.isRegistered<NotificationController>();
        
        developer.log(
          '🏠 _buildNotificationIcon: NotificationController registered = $isRegistered',
          name: 'HomeScreen',
        );
        
        if (isRegistered) {
          return Obx(() {
            try {
              final notificationController = Get.find<NotificationController>();
              final unreadCount = notificationController.unreadCount.value;
              final notificationCount = notificationController.notifications.length;
              
              developer.log(
                '🏠 Notification badge: unreadCount = $unreadCount, totalNotifications = $notificationCount',
                name: 'HomeScreen',
              );
              
              return IconButton(
                iconSize: 29,
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (unreadCount > 0)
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
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            unreadCount > 9 ? '9+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () {
                  developer.log(
                    '🏠 Notification icon clicked - navigating to notifications',
                    name: 'HomeScreen',
                  );
                  Get.toNamed(AppRoutes.NOTIFICATIONS);
                },
                tooltip: 'Thông báo',
              );
            } catch (e, stackTrace) {
              developer.log(
                '❌ HomeScreen: Lỗi khi access NotificationController: $e\n$stackTrace',
                name: 'HomeScreen',
              );
              
              // Error handling cho notification controller access
              return IconButton(
                iconSize: 29,
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => Get.toNamed(AppRoutes.NOTIFICATIONS),
                tooltip: 'Thông báo (Debug Mode)',
              );
            }
          });
        } else {
          developer.log(
            '⚠️ HomeScreen: NotificationController chưa được registered - hiển thị fallback icon',
            name: 'HomeScreen',
          );
          
          // Fallback khi NotificationController chưa được registered
          return IconButton(
            iconSize: 29,
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              developer.log(
                '🏠 Fallback notification icon clicked',
                name: 'HomeScreen',
              );
              Get.toNamed(AppRoutes.NOTIFICATIONS);
            },
            tooltip: 'Thông báo',
          );
        }
      },
    );
  }
}
