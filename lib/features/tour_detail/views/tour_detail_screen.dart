import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import '../controllers/tour_detail_controller.dart';

/// Màn hình hiển thị chi tiết tour với TabView
///
/// **Kiến trúc:**
/// - NestedScrollView với SliverAppBar chứa CarouselSlider
/// - TabView với 4 tabs: Tổng quan, Lịch trình, Đánh giá, Chính sách
/// - Thanh booking cố định ở dưới cùng
class TourDetailScreen extends GetView<TourDetailController> {
  const TourDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryOrange,
            ),
          ),
        );
      }

      final tour = controller.tour.value;
      if (tour == null) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppColors.textGrey,
                ),
                const SizedBox(height: 16),
                Text(
                  'Không thể tải thông tin tour',
                  style: AppTextStyles.emptyState(context),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        );
      }

      return DefaultTabController(
        length: 4,
        child: Scaffold(
          backgroundColor: AppColors.homeBackground,
          body: Column(
            children: [
              Expanded(
                child: NestedScrollView(
                  headerSliverBuilder:
                      (BuildContext context, bool innerBoxIsScrolled) {
                    return <Widget>[
                      SliverAppBar(
                        expandedHeight: 320.0,
                        floating: false,
                        pinned: true,
                        backgroundColor: AppColors.primaryBlue,
                        elevation: 0,
                        leading: Container(
                          margin: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.arrow_back, color: Colors.black87),
                            onPressed: () => Get.back(),
                          ),
                        ),
                        flexibleSpace: FlexibleSpaceBar(
                          collapseMode: CollapseMode.parallax,
                          background: _buildImageGallery(context),
                        ),
                        bottom: PreferredSize(
                          preferredSize: const Size.fromHeight(48),
                          child: Container(
                            color: AppColors.cardBackground,
                            child: TabBar(
                              labelColor: AppColors.primaryOrange,
                              unselectedLabelColor: AppColors.textGrey,
                              indicatorColor: AppColors.primaryOrange,
                              indicatorWeight: 3,
                              isScrollable: true,
                              labelStyle:
                                  AppTextStyles.tabBarLabelActive(context),
                              unselectedLabelStyle:
                                  AppTextStyles.tabBarLabelInactive(context),
                              tabs: [
                                Tab(text: 'Tổng quan'),
                                Tab(text: 'Lịch trình'),
                                Tab(text: 'Đánh giá'),
                                Tab(text: 'Chính sách & Điều khoản'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ];
                  },
                  body: TabBarView(
                    children: [
                      RefreshIndicator(
                        onRefresh: controller.refreshTourDetails,
                        color: AppColors.primaryOrange,
                        backgroundColor: AppColors.cardBackground,
                        child: _buildOverviewTab(context, tour),
                      ),
                      RefreshIndicator(
                        onRefresh: controller.refreshTourDetails,
                        color: AppColors.primaryOrange,
                        backgroundColor: AppColors.cardBackground,
                        child: _buildItineraryTab(context),
                      ),
                      RefreshIndicator(
                        onRefresh: controller.refreshTourDetails,
                        color: AppColors.primaryOrange,
                        backgroundColor: AppColors.cardBackground,
                        child: _buildReviewsTab(context),
                      ),
                      RefreshIndicator(
                        onRefresh: controller.refreshTourDetails,
                        color: AppColors.primaryOrange,
                        backgroundColor: AppColors.cardBackground,
                        child: _buildPolicyTab(context, tour),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom booking bar nằm ngoài scroll area
              _buildBottomBookingBar(context, tour),
            ],
          ),
        ),
      );
    });
  }

  /// Tạo bộ sưu tập hình ảnh với CarouselSlider
  Widget _buildImageGallery(BuildContext context) {
    return Obx(() {
      final images = controller.tourImages.value;

      if (images.isEmpty) {
        return Container(
          height: 320,
          color: AppColors.avatarBackground,
          child: Center(
            child: Icon(
              Icons.image_not_supported,
              size: 64,
              color: AppColors.textGrey,
            ),
          ),
        );
      }

      return CarouselSlider.builder(
        itemCount: images.length,
        itemBuilder: (context, index, realIndex) {
          final image = images[index];
          return CachedNetworkImage(
            imageUrl: image.tourImageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            placeholder: (context, url) => Container(
              color: AppColors.avatarBackground,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOrange,
                ),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: AppColors.avatarBackground,
              child: Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.textGrey,
              ),
            ),
          );
        },
        options: CarouselOptions(
          height: 320,
          viewportFraction: 1.0,
          autoPlay: images.length > 1,
          autoPlayInterval: const Duration(seconds: 5),
          enlargeCenterPage: false,
          enableInfiniteScroll: images.length > 1,
        ),
      );
    });
  }

  /// Tab Tổng quan
  Widget _buildOverviewTab(BuildContext context, tour) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tour info section
          Container(
            padding: EdgeInsets.all(AppDimensions.paddingSmall),
            color: AppColors.cardBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tour.tourName,
                  style: AppTextStyles.tourDetailTitle(context),
                ),
                const SizedBox(height: 12),
                // Dòng 1: Thời gian, Đánh giá (nếu có) và Phương tiện
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.schedule,
                      '${tour.numberOfDays} ngày ${tour.numberOfNights} đêm',
                    ),
                    // Chỉ hiển thị đánh giá nếu tour đã có rating
                    if (tour.tourRatingAvg > 0) ...[
                      const SizedBox(width: 16),
                      _buildInfoChip(
                        Icons.star,
                        '${tour.tourRatingAvg.toStringAsFixed(1)} (${tour.ratingCount})',
                        color: AppColors.ratingYellow,
                      ),
                    ],
                    const SizedBox(width: 16),
                    _buildInfoChip(
                      Icons.directions_car,
                      tour.transportation,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Dòng 2: Lượt đặt và Sức chứa
                Row(
                  children: [
                    _buildInfoChip(
                      Icons.people,
                      '${tour.bookingCount} lượt đặt',
                    ),
                    const SizedBox(width: 20),
                    _buildInfoChip(
                      Icons.group,
                      'Tối đa ${tour.maxCapacity} người',
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Trip selection section
          Container(
            margin: EdgeInsets.only(top: AppDimensions.spacingXSmall),
            padding: EdgeInsets.all(AppDimensions.paddingSmall),
            color: AppColors.cardBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chọn chuyến đi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 12),
                Obx(() {
                  final trips = controller.tourTrips.value;
                  if (trips.isEmpty) {
                    return Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Hiện tại không có chuyến đi nào khả dụng',
                        style: TextStyle(color: AppColors.primaryOrange),
                      ),
                    );
                  }

                  return Container(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: trips.length,
                      itemBuilder: (context, index) {
                        final trip = trips[index];
                        final availableSlots =
                            tour.maxCapacity - trip.currentCapacity;

                        return Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Obx(() {
                            final isSelected =
                                controller.selectedTrip.value?.tripId ==
                                    trip.tripId;

                            return InkWell(
                              onTap: () => controller.onTripSelected(trip),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.success
                                      : Colors.white,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.success
                                        : AppColors.borderColor,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: AppColors.success
                                                .withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: Offset(0, 4),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 20,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textGreen,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${trip.tripStartDate.day}/${trip.tripStartDate.month}/${trip.tripStartDate.year}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Còn $availableSlots chỗ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),

          // Description section
          if (tour.tourDescription != null && tour.tourDescription!.isNotEmpty)
            Container(
              margin: EdgeInsets.only(top: AppDimensions.spacingXSmall),
              padding: EdgeInsets.all(AppDimensions.paddingSmall),
              color: AppColors.cardBackground,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mô tả tour',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tour.tourDescription!,
                    style: AppTextStyles.tourDetailDescription(context),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Tab Lịch trình
  Widget _buildItineraryTab(BuildContext context) {
    return Obx(() {
      final itineraries = controller.tourItineraries.value;

      if (itineraries.isEmpty) {
        return Center(
          child: Text(
            'Chưa có lịch trình cho tour này',
            style: AppTextStyles.emptyState(context),
          ),
        );
      }

      final groupedItineraries = controller.getItinerariesByDay();

      return ListView.builder(
        padding: EdgeInsets.all(AppDimensions.paddingSmall),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: groupedItineraries.length,
        itemBuilder: (context, index) {
          final dayNumber = groupedItineraries.keys.elementAt(index);
          final dayItineraries = groupedItineraries[dayNumber]!;

          return Container(
            margin: EdgeInsets.only(bottom: AppDimensions.paddingSmall),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
              ),
              child: ExpansionTile(
                initiallyExpanded: dayNumber == 1,
                tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(
                  controller.getDayTabName(dayNumber),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                children: dayItineraries.map((itinerary) {
                  return Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.borderColor),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${itinerary.visitOrder}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            itinerary.activityDescription,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      );
    });
  }

  /// Tab Đánh giá
  Widget _buildReviewsTab(BuildContext context) {
    return Obx(() {
      final reviews = controller.tourReviews.value;

      if (reviews.isEmpty) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.5,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 64,
                    color: AppColors.textGrey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chưa có đánh giá nào',
                    style: AppTextStyles.emptyState(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hãy là người đầu tiên đánh giá tour này!',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textGrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return ListView.builder(
        padding: EdgeInsets.all(AppDimensions.paddingSmall),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: reviews.length,
        itemBuilder: (context, index) {
          final review = reviews[index];

          return Container(
            margin: EdgeInsets.only(bottom: AppDimensions.spacingXSmall),
            padding: EdgeInsets.all(AppDimensions.paddingSmall),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<dynamic>(
                  future: controller.getCustomerInfo(review.cusId),
                  builder: (context, snapshot) {
                    final customer = snapshot.data;
                    final username = customer?.cusUsername ?? review.cusId;
                    final avatarUrl = customer?.cusAvatar;

                    return Row(
                      children: [
                        // Avatar với logic giống HomeScreen
                        (avatarUrl != null && avatarUrl.isNotEmpty)
                            ? CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.avatarBackground,
                                backgroundImage:
                                    CachedNetworkImageProvider(avatarUrl),
                                onBackgroundImageError: (error, stackTrace) {
                                  // Fallback về icon mặc định nếu ảnh lỗi
                                },
                                child: null,
                              )
                            : CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.avatarBackground,
                                child: Icon(
                                  Icons.person,
                                  color: AppColors.iconSecondary,
                                  size: 24,
                                ),
                              ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                username,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                Formatters.formatDate(review.reviewCreatedAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: List.generate(5, (index) {
                            return Icon(
                              index < review.rating
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 16,
                              color: AppColors.ratingYellow,
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  review.comment ?? 'Không có nhận xét',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }

  /// Tab Chính sách
  Widget _buildPolicyTab(BuildContext context, tour) {
    final childPrice = tour.tourPrice * tour.childPriceRatio;
    final babyPrice = tour.tourPrice * tour.babyPriceRatio;

    // Tạo các giá trị hiển thị theo hằng số nghiệp vụ (hệ thống đơn giản hóa)
    final depositPercent = (BusinessRules.depositRatio * 100).toInt();
    final refundDays = BusinessRules.refundThresholdDays;
    final refundPercent =
        (BusinessRules.customerCancelRefundRatio * 100).toInt();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          // Pricing policy
          Container(
            margin: EdgeInsets.only(
              left: AppDimensions.paddingSmall,
              right: AppDimensions.paddingSmall,
              top: AppDimensions.paddingSmall,
            ),
            padding: EdgeInsets.all(AppDimensions.paddingMedium),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bảng giá tour',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPriceRow('Người lớn', tour.tourPrice),
                const SizedBox(height: 8),
                _buildPriceRow(
                  'Trẻ em (5-11 tuổi)',
                  childPrice,
                  subtitle:
                      '${(tour.childPriceRatio * 100).toInt()}% giá người lớn',
                ),
                const SizedBox(height: 8),
                _buildPriceRow(
                  'Em bé (dưới 5 tuổi)',
                  babyPrice,
                  subtitle: tour.babyPriceRatio == 0
                      ? 'Miễn phí'
                      : '${(tour.babyPriceRatio * 100).toInt()}% giá người lớn',
                ),
              ],
            ),
          ),

          // Tour price details section
          Container(
            margin: EdgeInsets.all(AppDimensions.paddingSmall),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
              ),
              child: ExpansionTile(
                initiallyExpanded: false,
                tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(
                  'Chi tiết giá tour',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDimensions.paddingSmall),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.borderColor),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Giá tour bao gồm
                        _buildPriceDetailSection(
                          'Giá tour bao gồm',
                          Icons.check_circle,
                          AppColors.success,
                          [
                            'Vận chuyển theo chương trình',
                            'Khách sạn tiêu chuẩn 2-3 sao',
                            'Các bữa ăn theo chương trình',
                            'Hướng dẫn viên nhiệt tình',
                            'Vé tham quan các điểm du lịch',
                            'Bảo hiểm du lịch',
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Giá tour không bao gồm
                        _buildPriceDetailSection(
                          'Giá tour không bao gồm',
                          Icons.cancel,
                          AppColors.error,
                          [
                            'Chi phí cá nhân (giặt ủi, điện thoại, mini bar...)',
                            'Tiền tip cho hướng dẫn viên và tài xế',
                            'Phụ thu phòng đơn',
                            'Các dịch vụ không được nêu trong chương trình',
                            'Thuế VAT (nếu có)',
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // General policies
          Container(
            margin:
                EdgeInsets.symmetric(horizontal: AppDimensions.paddingSmall),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
              ),
              child: ExpansionTile(
                initiallyExpanded: false,
                tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                title: Text(
                  'Chính sách chung',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
                children: [
                  Container(
                    padding: EdgeInsets.all(AppDimensions.paddingSmall),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.borderColor),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPolicyItem(
                          Icons.event_available,
                          'Điều kiện khởi hành',
                          'Tour chỉ khởi hành khi có tối thiểu ${tour.minCapacity} khách đăng ký.',
                        ),
                        const SizedBox(height: 12),
                        _buildPolicyItem(
                          Icons.group_add,
                          'Số lượng khách',
                          'Mỗi tour có thể nhận tối đa ${tour.maxCapacity} khách.',
                        ),
                        const SizedBox(height: 12),
                        // Thanh toán & Giữ chỗ với bullet list thụt lùi (hệ thống đơn giản hóa)
                        _buildPaymentPolicySection(
                          depositPercent: depositPercent,
                        ),
                        const SizedBox(height: 12),
                        // Hủy tour với bullet list thụt lùi
                        _buildCancelPolicySection(
                          refundDays: refundDays,
                          refundPercent: refundPercent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tạo dòng hiển thị giá
  Widget _buildPriceRow(String label, double price, {String? subtitle}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textGrey,
                ),
              ),
          ],
        ),
        Text(
          price == 0 ? 'Miễn phí' : Formatters.formatPrice(price),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: price == 0 ? AppColors.success : AppColors.primaryOrange,
          ),
        ),
      ],
    );
  }

  /// Tạo mục chính sách với định dạng đặc biệt cho nội dung thanh toán (cũ)
  /// LƯU Ý: Giữ để tương thích ngược nhưng không còn sử dụng cho phần thanh toán nữa.
  Widget _buildPaymentPolicyItem(
      IconData icon, String title, String description, String highlightedText) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 20,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                  children: [
                    TextSpan(text: description),
                    TextSpan(
                      text: highlightedText,
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Chính sách thanh toán đơn giản hóa - chỉ có đặt cọc 50%
  Widget _buildPaymentPolicySection({
    required int depositPercent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.payment,
            size: 20,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thanh toán & Giữ chỗ',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '- Thời gian giữ chỗ: 48 giờ. Quá thời gian trên đơn đặt tour sẽ tự động huỷ.\n- Đặt cọc $depositPercent% giá trị đơn đặt tour để giữ chỗ.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '- Hình thức thanh toán: quét mã QR để chuyển khoản hoặc thanh toán trực tiếp bằng tiền mặt tại Văn phòng Công ty.\n- Nội dung chuyển khoản: ',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '     Số điện thoại + "DC" + Mã số đơn đặt tour',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.primaryOrange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Mới: Tạo phần chính sách hủy tour với thụt lề bullet đúng cách và hằng số động
  Widget _buildCancelPolicySection({
    required int refundDays,
    required int refundPercent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.cancel_presentation,
            size: 20,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hủy tour',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Nếu khách hàng hủy tour trước khi khởi hành:',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 2),
              _buildBulletLine(
                  '>= $refundDays ngày: hoàn $refundPercent% số tiền đã thanh toán.'),
              _buildBulletLine('< $refundDays ngày: không hoàn tiền.'),
              const SizedBox(height: 2),
              Text(
                'Nếu công ty chúng tôi hủy tour: hoàn 100% số tiền đã thanh toán.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Hàm hỗ trợ: một dòng bullet với thụt lề treo đúng cách
  Widget _buildBulletLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 16,
            child: Text(
              '•',
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 0),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tạo mục chính sách
  Widget _buildPolicyItem(IconData icon, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 20,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tạo widget chip thông tin
  Widget _buildInfoChip(IconData icon, String label, {Color? color}) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: color ?? AppColors.textGrey,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textGrey,
          ),
        ),
      ],
    );
  }

  /// Tạo thanh booking ở dưới cùng
  Widget _buildBottomBookingBar(BuildContext context, tour) {
    return Container(
      padding: EdgeInsets.all(AppDimensions.paddingSmall),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Giá từ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                    Text(
                      Formatters.formatPrice(tour.tourPrice),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.iconRed,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: controller.onBookTourPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Đặt Tour Ngay',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tạo phần chi tiết giá (bao gồm/không bao gồm)
  Widget _buildPriceDetailSection(
      String title, IconData icon, Color iconColor, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textGrey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}
