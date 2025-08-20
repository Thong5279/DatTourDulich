//file: lib/data/repositories/auth_repository.dart
import 'dart:developer' as developer;
import 'package:dat_tour_du_lich/data/models/admin_model.dart';
import 'package:dat_tour_du_lich/data/models/customer_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_guide_model.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import 'package:dat_tour_du_lich/core/utils/enums/user_status.dart';
import 'package:dat_tour_du_lich/core/utils/enums/user_role.dart';
import 'customer_repository.dart';
import 'admin_repository.dart';
import 'tour_guide_repository.dart';

/// Repository class để quản lý xác thực người dùng
/// Hỗ trợ đăng nhập cho 3 loại user: Customer, Admin, TourGuide
class AuthRepository {
  final CustomerRepository _customerRepository;
  final AdminRepository _adminRepository;
  final TourGuideRepository _tourGuideRepository;

  /// Constructor khởi tạo repository với dependency injection
  AuthRepository({
    required CustomerRepository customerRepository,
    required AdminRepository adminRepository,
    required TourGuideRepository tourGuideRepository,
  })  : _customerRepository = customerRepository,
        _adminRepository = adminRepository,
        _tourGuideRepository = tourGuideRepository;

  /// Đăng nhập người dùng với loginIdentifier (email/username/phone) và password
  /// Tìm kiếm tuần tự trong các collection: Customer -> Admin -> TourGuide
  ///
  /// [loginIdentifier] - Email, username hoặc số điện thoại
  /// [password] - Mật khẩu đăng nhập
  ///
  /// Returns: Map chứa thông tin user và role
  /// Throws: Exception nếu đăng nhập thất bại
  Future<Map<String, dynamic>> login({
    required String loginIdentifier,
    required String password,
  }) async {
    try {
      // Validation đầu vào
      if (loginIdentifier.isEmpty || password.isEmpty) {
        throw Exception('Thông tin đăng nhập và mật khẩu không được để trống');
      }

      dynamic userObject;
      UserRole userRole = UserRole.guest;

      // 1. Tìm kiếm trong Customer collection trước
      userObject = await _customerRepository
          .findCustomerByLoginIdentifier(loginIdentifier);
      if (userObject != null) {
        userRole = UserRole.customer;
      }

      // 2. Nếu không tìm thấy, tìm trong Admin collection
      if (userObject == null) {
        userObject =
            await _adminRepository.findAdminByLoginIdentifier(loginIdentifier);
        if (userObject != null) {
          userRole = UserRole.admin;
        }
      }

      // 3. Nếu vẫn không tìm thấy, tìm trong TourGuide collection
      if (userObject == null) {
        userObject = await _tourGuideRepository
            .findTourGuideByLoginIdentifier(loginIdentifier);
        if (userObject != null) {
          userRole = UserRole.guide;
        }
      }

      // 4. Nếu không tìm thấy ở đâu cả
      if (userObject == null) {
        throw Exception('Tài khoản không tồn tại');
      }

      // 5. Xác thực mật khẩu
      bool isPasswordCorrect = false;
      switch (userRole) {
        case UserRole.customer:
          final customer = userObject as Customer;
          isPasswordCorrect = customer.cusPassword == password;
          break;
        case UserRole.admin:
          final admin = userObject as Admin;
          isPasswordCorrect = admin.adPassword == password;
          break;
        case UserRole.guide:
          final guide = userObject as TourGuide;
          isPasswordCorrect = guide.tgPassword == password;
          break;
        case UserRole.guest:
          // Không thể xảy ra vì đã kiểm tra userObject != null
          break;
      }

      if (!isPasswordCorrect) {
        throw Exception('Mật khẩu không chính xác');
      }

      // 6. Kiểm tra trạng thái tài khoản với Enhanced Enums
      switch (userRole) {
        case UserRole.customer:
          final customer = userObject as Customer;
          if (customer.cusStatus == UserStatus.locked) {
            throw Exception(
                'Tài khoản đã bị khóa: ${customer.cusLockReason ?? "Không có lý do"}');
          }
          if (customer.cusStatus == UserStatus.inactive) {
            throw Exception('Tài khoản chưa được kích hoạt');
          }
          break;
        case UserRole.guide:
          final guide = userObject as TourGuide;
          if (guide.tgStatus == UserStatus.locked) {
            throw Exception(
                'Tài khoản đã bị khóa: ${guide.tgLockReason ?? "Không có lý do"}');
          }
          if (guide.tgStatus == UserStatus.inactive) {
            throw Exception('Tài khoản chưa được kích hoạt');
          }
          break;
        case UserRole.admin:
          // Admin không có trạng thái lock/inactive
          break;
        case UserRole.guest:
          // Không thể xảy ra vì đã kiểm tra userObject != null
          break;
      }

      // 7. Trả về kết quả thành công
      return {
        'userObject': userObject,
        'userRole': userRole,
      };
    } catch (e) {
      developer.log(
        'Lỗi khi đăng nhập: $e',
        name: 'AuthRepository',
      );
      rethrow;
    }
  }

