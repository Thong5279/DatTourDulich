import 'package:get/get.dart';
import 'controllers/tour_detail_controller.dart';

/// Binding cho TourDetail feature
///
/// **Chức năng:**
/// - Dependency injection cho TourDetailController
/// - Tuân thủ kiến trúc mới: chỉ inject Controller
/// - Repositories được quản lý bởi InitialBinding
///
/// **Tuân thủ:**
/// - GetX Bindings pattern
/// - Single responsibility: chỉ inject controller của feature
/// - Dependencies được resolve từ InitialBinding
class TourDetailBinding extends Bindings {
  @override
  void dependencies() {
    // Chỉ inject TourDetailController
    // Controller sẽ tự Get.find() các dependencies đã được inject ở InitialBinding
    Get.lazyPut<TourDetailController>(() => TourDetailController());
  }
}
