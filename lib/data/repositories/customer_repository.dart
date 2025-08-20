// file: lib/data/repositories/customer_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/utils/enums/user_status.dart';
import '../../core/utils/enums/lock_reason.dart';
import '../../core/utils/validators.dart';

/// Repository quản lý dữ liệu Customer với Firebase Firestore
/// 
/// **Bối cảnh nghiệp vụ:**
/// - Customer là khách hàng sử dụng dịch vụ tour du lịch
/// - Hỗ trợ 3 trạng thái: active (hoạt động), inactive (không hoạt động), locked (bị khóa)
/// - Có thể upload và quản lý avatar thông qua Cloudinary
/// 
/// **Tuân thủ:**
/// - Quy tắc Vàng #2: `Customer.fromMap(doc.data(), doc.id)`
/// - Enhanced Error Handling và logging đầy đủ
/// - Business Rules validation theo BUSINESS_RULES.md
/// - Transaction-based operations để đảm bảo tính toàn vẹn dữ liệu
class CustomerRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final CloudinaryService _cloudinaryService;

  CustomerRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
    required CloudinaryService cloudinaryService,
  }) : _firestore = firestore,
       _idGenerator = idGenerator,
       _cloudinaryService = cloudinaryService;

  /// Collection reference cho Customer
  CollectionReference get _customerRef =>
      _firestore.collection(AppConstants.collectionCustomer);

  // === CORE METHODS ===

  /// Tạo Customer mới với validation và Transaction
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
  /// - [email]: Email của khách hàng (required)
  /// - [password]: Mật khẩu (required)
  /// - [username]: Tên đăng nhập (required)
  /// - [fullname]: Họ tên đầy đủ (required)
  /// - [gender]: Giới tính (true: Nam, false: Nữ)
  /// - [phone]: Số điện thoại (required)
  /// - [dateOfBirth]: Ngày sinh (required theo BUSINESS_RULES.md)
  /// - [nationalId]: Số CCCD (optional theo BUSINESS_RULES.md)
  /// - [avatar]: URL avatar (optional)
  /// 
  /// **Returns:** Customer đã được tạo với ID đầy đủ
  /// 
  /// **Throws:** Exception nếu validation failed hoặc trùng lặp data
  Future<Customer> createCustomer({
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
      developer.log(
        'Bắt đầu tạo khách hàng mới với email: $email',
        name: 'CustomerRepository',
      );

      // Bước 1: Validate input data
      if (email.trim().isEmpty) {
        throw Exception('Email không được để trống');
      }
      if (password.trim().isEmpty) {
        throw Exception('Mật khẩu không được để trống');
      }
      if (username.trim().isEmpty) {
        throw Exception('Tên đăng nhập không được để trống');
      }
      if (fullname.trim().isEmpty) {
        throw Exception('Họ tên không được để trống');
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

      // Validate dateOfBirth (bắt buộc)
      final dobError = Validators.validateDateOfBirth(dateOfBirth);
      if (dobError != null) {
        throw Exception(dobError);
      }

      // Validate nationalId nếu có
      if (nationalId != null && nationalId.isNotEmpty) {
        final cccdError = Validators.validateCCCD(
          cccd: nationalId,
          dateOfBirth: dateOfBirth,
          isRequiredByDefault: false, // CCCD không bắt buộc khi đăng ký
        );
        if (cccdError != null) {
          throw Exception(cccdError);
        }
      }

      final passwordError = Validators.validatePassword(password);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      // Bước 2: Kiểm tra trùng lặp NGOÀI transaction (chấp nhận race condition nhỏ)
      developer.log(
        'Kiểm tra trùng lặp email, username, phone...',
        name: 'CustomerRepository',
      );

      // Kiểm tra song song trên cả 3 collection
      final duplicateChecks = await Future.wait([
        // Check email
        Future.wait([
          _customerRef.where('cus_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionTourGuide).where('guide_email', isEqualTo: email).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check username
        Future.wait([
          _customerRef.where('cus_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionTourGuide).where('guide_username', isEqualTo: username).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check phone
        Future.wait([
          _customerRef.where('cus_phone', isEqualTo: phone).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_phone', isEqualTo: phone).limit(1).get(),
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
        name: 'CustomerRepository',
      );

      // Bước 3: Sử dụng Transaction CHỈ để generate ID và create document
      final result = await _firestore.runTransaction<Customer>((transaction) async {
        // Generate ID với counter
        final customerId = await _idGenerator.generateIdFromCounter(
          counterName: 'customer',
          transaction: transaction,
        );

        developer.log(
          'Tạo ID khách hàng thành công: $customerId',
          name: 'CustomerRepository',
        );

        // Tạo đối tượng Customer mới
        final newCustomer = Customer(
          cusId: customerId,
          cusUsername: username.trim(),
          cusPassword: password.trim(),
          cusFullname: fullname.trim(),
          cusGender: gender,
          cusPhone: phone.trim(),
          cusEmail: email.trim(),
          cusAvatar: avatar?.trim(),
          cusStatus: UserStatus.active,
          cusCreatedAt: DateTime.now(),
          cusUpdatedAt: null,
          cusDateOfBirth: dateOfBirth,
          cusNationalId: nationalId?.trim(),
        );

        // Validate tổng thể
        final validationErrors = newCustomer.validateAll();
        if (validationErrors.isNotEmpty) {
          throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
        }

        // Lưu vào Firestore trong transaction
        final customerDocRef = _customerRef.doc(customerId);
        transaction.set(customerDocRef, newCustomer.toMap());

        developer.log(
          'Tạo khách hàng thành công trong transaction: $customerId',
          name: 'CustomerRepository',
        );

        return newCustomer;
      });

      developer.log(
        'Hoàn thành tạo khách hàng: ${result.cusId}',
        name: 'CustomerRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi tạo khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin khách hàng theo ID
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần lấy
  /// 
  /// **Returns:** Đối tượng Customer hoặc null nếu không tìm thấy
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình truy vấn
  Future<Customer?> getCustomerById(String customerId) async {
    try {
      if (customerId.trim().isEmpty) {
        developer.log(
          'ID khách hàng không được để trống',
          name: 'CustomerRepository',
        );
        return null;
      }

      final docSnapshot = await _customerRef.doc(customerId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy khách hàng với ID: $customerId',
          name: 'CustomerRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Customer.fromMap(doc.data(), doc.id)
      return Customer.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy khách hàng theo ID $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Lấy stream real-time của một khách hàng cụ thể
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần theo dõi
  /// 
  /// **Returns:** Stream<Customer?> - Stream real-time của khách hàng
  /// 
  /// **Use case:** Profile screen tự động cập nhật khi admin thay đổi thông tin
  Stream<Customer?> getCustomerStreamById(String customerId) {
    try {
      if (customerId.trim().isEmpty) {
        developer.log(
          'ID khách hàng không được để trống',
          name: 'CustomerRepository',
        );
        return Stream.value(null);
      }

      return _customerRef
          .doc(customerId)
          .snapshots()
          .map((docSnapshot) {
        if (!docSnapshot.exists) {
          return null;
        }
        final data = docSnapshot.data() as Map<String, dynamic>;
        // Tuân thủ Quy tắc Vàng #2: Customer.fromMap(doc.data(), doc.id)
        return Customer.fromMap(data, docSnapshot.id);
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream khách hàng $customerId: $error',
          name: 'CustomerRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật thông tin khách hàng sử dụng copyWith pattern
  /// 
  /// **Parameters:**
  /// - [customer]: Đối tượng Customer với thông tin đã cập nhật
  /// 
  /// **Business Rules:**
  /// - Kiểm tra customer tồn tại trước khi cập nhật
  /// - Validate email và phone format trước khi cập nhật
  /// - Tự động thêm timestamp cập nhật
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updateCustomer(Customer customer) async {
    try {
      if (customer.cusId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật khách hàng: ${customer.cusId}',
        name: 'CustomerRepository',
      );

      // Kiểm tra khách hàng có tồn tại không
      final existingCustomer = await getCustomerById(customer.cusId);
      if (existingCustomer == null) {
        throw Exception('Không tìm thấy khách hàng với ID: ${customer.cusId}');
      }

      // Validate dữ liệu khách hàng
      final validationErrors = customer.validateAll();
      if (validationErrors.isNotEmpty) {
        throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
      }

      // Validate dateOfBirth nếu có
      if (customer.cusDateOfBirth != null) {
        final dobError = Validators.validateDateOfBirth(customer.cusDateOfBirth!);
        if (dobError != null) {
          throw Exception(dobError);
        }
      }

      // Validate nationalId nếu có
      if (customer.cusNationalId != null && customer.cusNationalId!.isNotEmpty) {
        final cccdError = Validators.validateCCCD(
          cccd: customer.cusNationalId!,
          dateOfBirth: customer.cusDateOfBirth,
          isRequiredByDefault: false, // CCCD không bắt buộc cho Customer
        );
        if (cccdError != null) {
          throw Exception(cccdError);
        }
      }

      // Sử dụng copyWith pattern để thêm timestamp
      final updatedCustomer = customer.copyWith(cusUpdatedAt: DateTime.now());
      
      // Cập nhật lên Firestore
      await _customerRef.doc(customer.cusId).update(updatedCustomer.toMap());

      developer.log(
        'Cập nhật khách hàng thành công: ${customer.cusId}',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật khách hàng ${customer.cusId}: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Upload và cập nhật avatar cho Customer với transaction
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
  /// - [customerId]: ID của customer cần cập nhật avatar
  /// - [filePath]: Đường dẫn file ảnh mới trên thiết bị
  /// 
  /// **Returns:** URL của ảnh avatar mới
  /// 
  /// **Throws:** Exception nếu upload failed hoặc customer không tồn tại
  Future<String> updateAvatar({
    required String customerId,
    required String filePath,
  }) async {
    try {
      if (customerId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }
      if (filePath.trim().isEmpty) {
        throw Exception('Đường dẫn file không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật avatar cho khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      // Bước 1: Upload ảnh mới lên Cloudinary trước
      String newAvatarUrl;
      try {
        newAvatarUrl = await _cloudinaryService.uploadProfileImage(
          filePath,
          customerId,
        );
        developer.log(
          'Upload avatar thành công: $newAvatarUrl',
          name: 'CustomerRepository',
        );
      } catch (uploadError) {
        developer.log(
          'Lỗi upload avatar: $uploadError',
          name: 'CustomerRepository',
        );
        throw Exception('Không thể upload ảnh avatar: $uploadError');
      }

      // Bước 2: Sử dụng transaction để đọc avatar cũ và cập nhật avatar mới
      String? oldAvatarUrl;
      try {
        await _firestore.runTransaction((transaction) async {
          // Đọc thông tin customer hiện tại
          final customerDoc = await transaction.get(_customerRef.doc(customerId));
          
          if (!customerDoc.exists) {
            throw Exception('Không tìm thấy khách hàng với ID: $customerId');
          }
          
          final customerData = customerDoc.data() as Map<String, dynamic>;
          oldAvatarUrl = customerData['cus_avatar'] as String?;
          
          developer.log(
            'Avatar cũ: ${oldAvatarUrl ?? "không có"}',
            name: 'CustomerRepository',
          );
          
          // Cập nhật avatar mới
          transaction.update(_customerRef.doc(customerId), {
            'cus_avatar': newAvatarUrl,
            'cus_updated_at': DateTime.now(),
          });
        });
        
        developer.log(
          'Cập nhật URL avatar trong Firestore thành công',
          name: 'CustomerRepository',
        );
      } catch (transactionError) {
        developer.log(
          'Lỗi transaction: $transactionError',
          name: 'CustomerRepository',
        );
        
        // Nếu transaction thất bại, xóa ảnh vừa upload để cleanup
        try {
          await _cloudinaryService.deleteImageByUrl(newAvatarUrl);
          developer.log(
            'Đã xóa ảnh mới sau khi transaction thất bại',
            name: 'CustomerRepository',
          );
        } catch (cleanupError) {
          developer.log(
            'Lỗi cleanup ảnh sau khi transaction failed: $cleanupError',
            name: 'CustomerRepository',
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
            name: 'CustomerRepository',
          );
        } catch (deleteError) {
          // Lỗi xóa ảnh cũ không critical, chỉ log warning
          developer.log(
            'Warning: Không thể xóa avatar cũ $oldAvatarUrl: $deleteError',
            name: 'CustomerRepository',
          );
        }
      }

      developer.log(
        'Hoàn thành cập nhật avatar cho khách hàng $customerId',
        name: 'CustomerRepository',
      );

      return newAvatarUrl;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật avatar cho khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === ACCOUNT MANAGEMENT METHODS ===

  /// Khóa tài khoản khách hàng với lý do bắt buộc
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần khóa
  /// - [reason]: Enum lý do khóa tài khoản (required)
  /// - [reasonNote]: Ghi chú chi tiết khi chọn LockReason.other (optional)
  /// 
  /// **Business Rules:**
  /// - Nếu reason là LockReason.other thì reasonNote là bắt buộc
  /// - Ngược lại, reasonNote có thể để trống
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình khóa
  Future<void> lockCustomerAccount({
    required String customerId, 
    required LockReason reason,
    String? reasonNote,
  }) async {
    try {
      if (customerId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }

      // Kiểm tra điều kiện: nếu reason là LockReason.other thì reasonNote là bắt buộc
      if (reason == LockReason.other && (reasonNote == null || reasonNote.trim().isEmpty)) {
        throw Exception('Vui lòng nhập lý do chi tiết khi chọn "Lý do khác"');
      }

      // Xác định giá trị để lưu vào database
      final String reasonToStore;
      if (reason == LockReason.other) {
        reasonToStore = reasonNote!.trim();
      } else {
        reasonToStore = reason.value;
      }

      developer.log(
        'Khóa tài khoản khách hàng: $customerId, lý do: $reasonToStore',
        name: 'CustomerRepository',
      );

      await _customerRef.doc(customerId).update({
        'cus_status': UserStatus.locked.value,
        'cus_lock_reason': reasonToStore,
        'cus_updated_at': DateTime.now(),
      });

      developer.log(
        'Khóa tài khoản khách hàng thành công: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi khóa tài khoản khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Mở khóa tài khoản khách hàng (chuyển về active, xóa lý do khóa)
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần mở khóa
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình mở khóa
  Future<void> unlockCustomerAccount(String customerId) async {
    try {
      if (customerId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }

      developer.log(
        'Mở khóa tài khoản khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      await _customerRef.doc(customerId).update({
        'cus_status': UserStatus.active.value,
        'cus_lock_reason': null,
        'cus_updated_at': DateTime.now(),
      });

      developer.log(
        'Mở khóa tài khoản khách hàng thành công: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi mở khóa tài khoản khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Kích hoạt tài khoản khách hàng (từ inactive sang active)
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần kích hoạt
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình kích hoạt
  Future<void> activateCustomerAccount(String customerId) async {
    try {
      if (customerId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }

      developer.log(
        'Kích hoạt tài khoản khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      await _customerRef.doc(customerId).update({
        'cus_status': UserStatus.active.value,
        'cus_updated_at': DateTime.now(),
      });

      developer.log(
        'Kích hoạt tài khoản khách hàng thành công: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi kích hoạt tài khoản khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Chuyển tài khoản sang trạng thái inactive (ngủ đông, chờ kích hoạt...)
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần deactivate
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình deactivate
  Future<void> deactivateCustomerAccount(String customerId) async {
    try {
      if (customerId.trim().isEmpty) {
        throw Exception('ID khách hàng không được để trống');
      }

      developer.log(
        'Deactivate tài khoản khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      await _customerRef.doc(customerId).update({
        'cus_status': UserStatus.inactive.value,
        'cus_updated_at': DateTime.now(),
      });

      developer.log(
        'Deactivate tài khoản khách hàng thành công: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi deactivate tài khoản khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === LISTING AND SEARCH METHODS ===

  /// Lấy danh sách tất cả khách hàng theo real-time
  /// 
  /// **Returns:** Stream<List<Customer>> - Stream real-time của danh sách khách hàng
  /// 
  /// **Business Rule:** Chỉ lấy customer có status khác inactive
  Stream<List<Customer>> getAllCustomers() {
    try {
      return _customerRef
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .orderBy('cus_created_at', descending: true)
          .snapshots()
          .map((querySnapshot) {
        return querySnapshot.docs
            .map((doc) => Customer.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream danh sách khách hàng: $error',
          name: 'CustomerRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream danh sách khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách khách hàng có phân trang
  /// 
  /// **Parameters:**
  /// - [limit]: Số lượng khách hàng mỗi trang (default từ RepositoryConstants)
  /// - [startAfter]: Document snapshot để bắt đầu từ đó (optional)
  /// 
  /// **Returns:** Stream<List<Customer>> - Stream real-time của danh sách khách hàng có phân trang
  Stream<List<Customer>> getAllCustomersPaginated({
    int limit = RepositoryConstants.defaultPageSize,
    DocumentSnapshot? startAfter,
  }) {
    try {
      Query query = _customerRef
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .orderBy('cus_created_at', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      return query.snapshots().map((querySnapshot) {
        return querySnapshot.docs
            .map((doc) =>
                Customer.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream danh sách khách hàng có phân trang: $error',
          name: 'CustomerRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream danh sách khách hàng có phân trang: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Tìm kiếm khách hàng theo từ khóa
  /// 
  /// **Parameters:**
  /// - [keyword]: Từ khóa tìm kiếm (có thể là tên, email, số điện thoại, username)
  /// 
  /// **Returns:** List<Customer> - Danh sách khách hàng phù hợp
  /// 
  /// **Note:** Firestore không hỗ trợ full-text search nên phải lấy tất cả rồi filter
  Future<List<Customer>> searchCustomers(String keyword) async {
    try {
      if (keyword.trim().isEmpty) {
        developer.log(
          'Keyword tìm kiếm trống',
          name: 'CustomerRepository',
        );
        return [];
      }

      developer.log(
        'Tìm kiếm khách hàng với keyword: $keyword',
        name: 'CustomerRepository',
      );

      final keywordLower = keyword.toLowerCase();

      final querySnapshot = await _customerRef
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .get();

      final results = querySnapshot.docs
          .map((doc) => Customer.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .where((customer) =>
              customer.cusFullname.toLowerCase().contains(keywordLower) ||
              customer.cusEmail.toLowerCase().contains(keywordLower) ||
              customer.cusPhone.contains(keyword) ||
              customer.cusUsername.toLowerCase().contains(keywordLower))
          .toList();

      developer.log(
        'Tìm kiếm khách hàng hoàn thành: ${results.length} kết quả',
        name: 'CustomerRepository',
      );

      return results;
    } catch (e) {
      developer.log(
        'Lỗi tìm kiếm khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy danh sách tất cả ID khách hàng đang hoạt động
  /// 
  /// **Use Case:** Để gửi broadcast message cho tất cả khách hàng
  /// 
  /// **Returns:** Danh sách ID của tất cả khách hàng có trạng thái active
  Future<List<String>> getAllCustomerIds() async {
    try {
      developer.log(
        'Bắt đầu lấy danh sách ID tất cả khách hàng hoạt động',
        name: 'CustomerRepository',
      );

      final querySnapshot = await _customerRef
          .where('cus_status', isEqualTo: UserStatus.active.value)
          .get();

      final customerIds = querySnapshot.docs
          .map((doc) => doc.id) // Sử dụng document ID
          .toList();

      developer.log(
        'Lấy thành công ${customerIds.length} ID khách hàng hoạt động',
        name: 'CustomerRepository',
      );

      return customerIds;
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách ID khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra email đã tồn tại trong hệ thống chưa
  /// 
  /// **Parameters:**
  /// - [email]: Email cần kiểm tra
  /// 
  /// **Returns:** true nếu email đã tồn tại, false nếu chưa
  Future<bool> isEmailExists(String email) async {
    try {
      if (email.trim().isEmpty) return false;

      final querySnapshot = await _customerRef
          .where('cus_email', isEqualTo: email.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra email tồn tại $email: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra tên đăng nhập đã tồn tại trong hệ thống chưa
  /// 
  /// **Parameters:**
  /// - [username]: Tên đăng nhập cần kiểm tra
  /// 
  /// **Returns:** true nếu tên đăng nhập đã tồn tại, false nếu chưa
  Future<bool> isUsernameExists(String username) async {
    try {
      if (username.trim().isEmpty) return false;

      final querySnapshot = await _customerRef
          .where('cus_username', isEqualTo: username.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra username tồn tại $username: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra số điện thoại đã tồn tại trong hệ thống chưa
  /// 
  /// **Parameters:**
  /// - [phone]: Số điện thoại cần kiểm tra
  /// 
  /// **Returns:** true nếu số điện thoại đã tồn tại, false nếu chưa
  Future<bool> isPhoneExists(String phone) async {
    try {
      if (phone.trim().isEmpty) return false;

      final querySnapshot = await _customerRef
          .where('cus_phone', isEqualTo: phone.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra phone tồn tại $phone: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Đổi mật khẩu của khách hàng
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng
  /// - [newPassword]: Mật khẩu mới
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình đổi mật khẩu
  Future<void> changePassword(String customerId, String newPassword) async {
    try {
      if (customerId.trim().isEmpty || newPassword.trim().isEmpty) {
        throw Exception('ID khách hàng và mật khẩu mới không được để trống');
      }

      developer.log(
        'Bắt đầu đổi mật khẩu cho khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      // Kiểm tra khách hàng có tồn tại không
      final existingCustomer = await getCustomerById(customerId);
      if (existingCustomer == null) {
        throw Exception('Không tìm thấy khách hàng với ID: $customerId');
      }

      // Kiểm tra độ mạnh mật khẩu
      final passwordError = Validators.validatePassword(newPassword);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      await _customerRef.doc(customerId).update({
        'cus_password': newPassword.trim(),
        'cus_updated_at': DateTime.now(),
      });

      developer.log(
        'Đổi mật khẩu thành công cho khách hàng: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đổi mật khẩu khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Tìm khách hàng theo email
  /// 
  /// **Parameters:**
  /// - [email]: Email của khách hàng cần tìm
  /// 
  /// **Returns:** Đối tượng Customer hoặc null nếu không tìm thấy
  Future<Customer?> getCustomerByEmail(String email) async {
    try {
      if (email.trim().isEmpty) {
        developer.log(
          'Email không được để trống',
          name: 'CustomerRepository',
        );
        return null;
      }

      final querySnapshot = await _customerRef
          .where('cus_email', isEqualTo: email.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy khách hàng với email: $email',
          name: 'CustomerRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Customer.fromMap(doc.data(), doc.id)
      return Customer.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy khách hàng theo email $email: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Tìm khách hàng theo username
  /// 
  /// **Parameters:**
  /// - [username]: Username của khách hàng cần tìm
  /// 
  /// **Returns:** Đối tượng Customer hoặc null nếu không tìm thấy
  Future<Customer?> getCustomerByUsername(String username) async {
    try {
      if (username.trim().isEmpty) {
        developer.log(
          'Username không được để trống',
          name: 'CustomerRepository',
        );
        return null;
      }

      final querySnapshot = await _customerRef
          .where('cus_username', isEqualTo: username.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy khách hàng với username: $username',
          name: 'CustomerRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Customer.fromMap(doc.data(), doc.id)
      return Customer.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy khách hàng theo username $username: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Tìm khách hàng theo số điện thoại
  /// 
  /// **Parameters:**
  /// - [phone]: Số điện thoại của khách hàng cần tìm
  /// 
  /// **Returns:** Đối tượng Customer hoặc null nếu không tìm thấy
  Future<Customer?> getCustomerByPhone(String phone) async {
    try {
      if (phone.trim().isEmpty) {
        developer.log(
          'Số điện thoại không được để trống',
          name: 'CustomerRepository',
        );
        return null;
      }

      final querySnapshot = await _customerRef
          .where('cus_phone', isEqualTo: phone.trim())
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy khách hàng với phone: $phone',
          name: 'CustomerRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Customer.fromMap(doc.data(), doc.id)
      return Customer.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy khách hàng theo phone $phone: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Tìm kiếm khách hàng theo login identifier (email, username, hoặc số điện thoại)
  /// 
  /// **Parameters:**
  /// - [identifier]: Email, username hoặc số điện thoại của khách hàng
  /// 
  /// **Returns:** Đối tượng Customer hoặc null nếu không tìm thấy
  Future<Customer?> findCustomerByLoginIdentifier(String identifier) async {
    try {
      if (identifier.trim().isEmpty) {
        developer.log(
          'Thông tin đăng nhập không được để trống',
          name: 'CustomerRepository',
        );
        return null;
      }

      developer.log(
        'Tìm khách hàng theo identifier: $identifier',
        name: 'CustomerRepository',
      );

      // Thực hiện tìm kiếm song song trên cả 3 trường
      final results = await Future.wait([
        getCustomerByEmail(identifier),
        getCustomerByUsername(identifier),
        getCustomerByPhone(identifier),
      ]);

      // Tìm kết quả đầu tiên không null
      for (final customer in results) {
        if (customer != null) {
          developer.log(
            'Tìm thấy khách hàng: ${customer.cusId} theo identifier: $identifier',
            name: 'CustomerRepository',
          );
          return customer;
        }
      }

      developer.log(
        'Không tìm thấy khách hàng với identifier: $identifier',
        name: 'CustomerRepository',
      );
      return null; // Không tìm thấy
    } catch (e) {
      developer.log(
        'Lỗi tìm khách hàng theo identifier $identifier: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === BATCH OPERATIONS ===

  /// Batch operations cho hiệu suất tốt hơn
  /// 
  /// **Parameters:**
  /// - [customers]: Danh sách khách hàng cần cập nhật
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình cập nhật batch
  Future<void> batchUpdateCustomers(List<Customer> customers) async {
    try {
      if (customers.isEmpty) {
        developer.log(
          'Danh sách khách hàng trống, bỏ qua batch update',
          name: 'CustomerRepository',
        );
        return;
      }

      developer.log(
        'Bắt đầu batch update ${customers.length} khách hàng',
        name: 'CustomerRepository',
      );

      final batch = _firestore.batch();

      for (final customer in customers) {
        final docRef = _customerRef.doc(customer.cusId);
        batch.update(docRef, customer.toMap());
      }

      await batch.commit();

      developer.log(
        'Batch update ${customers.length} khách hàng thành công',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi batch update khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Retry logic cho network errors
  /// 
  /// **Parameters:**
  /// - [operation]: Function cần retry
  /// - [maxRetries]: Số lần retry tối đa (default từ RepositoryConstants)
  /// 
  /// **Returns:** Kết quả của operation
  Future<T> _retryOperation<T>(Future<T> Function() operation,
      {int maxRetries = RepositoryConstants.maxRetries}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        return await operation();
      } catch (e) {
        if (i == maxRetries - 1) rethrow;

        // Check if it's a network error
        if (e.toString().contains('network') ||
            e.toString().contains('timeout') ||
            e.toString().contains('unavailable')) {
          await Future.delayed(
              Duration(seconds: 2 * (i + 1))); // Exponential backoff
          continue;
        } else {
          rethrow; // Non-network errors should not be retried
        }
      }
    }
    throw Exception('Max retries exceeded');
  }

  /// Get customer with retry
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng
  /// 
  /// **Returns:** Customer hoặc null nếu không tìm thấy
  Future<Customer?> getCustomerByIdWithRetry(String customerId) async {
    return await _retryOperation(() => getCustomerById(customerId));
  }

  /// Cập nhật thông tin bổ sung cho Customer (dateOfBirth và nationalId)
  /// 
  /// **🎯 CHỨC NĂNG:**
  /// - Dành cho chức năng cập nhật profile sau khi đăng ký
  /// - Validate nghiêm ngặt dateOfBirth và nationalId
  /// - Sử dụng khi khách hàng lần đầu đặt tour
  /// 
  /// **Business Logic:**
  /// - dateOfBirth: Bắt buộc, phải là ngày hợp lệ trong quá khứ
  /// - nationalId: Không bắt buộc nhưng nếu có phải hợp lệ
  /// - Auto update timestamp
  /// 
  /// **Parameters:**
  /// - [customerId]: ID của khách hàng cần cập nhật
  /// - [dateOfBirth]: Ngày sinh
  /// - [nationalId]: Số CCCD (optional)
  /// 
  /// **Returns:** void
  /// 
  /// **Throws:** Exception nếu validation failed
  Future<void> updateCustomerAdditionalInfo({
    required String customerId,
    required DateTime dateOfBirth,
    String? nationalId,
  }) async {
    try {
      developer.log(
        'Cập nhật thông tin bổ sung cho khách hàng: $customerId',
        name: 'CustomerRepository',
      );

      // Kiểm tra khách hàng tồn tại
      final existingCustomer = await getCustomerById(customerId);
      if (existingCustomer == null) {
        throw Exception('Không tìm thấy khách hàng với ID: $customerId');
      }

      // Validate dateOfBirth
      final dobError = Validators.validateDateOfBirth(dateOfBirth);
      if (dobError != null) {
        throw Exception(dobError);
      }

      // Validate nationalId nếu có
      if (nationalId != null && nationalId.isNotEmpty) {
        final cccdError = Validators.validateCCCD(
          cccd: nationalId,
          dateOfBirth: dateOfBirth,
          isRequiredByDefault: false,
        );
        if (cccdError != null) {
          throw Exception(cccdError);
        }
      }

      // Chuẩn bị data update
      final updateData = {
        'cus_date_of_birth': dateOfBirth,
        'cus_national_id': nationalId?.trim(),
        'cus_updated_at': FieldValue.serverTimestamp(),
      };

      // Cập nhật lên Firestore
      await _customerRef.doc(customerId).update(updateData);

      developer.log(
        'Cập nhật thông tin bổ sung thành công cho khách hàng: $customerId',
        name: 'CustomerRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật thông tin bổ sung cho khách hàng $customerId: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === STATISTICS METHODS ===

  /// Đếm tổng số khách hàng đang hoạt động trong hệ thống
  /// 
  /// **🎯 CHỨC NĂNG:**
  /// - Dành cho Admin Dashboard thống kê tổng quan
  /// - Chỉ đếm customer có status khác `inactive`
  /// - Hiệu năng cao với query tối ưu
  /// 
  /// **Business Logic:**
  /// - Đếm customer với status `active` và `locked`
  /// - Không tính customer đã bị `inactive` (soft delete)
  /// - Kết quả real-time từ Firestore
  /// 
  /// **Returns:** int - Tổng số khách hàng đang hoạt động
  /// 
  /// **Throws:** Exception nếu có lỗi query
  Future<int> getTotalCount() async {
    try {
      developer.log(
        'Bắt đầu đếm tổng số khách hàng hoạt động',
        name: 'CustomerRepository',
      );

      final querySnapshot = await _customerRef
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm tổng số khách hàng hoàn thành: $count customers',
        name: 'CustomerRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm tổng số khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  // === USER STATISTICS METHODS ===

  /// Đếm số khách hàng theo trạng thái cụ thể
  /// 
  /// **@param status**: Trạng thái cần đếm (active, inactive, locked)
  /// **@returns**: Số lượng khách hàng có trạng thái đó
  /// **@throws**: Exception nếu có lỗi query
  Future<int> getCountByStatus(UserStatus status) async {
    try {
      developer.log(
        'Bắt đầu đếm khách hàng theo trạng thái: ${status.value}',
        name: 'CustomerRepository',
      );

      final querySnapshot = await _customerRef
          .where('cus_status', isEqualTo: status.value)
          .count()
          .get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm khách hàng trạng thái ${status.value}: $count customers',
        name: 'CustomerRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm khách hàng theo trạng thái ${status.value}: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Đếm khách hàng mới trong tháng hiện tại
  /// 
  /// **@returns**: Số lượng khách hàng tạo trong tháng này
  /// **@throws**: Exception nếu có lỗi query
  Future<int> getNewUsersThisMonth() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      developer.log(
        'Đếm khách hàng mới từ ${startOfMonth.toIso8601String()} đến ${endOfMonth.toIso8601String()}',
        name: 'CustomerRepository',
      );

      final querySnapshot = await _customerRef
          .where('cus_created_at', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('cus_created_at', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .count()
          .get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Khách hàng mới tháng này: $count customers',
        name: 'CustomerRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm khách hàng mới tháng này: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Lấy thống kê giới tính khách hàng
  /// 
  /// **@returns**: Map với key là giới tính, value là số lượng
  /// **@throws**: Exception nếu có lỗi query
  Future<Map<String, int>> getGenderStatistics() async {
    try {
      developer.log(
        'Bắt đầu thống kê giới tính khách hàng',
        name: 'CustomerRepository',
      );

      // Đếm nam (cus_gender = true)
      final maleQuery = await _customerRef
          .where('cus_gender', isEqualTo: true)
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      // Đếm nữ (cus_gender = false) 
      final femaleQuery = await _customerRef
          .where('cus_gender', isEqualTo: false)
          .where('cus_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      final maleCount = maleQuery.count ?? 0;
      final femaleCount = femaleQuery.count ?? 0;

      final result = {
        'Nam': maleCount,
        'Nữ': femaleCount,
      };

      developer.log(
        'Thống kê giới tính: Nam=$maleCount, Nữ=$femaleCount',
        name: 'CustomerRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi thống kê giới tính khách hàng: $e',
        name: 'CustomerRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách top khách hàng (theo số booking)
  /// 
  /// **@param limit**: Số lượng khách hàng top cần lấy
  /// **@returns**: List map chứa thông tin khách hàng và số booking
  /// **@throws**: Exception nếu có lỗi query
  Future<List<Map<String, dynamic>>> getTopCustomers({int limit = 10}) async {
    try {
      developer.log(
        'Lấy top $limit khách hàng có nhiều booking nhất (aggregate từ Booking)',
        name: 'CustomerRepository',
      );

      // Bước 1: Lấy tất cả active customers
      final customersSnapshot = await _customerRef
          .where('cus_status', isEqualTo: UserStatus.active.value)
          .get();

      if (customersSnapshot.docs.isEmpty) {
        developer.log(
          'Không có customer nào active',
          name: 'CustomerRepository',
        );
        return [];
      }

      // Bước 2: Lấy bookings đã đặt cọc hoặc thanh toán đủ (consistent với revenue logic)
      final depositPaidSnapshot = await _firestore
          .collection('Booking')
          .where('payment_status', isEqualTo: 'deposit_paid') // PaymentStatus.deposit_paid.value
          .get();
          
      final fullyPaidSnapshot = await _firestore
          .collection('Booking') 
          .where('payment_status', isEqualTo: 'fully_paid') // PaymentStatus.fully_paid.value
          .get();

      // Kết hợp 2 lists
      final List<QueryDocumentSnapshot<Map<String, dynamic>>> allValidBookings = [
        ...depositPaidSnapshot.docs,
        ...fullyPaidSnapshot.docs,
      ];

      developer.log(
        'Tìm thấy ${allValidBookings.length} valid bookings (deposit_paid: ${depositPaidSnapshot.docs.length}, fully_paid: ${fullyPaidSnapshot.docs.length})',
        name: 'CustomerRepository',
      );

      // Map để tính toán stats cho mỗi customer
      final Map<String, Map<String, dynamic>> customerStats = {};

      // Khởi tạo stats cho tất cả active customers
      for (final customerDoc in customersSnapshot.docs) {
        final customerData = customerDoc.data() as Map<String, dynamic>;
        customerStats[customerDoc.id] = {
          'customerId': customerDoc.id,
          'customerName': customerData['cus_fullname'] ?? 'Không rõ',
          'bookingCount': 0,
          'totalSpent': 0.0,
        };
      }

      // Tính toán stats từ valid bookings (chỉ đã đặt cọc hoặc thanh toán đủ)
      for (final bookingDoc in allValidBookings) {
        final bookingData = bookingDoc.data() as Map<String, dynamic>;
        final customerId = bookingData['cus_id'] as String?; // FIX: đúng field name
        final totalAmount = (bookingData['final_total_amount'] as num?)?.toDouble() ?? 0.0;
        
        developer.log(
          'Booking ${bookingDoc.id}: cus_id=$customerId, final_total_amount=$totalAmount',
          name: 'CustomerRepository',
        );
        
        if (customerId != null && customerStats.containsKey(customerId)) {
          // Tăng số lượng booking
          customerStats[customerId]!['bookingCount'] = 
              (customerStats[customerId]!['bookingCount'] as int) + 1;
          
          // Cộng tổng tiền đã chi tiêu
          customerStats[customerId]!['totalSpent'] = 
              (customerStats[customerId]!['totalSpent'] as double) + totalAmount;
              
          developer.log(
            'Updated customer $customerId: bookings=${customerStats[customerId]!['bookingCount']}, spent=${customerStats[customerId]!['totalSpent']}',
            name: 'CustomerRepository',
          );
        } else {
          developer.log(
            'Customer $customerId not found in active customers or customerId is null',
            name: 'CustomerRepository',
          );
        }
      }

      // Bước 3: Filter chỉ lấy customers có ít nhất 1 booking
      final activeCustomers = customerStats.values
          .where((customer) => (customer['bookingCount'] as int) > 0)
          .toList();

      // Nếu không có ai có booking, trả về empty list
      if (activeCustomers.isEmpty) {
        developer.log(
          'Không có customer nào có booking',
          name: 'CustomerRepository',
        );
        return [];
      }

      // Sắp xếp theo booking count (descending), nếu bằng nhau thì theo totalSpent
      activeCustomers.sort((a, b) {
        final bookingCompare = (b['bookingCount'] as int).compareTo(a['bookingCount'] as int);
        if (bookingCompare != 0) return bookingCompare;
        
        // Nếu booking count bằng nhau, sort theo totalSpent
        return (b['totalSpent'] as double).compareTo(a['totalSpent'] as double);
      });
      
      final result = activeCustomers.take(limit).toList();

      developer.log(
        'Lấy top customers thành công: ${result.length} customers từ tổng ${customerStats.length} active customers',
        name: 'CustomerRepository',
      );

      // Log chi tiết top customers để debug
      for (int i = 0; i < result.length && i < 3; i++) {
        final customer = result[i];
        developer.log(
          'Top ${i + 1}: ${customer['customerName']} - ${customer['bookingCount']} bookings - ${customer['totalSpent']} VNĐ',
          name: 'CustomerRepository',
        );
      }

      return result;
    } catch (e) {
      developer.log(
        'Lỗi lấy top customers: $e',
        name: 'CustomerRepository',
      );
      return []; // Return empty list instead of rethrowing for statistics
    }
  }

}