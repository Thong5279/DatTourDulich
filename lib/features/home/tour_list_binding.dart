import 'package:get/get.dart';
import 'controllers/tour_list_controller.dart';

/// Binding riêng cho TourListScreen
class TourListBinding extends Bindings {
  @override
  void dependencies() {
    // Inject TourListController với fenix: true để tạo instance mới mỗi lần
    Get.lazyPut<TourListController>(
      () => TourListController(),
      fenix: true,
    );
  }
}