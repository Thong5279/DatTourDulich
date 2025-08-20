import 'package:get/get.dart';
import 'controllers/admin_dashboard_controller.dart';

/// Binding cho Admin Dashboard
///
/// **Chức năng:**
/// - Dependency injection cho AdminDashboardController
/// - Tuân thủ kiến trúc mới: chỉ inject Controller
/// - Repositories được quản lý bởi InitialBinding
///
/// **Tuân thủ:**
/// - GetX Bindings pattern
/// - Single responsibility: chỉ inject controller của feature
/// - Dependencies được resolve từ InitialBinding
class AdminDashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Chỉ inject AdminDashboardController
    // Controller sẽ tự Get.find() các dependencies đã được inject ở InitialBinding
    Get.lazyPut<AdminDashboardController>(() => AdminDashboardController());
  }
}
