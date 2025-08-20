import 'package:get/get.dart';
import 'controllers/auth_controller.dart';

/// Binding cho Authentication feature
///
/// **Chức năng:**
/// - Dependency injection cho AuthController
/// - Tuân thủ kiến trúc mới: chỉ inject Controller
/// - Repositories được quản lý bởi InitialBinding
///
/// **Tuân thủ:**
/// - GetX Bindings pattern
/// - Single responsibility: chỉ inject controller của feature
/// - Dependencies được resolve từ InitialBinding
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    // Chỉ inject AuthController
    // Controller sẽ tự Get.find() các dependencies đã được inject ở InitialBinding
    Get.lazyPut<AuthController>(() => AuthController());
  }
}
