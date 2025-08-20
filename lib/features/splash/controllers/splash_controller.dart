import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../routes/app_routes.dart';
import '../../../core/utils/enums/user_role.dart';
import '../../main/main_controller.dart';

/// Controller cho màn hình splash
class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    print('>>> SplashController: onInit() được gọi');
    developer.log('SplashController initialized', name: 'SplashController');
    _checkAuthAndNavigate();
  }

  /// Kiểm tra trạng thái đăng nhập và điều hướng theo vai trò
  Future<void> _checkAuthAndNavigate() async {
    try {
      print('>>> SplashController: Bắt đầu _checkAuthAndNavigate');
      developer.log('Bắt đầu kiểm tra trạng thái đăng nhập và điều hướng...',
          name: 'SplashController');

      // Giả lập thời gian tải với timeout
      print('>>> SplashController: Đang delay 2 giây...');
      await Future.delayed(const Duration(seconds: 2)).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print('>>> SplashController: TIMEOUT trong splash delay');
          developer.log('Timeout trong splash delay', name: 'SplashController');
        },
      );

      print('>>> SplashController: Hoàn thành delay, chuẩn bị kiểm tra đăng nhập');
      developer.log('Kiểm tra trạng thái đăng nhập...', name: 'SplashController');

      // Kiểm tra trạng thái đăng nhập từ MainController
      final mainController = Get.find<MainController>();
      final isLoggedIn = mainController.isLoggedIn.value;
      final userRole = mainController.currentUserRole.value;

      developer.log('Trạng thái đăng nhập: $isLoggedIn, vai trò: ${userRole.displayName}',
          name: 'SplashController');

      if (isLoggedIn && userRole != UserRole.guest) {
        // Người dùng đã đăng nhập, điều hướng theo vai trò
        _navigateToDashboard(userRole);
      } else {
        // Guest flow: điều hướng đến trang chủ
        await _safeNavigateToHome();
      }

      print('>>> SplashController: Đã hoàn thành toàn bộ quá trình!');
      developer.log('Đã hoàn thành điều hướng!', name: 'SplashController');
    } catch (e) {
      print('>>> SplashController: LỖI trong _checkAuthAndNavigate: $e');
      developer.log('Lỗi trong quá trình điều hướng: $e',
          name: 'SplashController');
      // Fallback về Guest Flow
      await _safeNavigateToHome();
    }
  }

  /// Điều hướng dựa trên vai trò người dùng
  void _navigateToDashboard(UserRole role) {
    developer.log('Điều hướng theo vai trò: ${role.displayName}', 
        name: 'SplashController');
    
    switch (role) {
      case UserRole.admin:
        print('>>> SplashController: Điều hướng Admin đến Admin Dashboard');
        Get.offAllNamed(AppRoutes.ADMIN_DASHBOARD);
        break;
      case UserRole.guide:
        print('>>> SplashController: Điều hướng Tour Guide đến Guide Dashboard');
        Get.offAllNamed(AppRoutes.TOUR_GUIDE_DASHBOARD);
        break;
      case UserRole.customer:
        print('>>> SplashController: Điều hướng Customer đến Home');
        Get.offAllNamed(AppRoutes.HOME);
        break;
      default:
        print('>>> SplashController: Vai trò không xác định, điều hướng về Login');
        developer.log('Vai trò không xác định: $role, điều hướng về Login', 
            name: 'SplashController');
        Get.offAllNamed(AppRoutes.LOGIN);
    }
  }

  /// Safe navigation với multiple fallback attempts
  Future<void> _safeNavigateToHome() async {
    int attempts = 0;
    const maxAttempts = 3;

    while (attempts < maxAttempts) {
      try {
        print(
            '>>> SplashController: Thử điều hướng lần ${attempts + 1}/$maxAttempts');
        developer.log('Thử điều hướng lần ${attempts + 1}/$maxAttempts',
            name: 'SplashController');

        Get.offAllNamed(AppRoutes.HOME);

        print(
            '>>> SplashController: Get.offAllNamed(${AppRoutes.HOME}) đã gọi thành công!');
        // Nếu không có exception, có nghĩa là thành công
        developer.log('Điều hướng thành công!', name: 'SplashController');
        return;
      } catch (e) {
        attempts++;
        print('>>> SplashController: LỖI điều hướng lần $attempts: $e');
        developer.log('Lỗi điều hướng lần $attempts: $e',
            name: 'SplashController');

        if (attempts < maxAttempts) {
          // Đợi 1 giây trước khi thử lại
          await Future.delayed(const Duration(seconds: 1));
        }
      }
    }

    // Nếu tất cả attempts đều thất bại
    print(
        '>>> SplashController: CRITICAL - Không thể điều hướng sau $maxAttempts lần thử!');
    developer.log('CRITICAL: Không thể điều hướng sau $maxAttempts lần thử!',
        name: 'SplashController');
  }
}
