import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../main/main_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../core/utils/enums/user_role.dart';
import '../../notification/controllers/notification_controller.dart';

/// Controller quản lý logic xác thực người dùng
///
/// **Chức năng chính:**
/// - Xử lý đăng ký người dùng mới
/// - Xử lý đăng nhập với email/username/phone
/// - Quản lý trạng thái authentication
/// - Validation form input
///
/// **Tuân thủ:**
/// - GetX State Management pattern
/// - Dependency resolution từ InitialBinding
/// - Validation theo business rules
/// - Phân chia trách nhiệm: AuthController chỉ xử lý UI logic
class AuthController extends GetxController {
  // Dependencies - Sử dụng Get.find() để resolve từ InitialBinding
  late final AuthRepository _authRepository;
  late final MainController _mainController;

  /// Constructor mặc định - dependencies được resolve tự động
  ///
  /// **Design Pattern:**
  /// - AuthController chịu trách nhiệm UI state và form validation
  /// - MainController chịu trách nhiệm quản lý session
  /// - AuthRepository chịu trách nhiệm business logic
  /// - Dependencies được resolve từ InitialBinding
  AuthController();

  // === TRẠNG THÁI REACTIVE ===

  /// Trạng thái loading chung
  final RxBool isLoading = false.obs;

  /// Trạng thái giới tính cho form đăng ký (true: Nam, false: Nữ)
  final RxBool gender = true.obs;

  /// Ngày sinh đã chọn cho form đăng ký
  final Rxn<DateTime> selectedDateOfBirth = Rxn<DateTime>();

  /// Thông báo lỗi hiện tại
  final RxString errorMessage = ''.obs;

  // === TEXT EDITING CONTROLLERS ===

  // Controllers cho form đăng nhập
  late TextEditingController emailController;
  late TextEditingController passwordController;

  // Controllers cho form đăng ký
  late TextEditingController fullnameController;
  late TextEditingController usernameController;
  late TextEditingController phoneController;
  late TextEditingController confirmPasswordController;
  late TextEditingController nationalIdController;

  // === VÒNG ĐỜI CONTROLLER ===

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies từ InitialBinding
    _authRepository = Get.find<AuthRepository>();
    _mainController = Get.find<MainController>();

    // Khởi tạo tất cả TextEditingController
    emailController = TextEditingController();
    passwordController = TextEditingController();
    fullnameController = TextEditingController();
    usernameController = TextEditingController();
    phoneController = TextEditingController();
    confirmPasswordController = TextEditingController();
    nationalIdController = TextEditingController();

