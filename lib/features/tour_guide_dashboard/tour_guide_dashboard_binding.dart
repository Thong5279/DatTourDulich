import 'package:get/get.dart';
import 'controllers/tour_guide_dashboard_controller.dart';
import 'controllers/assigned_trips_controller.dart';
import 'controllers/tourist_checkin_controller.dart';
import 'controllers/tourist_view_controller.dart';

/// Binding cho Tour Guide Dashboard feature và các sub-screens
///
/// **Chức năng:**
/// - Dependency injection cho tất cả controllers trong tour_guide_dashboard feature
/// - Hỗ trợ TourGuideDashboardController, AssignedTripsController, TouristCheckInController, TouristViewController
/// - Repositories được quản lý bởi InitialBinding
///
/// **Tuân thủ:**
/// - GetX Bindings pattern
/// - LazyPut pattern để tối ưu memory
/// - Controllers sẽ tự Get.find() các dependencies từ InitialBinding
class TourGuideDashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Main dashboard controller
    Get.lazyPut<TourGuideDashboardController>(() => TourGuideDashboardController());
    
    // Assigned trips controller  
    Get.lazyPut<AssignedTripsController>(() => AssignedTripsController());
    
    // Tourist check-in controller (for check-in enabled screen)
    Get.lazyPut<TouristCheckInController>(() => TouristCheckInController());
    
    // Tourist view controller (for view-only screen)
    Get.lazyPut<TouristViewController>(() => TouristViewController());
  }
}