//file: lib/features/admin_tour_management/controllers/admin_tour_list_controller.dart
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/core/utils/enums/tour_status.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/core/widgets/dialog_templates.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';

/// Controller quản lý màn hình danh sách tour cho Admin
///
/// **Chức năng chính:**
/// - Lắng nghe realtime stream tất cả tours (active, inactive, draft)
/// - Quản lý tabs filter theo tour status
/// - Xử lý delete tour với confirmation
/// - Navigate đến add/edit tour screens
/// - Tuân thủ Quy tắc VÀNG: Enhanced enums, error handling, logging
class AdminTourListController extends GetxController {
  final TourRepository _tourRepository;

  /// Constructor với dependency injection
  AdminTourListController({
    required TourRepository tourRepository,
  }) : _tourRepository = tourRepository;

  // === STATE MANAGEMENT ===
  final isLoading = true.obs;
  final allTours = <Tour>[].obs;
  final currentTabIndex = 0.obs;

  // === COMPUTED GETTERS FOR FILTERED TOURS ===
  
  /// Tours có trạng thái active
  List<Tour> get activeTours => allTours
      .where((tour) => tour.tourStatus == TourStatus.active)
      .toList();

  /// Tours có trạng thái inactive  
  List<Tour> get inactiveTours => allTours
      .where((tour) => tour.tourStatus == TourStatus.inactive)
      .toList();

  /// Tours có trạng thái draft
  List<Tour> get draftTours => allTours
      .where((tour) => tour.tourStatus == TourStatus.draft)
      .toList();

  /// Lấy tours theo tab hiện tại
  List<Tour> get currentTabTours {
    switch (currentTabIndex.value) {
      case 0:
        return activeTours;
      case 1:
        return inactiveTours;
      case 2:
        return draftTours;
      default:
        return activeTours;
    }
  }

  // === COUNT GETTERS FOR TABS ===
  
  /// Số lượng tour hoạt động
  int get activeTourCount => activeTours.length;
  
  /// Số lượng tour tạm dừng  
  int get inactiveTourCount => inactiveTours.length;
  
  /// Số lượng tour bản nháp
  int get draftTourCount => draftTours.length;

  /// Thống kê số lượng theo từng trạng thái (để tương thích với code cũ)
  String get statsText => 
      'Active: ${activeTourCount} | Inactive: ${inactiveTourCount} | Draft: ${draftTourCount}';

  @override
  void onInit() {
    super.onInit();
    developer.log(
      'AdminTourListController: Bắt đầu khởi tạo',
      name: 'AdminTourListController',
    );
    
    // Xử lý arguments để set initial tab
    _handleArguments();
    _startListeningToTours();
  }

  /// Xử lý arguments từ navigation
  void _handleArguments() {
    final args = Get.arguments;
    if (args is Map && args['initialTabIndex'] != null) {
      final tabIndex = args['initialTabIndex'] as int;
      if (tabIndex >= 0 && tabIndex <= 2) {
        currentTabIndex.value = tabIndex;
        developer.log(
          'Set initial tab index: $tabIndex',
          name: 'AdminTourListController',
        );
      }
    }
  }

  @override
  void onClose() {
    developer.log(
      'AdminTourListController: Đóng controller',
      name: 'AdminTourListController',
    );
    super.onClose();
  }

