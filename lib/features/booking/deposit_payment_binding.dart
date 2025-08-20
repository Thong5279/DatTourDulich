import 'package:get/get.dart';
import 'controllers/deposit_payment_controller.dart';
import 'controllers/booking_controller.dart';

class DepositPaymentBinding extends Bindings {
  @override
  void dependencies() {
    // Đảm bảo BookingController được inject trước
    if (!Get.isRegistered<BookingController>()) {
      Get.put(BookingController(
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

    Get.lazyPut(() => DepositPaymentController());
  }
}
