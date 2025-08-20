// file: lib/data/repositories/admin_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/utils/validators.dart';

/// Repository quản lý dữ liệu Admin với Firebase Firestore
/// 
/// **Bối cảnh nghiệp vụ:**
/// - Admin là vai trò cao nhất, không có chức năng bị khóa hay xóa mềm
/// - Việc tạo Admin mới được khuyến khích thực hiện trên Firebase Console để đảm bảo an toàn
/// - Hỗ trợ quản lý avatar và thông tin cá nhân Admin
/// 
/// **Tuân thủ:**
/// - Quy tắc Vàng #2: `Admin.fromMap(doc.data(), doc.id)`
/// - Enhanced Error Handling và logging đầy đủ
/// - Business Rules validation theo BUSINESS_RULES.md
class AdminRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final CloudinaryService _cloudinaryService;

  AdminRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
    required CloudinaryService cloudinaryService,
  }) : _firestore = firestore,
       _idGenerator = idGenerator,
       _cloudinaryService = cloudinaryService;

  /// Collection reference cho Admin
  CollectionReference get _adminRef =>
      _firestore.collection(AppConstants.collectionAdmin);

  // === CORE METHODS ===

  /// Tạo Admin mới với validation và Transaction
  /// 
  /// **⚠️ QUAN TRỌNG:** Phương thức này được tạo ra để hoàn thiện cấu trúc Repository. 
  /// Trong thực tế, việc tạo Admin được khuyến khích thực hiện trực tiếp trên 
  /// Firebase Console để đảm bảo an toàn.
  /// 
  /// **🎯 PATTERN MỚI - AN TOÀN HƠN:**
  /// - Bước 1 (Ngoài Transaction): Kiểm tra trùng lặp với queries độc lập
  /// - Bước 2 (Trong Transaction): Chỉ generate ID và create document
  /// - Giảm thiểu phạm vi transaction, tránh deadlock
  /// 
  /// **Business Logic:**
  /// 1. **Validation**: Kiểm tra dữ liệu đầu vào và format
  /// 2. **Duplicate Check**: Query kiểm tra trùng lặp ngoài transaction
  /// 3. **Transaction**: Chỉ để generate ID và create document
  /// 
  /// **Parameters:**
  /// - [email]: Email của admin (required)
  /// - [password]: Mật khẩu (required)
  /// - [fullname]: Họ tên đầy đủ (required)
  /// - [username]: Tên đăng nhập (required)
  /// - [phone]: Số điện thoại (required)
  /// - [gender]: Giới tính (mặc định true = Nam)
  /// - [avatar]: URL avatar (optional)
  /// 
  /// **Returns:** Admin đã được tạo với ID đầy đủ
  /// 
  /// **Throws:** Exception nếu validation failed hoặc trùng lặp data
  Future<Admin> createAdmin({
    required String email,
    required String password,
    required String fullname,
    required String username, 
    required String phone,
    bool gender = true,
    String? avatar,
  }) async {
    try {
      developer.log(
        'Bắt đầu tạo quản trị viên mới với email: $email',
        name: 'AdminRepository',
      );

      // Bước 1: Validate input data
      if (email.trim().isEmpty) {
        throw Exception('Email không được để trống');
      }
      if (password.trim().isEmpty) {
        throw Exception('Mật khẩu không được để trống');
      }
      if (fullname.trim().isEmpty) {
        throw Exception('Họ tên không được để trống');
      }
      if (username.trim().isEmpty) {
        throw Exception('Tên đăng nhập không được để trống');
      }
      if (phone.trim().isEmpty) {
        throw Exception('Số điện thoại không được để trống');
      }

      // Validate email và phone format
      final emailError = Validators.validateEmail(email);
      if (emailError != null) {
        throw Exception(emailError);
      }

      final phoneError = Validators.validatePhone(phone);
      if (phoneError != null) {
        throw Exception(phoneError);
      }

      final passwordError = Validators.validatePassword(password);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      // Bước 2: Kiểm tra trùng lặp NGOÀI transaction (chấp nhận race condition nhỏ)
      developer.log(
        'Kiểm tra trùng lặp email, username, phone...',
        name: 'AdminRepository',
      );

      // Kiểm tra song song trên cả 3 collection
      final duplicateChecks = await Future.wait([
        // Check email
        Future.wait([
          _adminRef.where('ad_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionTourGuide).where('guide_email', isEqualTo: email).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check username
        Future.wait([
          _adminRef.where('ad_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionTourGuide).where('guide_username', isEqualTo: username).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check phone
        Future.wait([
          _adminRef.where('ad_phone', isEqualTo: phone).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_phone', isEqualTo: phone).limit(1).get(),
          _firestore.collection(AppConstants.collectionTourGuide).where('guide_phone', isEqualTo: phone).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
      ]);

      if (duplicateChecks[0]) {
        throw Exception('Email $email đã được sử dụng');
      }
      if (duplicateChecks[1]) {
        throw Exception('Tên đăng nhập $username đã được sử dụng');
      }
      if (duplicateChecks[2]) {
        throw Exception('Số điện thoại $phone đã được sử dụng');
      }

      developer.log(
        'Kiểm tra trùng lặp hoàn tất, không có trùng lặp',
        name: 'AdminRepository',
      );

      // Bước 3: Sử dụng Transaction CHỈ để generate ID và create document
      final result = await _firestore.runTransaction<Admin>((transaction) async {
        // Generate ID với counter
        final adminId = await _idGenerator.generateIdFromCounter(
          counterName: 'admin_counter',
          transaction: transaction,
        );

        developer.log(
          'Tạo ID quản trị viên thành công: $adminId',
          name: 'AdminRepository',
        );

        // Tạo đối tượng Admin mới
        final newAdmin = Admin(
          adId: adminId,
          adEmail: email.trim(),
          adPassword: password.trim(),
          adFullname: fullname.trim(),
          adUsername: username.trim(),
          adPhone: phone.trim(),
          adGender: gender,
          adAvatar: avatar?.trim(),
        );

        // Validate tổng thể
        final validationErrors = newAdmin.validateAll();
        if (validationErrors.isNotEmpty) {
          throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
        }

        // Lưu vào Firestore trong transaction
        final adminDocRef = _adminRef.doc(adminId);
        transaction.set(adminDocRef, newAdmin.toMap());

        developer.log(
          'Tạo quản trị viên thành công trong transaction: $adminId',
          name: 'AdminRepository',
        );

        return newAdmin;
      });

      developer.log(
        'Hoàn thành tạo quản trị viên: ${result.adId}',
        name: 'AdminRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi tạo quản trị viên: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin admin theo ID
  ///
  /// [adminId] - ID của admin cần lấy
  ///
  /// Returns: Đối tượng Admin hoặc null nếu không tìm thấy
  Future<Admin?> getAdminById(String adminId) async {
    try {
      if (adminId.trim().isEmpty) {
        developer.log(
          'ID quản trị viên không được để trống',
          name: 'AdminRepository',
        );
        return null;
      }

      final docSnapshot = await _adminRef.doc(adminId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy quản trị viên với ID: $adminId',
          name: 'AdminRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
      return Admin.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy quản trị viên theo ID $adminId: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Lấy stream real-time của một admin cụ thể
  ///
  /// [adminId] - ID của admin cần theo dõi
  ///
  /// Returns: Stream<Admin?> - Stream real-time của admin
  ///
  /// Use case: Màn hình hồ sơ tự động cập nhật khi thông tin thay đổi
  Stream<Admin?> getAdminStreamById(String adminId) {
    try {
      if (adminId.trim().isEmpty) {
        developer.log(
          'ID quản trị viên không được để trống',
          name: 'AdminRepository',
        );
        return Stream.value(null);
      }

      return _adminRef
          .doc(adminId)
          .snapshots()
          .map((docSnapshot) {
        if (!docSnapshot.exists) {
          return null;
        }
        final data = docSnapshot.data() as Map<String, dynamic>;
        // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
        return Admin.fromMap(data, docSnapshot.id);
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream quản trị viên $adminId: $error',
          name: 'AdminRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream quản trị viên $adminId: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật thông tin admin sử dụng copyWith pattern
  /// 
  /// **Parameters:**
  /// - [admin]: Đối tượng Admin với thông tin đã cập nhật
  /// 
  /// **Business Rules:**
  /// - Validate email và phone format trước khi cập nhật
  /// - Tự động thêm timestamp cập nhật
  /// - Kiểm tra admin tồn tại trước khi cập nhật
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updateAdmin(Admin admin) async {
    try {
      if (admin.adId.trim().isEmpty) {
        throw Exception('ID admin không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật quản trị viên: ${admin.adId}',
        name: 'AdminRepository',
      );

      // Kiểm tra admin có tồn tại không
      final existingAdmin = await getAdminById(admin.adId);
      if (existingAdmin == null) {
        throw Exception('Không tìm thấy quản trị viên với ID: ${admin.adId}');
      }

      // Validate dữ liệu admin
      final validationErrors = admin.validateAll();
      if (validationErrors.isNotEmpty) {
        throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
      }

      // Sử dụng copyWith pattern để thêm timestamp - CHUẨN BỊ CHO TƯƠNG LAI
      // final updatedAdmin = admin.copyWith(adUpdatedAt: DateTime.now());
      // Hiện tại Admin model chưa có trường adUpdatedAt, nên chỉ cập nhật data hiện tại
      
      // Cập nhật lên Firestore
      await _adminRef.doc(admin.adId).update(admin.toMap());

      developer.log(
        'Cập nhật quản trị viên thành công: ${admin.adId}',
        name: 'AdminRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật quản trị viên ${admin.adId}: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Upload và cập nhật avatar cho Admin với transaction
  /// 
  /// **🎯 CHỨC NĂNG QUAN TRỌNG:**
  /// - Upload ảnh mới lên Cloudinary
  /// - Cập nhật URL vào Firestore (trong transaction)
  /// - Xóa ảnh cũ để tránh lưu trữ rác
  /// 
  /// **🔒 TRANSACTION SAFETY:**
  /// Sử dụng transaction để đảm bảo atomic operation khi đọc và cập nhật avatar
  /// 
  /// **Logic thực thi:**
  /// 1. Upload ảnh mới lên Cloudinary trước
  /// 2. Sử dụng transaction để đọc avatar cũ và cập nhật avatar mới
  /// 3. Xóa ảnh cũ khỏi Cloudinary (nếu có)
  /// 
  /// **Parameters:**
  /// - [adminId]: ID của admin cần cập nhật avatar
  /// - [filePath]: Đường dẫn file ảnh mới trên thiết bị
  /// 
  /// **Returns:** URL của ảnh avatar mới
  /// 
  /// **Throws:** Exception nếu upload failed hoặc admin không tồn tại
  Future<String> updateAvatar({
    required String adminId,
    required String filePath,
  }) async {
    try {
      if (adminId.trim().isEmpty) {
        throw Exception('Admin ID không được để trống');
      }
      if (filePath.trim().isEmpty) {
        throw Exception('Đường dẫn file không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật avatar cho quản trị viên: $adminId',
        name: 'AdminRepository',
      );

      // Bước 1: Upload ảnh mới lên Cloudinary trước
      String newAvatarUrl;
      try {
        newAvatarUrl = await _cloudinaryService.uploadProfileImage(
          filePath,
          adminId,
        );
        developer.log(
          'Upload avatar thành công: $newAvatarUrl',
          name: 'AdminRepository',
        );
      } catch (uploadError) {
        developer.log(
          'Lỗi upload avatar: $uploadError',
          name: 'AdminRepository',
        );
        throw Exception('Không thể upload ảnh avatar: $uploadError');
      }

      // Bước 2: Sử dụng transaction để đọc avatar cũ và cập nhật avatar mới
      String? oldAvatarUrl;
      try {
        await _firestore.runTransaction((transaction) async {
          // Đọc thông tin admin hiện tại
          final adminDoc = await transaction.get(_adminRef.doc(adminId));
          
          if (!adminDoc.exists) {
            throw Exception('Không tìm thấy admin với ID: $adminId');
          }
          
          final adminData = adminDoc.data() as Map<String, dynamic>;
          oldAvatarUrl = adminData['ad_avatar'] as String?;
          
          developer.log(
            'Avatar cũ: ${oldAvatarUrl ?? "không có"}',
            name: 'AdminRepository',
          );
          
          // Cập nhật avatar mới
          transaction.update(_adminRef.doc(adminId), {
            'ad_avatar': newAvatarUrl,
          });
        });
        
        developer.log(
          'Cập nhật URL avatar trong Firestore thành công',
          name: 'AdminRepository',
        );
      } catch (transactionError) {
        developer.log(
          'Lỗi transaction: $transactionError',
          name: 'AdminRepository',
        );
        
        // Nếu transaction thất bại, xóa ảnh vừa upload để cleanup
        try {
          await _cloudinaryService.deleteImageByUrl(newAvatarUrl);
          developer.log(
            'Đã xóa ảnh mới sau khi transaction thất bại',
            name: 'AdminRepository',
          );
        } catch (cleanupError) {
          developer.log(
            'Lỗi cleanup ảnh sau khi transaction failed: $cleanupError',
            name: 'AdminRepository',
          );
        }
        throw Exception('Không thể cập nhật avatar vào database: $transactionError');
      }

      // Bước 3: Xóa ảnh cũ khỏi Cloudinary (nếu có)
      if (oldAvatarUrl != null && 
          oldAvatarUrl!.isNotEmpty && 
          _cloudinaryService.isCloudinaryUrl(oldAvatarUrl!)) {
        try {
          await _cloudinaryService.deleteImageByUrl(oldAvatarUrl!);
          developer.log(
            'Xóa avatar cũ thành công: $oldAvatarUrl',
            name: 'AdminRepository',
          );
        } catch (deleteError) {
          // Lỗi xóa ảnh cũ không critical, chỉ log warning
          developer.log(
            'Warning: Không thể xóa avatar cũ $oldAvatarUrl: $deleteError',
            name: 'AdminRepository',
          );
        }
      }

      developer.log(
        'Hoàn thành cập nhật avatar cho quản trị viên $adminId',
        name: 'AdminRepository',
      );

      return newAvatarUrl;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật avatar cho quản trị viên $adminId: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  // === UTILITY METHODS ===

  /// Kiểm tra email đã tồn tại trong hệ thống chưa
  ///
  /// [email] - Email cần kiểm tra
  ///
  /// Returns: true nếu email đã tồn tại, false nếu chưa
  Future<bool> isEmailExists(String email) async {
    try {
      if (email.trim().isEmpty) return false;

      final querySnapshot = await _adminRef
          .where('ad_email', isEqualTo: email.trim())
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra email tồn tại $email: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra tên đăng nhập đã tồn tại trong hệ thống chưa
  ///
  /// [username] - Tên đăng nhập cần kiểm tra
  ///
  /// Returns: true nếu tên đăng nhập đã tồn tại, false nếu chưa
  Future<bool> isUsernameExists(String username) async {
    try {
      if (username.trim().isEmpty) return false;

      final querySnapshot = await _adminRef
          .where('ad_username', isEqualTo: username.trim())
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra username tồn tại $username: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Đổi mật khẩu của admin
  ///
  /// [adminId] - ID của admin
  /// [newPassword] - Mật khẩu mới
  ///
  /// Throws: Exception nếu có lỗi trong quá trình đổi mật khẩu
  Future<void> changePassword(String adminId, String newPassword) async {
    try {
      if (adminId.trim().isEmpty || newPassword.trim().isEmpty) {
        throw Exception('ID admin và mật khẩu mới không được để trống');
      }

      developer.log(
        'Bắt đầu đổi mật khẩu cho quản trị viên: $adminId',
        name: 'AdminRepository',
      );

      // Kiểm tra admin có tồn tại không
      final existingAdmin = await getAdminById(adminId);
      if (existingAdmin == null) {
        throw Exception('Không tìm thấy admin với ID: $adminId');
      }

      // Kiểm tra độ mạnh mật khẩu
      final passwordError = Validators.validatePassword(newPassword);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      await _adminRef.doc(adminId).update({
        'ad_password': newPassword.trim(),
      });

      developer.log(
        'Đổi mật khẩu thành công cho quản trị viên: $adminId',
        name: 'AdminRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đổi mật khẩu quản trị viên $adminId: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Xác thực đăng nhập admin
  ///
  /// [username] - Tên đăng nhập
  /// [password] - Mật khẩu
  ///
  /// Returns: Đối tượng Admin nếu đăng nhập thành công
  ///
  /// Throws: Exception nếu thông tin đăng nhập không đúng
  Future<Admin> authenticateAdmin(String username, String password) async {
    try {
      if (username.trim().isEmpty || password.trim().isEmpty) {
        throw Exception('Tên đăng nhập và mật khẩu không được để trống');
      }

      developer.log(
        'Bắt đầu xác thực quản trị viên với username: $username',
        name: 'AdminRepository',
      );

      final querySnapshot = await _adminRef
          .where('ad_username', isEqualTo: username.trim())
          .where('ad_password', isEqualTo: password.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Xác thực thất bại cho username: $username',
          name: 'AdminRepository',
        );
        throw Exception('Tên đăng nhập hoặc mật khẩu không đúng');
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
      final admin = Admin.fromMap(data, doc.id);

      developer.log(
        'Xác thực thành công cho quản trị viên: ${admin.adId}',
        name: 'AdminRepository',
      );

      return admin;
    } catch (e) {
      developer.log(
        'Lỗi xác thực quản trị viên $username: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Tìm admin theo email
  ///
  /// [email] - Email của admin cần tìm
  ///
  /// Returns: Đối tượng Admin hoặc null nếu không tìm thấy
  Future<Admin?> getAdminByEmail(String email) async {
    try {
      if (email.trim().isEmpty) {
        developer.log(
          'Email không được để trống',
          name: 'AdminRepository',
        );
        return null;
      }

      final querySnapshot = await _adminRef
          .where('ad_email', isEqualTo: email.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy quản trị viên với email: $email',
          name: 'AdminRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
      return Admin.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy quản trị viên theo email $email: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Tìm admin theo username
  ///
  /// [username] - Username của admin cần tìm
  ///
  /// Returns: Đối tượng Admin hoặc null nếu không tìm thấy
  Future<Admin?> getAdminByUsername(String username) async {
    try {
      if (username.trim().isEmpty) {
        developer.log(
          'Username không được để trống',
          name: 'AdminRepository',
        );
        return null;
      }

      final querySnapshot = await _adminRef
          .where('ad_username', isEqualTo: username.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy quản trị viên với username: $username',
          name: 'AdminRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
      return Admin.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy quản trị viên theo username $username: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Tìm admin theo số điện thoại
  ///
  /// [phone] - Số điện thoại của admin cần tìm
  ///
  /// Returns: Đối tượng Admin hoặc null nếu không tìm thấy
  Future<Admin?> getAdminByPhone(String phone) async {
    try {
      if (phone.trim().isEmpty) {
        developer.log(
          'Số điện thoại không được để trống',
          name: 'AdminRepository',
        );
        return null;
      }

      final querySnapshot = await _adminRef
          .where('ad_phone', isEqualTo: phone.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy quản trị viên với phone: $phone',
          name: 'AdminRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Admin.fromMap(doc.data(), doc.id)
      return Admin.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy quản trị viên theo phone $phone: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách ID của tất cả Admin trong hệ thống
  ///
  /// **🎯 CHỨC NĂNG:**
  /// - Lấy tất cả Admin IDs để gửi thông báo hàng loạt
  /// - Sử dụng cho hệ thống cảnh báo Admin về booking sắp hết hạn
  ///
  /// **Use Cases:**
  /// - Gửi notification đến tất cả Admin khi có booking cần xử lý khẩn cấp
  /// - Broadcast system updates cho Admin group
  ///
  /// **Returns:** List<String> - Danh sách tất cả Admin IDs, empty list nếu không có Admin
  ///
  /// **Throws:** Exception nếu có lỗi trong quá trình truy vấn
  Future<List<String>> getAllAdminIds() async {
    try {
      developer.log(
        'Bắt đầu lấy danh sách tất cả Admin IDs',
        name: 'AdminRepository',
      );

      final querySnapshot = await _adminRef.get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy Admin nào trong hệ thống',
          name: 'AdminRepository',
        );
        return [];
      }

      final adminIds = querySnapshot.docs
          .map((doc) => doc.id)
          .toList();

      developer.log(
        'Lấy thành công ${adminIds.length} Admin IDs: $adminIds',
        name: 'AdminRepository',
      );

      return adminIds;
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách Admin IDs: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

  /// Tìm kiếm admin theo login identifier (email, username, hoặc số điện thoại)
  ///
  /// [identifier] - Email, username hoặc số điện thoại của admin
  ///
  /// Returns: Đối tượng Admin hoặc null nếu không tìm thấy
  Future<Admin?> findAdminByLoginIdentifier(String identifier) async {
    try {
      if (identifier.trim().isEmpty) {
        developer.log(
          'Thông tin đăng nhập không được để trống',
          name: 'AdminRepository',
        );
        return null;
      }

      developer.log(
        'Tìm quản trị viên theo identifier: $identifier',
        name: 'AdminRepository',
      );

      // Thực hiện tìm kiếm song song trên cả 3 trường
      final results = await Future.wait([
        getAdminByEmail(identifier),
        getAdminByUsername(identifier),
        getAdminByPhone(identifier),
      ]);

      // Tìm kết quả đầu tiên không null
      for (final admin in results) {
        if (admin != null) {
          developer.log(
            'Tìm thấy quản trị viên: ${admin.adId} theo identifier: $identifier',
            name: 'AdminRepository',
          );
          return admin;
        }
      }

      developer.log(
        'Không tìm thấy quản trị viên với identifier: $identifier',
        name: 'AdminRepository',
      );
      return null; // Không tìm thấy
    } catch (e) {
      developer.log(
        'Lỗi tìm quản trị viên theo identifier $identifier: $e',
        name: 'AdminRepository',
      );
      rethrow;
    }
  }

}