  /// Bắt đầu lắng nghe realtime stream từ TourRepository
  void _startListeningToTours() {
    try {
      developer.log(
        'Bắt đầu lắng nghe tour stream cho admin',
        name: 'AdminTourListController',
      );

      // Lắng nghe stream từ repository
      _tourRepository.getToursStreamForAdmin(limit: 100).listen(
        (tours) {
          allTours.value = tours;
          isLoading.value = false;
          
          developer.log(
            'Cập nhật từ stream: ${tours.length} tours. ${statsText}',
            name: 'AdminTourListController',
          );
        },
        onError: (error) {
          developer.log(
            'Lỗi stream tour admin: $error',
            name: 'AdminTourListController',
          );
          
          isLoading.value = false;
          allTours.value = [];
          
          SnackbarHelper.showError(
            title: 'Lỗi',
            message: 'Không thể tải danh sách tour. Vui lòng thử lại.',
          );
        },
      );
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream: $e',
        name: 'AdminTourListController',
      );
      
      isLoading.value = false;
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể khởi tạo danh sách tour.',
      );
    }
  }

  /// Thay đổi tab hiện tại
  void changeTab(int tabIndex) {
    if (tabIndex >= 0 && tabIndex <= 2) {
      currentTabIndex.value = tabIndex;
      
      developer.log(
        'Chuyển sang tab $tabIndex, hiển thị ${currentTabTours.length} tours',
        name: 'AdminTourListController',
      );
    }
  }

  /// Navigate đến màn hình thêm tour mới
  void navigateToAddTour() {
    developer.log(
      'Navigate đến màn hình thêm tour',
      name: 'AdminTourListController',
    );
    
    Get.toNamed(AppRoutes.ADMIN_TOUR_ADD);
  }

  /// Navigate đến màn hình chỉnh sửa tour
  void navigateToEditTour(Tour tour) {
    developer.log(
      'Navigate đến màn hình sửa tour: ${tour.tourId}',
      name: 'AdminTourListController',
    );
    
    Get.toNamed(
      AppRoutes.ADMIN_TOUR_EDIT,
      arguments: {'tourId': tour.tourId},
    );
  }

  /// Thay đổi trạng thái tour (active/inactive)
  Future<void> toggleTourStatus(Tour tour) async {
    try {
      developer.log(
        'Bắt đầu thay đổi trạng thái tour ${tour.tourId} từ ${tour.tourStatus.value}',
        name: 'AdminTourListController',
      );

      // Show confirmation dialog
      final confirmed = await DialogTemplates.showToggleTourStatusDialog(
        tourName: tour.tourName,
        isCurrentlyActive: tour.tourStatus == TourStatus.active,
      );

      if (!confirmed) {
        developer.log(
          'Người dùng hủy thay đổi trạng thái tour ${tour.tourId}',
          name: 'AdminTourListController',
        );
        return;
      }

      // Determine new status
      final newStatus = tour.tourStatus == TourStatus.active 
          ? TourStatus.inactive 
          : TourStatus.active;

      developer.log(
        'Xác nhận thay đổi trạng thái tour ${tour.tourId}: ${tour.tourStatus.value} -> ${newStatus.value}',
        name: 'AdminTourListController',
      );

      // Update via repository
      await _tourRepository.updateTour(
        tourId: tour.tourId,
        updateData: {
          'tour_status': newStatus.value,
        },
      );

      // Show success message with Vietnamese status names
      final statusDisplayName = newStatus == TourStatus.active ? 'Hoạt động' : 'Tạm dừng';
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã cập nhật trạng thái tour thành "$statusDisplayName"',
      );

      developer.log(
        'Cập nhật trạng thái tour thành công: ${tour.tourId} -> ${newStatus.value}',
        name: 'AdminTourListController',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái tour: $e',
        name: 'AdminTourListController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể cập nhật trạng thái tour. Vui lòng thử lại.',
      );
    }
  }

  /// Xóa tour với confirmation dialog
  Future<void> deleteTour(Tour tour) async {
    try {
      // Show confirmation dialog
      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text('Xác nhận xóa'),
          content: Text(
            'Bạn có chắc chắn muốn xóa tour "${tour.tourName}"?\n\n'
            'Hành động này không thể hoàn tác.',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Get.back(result: true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Xóa'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        developer.log(
          'Người dùng hủy xóa tour ${tour.tourId}',
          name: 'AdminTourListController',
        );
        return;
      }

      developer.log(
        'Bắt đầu xóa tour: ${tour.tourId}',
        name: 'AdminTourListController',
      );

      // Delete via repository
      await _tourRepository.deleteTour(tour.tourId);

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã xóa tour "${tour.tourName}"',
      );

      developer.log(
        'Xóa tour thành công: ${tour.tourId}',
        name: 'AdminTourListController',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa tour: $e',
        name: 'AdminTourListController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xóa tour. Vui lòng thử lại.',
      );
    }
  }

  /// Refresh danh sách tour
  Future<void> refreshTours() async {
    developer.log(
      'Refresh danh sách tour',
      name: 'AdminTourListController',
    );
    
    // Stream sẽ tự động cập nhật, không cần làm gì thêm
    SnackbarHelper.showInfo(
      title: 'Thông tin',
      message: 'Đang cập nhật danh sách tour...',
    );
  }
}