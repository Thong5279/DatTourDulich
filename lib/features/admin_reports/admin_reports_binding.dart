import 'package:get/get.dart';
import 'controllers/revenue_statistics_controller.dart';

/// Binding cho Admin Reports module
///
/// **🎯 CHỨC NĂNG:**
/// - Dependency injection cho RevenueStatisticsController
/// - Lazy loading để tối ưu performance
/// - Auto dispose khi không sử dụng
///
/// **📋 DEPENDENCIES:**
/// - RevenueStatisticsController: Main controller cho revenue statistics
///
/// **🔧 USAGE:**
/// - Được sử dụng trong app_pages.dart cho route binding
/// - Fenix: true để auto recreate khi cần thiết
class AdminReportsBinding extends Bindings {
  @override
  void dependencies() {
    // Lazy put RevenueStatisticsController với fenix cho auto disposal
    Get.lazyPut<RevenueStatisticsController>(
      () => RevenueStatisticsController(),
      fenix: true, // Auto recreate when needed
    );
  }
}