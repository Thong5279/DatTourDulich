// lib/features/home/home_binding.dart
import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'controllers/home_controller.dart';
import '../notification/controllers/notification_controller.dart';

/// Binding cho Home feature.
/// Inject HomeController và NotificationController cho HomeScreen
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    developer.log(
      '🏠 HomeBinding.dependencies() được gọi',
      name: 'HomeBinding',
    );
    
    // Inject HomeController và giữ nó tồn tại với fenix: true
    Get.lazyPut(() => HomeController(), fenix: true);
    developer.log('✅ HomeBinding: HomeController đã được inject', name: 'HomeBinding');

    // NotificationController đã được inject globally trong InitialBinding
    // Chỉ cần trigger refresh streams
    if (Get.isRegistered<NotificationController>()) {
      developer.log(
        '🔔 HomeBinding: Trigger NotificationController streams refresh...',
        name: 'HomeBinding',
      );
      
      final notificationController = Get.find<NotificationController>();
      
      // Delay một chút để đảm bảo MainController đã load xong session
      Future.delayed(const Duration(milliseconds: 100), () {
        notificationController.onUserLoginStateChanged();
        developer.log(
          '✅ HomeBinding: NotificationController streams đã được refresh!',
          name: 'HomeBinding',
        );
      });
    } else {
      developer.log(
        '⚠️ HomeBinding: NotificationController chưa được inject globally!',
        name: 'HomeBinding',
      );
    }
  }
}