    developer.log(
        'AuthController đã khởi tạo với dependencies từ InitialBinding',
        name: 'AuthController');
  }

  @override
  void onClose() {
    // Hủy tất cả TextEditingController
    emailController.dispose();
    passwordController.dispose();
    fullnameController.dispose();
    usernameController.dispose();
    phoneController.dispose();
    confirmPasswordController.dispose();
    nationalIdController.dispose();

    developer.log('AuthController đã hủy', name: 'AuthController');
    super.onClose();
  }

  // === CÁC PHƯƠNG THỨC XÁC THỰC ===

  /// Đăng nhập người dùng
  ///
  /// **Luồng xử lý:**
  /// 1. Validate input từ emailController và passwordController
  /// 2. Đặt trạng thái loading
  /// 3. Gọi AuthRepository.login()
  /// 4. Ủy quyền xử lý thành công cho MainController
  /// 5. Điều hướng đến màn hình HOME
  /// 6. Xử lý lỗi bằng SnackbarHelper
  Future<void> login() async {
    try {
      // Clear previous errors
      errorMessage.value = '';

      // Lấy dữ liệu từ controllers ngay khi bắt đầu
      final loginIdentifier = emailController.text.trim();
      final password = passwordController.text;

      // Validate input
      if (loginIdentifier.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập email, tên đăng nhập hoặc số điện thoại',
        );
        return;
      }

      if (password.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập mật khẩu',
        );
        return;
      }

      // Set loading state
      isLoading.value = true;

      developer.log('Bắt đầu đăng nhập với identifier: $loginIdentifier',
          name: 'AuthController');

      // Call repository
      final result = await _authRepository.login(
        loginIdentifier: loginIdentifier,
        password: password,
      );

      // Extract userRole for logging
      final userRole = result['userRole'] as UserRole;
      
      // Delegate success handling to MainController
      _mainController.loginSuccess(result);

      developer.log('Đăng nhập thành công cho role: ${userRole.displayName}',
          name: 'AuthController');

      // QUAN TRỌNG: Trigger NotificationController streams sau khi đăng nhập thành công
      // để đảm bảo nhận được thông báo real-time cho tất cả roles
      if (Get.isRegistered<NotificationController>()) {
        developer.log('🔔 Triggering NotificationController streams for role: ${userRole.displayName}',
            name: 'AuthController');
        final notificationController = Get.find<NotificationController>();
        // Delay ngắn để MainController cập nhật xong user data
        Future.delayed(const Duration(milliseconds: 300), () {
          notificationController.onUserLoginStateChanged();
          developer.log('✅ NotificationController streams initialized for role: ${userRole.displayName}',
              name: 'AuthController');
        });
      }

      // Check if there's a redirect route from arguments (e.g., from bottom nav)
      final arguments = Get.arguments;
      if (arguments is Map && arguments.containsKey('redirectRoute')) {
        final redirectRoute = arguments['redirectRoute'] as String;
        developer.log('Đăng nhập thành công, chuyển hướng đến: $redirectRoute',
            name: 'AuthController');
        // Sử dụng Get.offNamed để thay thế màn hình login, tránh quay lại login
        Get.offNamed(redirectRoute);
      }
      // Check if user was trying to book a tour before login
      // If yes, go back to the previous screen (booking flow)
      else if (Get.previousRoute == AppRoutes.TOUR_DETAIL ||
          Get.previousRoute.contains('booking')) {
        // User was in booking flow, go back to continue
        Get.back();
      } else {
        // Normal login flow - navigate based on role
        final userRole = result['userRole'] as UserRole;
        switch (userRole) {
          case UserRole.customer:
            Get.offAllNamed(AppRoutes.HOME);
            break;
          case UserRole.guide:
            Get.offAllNamed(AppRoutes.TOUR_GUIDE_DASHBOARD);
            break;
          case UserRole.admin:
            Get.offAllNamed(AppRoutes.ADMIN_DASHBOARD);
            break;
          case UserRole.guest:
            // Shouldn't happen after successful login
            Get.offAllNamed(AppRoutes.HOME);
            break;
        }
      }

      // Show success message
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đăng nhập thành công!',
      );

      // Clear auth text fields after successful navigation and message
      _clearAuthTextFields();
    } catch (e) {
      // Handle errors and update UI state
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      errorMessage.value = errorMsg;

      developer.log('Lỗi đăng nhập: $e', name: 'AuthController');

      // Show error message
      SnackbarHelper.showError(
        title: 'Lỗi đăng nhập',
        message: errorMsg,
      );

      // Clear text fields even on error to prevent data leakage
      _clearAuthTextFields();
    } finally {
      // Always clear loading state
      isLoading.value = false;
    }
  }

  /// Đăng xuất người dùng
  ///
  /// **Thiết kế:**
  /// - AuthController chỉ cập nhật UI state
  /// - MainController xử lý dọn dẹp session
  void logout() {
    try {
      developer.log('Bắt đầu đăng xuất', name: 'AuthController');

      // Clear UI errors
      errorMessage.value = '';

      // Clear all auth text fields
      _clearAuthTextFields();

      // Delegate to MainController
      _mainController.logout();

      developer.log('Đăng xuất thành công, đã chuyển xử lý cho MainController',
          name: 'AuthController');
    } catch (e) {
      developer.log('Lỗi đăng xuất: $e', name: 'AuthController');

      // Update UI state even if logout fails
      errorMessage.value = 'Có lỗi xảy ra khi đăng xuất';
    }
  }

  /// Đăng ký người dùng mới
  ///
  /// **Luồng xử lý:**
  /// 1. Validate tất cả các trường input
  /// 2. Kiểm tra xác nhận mật khẩu
  /// 3. Gọi AuthRepository.register()
  /// 4. Hiển thị thông báo thành công
  /// 5. Điều hướng đến màn hình LOGIN
  Future<void> register() async {
    try {
      errorMessage.value = '';

      // Lấy dữ liệu từ controllers ngay khi bắt đầu
      final email = emailController.text.trim();
      final password = passwordController.text;
      final confirmPassword = confirmPasswordController.text;
      final fullname = fullnameController.text.trim();
      final username = usernameController.text.trim();
      final phone = phoneController.text.trim();
      final nationalId = nationalIdController.text.trim();

      // Validate các trường bắt buộc
      if (fullname.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập họ tên',
        );
        return;
      }

      if (email.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập email',
        );
        return;
      }

      if (phone.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập số điện thoại',
        );
        return;
      }

      if (username.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập tên đăng nhập',
        );
        return;
      }

      if (password.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng nhập mật khẩu',
        );
        return;
      }

      // Kiểm tra xác nhận mật khẩu
      if (password != confirmPassword) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Mật khẩu xác nhận không khớp',
        );
        return;
      }

      // Kiểm tra ngày sinh
      if (selectedDateOfBirth.value == null) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Vui lòng chọn ngày sinh',
        );
        return;
      }

      // Set loading state
      isLoading.value = true;

      developer.log('Bắt đầu đăng ký với email: $email',
          name: 'AuthController');

      // Call repository
      final newCustomer = await _authRepository.register(
        email: email,
        password: password,
        username: username,
        fullname: fullname,
        gender: gender.value,
        phone: phone,
        dateOfBirth: selectedDateOfBirth.value!,
        nationalId: nationalId.isNotEmpty ? nationalId : null,
        avatar: null, // Avatar sẽ được thêm sau
      );

      developer.log('Đăng ký thành công: ${newCustomer.cusId}',
          name: 'AuthController');

      // Show success message
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đăng ký tài khoản thành công! Vui lòng đăng nhập.',
      );

      // Navigate to LOGIN screen
      Get.offNamed(AppRoutes.LOGIN);

      // Clear auth text fields after navigation and success message
      _clearAuthTextFields();
    } catch (e) {
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      errorMessage.value = errorMsg;

      developer.log('Lỗi đăng ký: $e', name: 'AuthController');

      SnackbarHelper.showError(
        title: 'Lỗi đăng ký',
        message: errorMsg,
      );

      // Clear text fields even on error to prevent data leakage
      _clearAuthTextFields();
    } finally {
      isLoading.value = false;
    }
  }

  /// Xóa tất cả text fields authentication
  void _clearAuthTextFields() {
    // Clear login fields
    emailController.clear();
    passwordController.clear();

    // Clear registration fields
    fullnameController.clear();
    usernameController.clear();
    phoneController.clear();
    confirmPasswordController.clear();
    nationalIdController.clear();

    // Reset gender và ngày sinh
    gender.value = true;
    selectedDateOfBirth.value = null;

    developer.log('Đã xóa tất cả auth text fields', name: 'AuthController');
  }

  /// Xóa auth text fields đặc biệt cho việc điều hướng
  /// Phương thức này được gọi khi người dùng điều hướng giữa các màn hình để tránh rò rỉ dữ liệu
  void clearAuthTextFieldsOnNavigation() {
    _clearAuthTextFields();
    developer.log('Đã xóa auth text fields do navigation',
        name: 'AuthController');
  }

  /// Xóa thông báo lỗi
  void clearError() {
    errorMessage.value = '';
  }

  /// Điều hướng đến trang đăng ký
  void navigateToRegister() {
    _clearAuthTextFields();
    clearError();
    Get.toNamed(AppRoutes.REGISTER);
  }

  /// Điều hướng đến trang đăng nhập
  void navigateToLogin() {
    _clearAuthTextFields();
    clearError();
    Get.offNamed(AppRoutes.LOGIN);
  }

  /// Lấy thông tin người dùng hiện tại từ MainController
  dynamic get currentUser => _mainController.currentUser.value;

  /// Lấy trạng thái đăng nhập hiện tại từ MainController
  bool get isLoggedIn => _mainController.isLoggedIn.value;

  /// Hiển thị DatePicker để chọn ngày sinh
  Future<void> selectDateOfBirth(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDateOfBirth.value ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Chọn ngày sinh',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      locale: const Locale('vi', 'VN'),
    );

    if (picked != null && picked != selectedDateOfBirth.value) {
      selectedDateOfBirth.value = picked;
      developer.log(
          'Đã chọn ngày sinh: ${picked.day}/${picked.month}/${picked.year}',
          name: 'AuthController');
    }
  }
}
