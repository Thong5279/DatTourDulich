//file: lib/features/splash/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/features/main/main_controller.dart';
import 'package:dat_tour_du_lich/core/utils/enums/user_role.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'dart:developer' as developer;

/// Splash Screen xử lý routing dựa trên role của user
/// 
/// **Logic:**
/// - Load session từ MainController
/// - Điều hướng dựa trên UserRole:
///   - Admin -> AdminDashboard
///   - TourGuide -> TourGuideDashboard  
///   - Customer -> HomeScreen
///   - Guest -> HomeScreen
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _handleNavigation();
  }

  /// Xử lý điều hướng dựa trên role của user
  Future<void> _handleNavigation() async {
    try {
      developer.log('SplashScreen: Bắt đầu xử lý navigation...', name: 'SplashScreen');
      
      // Đợi một chút để MainController load session
      await Future.delayed(const Duration(milliseconds: 1000));
      
      final mainController = Get.find<MainController>();
      final isLoggedIn = mainController.isLoggedIn.value;
      final currentRole = mainController.currentUserRole.value;
      
      developer.log(
        'SplashScreen: Session status - isLoggedIn: $isLoggedIn, role: ${currentRole.displayName}',
        name: 'SplashScreen',
      );

      String targetRoute;
      
      if (isLoggedIn) {
        // User đã đăng nhập, điều hướng dựa trên role
        switch (currentRole) {
          case UserRole.admin:
            targetRoute = AppRoutes.ADMIN_DASHBOARD;
            developer.log('SplashScreen: Điều hướng Admin -> AdminDashboard', name: 'SplashScreen');
            break;
            
          case UserRole.guide:
            targetRoute = AppRoutes.TOUR_GUIDE_DASHBOARD;
            developer.log('SplashScreen: Điều hướng TourGuide -> TourGuideDashboard', name: 'SplashScreen');
            break;
            
          case UserRole.customer:
            targetRoute = AppRoutes.HOME;
            developer.log('SplashScreen: Điều hướng Customer -> HomeScreen', name: 'SplashScreen');
            break;
            
          default:
            // Fallback cho guest hoặc role không xác định
            targetRoute = AppRoutes.HOME;
            developer.log('SplashScreen: Fallback Guest -> HomeScreen', name: 'SplashScreen');
            break;
        }
      } else {
        // User chưa đăng nhập, vào trang chủ như guest
        targetRoute = AppRoutes.HOME;
        developer.log('SplashScreen: Guest user -> HomeScreen', name: 'SplashScreen');
      }

      // Thực hiện navigation
      Get.offAllNamed(targetRoute);
      
      developer.log('SplashScreen: Navigation completed to $targetRoute', name: 'SplashScreen');
    } catch (e) {
      developer.log('SplashScreen: Lỗi navigation: $e', name: 'SplashScreen');
      
      // Fallback trong trường hợp lỗi
      Get.offAllNamed(AppRoutes.HOME);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryBlue,                    // Xanh đậm
              AppColors.primaryBlue.withOpacity(0.8),   // Xanh vừa
              AppColors.primaryOrange.withOpacity(0.6), // Cam nhạt
            ],
          ),
        ),
        child: Stack(
          children: [
            // Pattern background (góc trên phải)
            Positioned(
              right: -50,
              top: -50,
              child: Icon(
                Icons.flight_takeoff_outlined,
                size: 200,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            // Pattern background (góc dưới trái)
            Positioned(
              left: -30,
              bottom: -30,
              child: Icon(
                Icons.luggage_outlined,
                size: 120,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            
            // Main content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Icon với container đẹp
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/image/app_icon.png',
                      width: 100,
                      height: 100,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        // Fallback icon nếu không load được image
                        return const Icon(
                          Icons.luggage,
                          size: 100,
                          color: AppColors.primaryOrange,
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // App title
                  const Text(
                    'Du lịch Việt',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Tagline
                  Text(
                    'Khám phá vẻ đẹp Việt Nam',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Loading indicator
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}