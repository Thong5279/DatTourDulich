import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import '../controllers/assigned_trips_controller.dart';
import 'widgets/trip_card.dart';

/// Màn hình danh sách chuyến đi được phân công cho HDV
///
/// **🎨 DESIGN HIGHLIGHTS:**
/// - TabBar system với badge count (giống BookingHistory)
/// - 3 tabs: Đang diễn ra, Sắp diễn ra, Đã hoàn thành
/// - Professional trip cards với TripCard widget
/// - Mobile-optimized cho HDV sử dụng trên điện thoại
///
/// **📊 FEATURES:**
/// - Real-time trip status updates với badge count
/// - Tab-based filtering theo TripStatus
/// - Tap to navigate to TouristListScreen
/// - Pull-to-refresh functionality
///
/// **🔧 TECH SPECS:**
/// - Tuân thủ Design System hoàn toàn
/// - Stream-based reactive updates
/// - TabController với TickerProviderStateMixin
class AssignedTripsScreen extends StatefulWidget {
  const AssignedTripsScreen({super.key});

  @override
  State<AssignedTripsScreen> createState() => _AssignedTripsScreenState();
}

class _AssignedTripsScreenState extends State<AssignedTripsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AssignedTripsController controller;

  @override
  void initState() {
    super.initState();
    // Lấy controller từ GetX
    controller = Get.find<AssignedTripsController>();

    // Khởi tạo TabController với 3 tabs
    _tabController = TabController(length: 3, vsync: this);

    // Set initial tab từ controller nếu có
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.initialTab.value != 0) {
        _tabController.animateTo(controller.initialTab.value);
      }
    });

    // Lắng nghe sự thay đổi tab từ người dùng
    _tabController.addListener(() {
      // Chỉ cập nhật khi user thực sự chuyển tab (không phải animation)
      if (!_tabController.indexIsChanging) {
        // Thông báo cho GetX controller biết tab đã thay đổi
        controller.changeTab(_tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground ?? Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          'Chuyến Đi Của Tôi',
          style: AppTextStyles.headerGreeting(context).copyWith(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 2,
        shadowColor: AppColors.primaryBlue.withOpacity(0.3),
        centerTitle: false, // Canh trái
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true, // Cho phép scroll khi tab quá dài
          indicatorColor: Colors.white,
          indicatorWeight: 3.0,
          indicatorPadding: const EdgeInsets.symmetric(horizontal: 4),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
          labelStyle: const TextStyle(
            fontSize: 14, // Giảm font size để fit better
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 13, // Giảm font size cho unselected
            color: Colors.white.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            _buildTab('Đang Diễn Ra', 0),
            _buildTab('Sắp Diễn Ra', 1),
            _buildTab('Đã Hoàn Thành', 2),
          ],
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.homeBackground ?? Colors.grey.shade100,
                  Colors.grey[100] ?? Colors.grey.shade100,
                ],
              ),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOrange,
                strokeWidth: 3,
              ),
            ),
          );
        }

        // TabBarView với controller được gán
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.homeBackground ?? Colors.grey.shade100,
                Colors.grey[100] ?? Colors.grey.shade100,
              ],
            ),
          ),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTripList(0), // Đang diễn ra
              _buildTripList(1), // Sắp diễn ra
              _buildTripList(2), // Đã hoàn thành
            ],
          ),
        );
      }),
    );
  }

  /// Build tab với badge số lượng
  Widget _buildTab(String label, int tabIndex) {
    return Tab(
      child: Obx(() {
        final count = controller.getTabCount(tabIndex);
        final isSelected = controller.currentTabIndex.value == tabIndex;
        final tabColor = controller.getTabBadgeColor(tabIndex);

        // Badge color và text color
        Color badgeBgColor = isSelected ? Colors.white : tabColor;
        Color badgeTextColor = isSelected ? tabColor : Colors.white;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), // Giảm padding
          constraints: const BoxConstraints(maxWidth: 120), // Giới hạn width
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: isSelected
                ? Border.all(color: Colors.white.withOpacity(0.4), width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible( // Cho phép text wrap nếu cần
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: isSelected ? 13 : 12, // Giảm font size
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4), // Giảm spacing
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), // Giảm padding
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(8), // Giảm border radius
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 11, // Giảm font size cho badge
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Build danh sách trip cho mỗi tab
  Widget _buildTripList(int tabIndex) {
    return Obx(() {
      // Lấy danh sách trips dựa trên tab index
      final trips = controller.getTripsByTab(tabIndex);

      if (trips.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.tour_outlined,
                  size: 48,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _getEmptyMessage(tabIndex),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: controller.refreshData,
        color: AppColors.primaryOrange,
        strokeWidth: 3,
        child: ListView.builder(
          padding: AppDimensions.headerPadding,
          itemCount: trips.length,
          itemBuilder: (context, index) {
            final trip = trips[index];
            final tourName = controller.getTourName(trip.tourId);

            // Lấy tour image URL từ cache (đã được preload)
            final tourImageUrl = controller.getTourImageUrl(trip.tourId);
            
            // 🎯 UNIFIED LOGIC: Lấy confirmed tourist count từ cache
            final confirmedTouristCount = controller.getConfirmedTouristCount(trip.tripId);

            return TripCard(
              trip: trip,
              tourName: tourName,
              tourImageUrl: tourImageUrl,
              confirmedTouristCount: confirmedTouristCount,
              // 🎯 FIXED: Use smart navigation instead of hardcoded view-only
              onTap: () => controller.navigateBasedOnContext(trip.tripId),
            );
          },
        ),
      );
    });
  }

  /// Lấy thông báo khi danh sách trống
  String _getEmptyMessage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'Không có chuyến đi nào đang diễn ra';
      case 1:
        return 'Không có chuyến đi nào sắp diễn ra';
      case 2:
        return 'Không có chuyến đi nào đã hoàn thành';
      default:
        return 'Không có dữ liệu';
    }
  }
}