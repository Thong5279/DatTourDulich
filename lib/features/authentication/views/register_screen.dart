import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/auth_controller.dart';
import '../../../core/theme/app_colors.dart';

/// Màn hình đăng ký
///
/// **Chức năng:**
/// - Form đăng ký với thông tin đầy đủ
/// - Validation theo business rules
/// - Upload avatar (optional)
/// - Loading states
/// - Navigation đến login screen
///
/// **Tuân thủ:**
/// - GetView pattern với AuthController
/// - Form validation theo Validators
/// - Responsive design
/// - Accessibility support
class RegisterScreen extends GetView<AuthController> {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvoked: (didPop) {
        if (didPop) {
          // Clear auth text fields when user goes back
          controller.clearAuthTextFieldsOnNavigation();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: AppBar(
          title: const Text(
            'Đăng ký tài khoản',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Colors.blue,
          elevation: 2.0,
          shadowColor: Colors.blue.withOpacity(0.3),
          centerTitle: false,
          iconTheme: const IconThemeData(
            color: Colors.white,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              // Clear auth text fields when user manually goes back
              controller.clearAuthTextFieldsOnNavigation();
              Get.back();
            },
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  const SizedBox(height: 20),
                  Text(
                    'Tạo tài khoản mới',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Điền thông tin bên dưới để đăng ký',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textGrey,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),

                  // Form fields
                  _buildTextField(
                    controller: controller.fullnameController,
                    labelText: 'Họ và tên',
                    hintText: 'Nhập họ và tên đầy đủ',
                    prefixIcon: Icons.person,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: controller.emailController,
                    labelText: 'Email',
                    hintText: 'example@email.com',
                    prefixIcon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: controller.phoneController,
                    labelText: 'Số điện thoại',
                    hintText: '0901234567',
                    prefixIcon: Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),

                  // Giới tính
                  _buildGenderSelector(),
                  const SizedBox(height: 16),

                  // Ngày sinh
                  _buildDateOfBirthSelector(context),
                  const SizedBox(height: 16),

                  // CCCD (tuỳ chọn)
                  _buildTextField(
                    controller: controller.nationalIdController,
                    labelText: 'Số CCCD (tuỳ chọn)',
                    hintText: 'Nhập số CCCD (12 số)',
                    prefixIcon: Icons.credit_card,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: controller.usernameController,
                    labelText: 'Tên đăng nhập',
                    hintText: 'Tối thiểu 3 ký tự',
                    prefixIcon: Icons.account_circle,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: controller.passwordController,
                    labelText: 'Mật khẩu',
                    hintText: 'Ít nhất 6 ký tự',
                    prefixIcon: Icons.lock,
                    isPassword: true,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    controller: controller.confirmPasswordController,
                    labelText: 'Xác nhận mật khẩu',
                    hintText: 'Nhập lại mật khẩu',
                    prefixIcon: Icons.lock_outline,
                    isPassword: true,
                  ),
                  const SizedBox(height: 30),

                  // Register button
                  Obx(() => ElevatedButton(
                        onPressed: controller.isLoading.value
                            ? null
                            : () => controller.register(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: controller.isLoading.value ? 0 : 2,
                        ),
                        child: controller.isLoading.value
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Đăng ký',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      )),
                  const SizedBox(height: 20),

                  // Login link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Đã có tài khoản? ',
                        style: TextStyle(color: AppColors.textGrey),
                      ),
                      TextButton(
                        onPressed: () => controller.navigateToLogin(),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryOrange,
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text(
                          'Đăng nhập ngay',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixIcon: Icon(prefixIcon, color: AppColors.primaryOrange),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryOrange, width: 2),
        ),
        filled: true,
        fillColor: AppColors.cardBackground,
      ),
    );
  }

  Widget _buildGenderSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wc, color: AppColors.primaryOrange),
              const SizedBox(width: 12),
              const Text(
                'Giới tính',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() => Row(
                children: [
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('Nam'),
                      value: true,
                      groupValue: controller.gender.value,
                      onChanged: (value) {
                        if (value != null) controller.gender.value = value;
                      },
                      activeColor: AppColors.primaryOrange,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('Nữ'),
                      value: false,
                      groupValue: controller.gender.value,
                      onChanged: (value) {
                        if (value != null) controller.gender.value = value;
                      },
                      activeColor: AppColors.primaryOrange,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              )),
        ],
      ),
    );
  }

  Widget _buildDateOfBirthSelector(BuildContext context) {
    return Obx(() {
      final selectedDate = controller.selectedDateOfBirth.value;
      final dateText = selectedDate != null
          ? DateFormat('dd/MM/yyyy').format(selectedDate)
          : 'Chọn ngày sinh';

      return InkWell(
        onTap: () => controller.selectDateOfBirth(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today, color: AppColors.primaryOrange),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ngày sinh',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateText,
                      style: TextStyle(
                        fontSize: 16,
                        color: selectedDate != null ? Colors.black87 : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_drop_down, color: AppColors.primaryOrange),
            ],
          ),
        ),
      );
    });
  }
}
