import 'package:get/get.dart';
import 'controllers/user_statistics_controller.dart';

/// Binding cho Admin User Statistics feature
/// 
/// **🔧 DEPENDENCY INJECTION:**
/// - UserStatisticsController: Controller chính cho màn hình thống kê
/// - Dependencies được resolve từ InitialBinding:
///   - CustomerRepository: Đã được inject sẵn
///   - TourGuideRepository: Đã được inject sẵn
/// 
/// **📍 ROUTE USAGE:**
/// - Route: `/admin/user-statistics`
/// - Từ AdminDashboardController.navigateToUserManagement()
class AdminUserStatisticsBinding extends Bindings {
  @override
  void dependencies() {
    // Inject UserStatisticsController
    // Dependencies (CustomerRepository, TourGuideRepository) đã có sẵn từ InitialBinding
    Get.lazyPut<UserStatisticsController>(
      () => UserStatisticsController(),
    );
  }
}