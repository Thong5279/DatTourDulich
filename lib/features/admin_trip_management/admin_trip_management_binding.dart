import 'package:get/get.dart';

import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/tour_repository.dart';
import '../../data/repositories/tour_guide_repository.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/province_repository.dart';
import 'controllers/trip_list_controller.dart';
import 'controllers/add_edit_trip_controller.dart';

/// Binding cho Admin Trip Management
/// 
/// **Chức năng:**
/// - Dependency injection cho controllers và repositories
/// - Quản lý lifecycle của dependencies
/// - Theo pattern GetX binding standard
class AdminTripManagementBinding extends Bindings {
  @override
  void dependencies() {
    // Sử dụng repositories có sẵn từ main.dart
    // Chỉ tạo controllers mới với error handling
    
    try {
      // Controllers sử dụng repositories đã có sẵn
      Get.lazyPut<TripListController>(
        () {
          try {
            return TripListController(
              Get.find<TripRepository>(),
              Get.find<TourRepository>(),
              Get.find<TourGuideRepository>(),
              Get.find<BookingRepository>(),
            );
          } catch (e) {
            throw Exception('Không thể khởi tạo TripListController: $e');
          }
        },
      );
      
      Get.lazyPut<AddEditTripController>(
        () {
          try {
            return AddEditTripController(
              Get.find<TripRepository>(),
              Get.find<TourRepository>(),
              Get.find<TourGuideRepository>(),
              Get.find<NotificationRepository>(),
              Get.find<ProvinceRepository>(),
            );
          } catch (e) {
            throw Exception('Không thể khởi tạo AddEditTripController: $e');
          }
        },
      );
    } catch (e) {
      throw Exception('AdminTripManagementBinding dependencies failed: $e');
    }
  }
}