//file: lib/features/notification/notification_binding.dart
import 'package:get/get.dart';
import 'controllers/notification_controller.dart';

/// Binding cho Notification feature
///
/// **Chức năng:**
/// - Dependency injection cho NotificationController
/// - Tuân thủ kiến trúc: inject controller với dependencies từ InitialBinding
///
/// **Dependencies từ InitialBinding:**
/// - NotificationRepository
/// - MainController
class NotificationBinding extends Bindings {
  @override
  void dependencies() {
    // Inject NotificationController với dependencies từ InitialBinding
    Get.lazyPut<NotificationController>(() => NotificationController(
          notificationRepository: Get.find(),
          mainController: Get.find(),
        ));
  }
}
