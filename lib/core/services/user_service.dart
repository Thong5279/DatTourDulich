// file: lib/core/services/user_service.dart
import 'dart:developer' as developer;
import '../utils/enums/user_role.dart';
import '../utils/validators.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/tour_guide_repository.dart';

/// Service quản lý các tác vụ người dùng chung
///
/// **Bối cảnh nghiệp vụ:**
/// - Service này tập trung xử lý các tác vụ chung cho tất cả loại người dùng
/// - Hiện tại hỗ trợ: đổi mật khẩu cho Admin, Customer, và TourGuide
/// - Tương lai có thể mở rộng thêm: reset mật khẩu, cập nhật profile chung, etc.
///
/// **Tuân thủ:**
/// - Dependency Injection pattern để inject repositories
/// - Enhanced Error Handling và logging đầy đủ
/// - Business Rules validation theo BUSINESS_RULES.md
/// - Tách biệt logic theo UserRole để đảm bảo flexibility
class UserService {
  final AdminRepository _adminRepository;
  final CustomerRepository _customerRepository;
  final TourGuideRepository _tourGuideRepository;

  /// Constructor với dependency injection
  ///
  /// **Parameters:**
  /// - [adminRepository]: Repository để xử lý thao tác Admin
  /// - [customerRepository]: Repository để xử lý thao tác Customer
  /// - [tourGuideRepository]: Repository để xử lý thao tác TourGuide
  ///
  /// **Required for:**
  /// - Thực hiện các tác vụ user management theo từng role
  /// - Đảm bảo loose coupling và testability
  UserService({
    required AdminRepository adminRepository,
    required CustomerRepository customerRepository,
    required TourGuideRepository tourGuideRepository,
  })  : _adminRepository = adminRepository,
        _customerRepository = customerRepository,
        _tourGuideRepository = tourGuideRepository;

  /// Đổi mật khẩu cho người dùng theo role
  ///
  /// **🎯 CHỨC NĂNG CHÍNH:**
  /// - Hỗ trợ đổi mật khẩu cho cả 3 loại người dùng: Admin, Customer, TourGuide
  /// - Xác thực mật khẩu cũ trước khi thực hiện đổi
  /// - Validation mật khẩu mới theo quy tắc bảo mật
  ///
  /// **Business Logic thực thi:**
  /// 1. **Validate mật khẩu mới**: Kiểm tra độ mạnh mật khẩu
  /// 2. **Xác định Repository**: Sử dụng switch theo UserRole
  /// 3. **Lấy thông tin user**: Gọi getXxxById() để lấy thông tin hiện tại
  /// 4. **Xác thực mật khẩu cũ**: So sánh với mật khẩu được lưu
  /// 5. **Cập nhật mật khẩu**: Gọi changePassword() của repository tương ứng
  ///
  /// **Parameters:**
  /// - [userId]: ID của người dùng cần đổi mật khẩu (required)
  /// - [userRole]: Vai trò của người dùng (admin/customer/guide) (required)
  /// - [oldPassword]: Mật khẩu hiện tại để xác thực (required)
  /// - [newPassword]: Mật khẩu mới (required)
  ///
  /// **Throws:**
  /// - Exception nếu validation mật khẩu mới thất bại
  /// - Exception nếu không tìm thấy tài khoản
  /// - Exception nếu mật khẩu cũ không chính xác
  /// - Exception nếu có lỗi khi cập nhật database
  Future<void> changePassword({
    required String userId,
    required UserRole userRole,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      developer.log(
        'Bắt đầu đổi mật khẩu cho user: $userId, role: ${userRole.value}',
        name: 'UserService',
      );

      // Bước 1: Validate đầu vào
      if (userId.trim().isEmpty) {
        throw Exception('ID người dùng không được để trống');
      }
      if (oldPassword.trim().isEmpty) {
        throw Exception('Mật khẩu cũ không được để trống');
      }
      if (newPassword.trim().isEmpty) {
        throw Exception('Mật khẩu mới không được để trống');
      }

      // Validate mật khẩu mới bằng Validators.validatePassword()
      final passwordError = Validators.validatePassword(newPassword);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      developer.log(
        'Validation input thành công cho user: $userId',
        name: 'UserService',
      );

      // Bước 2: Xác định đúng Repository và xử lý theo UserRole
      switch (userRole) {
        case UserRole.guest:
          throw Exception(
              'Khách vãng lai không thể đổi mật khẩu. Vui lòng đăng nhập trước.');
        case UserRole.admin:
          await _handleAdminPasswordChange(userId, oldPassword, newPassword);
          break;
        case UserRole.customer:
          await _handleCustomerPasswordChange(userId, oldPassword, newPassword);
          break;
        case UserRole.guide:
          await _handleTourGuidePasswordChange(
              userId, oldPassword, newPassword);
          break;
      }

      developer.log(
        'Đổi mật khẩu thành công cho user: $userId, role: ${userRole.value}',
        name: 'UserService',
      );
    } catch (e) {
      developer.log(
        'Lỗi đổi mật khẩu cho user $userId, role ${userRole.value}: $e',
        name: 'UserService',
      );
      rethrow;
    }
  }

