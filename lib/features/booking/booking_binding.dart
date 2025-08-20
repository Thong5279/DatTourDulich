import 'package:get/get.dart';
import 'controllers/booking_controller.dart';

/// Binding cho Booking feature
///
/// **Chức năng:**
/// - Dependency injection cho BookingController
/// - Tuân thủ kiến trúc mới: chỉ inject Controller
/// - Repositories được quản lý bởi InitialBinding
///
/// **Tuân thủ:**
/// - GetX Bindings pattern
/// - Single responsibility: chỉ inject controller của feature
/// - Dependencies được resolve từ InitialBinding
class BookingBinding extends Bindings {
  @override
  void dependencies() {
    // Inject BookingController với tất cả dependencies từ InitialBinding
    Get.lazyPut<BookingController>(() => BookingController(
          bookingRepository: Get.find(),
          touristRepository: Get.find(),
          tripRepository: Get.find(),
          tourRepository: Get.find(),
          customerRepository: Get.find(),
          notificationRepository: Get.find(),
          promotionRepository: Get.find(),
          appliedPromotionRepository: Get.find(),
          idGenerator: Get.find(),
          mainController: Get.find(),
        ));
  }
}
