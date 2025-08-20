// file: lib/data/repositories/tour_guide_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/tour_guide_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/utils/enums/user_status.dart';
import '../../core/utils/enums/lock_reason.dart';
import '../../core/utils/validators.dart';

/// Repository quản lý dữ liệu TourGuide với Firebase Firestore
/// 
/// **Bối cảnh nghiệp vụ:**
/// - TourGuide là hướng dẫn viên du lịch chuyên nghiệp
/// - Yêu cầu kiểm tra nghiêm ngặt về tuổi tối thiểu (18+), CCCD và ngày vào làm
/// - Hỗ trợ 3 trạng thái: active (hoạt động), inactive (không hoạt động), locked (bị khóa)
/// - Có thể upload và quản lý avatar thông qua Cloudinary
/// 
/// **Tuân thủ:**
/// - Quy tắc Vàng #2: `TourGuide.fromMap(doc.data(), doc.id)`
/// - Enhanced Error Handling và logging đầy đủ
/// - Business Rules validation theo BUSINESS_RULES.md
/// - Transaction-based operations để đảm bảo tính toàn vẹn dữ liệu
class TourGuideRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final CloudinaryService _cloudinaryService;

  TourGuideRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
    required CloudinaryService cloudinaryService,
  }) : _firestore = firestore,
       _idGenerator = idGenerator,
       _cloudinaryService = cloudinaryService;

  /// Collection reference cho TourGuide
  CollectionReference get _tourGuideRef =>
      _firestore.collection(AppConstants.collectionTourGuide);

  // === CORE METHODS ===

  /// Tạo TourGuide mới với validation và Transaction
  /// 
  /// **🎯 PATTERN MỚI - AN TOÀN HƠN:**
  /// - Bước 1 (Ngoài Transaction): Kiểm tra trùng lặp với queries độc lập
  /// - Bước 2 (Trong Transaction): Chỉ generate ID và create document
  /// - Giảm thiểu phạm vi transaction, tránh deadlock
  /// - Validation nghiêm ngặt về tuổi (18+), CCCD và ngày vào làm
  /// 
  /// **Business Logic:**
  /// 1. **Validation**: Kiểm tra dữ liệu đầu vào và format
  /// 2. **Age & Date Validation**: Kiểm tra tuổi tối thiểu và ngày vào làm
  /// 3. **Duplicate Check**: Query kiểm tra trùng lặp ngoài transaction
  /// 4. **Transaction**: Chỉ để generate ID và create document
  /// 
  /// **Parameters:**
  /// - [username]: Tên đăng nhập (required)
  /// - [password]: Mật khẩu (required)
  /// - [fullname]: Họ tên đầy đủ (required)
  /// - [gender]: Giới tính (true: Nam, false: Nữ)
  /// - [dateOfBirth]: Ngày sinh (required, phải đủ 18 tuổi)
  /// - [nationalId]: Số CCCD (required)
  /// - [phone]: Số điện thoại (required)
  /// - [email]: Email (required)
  /// - [hireDate]: Ngày vào làm (required)
  /// - [avatar]: URL avatar (optional)
  /// - [address]: Địa chỉ (required)
  /// 
  /// **Returns:** TourGuide đã được tạo với ID đầy đủ
  /// 
  /// **Throws:** Exception nếu validation failed hoặc trùng lặp data
  Future<TourGuide> createTourGuide({
    required String username,
    required String password,
    required String fullname,
    required bool gender,
    required DateTime dateOfBirth,
    required String nationalId,
    required String phone,
    required String email,
    required DateTime hireDate,
    String? avatar,
    required String address,
  }) async {
    try {
      developer.log(
        'Bắt đầu tạo hướng dẫn viên mới với email: $email',
        name: 'TourGuideRepository',
      );

      // Bước 1: Validate input data
      if (username.trim().isEmpty) {
        throw Exception('Tên đăng nhập không được để trống');
      }
      if (password.trim().isEmpty) {
        throw Exception('Mật khẩu không được để trống');
      }
      if (fullname.trim().isEmpty) {
        throw Exception('Họ tên không được để trống');
      }
      if (nationalId.trim().isEmpty) {
        throw Exception('Số CCCD không được để trống');
      }
      if (phone.trim().isEmpty) {
        throw Exception('Số điện thoại không được để trống');
      }
      if (email.trim().isEmpty) {
        throw Exception('Email không được để trống');
      }
      if (address.trim().isEmpty) {
        throw Exception('Địa chỉ không được để trống');
      }

      // Validate email, phone, password format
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

      // Bước 2: Validate tuổi và ngày vào làm
      final dobError = Validators.validateDateOfBirth(dateOfBirth, minAge: 18);
      if (dobError != null) {
        throw Exception(dobError);
      }

      final hireDateError = Validators.validateHireDate(
        dob: dateOfBirth,
        hireDate: hireDate,
      );
      if (hireDateError != null) {
        throw Exception(hireDateError);
      }

      final cccdError = Validators.validateCCCD(
        cccd: nationalId,
        dateOfBirth: dateOfBirth,
        isRequiredByDefault: true,
      );
      if (cccdError != null) {
        throw Exception(cccdError);
      }

      // Bước 3: Kiểm tra trùng lặp NGOÀI transaction (chấp nhận race condition nhỏ)
      developer.log(
        'Kiểm tra trùng lặp email, username, phone, CCCD...',
        name: 'TourGuideRepository',
      );

      // Kiểm tra song song trên cả 3 collection cho email, username, phone
      final duplicateChecks = await Future.wait([
        // Check email
        Future.wait([
          _tourGuideRef.where('tour_guide_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_email', isEqualTo: email).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_email', isEqualTo: email).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check username
        Future.wait([
          _tourGuideRef.where('tour_guide_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_username', isEqualTo: username).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_username', isEqualTo: username).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check phone
        Future.wait([
          _tourGuideRef.where('tour_guide_phone', isEqualTo: phone).limit(1).get(),
          _firestore.collection(AppConstants.collectionAdmin).where('ad_phone', isEqualTo: phone).limit(1).get(),
          _firestore.collection(AppConstants.collectionCustomer).where('cus_phone', isEqualTo: phone).limit(1).get(),
        ]).then((results) => results.any((snapshot) => snapshot.docs.isNotEmpty)),
        
        // Check nationalId (chỉ trong TourGuide collection)
        _tourGuideRef.where('tour_guide_national_id', isEqualTo: nationalId).limit(1).get().then((snapshot) => snapshot.docs.isNotEmpty),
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
      if (duplicateChecks[3]) {
        throw Exception('Số CCCD $nationalId đã được sử dụng');
      }

      developer.log(
        'Kiểm tra trùng lặp hoàn tất, không có trùng lặp',
        name: 'TourGuideRepository',
      );

      // Bước 4: Sử dụng Transaction CHỈ để generate ID và create document
      final result = await _firestore.runTransaction<TourGuide>((transaction) async {
        // Generate ID với counter
        final guideId = await _idGenerator.generateIdFromCounter(
          counterName: 'tour_guide',
          transaction: transaction,
        );

        developer.log(
          'Tạo ID hướng dẫn viên thành công: $guideId',
          name: 'TourGuideRepository',
        );

        // Tạo đối tượng TourGuide mới
        final newTourGuide = TourGuide(
          tgId: guideId,
          tgUsername: username.trim(),
          tgPassword: password.trim(),
          tgFullname: fullname.trim(),
          tgGender: gender,
          tgDateOfBirth: dateOfBirth,
          tgNationalId: nationalId.trim(),
          tgPhone: phone.trim(),
          tgEmail: email.trim(),
          tgHireDate: hireDate,
          tgAvatar: avatar?.trim(),
          tgAddress: address.trim(),
          tgStatus: UserStatus.active,
          tgLockReason: null,
          tgCreatedAt: DateTime.now(),
          tgUpdatedAt: null,
        );

        // Validate tổng thể
        final validationErrors = newTourGuide.validateAll();
        if (validationErrors.isNotEmpty) {
          throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
        }

        // Lưu vào Firestore trong transaction
        final tourGuideDocRef = _tourGuideRef.doc(guideId);
        transaction.set(tourGuideDocRef, newTourGuide.toMap());

        developer.log(
          'Tạo hướng dẫn viên thành công trong transaction: $guideId',
          name: 'TourGuideRepository',
        );

        return newTourGuide;
      });

      developer.log(
        'Hoàn thành tạo hướng dẫn viên: ${result.tgId}',
        name: 'TourGuideRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi tạo hướng dẫn viên: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin hướng dẫn viên theo ID
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần lấy
  /// 
  /// **Returns:** Đối tượng TourGuide hoặc null nếu không tìm thấy
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình truy vấn
  Future<TourGuide?> getTourGuideById(String guideId) async {
    try {
      if (guideId.trim().isEmpty) {
        developer.log(
          'ID hướng dẫn viên không được để trống',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final docSnapshot = await _tourGuideRef.doc(guideId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy hướng dẫn viên với ID: $guideId',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: TourGuide.fromMap(doc.data(), doc.id)
      return TourGuide.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy hướng dẫn viên theo ID $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Lấy stream real-time của một hướng dẫn viên cụ thể
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần theo dõi
  /// 
  /// **Returns:** Stream<TourGuide?> - Stream real-time của hướng dẫn viên
  /// 
  /// **Use case:** Profile screen tự động cập nhật khi admin thay đổi thông tin
  Stream<TourGuide?> getTourGuideStreamById(String guideId) {
    try {
      if (guideId.trim().isEmpty) {
        developer.log(
          'ID hướng dẫn viên không được để trống',
          name: 'TourGuideRepository',
        );
        return Stream.value(null);
      }

      return _tourGuideRef
          .doc(guideId)
          .snapshots()
          .map((docSnapshot) {
        if (!docSnapshot.exists || docSnapshot.data() == null) {
          developer.log(
            'Document hướng dẫn viên $guideId không tồn tại',
            name: 'TourGuideRepository',
          );
          return null;
        }

        final data = docSnapshot.data() as Map<String, dynamic>;
        // Tuân thủ Quy tắc Vàng #2: TourGuide.fromMap(doc.data(), doc.id)
        return TourGuide.fromMap(data, docSnapshot.id);
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream hướng dẫn viên $guideId: $error',
          name: 'TourGuideRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật thông tin hướng dẫn viên sử dụng copyWith pattern
  /// 
  /// **Parameters:**
  /// - [guide]: Đối tượng TourGuide với thông tin đã cập nhật
  /// 
  /// **Business Rules:**
  /// - Kiểm tra tour guide tồn tại trước khi cập nhật
  /// - Validate email, phone, CCCD và ngày sinh trước khi cập nhật
  /// - Tự động thêm timestamp cập nhật
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updateTourGuide(TourGuide guide) async {
    try {
      if (guide.tgId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật hướng dẫn viên: ${guide.tgId}',
        name: 'TourGuideRepository',
      );

      // Kiểm tra tour guide có tồn tại không
      final existingGuide = await getTourGuideById(guide.tgId);
      if (existingGuide == null) {
        throw Exception('Không tìm thấy hướng dẫn viên với ID: ${guide.tgId}');
      }

      // Validate dữ liệu tour guide
      final validationErrors = guide.validateAll();
      if (validationErrors.isNotEmpty) {
        throw Exception('Lỗi validation: ${validationErrors.join(', ')}');
      }

      // Sử dụng copyWith pattern để thêm timestamp
      final updatedGuide = guide.copyWith(tgUpdatedAt: DateTime.now());
      
      // Cập nhật lên Firestore
      await _tourGuideRef.doc(guide.tgId).update(updatedGuide.toMap());

      developer.log(
        'Cập nhật hướng dẫn viên thành công: ${guide.tgId}',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật hướng dẫn viên ${guide.tgId}: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Upload và cập nhật avatar cho TourGuide với transaction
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
  /// - [guideId]: ID của tour guide cần cập nhật avatar
  /// - [filePath]: Đường dẫn file ảnh mới trên thiết bị
  /// 
  /// **Returns:** URL của ảnh avatar mới
  /// 
  /// **Throws:** Exception nếu upload failed hoặc tour guide không tồn tại
  Future<String> updateAvatar({
    required String guideId,
    required String filePath,
  }) async {
    try {
      if (guideId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
      }
      if (filePath.trim().isEmpty) {
        throw Exception('Đường dẫn file không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật avatar cho hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );

      // Bước 1: Upload ảnh mới lên Cloudinary trước
      String newAvatarUrl;
      try {
        newAvatarUrl = await _cloudinaryService.uploadProfileImage(
          filePath,
          guideId,
        );
        developer.log(
          'Upload avatar thành công: $newAvatarUrl',
          name: 'TourGuideRepository',
        );
      } catch (uploadError) {
        developer.log(
          'Lỗi upload avatar: $uploadError',
          name: 'TourGuideRepository',
        );
        throw Exception('Không thể upload ảnh avatar: $uploadError');
      }

      // Bước 2: Sử dụng transaction để đọc avatar cũ và cập nhật avatar mới
      String? oldAvatarUrl;
      try {
        await _firestore.runTransaction((transaction) async {
          // Đọc thông tin tour guide hiện tại
          final guideDoc = await transaction.get(_tourGuideRef.doc(guideId));
          
          if (!guideDoc.exists) {
            throw Exception('Không tìm thấy hướng dẫn viên với ID: $guideId');
          }
          
          final guideData = guideDoc.data() as Map<String, dynamic>;
          oldAvatarUrl = guideData['tour_guide_avatar'] as String?;
          
          developer.log(
            'Avatar cũ: ${oldAvatarUrl ?? "không có"}',
            name: 'TourGuideRepository',
          );
          
          // Cập nhật avatar mới
          transaction.update(_tourGuideRef.doc(guideId), {
            'tour_guide_avatar': newAvatarUrl,
            'tour_guide_updated_at': DateTime.now(),
          });
        });
        
        developer.log(
          'Cập nhật URL avatar trong Firestore thành công',
          name: 'TourGuideRepository',
        );
      } catch (transactionError) {
        developer.log(
          'Lỗi transaction: $transactionError',
          name: 'TourGuideRepository',
        );
        
        // Nếu transaction thất bại, xóa ảnh vừa upload để cleanup
        try {
          await _cloudinaryService.deleteImageByUrl(newAvatarUrl);
          developer.log(
            'Đã xóa ảnh mới sau khi transaction thất bại',
            name: 'TourGuideRepository',
          );
        } catch (cleanupError) {
          developer.log(
            'Lỗi cleanup ảnh sau khi transaction failed: $cleanupError',
            name: 'TourGuideRepository',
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
            name: 'TourGuideRepository',
          );
        } catch (deleteError) {
          // Lỗi xóa ảnh cũ không critical, chỉ log warning
          developer.log(
            'Warning: Không thể xóa avatar cũ $oldAvatarUrl: $deleteError',
            name: 'TourGuideRepository',
          );
        }
      }

      developer.log(
        'Hoàn thành cập nhật avatar cho hướng dẫn viên $guideId',
        name: 'TourGuideRepository',
      );

      return newAvatarUrl;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật avatar cho hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  // === ACCOUNT MANAGEMENT METHODS ===
  ///
  /// **GIẢI THÍCH VỀ LOGIC QUẢN LÝ TÀI KHOẢN:**
  ///
  /// Hệ thống này phân biệt rõ ràng giữa hai hành động "Khóa" (Lock) và "Vô hiệu hóa" (Deactivate):
  ///
  /// 1.  **`lockTourGuideAccount()` (Hành động TRỪNG PHẠT):**
  ///     - **Ý ĐỊNH:** Tạm thời đình chỉ tài khoản do vi phạm quy định.
  ///     - **AI THỰC HIỆN:** Chỉ Admin.
  ///     - **HỆ QUẢ:** Chuyển `status` thành `locked` và BẮT BUỘC phải có `lock_reason`.
  ///     - **HÀNH ĐỘNG NGƯỢC LẠI:** `unlockTourGuideAccount()`.
  ///
  /// 2.  **`deactivateTourGuideAccount()` (Hành động HÀNH CHÍNH):**
  ///     - **Ý ĐỊNH:** Quản lý các tài khoản không còn hoạt động (ví dụ: HDV nghỉ việc, tài khoản ngủ đông).
  ///     - **AI THỰC HIỆN:** Admin hoặc hệ thống tự động.
  ///     - **HỆ QUẢ:** Chuyển `status` thành `inactive`. Trường `lock_reason` sẽ là `null`.
  ///     - **HÀNH ĐỘNG NGƯỢC LẠI:** `activateTourGuideAccount()`.
  ///

  /// Khóa tài khoản hướng dẫn viên với lý do bắt buộc
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần khóa
  /// - [reason]: Enum lý do khóa tài khoản (required)
  /// - [reasonNote]: Ghi chú chi tiết khi chọn LockReason.other (optional)
  /// 
  /// **Business Rules:**
  /// - Nếu reason là LockReason.other thì reasonNote là bắt buộc
  /// - Ngược lại, reasonNote có thể để trống
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình khóa
  Future<void> lockTourGuideAccount({
    required String guideId, 
    required LockReason reason,
    String? reasonNote,
  }) async {
    try {
      if (guideId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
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
        'Khóa tài khoản hướng dẫn viên: $guideId, lý do: $reasonToStore',
        name: 'TourGuideRepository',
      );

      await _tourGuideRef.doc(guideId).update({
        'tour_guide_status': UserStatus.locked.value,
        'tour_guide_lock_reason': reasonToStore,
        'tour_guide_updated_at': DateTime.now(),
      });

      developer.log(
        'Khóa tài khoản hướng dẫn viên thành công: $guideId',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi khóa tài khoản hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Mở khóa tài khoản hướng dẫn viên (chuyển về active, xóa lý do khóa)
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần mở khóa
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình mở khóa
  Future<void> unlockTourGuideAccount(String guideId) async {
    try {
      if (guideId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
      }

      developer.log(
        'Mở khóa tài khoản hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );

      await _tourGuideRef.doc(guideId).update({
        'tour_guide_status': UserStatus.active.value,
        'tour_guide_lock_reason': null,
        'tour_guide_updated_at': DateTime.now(),
      });

      developer.log(
        'Mở khóa tài khoản hướng dẫn viên thành công: $guideId',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi mở khóa tài khoản hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Kích hoạt tài khoản hướng dẫn viên (từ inactive sang active)
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần kích hoạt
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình kích hoạt
  Future<void> activateTourGuideAccount(String guideId) async {
    try {
      if (guideId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
      }

      developer.log(
        'Kích hoạt tài khoản hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );

      await _tourGuideRef.doc(guideId).update({
        'tour_guide_status': UserStatus.active.value,
        'tour_guide_updated_at': DateTime.now(),
      });

      developer.log(
        'Kích hoạt tài khoản hướng dẫn viên thành công: $guideId',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi kích hoạt tài khoản hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Chuyển tài khoản sang trạng thái inactive (ngủ đông, chờ kích hoạt...)
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên cần deactivate
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình deactivate
  Future<void> deactivateTourGuideAccount(String guideId) async {
    try {
      if (guideId.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên không được để trống');
      }

      developer.log(
        'Deactivate tài khoản hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );

      await _tourGuideRef.doc(guideId).update({
        'tour_guide_status': UserStatus.inactive.value,
        'tour_guide_updated_at': DateTime.now(),
      });

      developer.log(
        'Deactivate tài khoản hướng dẫn viên thành công: $guideId',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi deactivate tài khoản hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  // === LISTING AND SEARCH METHODS ===

  /// Lấy danh sách tất cả hướng dẫn viên theo real-time
  /// 
  /// **Returns:** Stream<List<TourGuide>> - Stream real-time của danh sách hướng dẫn viên
  /// 
  /// **Business Rule:** Chỉ lấy tour guide có status khác inactive
  Stream<List<TourGuide>> getAllTourGuides() {
    try {
      return _tourGuideRef
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .orderBy('tour_guide_created_at', descending: true)
          .snapshots()
          .map((querySnapshot) {
        return querySnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return TourGuide.fromMap(data, doc.id);
        }).toList();
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream danh sách hướng dẫn viên: $error',
          name: 'TourGuideRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream danh sách hướng dẫn viên: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách hướng dẫn viên có phân trang
  /// 
  /// **Parameters:**
  /// - [limit]: Số lượng hướng dẫn viên mỗi trang (default từ RepositoryConstants)
  /// - [startAfter]: Document snapshot để bắt đầu từ đó (optional)
  /// 
  /// **Returns:** Stream<List<TourGuide>> - Stream real-time của danh sách hướng dẫn viên có phân trang
  Stream<List<TourGuide>> getAllTourGuidesPaginated({
    int limit = RepositoryConstants.defaultPageSize,
    DocumentSnapshot? startAfter,
  }) {
    try {
      Query query = _tourGuideRef
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .orderBy('tour_guide_created_at', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      return query.snapshots().map((querySnapshot) {
        return querySnapshot.docs
            .map((doc) =>
                TourGuide.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
      }).handleError((error) {
        developer.log(
          'Lỗi trong stream danh sách hướng dẫn viên có phân trang: $error',
          name: 'TourGuideRepository',
        );
        throw error;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream danh sách hướng dẫn viên có phân trang: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Tìm kiếm hướng dẫn viên theo từ khóa
  /// 
  /// **Parameters:**
  /// - [keyword]: Từ khóa tìm kiếm (có thể là tên, email, số điện thoại, username)
  /// 
  /// **Returns:** List<TourGuide> - Danh sách hướng dẫn viên phù hợp
  /// 
  /// **Note:** Firestore không hỗ trợ full-text search nên phải lấy tất cả rồi filter
  Future<List<TourGuide>> searchTourGuides(String keyword) async {
    try {
      if (keyword.trim().isEmpty) {
        developer.log(
          'Keyword tìm kiếm trống',
          name: 'TourGuideRepository',
        );
        return [];
      }

      developer.log(
        'Tìm kiếm hướng dẫn viên với keyword: $keyword',
        name: 'TourGuideRepository',
      );

      final keywordLower = keyword.toLowerCase();

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .get();

      final results = querySnapshot.docs
          .map((doc) => TourGuide.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .where((guide) =>
              guide.tgFullname.toLowerCase().contains(keywordLower) ||
              guide.tgEmail.toLowerCase().contains(keywordLower) ||
              guide.tgPhone.contains(keyword) ||
              guide.tgUsername.toLowerCase().contains(keywordLower))
          .toList();

      developer.log(
        'Tìm kiếm hướng dẫn viên hoàn thành: ${results.length} kết quả',
        name: 'TourGuideRepository',
      );

      return results;
    } catch (e) {
      developer.log(
        'Lỗi tìm kiếm hướng dẫn viên: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy danh sách tất cả ID hướng dẫn viên đang hoạt động
  /// 
  /// **Use Case:** Để gửi broadcast message cho tất cả hướng dẫn viên
  /// 
  /// **Returns:** Danh sách ID của tất cả hướng dẫn viên có trạng thái active
  Future<List<String>> getAllTourGuideIds() async {
    try {
      developer.log(
        'Bắt đầu lấy danh sách ID tất cả hướng dẫn viên hoạt động',
        name: 'TourGuideRepository',
      );

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_status', isEqualTo: UserStatus.active.value)
          .get();

      final tourGuideIds = querySnapshot.docs
          .map((doc) => doc.id) // Sử dụng document ID
          .toList();

      developer.log(
        'Lấy thành công ${tourGuideIds.length} ID hướng dẫn viên hoạt động',
        name: 'TourGuideRepository',
      );

      return tourGuideIds;
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách ID hướng dẫn viên: $e',
        name: 'TourGuideRepository',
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

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_email', isEqualTo: email.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra email tồn tại $email: $e',
        name: 'TourGuideRepository',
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

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_username', isEqualTo: username.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra username tồn tại $username: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra số CCCD đã tồn tại trong hệ thống chưa
  /// 
  /// **Parameters:**
  /// - [nationalId]: Số CCCD cần kiểm tra
  /// 
  /// **Returns:** true nếu số CCCD đã tồn tại, false nếu chưa
  Future<bool> isNationalIdExists(String nationalId) async {
    try {
      if (nationalId.trim().isEmpty) return false;

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_national_id', isEqualTo: nationalId.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra CCCD tồn tại $nationalId: $e',
        name: 'TourGuideRepository',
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

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_phone', isEqualTo: phone.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra phone tồn tại $phone: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Đổi mật khẩu của hướng dẫn viên
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên
  /// - [newPassword]: Mật khẩu mới
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình đổi mật khẩu
  Future<void> changePassword(String guideId, String newPassword) async {
    try {
      if (guideId.trim().isEmpty || newPassword.trim().isEmpty) {
        throw Exception('ID hướng dẫn viên và mật khẩu mới không được để trống');
      }

      developer.log(
        'Bắt đầu đổi mật khẩu cho hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );

      // Kiểm tra tour guide có tồn tại không
      final existingGuide = await getTourGuideById(guideId);
      if (existingGuide == null) {
        throw Exception('Không tìm thấy hướng dẫn viên với ID: $guideId');
      }

      // Kiểm tra độ mạnh mật khẩu
      final passwordError = Validators.validatePassword(newPassword);
      if (passwordError != null) {
        throw Exception(passwordError);
      }

      await _tourGuideRef.doc(guideId).update({
        'tour_guide_password': newPassword.trim(),
        'tour_guide_updated_at': DateTime.now(),
      });

      developer.log(
        'Đổi mật khẩu thành công cho hướng dẫn viên: $guideId',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đổi mật khẩu hướng dẫn viên $guideId: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Tìm hướng dẫn viên theo email
  /// 
  /// **Parameters:**
  /// - [email]: Email của hướng dẫn viên cần tìm
  /// 
  /// **Returns:** Đối tượng TourGuide hoặc null nếu không tìm thấy
  Future<TourGuide?> getTourGuideByEmail(String email) async {
    try {
      if (email.trim().isEmpty) {
        developer.log(
          'Email không được để trống',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_email', isEqualTo: email.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy hướng dẫn viên với email: $email',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: TourGuide.fromMap(doc.data(), doc.id)
      return TourGuide.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy hướng dẫn viên theo email $email: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Tìm hướng dẫn viên theo username
  /// 
  /// **Parameters:**
  /// - [username]: Username của hướng dẫn viên cần tìm
  /// 
  /// **Returns:** Đối tượng TourGuide hoặc null nếu không tìm thấy
  Future<TourGuide?> getTourGuideByUsername(String username) async {
    try {
      if (username.trim().isEmpty) {
        developer.log(
          'Username không được để trống',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_username', isEqualTo: username.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy hướng dẫn viên với username: $username',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: TourGuide.fromMap(doc.data(), doc.id)
      return TourGuide.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy hướng dẫn viên theo username $username: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Tìm hướng dẫn viên theo số điện thoại
  /// 
  /// **Parameters:**
  /// - [phone]: Số điện thoại của hướng dẫn viên cần tìm
  /// 
  /// **Returns:** Đối tượng TourGuide hoặc null nếu không tìm thấy
  Future<TourGuide?> getTourGuideByPhone(String phone) async {
    try {
      if (phone.trim().isEmpty) {
        developer.log(
          'Số điện thoại không được để trống',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_phone', isEqualTo: phone.trim())
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy hướng dẫn viên với phone: $phone',
          name: 'TourGuideRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: TourGuide.fromMap(doc.data(), doc.id)
      return TourGuide.fromMap(data, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy hướng dẫn viên theo phone $phone: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Tìm kiếm hướng dẫn viên theo login identifier (email, username, hoặc số điện thoại)
  /// 
  /// **Parameters:**
  /// - [identifier]: Email, username hoặc số điện thoại của hướng dẫn viên
  /// 
  /// **Returns:** Đối tượng TourGuide hoặc null nếu không tìm thấy
  Future<TourGuide?> findTourGuideByLoginIdentifier(String identifier) async {
    try {
      if (identifier.trim().isEmpty) {
        developer.log(
          'Thông tin đăng nhập không được để trống',
          name: 'TourGuideRepository',
        );
        return null;
      }

      developer.log(
        'Tìm hướng dẫn viên theo identifier: $identifier',
        name: 'TourGuideRepository',
      );

      // Thực hiện tìm kiếm song song trên cả 3 trường
      final results = await Future.wait([
        getTourGuideByEmail(identifier),
        getTourGuideByUsername(identifier),
        getTourGuideByPhone(identifier),
      ]);

      // Tìm kết quả đầu tiên không null
      for (final guide in results) {
        if (guide != null) {
          developer.log(
            'Tìm thấy hướng dẫn viên: ${guide.tgId} theo identifier: $identifier',
            name: 'TourGuideRepository',
          );
          return guide;
        }
      }

      developer.log(
        'Không tìm thấy hướng dẫn viên với identifier: $identifier',
        name: 'TourGuideRepository',
      );
      return null; // Không tìm thấy
    } catch (e) {
      developer.log(
        'Lỗi tìm hướng dẫn viên theo identifier $identifier: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  // === BATCH OPERATIONS ===

  /// Batch operations cho hiệu suất tốt hơn
  /// 
  /// **Parameters:**
  /// - [guides]: Danh sách hướng dẫn viên cần cập nhật
  /// 
  /// **Throws:** Exception nếu có lỗi trong quá trình cập nhật batch
  Future<void> batchUpdateTourGuides(List<TourGuide> guides) async {
    try {
      if (guides.isEmpty) {
        developer.log(
          'Danh sách hướng dẫn viên trống, bỏ qua batch update',
          name: 'TourGuideRepository',
        );
        return;
      }

      developer.log(
        'Bắt đầu batch update ${guides.length} hướng dẫn viên',
        name: 'TourGuideRepository',
      );

      final batch = _firestore.batch();

      for (final guide in guides) {
        final docRef = _tourGuideRef.doc(guide.tgId);
        batch.update(docRef, guide.toMap());
      }

      await batch.commit();

      developer.log(
        'Batch update ${guides.length} hướng dẫn viên thành công',
        name: 'TourGuideRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi batch update hướng dẫn viên: $e',
        name: 'TourGuideRepository',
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

  /// Get tour guide with retry
  /// 
  /// **Parameters:**
  /// - [guideId]: ID của hướng dẫn viên
  /// 
  /// **Returns:** TourGuide hoặc null nếu không tìm thấy
  Future<TourGuide?> getTourGuideByIdWithRetry(String guideId) async {
    return await _retryOperation(() => getTourGuideById(guideId));
  }

  // === STATISTICS METHODS ===

  /// Đếm tổng số hướng dẫn viên đang hoạt động trong hệ thống
  /// 
  /// **🎯 CHỨC NĂNG:**
  /// - Dành cho Admin Dashboard thống kê tổng quan
  /// - Chỉ đếm tour guide có status khác `inactive`
  /// - Hiệu năng cao với query tối ưu
  /// 
  /// **Business Logic:**
  /// - Đếm tour guide với status `active` và `locked`
  /// - Không tính tour guide đã bị `inactive` (soft delete)
  /// - Kết quả real-time từ Firestore
  /// 
  /// **Returns:** int - Tổng số hướng dẫn viên đang hoạt động
  /// 
  /// **Throws:** Exception nếu có lỗi query
  Future<int> getTotalCount() async {
    try {
      developer.log(
        'Bắt đầu đếm tổng số hướng dẫn viên hoạt động',
        name: 'TourGuideRepository',
      );

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm tổng số hướng dẫn viên hoàn thành: $count guides',
        name: 'TourGuideRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm tổng số hướng dẫn viên: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  // === USER STATISTICS METHODS ===

  /// Đếm số hướng dẫn viên theo trạng thái cụ thể
  /// 
  /// **@param status**: Trạng thái cần đếm (active, inactive, locked)
  /// **@returns**: Số lượng hướng dẫn viên có trạng thái đó
  /// **@throws**: Exception nếu có lỗi query
  Future<int> getCountByStatus(UserStatus status) async {
    try {
      developer.log(
        'Bắt đầu đếm hướng dẫn viên theo trạng thái: ${status.value}',
        name: 'TourGuideRepository',
      );

      final querySnapshot = await _tourGuideRef
          .where('tour_guide_status', isEqualTo: status.value)
          .count()
          .get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm hướng dẫn viên trạng thái ${status.value}: $count guides',
        name: 'TourGuideRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm hướng dẫn viên theo trạng thái ${status.value}: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Lấy thống kê giới tính hướng dẫn viên
  /// 
  /// **@returns**: Map với key là giới tính, value là số lượng
  /// **@throws**: Exception nếu có lỗi query
  Future<Map<String, int>> getGenderStatistics() async {
    try {
      developer.log(
        'Bắt đầu thống kê giới tính hướng dẫn viên',
        name: 'TourGuideRepository',
      );

      // Đếm nam (tour_guide_gender = true)
      final maleQuery = await _tourGuideRef
          .where('tour_guide_gender', isEqualTo: true)
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      // Đếm nữ (tour_guide_gender = false)
      final femaleQuery = await _tourGuideRef
          .where('tour_guide_gender', isEqualTo: false)
          .where('tour_guide_status', isNotEqualTo: UserStatus.inactive.value)
          .count()
          .get();

      final maleCount = maleQuery.count ?? 0;
      final femaleCount = femaleQuery.count ?? 0;

      final result = {
        'Nam': maleCount,
        'Nữ': femaleCount,
      };

      developer.log(
        'Thống kê giới tính HDV: Nam=$maleCount, Nữ=$femaleCount',
        name: 'TourGuideRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi thống kê giới tính hướng dẫn viên: $e',
        name: 'TourGuideRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách top hướng dẫn viên (theo số chuyến đi)
  /// 
  /// **@param limit**: Số lượng HDV top cần lấy
  /// **@returns**: List map chứa thông tin HDV và số chuyến đi
  /// **@throws**: Exception nếu có lỗi query
  Future<List<Map<String, dynamic>>> getTopTourGuides({int limit = 10}) async {
    try {
      developer.log(
        'Lấy top $limit hướng dẫn viên có nhiều chuyến đi nhất (aggregate từ Trip)',
        name: 'TourGuideRepository',
      );

      // Bước 1: Lấy tất cả active tour guides
      final guidesSnapshot = await _tourGuideRef
          .where('tour_guide_status', isEqualTo: UserStatus.active.value)
          .get();

      if (guidesSnapshot.docs.isEmpty) {
        developer.log(
          'Không có tour guide nào active',
          name: 'TourGuideRepository',
        );
        return [];
      }

      // Bước 2: Lấy tất cả trips và aggregate theo tour_guide_id
      final tripsSnapshot = await _firestore
          .collection('Trip')
          .get();

      // Bước 3: Lấy tất cả reviews để tính rating cho từng guide
      final reviewsSnapshot = await _firestore
          .collection('Review')
          .get();

      // Map để tính toán stats cho mỗi tour guide
      final Map<String, Map<String, dynamic>> guideStats = {};

      // Khởi tạo stats cho tất cả active tour guides
      for (final guideDoc in guidesSnapshot.docs) {
        final guideData = guideDoc.data() as Map<String, dynamic>;
        
        // Tính tuổi từ hire date để làm experience
        final hireDate = (guideData['tour_guide_hire_date'] as Timestamp?)?.toDate();
        final experience = hireDate != null 
            ? DateTime.now().difference(hireDate).inDays ~/ 365
            : 0;
            
        guideStats[guideDoc.id] = {
          'guideId': guideDoc.id,
          'guideName': guideData['tour_guide_fullname'] ?? 'Không rõ',
          'tripCount': 0,
          'totalRating': 0.0,
          'reviewCount': 0,
          'averageRating': 0.0,
          'experience': experience,
        };
      }

      // Tạo map trip_id -> tour_guide_id để lookup nhanh
      final Map<String, String> tripToGuideMap = {};
      for (final tripDoc in tripsSnapshot.docs) {
        final tripData = tripDoc.data() as Map<String, dynamic>;
        final guideId = tripData['tour_guide_id'] as String?;
        if (guideId != null) {
          tripToGuideMap[tripDoc.id] = guideId;
        }
      }

      // Tính toán trip count từ trips
      for (final tripDoc in tripsSnapshot.docs) {
        final tripData = tripDoc.data() as Map<String, dynamic>;
        final guideId = tripData['tour_guide_id'] as String?;
        
        if (guideId != null && guideStats.containsKey(guideId)) {
          // Tăng số lượng trip
          guideStats[guideId]!['tripCount'] = 
              (guideStats[guideId]!['tripCount'] as int) + 1;
        }
      }

      // Tính toán rating từ reviews qua trip_id
      for (final reviewDoc in reviewsSnapshot.docs) {
        final reviewData = reviewDoc.data() as Map<String, dynamic>;
        final tripId = reviewData['trip_id'] as String?;
        final rating = (reviewData['rating'] as num?)?.toDouble() ?? 0.0;
        
        if (tripId != null && tripToGuideMap.containsKey(tripId) && rating > 0) {
          final guideId = tripToGuideMap[tripId]!;
          if (guideStats.containsKey(guideId)) {
            // Cộng rating và tăng count
            guideStats[guideId]!['totalRating'] = 
                (guideStats[guideId]!['totalRating'] as double) + rating;
            guideStats[guideId]!['reviewCount'] = 
                (guideStats[guideId]!['reviewCount'] as int) + 1;
          }
        }
      }

      // Tính average rating cho mỗi guide
      for (final stats in guideStats.values) {
        final totalRating = stats['totalRating'] as double;
        final reviewCount = stats['reviewCount'] as int;
        stats['averageRating'] = reviewCount > 0 ? totalRating / reviewCount : 0.0;
      }

      // Bước 3: Sắp xếp theo trip count (descending) và lấy top
      final topGuides = guideStats.values.toList();
      topGuides.sort((a, b) => (b['tripCount'] as int).compareTo(a['tripCount'] as int));
      
      final result = topGuides.take(limit).toList();

      developer.log(
        'Lấy top guides thành công: ${result.length} guides từ tổng ${guideStats.length} active guides',
        name: 'TourGuideRepository',
      );

      // Log chi tiết top guides để debug
      for (int i = 0; i < result.length && i < 3; i++) {
        final guide = result[i];
        developer.log(
          'Top ${i + 1}: ${guide['guideName']} - ${guide['tripCount']} trips - ${guide['experience']} năm KN',
          name: 'TourGuideRepository',
        );
      }

      return result;
    } catch (e) {
      developer.log(
        'Lỗi lấy top tour guides: $e',
        name: 'TourGuideRepository',
      );
      return []; // Return empty list instead of rethrowing for statistics
    }
  }

  /// Lấy thống kê tổng quan hướng dẫn viên
  /// 
  /// **@returns**: Map chứa các thống kê tổng quan
  /// **@throws**: Exception nếu có lỗi query
  Future<Map<String, dynamic>> getGuideStatistics() async {
    try {
      developer.log(
        'Lấy thống kê tổng quan hướng dẫn viên',
        name: 'TourGuideRepository',
      );

      // Bước 1: Lấy active guides count
      final activeGuides = await _tourGuideRef
          .where('tour_guide_status', isEqualTo: UserStatus.active.value)
          .get();

      // Bước 2: Lấy tất cả trips để tính tổng
      final tripsSnapshot = await _firestore
          .collection('Trip')
          .get();

      // Bước 3: Lấy tất cả reviews để tính rating trung bình
      final reviewsSnapshot = await _firestore
          .collection('Review')
          .get();

      // Tính tổng trips
      final totalTrips = tripsSnapshot.docs.length;

      // Tính rating trung bình từ tất cả reviews
      double totalRating = 0.0;
      int reviewCount = 0;

      for (final reviewDoc in reviewsSnapshot.docs) {
        final reviewData = reviewDoc.data() as Map<String, dynamic>;
        final rating = (reviewData['rating'] as num?)?.toDouble() ?? 0.0;
        if (rating > 0) {
          totalRating += rating;
          reviewCount++;
        }
      }

      final averageRating = reviewCount > 0 ? totalRating / reviewCount : 0.0;

      final result = {
        'totalTrips': totalTrips,
        'averageRating': averageRating,
        'activeGuides': activeGuides.docs.length,
      };

      developer.log(
        'Thống kê HDV: Total trips=$totalTrips, Avg rating=$averageRating, Active=${activeGuides.docs.length}',
        name: 'TourGuideRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi lấy thống kê tổng quan HDV: $e',
        name: 'TourGuideRepository',
      );
      return {
        'totalTrips': 0,
        'averageRating': 0.0,
        'activeGuides': 0,
      };
    }
  }

}