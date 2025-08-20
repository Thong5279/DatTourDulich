import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';

/// Màn hình đăng nhập
///
/// **Chức năng:**
/// - Form đăng nhập với email/username/phone
/// - Validation real-time
/// - Loading states
/// - Navigation đến register screen
///
/// **Tuân thủ:**
/// - GetView pattern với AuthController
/// - Responsive design
/// - Accessibility support
class LoginScreen extends GetView<AuthController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.primaryOrange,
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Logo và tiêu đề
                _buildHeader(context),
                const SizedBox(height: 50),

                // Form đăng nhập
                _buildLoginForm(context),
                const SizedBox(height: 30),

                // Nút đăng nhập
                _buildLoginButton(),
                const SizedBox(height: 20),

                // Quên mật khẩu
                _buildForgotPassword(),
                const SizedBox(height: 30),

                // Đăng ký
                _buildRegisterLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      children: [
        // Logo
        Container(
          height: 100,
          width: 100,
          decoration: BoxDecoration(
            color: AppColors.primaryOrange,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.flight_takeoff,
            size: 60,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 24),

        // Tiêu đề
        Text(
          'Chào mừng trở lại!',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Đăng nhập để tiếp tục',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textGrey,
              ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(BuildContext context) {
    return Column(
      children: [
        // Email/Username/Phone field
        TextFormField(
          controller: controller.emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Email / Tên đăng nhập / SĐT',
            hintText: 'Nhập thông tin đăng nhập',
            prefixIcon: Icon(Icons.person, color: AppColors.primaryOrange),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primaryOrange, width: 2),
            ),
            filled: true,
            fillColor: AppColors.cardBackground,
          ),
        ),
        const SizedBox(height: 20),

        // Password field
        TextFormField(
          controller: controller.passwordController,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) {
            // Cho phép nhấn Enter (Done) để đăng nhập khi không loading
            // Sử dụng direct access để tránh Obx wrapper issue
            print('🎯 onFieldSubmitted triggered! isLoading: ${controller.isLoading.value}');
            if (!controller.isLoading.value) {
              print('💫 Gọi controller.login() từ onFieldSubmitted');
              controller.login();
            } else {
              print('⏳ Đang loading, bỏ qua login request');
            }
          },
          decoration: InputDecoration(
            labelText: 'Mật khẩu',
            hintText: 'Nhập mật khẩu',
            prefixIcon: Icon(Icons.lock, color: AppColors.primaryOrange),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primaryOrange, width: 2),
            ),
            filled: true,
            fillColor: AppColors.cardBackground,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return Obx(() => ElevatedButton(
          onPressed:
              controller.isLoading.value ? null : () => controller.login(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryOrange,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: controller.isLoading.value ? 0 : 2,
          ),
          child: controller.isLoading.value
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'Đăng nhập',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ));
  }

  Widget _buildForgotPassword() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () {
          // TODO: Navigate to forgot password screen
          Get.toNamed(AppRoutes.FORGOT_PASSWORD);
        },
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryBlue,
          padding: EdgeInsets.zero,
        ),
        child: const Text(
          'Quên mật khẩu?',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Chưa có tài khoản? ',
          style: TextStyle(
            color: AppColors.textGrey,
            fontSize: 15,
          ),
        ),
        TextButton(
          onPressed: () => controller.navigateToRegister(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryOrange,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: const Text(
            'Đăng ký ngay',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}