  /// Xử lý đổi mật khẩu cho Admin
  ///
  /// **Private method** - chỉ được gọi từ changePassword()
  Future<void> _handleAdminPasswordChange(
    String adminId,
    String oldPassword,
    String newPassword,
  ) async {
    developer.log(
      'Xử lý đổi mật khẩu Admin: $adminId',
      name: 'UserService',
    );

    // Bước 3: Lấy thông tin Admin hiện tại
    final admin = await _adminRepository.getAdminById(adminId);
    if (admin == null) {
      throw Exception('Tài khoản không tồn tại');
    }

    // Bước 4: Xác thực mật khẩu cũ
    if (admin.adPassword != oldPassword.trim()) {
      throw Exception('Mật khẩu cũ không chính xác');
    }

    // Bước 5: Gọi repository để đổi mật khẩu
    await _adminRepository.changePassword(adminId, newPassword.trim());

    developer.log(
      'Đổi mật khẩu Admin thành công: $adminId',
      name: 'UserService',
    );
  }

  /// Xử lý đổi mật khẩu cho Customer
  ///
  /// **Private method** - chỉ được gọi từ changePassword()
  Future<void> _handleCustomerPasswordChange(
    String customerId,
    String oldPassword,
    String newPassword,
  ) async {
    developer.log(
      'Xử lý đổi mật khẩu Customer: $customerId',
      name: 'UserService',
    );

    // Bước 3: Lấy thông tin Customer hiện tại
    final customer = await _customerRepository.getCustomerById(customerId);
    if (customer == null) {
      throw Exception('Tài khoản không tồn tại');
    }

    // Bước 4: Xác thực mật khẩu cũ
    if (customer.cusPassword != oldPassword.trim()) {
      throw Exception('Mật khẩu cũ không chính xác');
    }

    // Bước 5: Gọi repository để đổi mật khẩu
    await _customerRepository.changePassword(customerId, newPassword.trim());

    developer.log(
      'Đổi mật khẩu Customer thành công: $customerId',
      name: 'UserService',
    );
  }

  /// Xử lý đổi mật khẩu cho TourGuide
  ///
  /// **Private method** - chỉ được gọi từ changePassword()
  Future<void> _handleTourGuidePasswordChange(
    String tourGuideId,
    String oldPassword,
    String newPassword,
  ) async {
    developer.log(
      'Xử lý đổi mật khẩu TourGuide: $tourGuideId',
      name: 'UserService',
    );

    // Bước 3: Lấy thông tin TourGuide hiện tại
    final tourGuide = await _tourGuideRepository.getTourGuideById(tourGuideId);
    if (tourGuide == null) {
      throw Exception('Tài khoản không tồn tại');
    }

    // Bước 4: Xác thực mật khẩu cũ
    if (tourGuide.tgPassword != oldPassword.trim()) {
      throw Exception('Mật khẩu cũ không chính xác');
    }

    // Bước 5: Gọi repository để đổi mật khẩu
    await _tourGuideRepository.changePassword(tourGuideId, newPassword.trim());

    developer.log(
      'Đổi mật khẩu TourGuide thành công: $tourGuideId',
      name: 'UserService',
    );
  }
}
