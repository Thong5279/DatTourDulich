import 'package:get/get.dart';
import 'controllers/promotions_controller.dart';
import 'controllers/promotion_detail_controller.dart';

/// Binding cho feature Promotions
/// 
/// **Responsibilities:**
/// - Inject dependencies cho PromotionsController
/// - Inject dependencies cho PromotionDetailController
/// - Lazy loading controllers khi cần
class PromotionsBinding extends Bindings {
  @override
  void dependencies() {
    // Inject PromotionsController cho danh sách khuyến mãi
    Get.lazyPut<PromotionsController>(
      () => PromotionsController(),
    );
    
    // Inject PromotionDetailController cho chi tiết khuyến mãi
    Get.lazyPut<PromotionDetailController>(
      () => PromotionDetailController(),
    );
  }
}