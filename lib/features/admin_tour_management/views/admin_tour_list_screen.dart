//file: lib/features/admin_tour_management/views/admin_tour_list_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/core/utils/enums/tour_status.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';
import '../controllers/admin_tour_list_controller.dart';

/// Màn hình quản lý danh sách tour cho Admin
///
/// **Chức năng:**
/// - Hiển thị tất cả tours với TabBar filter theo status
/// - Realtime updates từ AdminTourListController
/// - Actions: Thêm mới, sửa, xóa, thay đổi trạng thái tour
/// - Tuân thủ Design System: AppColors, AppDimensions, AppTextStyles
class AdminTourListScreen extends GetWidget<AdminTourListController> {
  const AdminTourListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: _buildAppBar(),
        body: _buildBody(),
        floatingActionButton: Obx(() {
          // Chỉ hiển thị FAB ở tab Hoạt động (0) và Bản nháp (2)
          // Không hiển thị ở tab Tạm dừng (1)
          if (controller.currentTabIndex.value == 1) {
            return const SizedBox.shrink(); // Tab Tạm dừng - không hiển thị FAB
          }

          return FloatingActionButton(
            onPressed: controller.navigateToAddTour,
            backgroundColor: AppColors.primaryOrange,
            child: const Icon(Icons.add, color: Colors.white),
          );
        }),
      ),
    );
  }

  /// Xây dựng AppBar với TabBar
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Text(
        'Quản Lý Tour',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Colors.blue,
      elevation: 2.0,
      shadowColor: Colors.blue.withOpacity(0.3),
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      bottom: TabBar(
        onTap: controller.changeTab,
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
          _buildTab('Hoạt động', 0),
          _buildTab('Tạm dừng', 1),
          _buildTab('Bản nháp', 2),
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
          _buildTourList(controller.activeTours),
          _buildTourList(controller.inactiveTours),
          _buildTourList(controller.draftTours),
        ],
      );
    });
  }

  /// Build tab với badge số lượng (tương tự BookingHistoryScreen)
  Widget _buildTab(String label, int tabIndex) {
    return Tab(
      child: Obx(() {
        // Lấy số lượng tour dựa trên tab index
        int count;
        switch (tabIndex) {
          case 0:
            count = controller.activeTourCount;
            break;
          case 1:
            count = controller.inactiveTourCount;
            break;
          case 2:
            count = controller.draftTourCount;
            break;
          default:
            count = 0;
        }

        final isSelected = controller.currentTabIndex.value == tabIndex;

        // Màu sắc cho từng tab
        Color getTabColor(int index) {
          switch (index) {
            case 0:
              return Colors.green.shade600; // Hoạt động - Xanh lá
            case 1:
              return Colors.orange.shade600; // Tạm dừng - Cam
            case 2:
              return Colors.grey.shade600; // Bản nháp - Xám
            default:
              return Colors.blue.shade600;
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
            'Đang tải danh sách tour...',
            style: AppTextStyles.bodyMedium(Get.context!),
          ),
        ],
      ),
    );
  }

  /// Danh sách tour cho từng tab
  Widget _buildTourList(List<Tour> tours) {
    if (tours.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: controller.refreshTours,
      child: ListView.builder(
        padding: AppDimensions.defaultPadding,
        itemCount: tours.length,
        itemBuilder: (context, index) {
          final tour = tours[index];
          return _buildTourCard(tour);
        },
      ),
    );
  }

  /// Empty state khi không có tour với message phù hợp từng tab
  Widget _buildEmptyState() {
    return Obx(() {
      final tabIndex = controller.currentTabIndex.value;
      final emptyStateData = _getEmptyStateData(tabIndex);

      return Center(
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
      );
    });
  }

  /// Lấy data cho empty state theo từng tab
  Map<String, dynamic> _getEmptyStateData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Tab Hoạt động
        return {
          'icon': Icons.tour_outlined,
          'title': 'Chưa có tour nào đang hoạt động',
          'subtitle': 'Nhấn nút + để tạo tour mới',
        };
      case 1: // Tab Tạm dừng
        return {
          'icon': Icons.pause_circle_outline,
          'title': 'Không có tour nào đang tạm dừng',
          'subtitle': 'Kích hoạt lại tour từ các tab khác',
        };
      case 2: // Tab Bản nháp
        return {
          'icon': Icons.drafts_outlined,
          'title': 'Chưa có bản nháp tour nào',
          'subtitle': 'Nhấn nút + để tạo bản nháp mới',
        };
      default:
        return {
          'icon': Icons.tour_outlined,
          'title': 'Chưa có tour nào',
          'subtitle': 'Nhấn nút + để thêm tour mới',
        };
    }
  }

  /// Card hiển thị thông tin tour với navigation đến detail screen
  Widget _buildTourCard(Tour tour) {
    return GestureDetector(
      onTap: () => _navigateToTourDetail(tour),
      child: Container(
        margin: EdgeInsets.only(bottom: AppDimensions.spacingLarge),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusMedium),
          boxShadow: AppDimensions.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTourCardHeader(tour),
            _buildTourCardContent(tour),
            _buildTourCardActions(tour),
          ],
        ),
      ),
    );
  }

  /// Header của tour card với status badge
  Widget _buildTourCardHeader(Tour tour) {
    return Container(
      padding: AppDimensions.defaultPadding,
      decoration: BoxDecoration(
        color: _getStatusColor(tour.tourStatus).withOpacity(0.1),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppDimensions.borderRadiusMedium),
          topRight: Radius.circular(AppDimensions.borderRadiusMedium),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tour.tourName,
              style: AppTextStyles.titleMedium(Get.context!),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _buildStatusBadge(tour.tourStatus),
        ],
      ),
    );
  }

  /// Nội dung chính của tour card
  Widget _buildTourCardContent(Tour tour) {
    return Padding(
      padding: AppDimensions.defaultPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.monetization_on,
                  size: AppDimensions.largeIconSize,
                  color: AppColors.tourCardPrice),
              SizedBox(width: AppDimensions.spacingSmall),
              Text(
                Formatters.formatPrice(tour.tourPrice),
                style: AppTextStyles.tourCardPrice(Get.context!),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingSmall),
          Row(
            children: [
              Icon(Icons.schedule,
                  size: AppDimensions.largeIconSize,
                  color: AppColors.iconSecondary),
              SizedBox(width: AppDimensions.spacingSmall),
              Text(
                '${tour.numberOfDays} ngày ${tour.numberOfNights} đêm',
                style: AppTextStyles.bodyMedium(Get.context!),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingSmall),
          Row(
            children: [
              Icon(Icons.people,
                  size: AppDimensions.largeIconSize,
                  color: AppColors.iconSecondary),
              SizedBox(width: AppDimensions.spacingSmall),
              Text(
                'Sức chứa: ${tour.minCapacity}-${tour.maxCapacity} người',
                style: AppTextStyles.bodyMedium(Get.context!),
              ),
            ],
          ),
          if (tour.bookingCount > 0) ...[
            SizedBox(height: AppDimensions.spacingSmall),
            Row(
              children: [
                Icon(Icons.bookmark,
                    size: AppDimensions.largeIconSize,
                    color: AppColors.success),
                SizedBox(width: AppDimensions.spacingSmall),
                Text(
                  'Đã bán: ${tour.bookingCount} lượt',
                  style: AppTextStyles.bodyMedium(Get.context!),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Actions của tour card với smart toggle button và trip management
  Widget _buildTourCardActions(Tour tour) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.grey200, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Edit button - luôn hiển thị
          Expanded(
            child: TextButton.icon(
              onPressed: () => controller.navigateToEditTour(tour),
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Sửa'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
              ),
            ),
          ),

          // Trip Management button - chỉ hiển thị cho active tours
          if (tour.tourStatus == TourStatus.active)
            Expanded(
              child: TextButton.icon(
                onPressed: () => _navigateToTripManagement(tour),
                icon: const Icon(Icons.directions_bus, size: 18),
                label: const Text('Chuyến đi'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryOrange,
                ),
              ),
            ),

          // Smart toggle button - chỉ hiển thị cho active và inactive
          if (tour.tourStatus != TourStatus.draft)
            Expanded(
              child: TextButton.icon(
                onPressed: () => controller.toggleTourStatus(tour),
                icon: Icon(
                    tour.tourStatus == TourStatus.active
                        ? Icons.pause
                        : Icons.play_arrow,
                    size: 18),
                label: Text(tour.tourStatus == TourStatus.active
                    ? 'Tạm dừng'
                    : 'Kích hoạt'),
                style: TextButton.styleFrom(
                  foregroundColor: tour.tourStatus == TourStatus.active
                      ? AppColors.warning
                      : AppColors.success,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Status badge
  Widget _buildStatusBadge(TourStatus status) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingSmall,
        vertical: AppDimensions.paddingXSmall,
      ),
      decoration: BoxDecoration(
        color: _getStatusColor(status),
        borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
      ),
      child: Text(
        status.displayName,
        style: TextStyle(
          color: AppColors.textWhite,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Lấy màu theo trạng thái
  Color _getStatusColor(TourStatus status) {
    switch (status) {
      case TourStatus.active:
        return AppColors.success;
      case TourStatus.inactive:
        return AppColors.warning;
      case TourStatus.draft:
        return AppColors.grey500;
    }
  }

  /// Điều hướng đến Trip Management với tour được chọn
  void _navigateToTripManagement(Tour tour) {
    try {
      Get.toNamed('/admin/trip-management', arguments: tour);
    } catch (e) {
      Get.snackbar('Lỗi', 'Không thể điều hướng đến quản lý chuyến đi: $e');
    }
  }

  /// Điều hướng đến màn hình chi tiết tour cho Admin
  void _navigateToTourDetail(Tour tour) {
    try {
      // Sử dụng màn hình TourDetailScreen có sẵn với tour ID
      Get.toNamed('/tour/detail', arguments: tour.tourId);
    } catch (e) {
      Get.snackbar('Lỗi', 'Không thể điều hướng đến chi tiết tour: $e');
    }
  }
}