  /// Đăng ký tài khoản khách hàng mới
  ///
  /// **SỬA LẠI**: Kiểm tra trùng lặp email/username trên CẢ 3 REPOSITORIES
  /// để tuân thủ business rule: "Email, Username, Phone phải unique trên toàn hệ thống"
  ///
  /// [email] - Email đăng ký
  /// [password] - Mật khẩu
  /// [username] - Tên đăng nhập
  /// [fullname] - Họ tên đầy đủ
  /// [gender] - Giới tính (true: Nam, false: Nữ)
  /// [phone] - Số điện thoại
  /// [avatar] - URL ảnh đại diện (có thể null)
  ///
  /// Returns: Đối tượng Customer đã được tạo
  /// Throws: Exception nếu có lỗi trong quá trình đăng ký
  Future<Customer> register({
    required String email,
    required String password,
    required String username,
    required String fullname,
    required bool gender,
    required String phone,
    required DateTime dateOfBirth,
    String? nationalId,
    String? avatar,
  }) async {
    try {
      // Validation đầu vào cơ bản
      if (email.isEmpty ||
          password.isEmpty ||
          username.isEmpty ||
          fullname.isEmpty ||
          phone.isEmpty) {
        throw Exception('Tất cả các trường bắt buộc không được để trống');
      }

      // Validation format
      final emailValidation = Validators.validateEmail(email);
      if (emailValidation != null) {
        throw Exception(emailValidation);
      }

      final passwordValidation = Validators.validatePassword(password);
      if (passwordValidation != null) {
        throw Exception(passwordValidation);
      }

      final phoneValidation = Validators.validatePhone(phone);
      if (phoneValidation != null) {
        throw Exception(phoneValidation);
      }

      // Validation fullname using centralized validator
      final fullnameValidation = Validators.validateFullname(fullname);
      if (fullnameValidation != null) {
        throw Exception(fullnameValidation);
      }

      // Validation username using centralized validator
      final usernameValidation = Validators.validateUsername(username);
      if (usernameValidation != null) {
        throw Exception(usernameValidation);
      }

      // **SỬA LẠI**: Kiểm tra trùng lặp trên CẢ 3 REPOSITORIES
      // Sử dụng các methods có sẵn thay vì viết logic mới
      final checks = await Future.wait([
        // Check email across all repositories
        _customerRepository.isEmailExists(email),
        _adminRepository.isEmailExists(email),
        _tourGuideRepository.isEmailExists(email),
        // Check username across all repositories
        _customerRepository.isUsernameExists(username),
        _adminRepository.isUsernameExists(username),
        _tourGuideRepository.isUsernameExists(username),
      ]);

      final emailExists = checks.sublist(0, 3).any((exists) => exists);
      final usernameExists = checks.sublist(3, 6).any((exists) => exists);

      if (emailExists) {
        throw Exception('Email đã tồn tại trong hệ thống');
      }
      if (usernameExists) {
        throw Exception('Tên đăng nhập đã tồn tại trong hệ thống');
      }

      // Nếu tất cả đều hợp lệ, mới tiến hành tạo customer
      final newCustomer = await _customerRepository.createCustomer(
        email: email,
        password: password,
        username: username,
        fullname: fullname,
        gender: gender,
        phone: phone,
        dateOfBirth: dateOfBirth,
        nationalId: nationalId,
        avatar: avatar,
      );

      return newCustomer;
    } catch (e) {
      developer.log(
        'Lỗi khi đăng ký trong AuthRepository: $e',
        name: 'AuthRepository',
      );
      rethrow;
    }
  }

  /// Reset password cho user
  /// Hỗ trợ Customer và TourGuide
  ///
  /// [email] - Email của user cần reset password
  /// [newPassword] - Mật khẩu mới
  ///
  /// Returns: true nếu reset thành công, false nếu không
  Future<bool> resetPassword(String email, String newPassword) async {
    try {
      if (email.isEmpty || newPassword.isEmpty) {
        throw Exception('Email và mật khẩu mới không được để trống');
      }

      final passwordValidation = Validators.validatePassword(newPassword);
      if (passwordValidation != null) {
        throw Exception(passwordValidation);
      }

      // Tìm user theo email trong các repository
      Customer? customer = await _customerRepository.getCustomerByEmail(email);
      if (customer != null) {
        await _customerRepository.changePassword(customer.cusId, newPassword);
        return true;
      }

      TourGuide? tourGuide =
          await _tourGuideRepository.getTourGuideByEmail(email);
      if (tourGuide != null) {
        await _tourGuideRepository.changePassword(tourGuide.tgId, newPassword);
        return true;
      }

      Admin? admin = await _adminRepository.getAdminByEmail(email);
      if (admin != null) {
        await _adminRepository.changePassword(admin.adId, newPassword);
        return true;
      }

      return false; // Không tìm thấy user với email này
    } catch (e) {
      developer.log(
        'Lỗi khi reset password: $e',
        name: 'AuthRepository',
      );
      return false;
    }
  }
}
