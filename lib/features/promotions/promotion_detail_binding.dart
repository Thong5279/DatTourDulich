import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'controllers/promotion_detail_controller.dart';

/// Binding riêng cho PromotionDetailScreen
///
/// **Responsibilities:**
/// - Inject dependencies cho PromotionDetailController
/// - Đảm bảo không xung đột với PromotionsController
class PromotionDetailBinding extends Bindings {
  @override
  void dependencies() {
    developer.log(
      'PromotionDetailBinding: Khởi tạo controller...',
      name: 'PromotionDetailBinding',
    );

    // Inject PromotionDetailController với một instance mới
    Get.put<PromotionDetailController>(
      PromotionDetailController(),
      permanent: false, // Không giữ vĩnh viễn
    );

    developer.log(
      'PromotionDetailBinding: Hoàn thành inject controller',
      name: 'PromotionDetailBinding',
    );
  }
}
