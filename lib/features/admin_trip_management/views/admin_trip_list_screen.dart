import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/trip_model.dart';
import '../../../core/utils/enums/trip_status.dart';
import '../controllers/trip_list_controller.dart';
import 'widgets/trip_card.dart';

/// Màn hình quản lý danh sách Trip cho Admin
///
/// **Chức năng:**
/// - Hiển thị tất cả trips với TabBar filter theo status
/// - Realtime updates từ TripListController
/// - Actions: Thêm mới, sửa, xem chi tiết, hủy trip
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
/// - Tab design tham khảo AdminTourListScreen
class AdminTripListScreen extends GetWidget<TripListController> {
  const AdminTripListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Safety check để tránh null errors
    try {
      return DefaultTabController(
        length: 4,
        initialIndex: 0, // Sử dụng giá trị mặc định thay vì reactive value
        child: Obx(() => Scaffold(
              backgroundColor: AppColors.homeBackground,
              appBar: _buildAppBar(),
              body: _buildBody(),
              floatingActionButton: controller.currentTabIndex.value != 0
                  ? const SizedBox.shrink()
                  : FloatingActionButton(
                      onPressed: controller.navigateToAddTrip,
                      backgroundColor: AppColors.primaryOrange,
                      child: const Icon(Icons.add, color: Colors.white),
                    ),
            )),
      );
    } catch (e) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Quản Lý Chuyến Đi'),
          backgroundColor: Colors.blue,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Lỗi tải màn hình: $e'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Get.back(),
                child: const Text('Quay lại'),
              ),
            ],
          ),
        ),
      );
    }
  }

  /// Xây dựng AppBar với TabBar (4 tabs)
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Obx(() {
        final tour = controller.currentTour.value;
        return Text(
          tour != null ? 'Chuyến đi - ${tour.tourName}' : 'Quản lý Chuyến đi',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        );
      }),
      backgroundColor: Colors.blue,
      elevation: 2.0,
      shadowColor: Colors.blue.withOpacity(0.3),
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      bottom: TabBar(
        onTap: (index) => controller.changeTab(index),
        isScrollable: true,
        indicatorColor: Colors.white,
        indicatorWeight: 3.0,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: 8),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withOpacity(0.7),
        labelStyle: const TextStyle(
          fontSize: 16,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 14,
          color: Colors.white.withOpacity(0.7),
          fontWeight: FontWeight.w500,
        ),
        tabs: [
          _buildTab('Sắp diễn ra', 0),
          _buildTab('Đang diễn ra', 1),
          _buildTab('Đã hoàn thành', 2),
          _buildTab('Đã hủy', 3),
        ],
      ),
    );
  }

  /// Xây dựng body chính
  Widget _buildBody() {
    return Obx(() {
      if (controller.isLoading.value) {
        return _buildLoadingState();
      }

      return TabBarView(
        children: [
          _buildTripList(controller.upcomingTrips),
          _buildTripList(controller.ongoingTrips),
          _buildTripList(controller.completedTrips),
          _buildTripList(controller.cancelledTrips),
        ],
      );
    });
  }

  /// Build tab với badge số lượng (tham khảo AdminTourListScreen)
  Widget _buildTab(String label, int tabIndex) {
    return Tab(
      child: Obx(() {
        // Lấy số lượng trip dựa trên tab index
        int count;
        switch (tabIndex) {
          case 0:
            count = controller.upcomingTripCount;
            break;
          case 1:
            count = controller.ongoingTripCount;
            break;
          case 2:
            count = controller.completedTripCount;
            break;
          case 3:
            count = controller.cancelledTripCount;
            break;
          default:
            count = 0;
        }

        final isSelected = controller.currentTabIndex.value == tabIndex;

        // Màu sắc cho từng tab
        Color getTabColor(int index) {
          switch (index) {
            case 0:
              return Colors.blue.shade700; // Sắp diễn ra - Vàng
            case 1:
              return Colors.green.shade600; // Đang diễn ra - Xanh lá
            case 2:
              return Colors.indigo.shade600; // Đã hoàn thành - Tím
            case 3:
              return Colors.red.shade600; // Đã hủy - Đỏ
            default:
              return Colors.amber.shade600; // Mặc định - Vàng
          }
        }

        final tabColor = getTabColor(tabIndex);

        // Màu badge
        Color badgeBgColor = isSelected ? Colors.white : tabColor;
        Color badgeTextColor = isSelected ? tabColor : Colors.white;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? Border.all(color: Colors.white.withOpacity(0.4), width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: isSelected ? 16 : 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(10),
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
                    fontSize: 12,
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

  /// Loading state
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          SizedBox(height: AppDimensions.spacingLarge),
          Text(
            'Đang tải danh sách chuyến đi...',
            style: AppTextStyles.bodyMedium(Get.context!),
          ),
        ],
      ),
    );
  }

  /// Danh sách trip cho từng tab
  Widget _buildTripList(List<Trip> trips) {
    if (trips.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: controller.refreshTrips,
      child: ListView.builder(
        padding: AppDimensions.defaultPadding,
        itemCount: trips.length,
        itemBuilder: (context, index) {
          final trip = trips[index];
          final tour = controller.getTourById(trip.tourId);
          final guide = controller.getTourGuideById(trip.tourGuideId);

          if (tour == null) {
            return const SizedBox.shrink(); // Skip nếu không tìm thấy tour
          }

          return TripCard(
            trip: trip,
            tour: tour,
            guide: guide,
            onEdit: () => controller.navigateToEditTrip(trip),
            onCancel: trip.tripStatus == TripStatus.upcoming
                ? () => controller.cancelTrip(trip)
                : null,
          );
        },
      ),
    );
  }

  /// Empty state khi không có trip với message phù hợp từng tab
  Widget _buildEmptyState() {
    return Obx(() {
      final tabIndex = controller.currentTabIndex.value;
      final emptyStateData = _getEmptyStateData(tabIndex);

      return RefreshIndicator(
        onRefresh: controller.refreshTrips,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: MediaQuery.of(Get.context!).size.height * 0.3),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    emptyStateData['icon'],
                    size: 64,
                    color: AppColors.grey400,
                  ),
                  SizedBox(height: AppDimensions.spacingLarge),
                  Text(
                    emptyStateData['title'],
                    style: AppTextStyles.emptyState(Get.context!),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: AppDimensions.spacingMedium),
                  Text(
                    emptyStateData['subtitle'],
                    style: AppTextStyles.bodySmall(Get.context!),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Lấy data cho empty state theo từng tab
  Map<String, dynamic> _getEmptyStateData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Tab Sắp diễn ra
        return {
          'icon': Icons.directions_bus_outlined,
          'title': 'Chưa có chuyến đi nào sắp diễn ra',
          'subtitle': 'Nhấn nút + để tạo chuyến đi mới',
        };
      case 1: // Tab Đang diễn ra
        return {
          'icon': Icons.tour_outlined,
          'title': 'Không có chuyến đi nào đang diễn ra',
          'subtitle': 'Các chuyến đi sẽ hiển thị ở đây khi bắt đầu',
        };
      case 2: // Tab Đã hoàn thành
        return {
          'icon': Icons.check_circle_outline,
          'title': 'Chưa có chuyến đi nào hoàn thành',
          'subtitle': 'Các chuyến đi đã hoàn thành sẽ hiển thị ở đây',
        };
      case 3: // Tab Đã hủy
        return {
          'icon': Icons.cancel_outlined,
          'title': 'Không có chuyến đi nào bị hủy',
          'subtitle': 'Các chuyến đi bị hủy sẽ hiển thị ở đây',
        };
      default:
        return {
          'icon': Icons.directions_bus_outlined,
          'title': 'Chưa có chuyến đi nào',
          'subtitle': 'Nhấn nút + để thêm chuyến đi mới',
        };
    }
  }
}
