// file: lib/data/repositories/tourist_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;
import '../models/tourist_model.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';

/// Repository quản lý dữ liệu Tourist với Firebase Firestore
///
/// **Bối cảnh nghiệp vụ:**
/// - Tourist là collection độc lập chứa thông tin từng hành khách tham gia chuyến đi
/// - Mỗi Tourist được liên kết với một Booking thông qua trường bookingId
/// - Hỗ trợ tạo nhiều tourists cùng lúc cho một booking (atomic operations)
///
/// **Tuân thủ:**
/// - Quy tắc Vàng #2: `Tourist.fromMap(doc.data(), doc.id)`
/// - Error handling và logging đầy đủ
/// - Business Rules: CCCD theo tuổi (dưới 14 không bắt buộc, từ 14+ bắt buộc)
/// - Validation đầy đủ theo BUSINESS_RULES.md
class TouristRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;

  /// Constructor với dependency injection
  TouristRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
  })  : _firestore = firestore,
        _idGenerator = idGenerator;

  /// Collection reference cho Tourist
  CollectionReference get _touristRef =>
      _firestore.collection(AppConstants.collectionTourist);

  // === CORE METHODS ===

  /// Tạo nhiều document Tourist cùng lúc cho một Booking mới
  ///
  /// **🎯 PHƯƠNG THỨC CHÍNH:**
  /// - Được gọi sau khi tạo Booking thành công
  /// - Sử dụng WriteBatch để đảm bảo atomic operations
  /// - Tạo ID theo quy tắc: [BOOKING_ID]_[SỐ THỨ TỰ]
  ///
  /// **Business Logic:**
  /// 1. Validate input data
  /// 2. Sử dụng WriteBatch cho atomic operations
  /// 3. Tạo ID cho từng tourist theo thứ tự (1, 2, 3...)
  /// 4. Validate từng tourist trước khi thêm vào batch
  /// 5. Commit tất cả trong một transaction
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking để liên kết tourists
  /// - [touristsData]: Danh sách dữ liệu tourists chưa có ID
  ///
  /// **Returns:** Danh sách Tourist đã được tạo thành công với ID đầy đủ
  ///
  /// **Throws:** Exception nếu validation failed hoặc atomic operation failed
  Future<List<Tourist>> createTouristsForBooking({
    required String bookingId,
    required List<Tourist> touristsData,
  }) async {
    try {
      // Validation input
      if (bookingId.trim().isEmpty) {
        throw Exception('ID đặt tour không được để trống');
      }
      if (touristsData.isEmpty) {
        throw Exception('Danh sách du khách không được rỗng');
      }

      developer.log(
        'Bắt đầu tạo ${touristsData.length} tourists cho booking: $bookingId',
        name: 'TouristRepository',
      );

      // Sử dụng WriteBatch để đảm bảo atomic operations
      final batch = _firestore.batch();
      final createdTourists = <Tourist>[];

      // Duyệt qua danh sách touristsData và tạo từng tourist
      for (int i = 0; i < touristsData.length; i++) {
        final touristData = touristsData[i];

        // Bước i: Tạo ID duy nhất theo quy tắc
        final touristId = _idGenerator.generateForTourist(
          bookingId: bookingId,
          touristIndex: i + 1, // Bắt đầu từ 1, không phải 0
        );

        // Bước ii: Tạo đối tượng Tourist hoàn chỉnh
        final newTourist = touristData.copyWith(
          touristId: touristId,
          bookingId: bookingId,
        );

        // Bước iii: Validate tourist theo business rules
        try {
          newTourist.validate();
        } catch (validationError) {
          throw Exception('Du khách ${i + 1} không hợp lệ: $validationError');
        }

        // Bước iv: Thêm vào batch
        final touristRef = _touristRef.doc(touristId);
        batch.set(touristRef, newTourist.toMap());

        // Lưu vào danh sách để trả về
        createdTourists.add(newTourist);

        developer.log(
          'Chuẩn bị tạo du khách ${i + 1}/${touristsData.length}: $touristId',
          name: 'TouristRepository',
        );
      }

      // Commit tất cả trong một atomic operation
      await batch.commit();

      developer.log(
        'Tạo thành công ${createdTourists.length} du khách cho booking $bookingId',
        name: 'TouristRepository',
      );

      return createdTourists;
    } catch (e) {
      developer.log(
        'Lỗi tạo du khách cho booking $bookingId: $e',
        name: 'TouristRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin tourist theo ID
  ///
  /// **Parameters:**
  /// - [touristId]: ID của tourist cần lấy
  ///
  /// **Returns:** Tourist nếu tìm thấy, null nếu không tìm thấy
  Future<Tourist?> getTouristById(String touristId) async {
    try {
      if (touristId.trim().isEmpty) {
        developer.log(
          'ID du khách không được để trống',
          name: 'TouristRepository',
        );
        return null;
      }

      final docSnapshot = await _touristRef.doc(touristId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy du khách với ID: $touristId',
          name: 'TouristRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Tourist.fromMap(doc.data(), doc.id)
      return Tourist.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy du khách theo ID $touristId: $e',
        name: 'TouristRepository',
      );
      return null;
    }
  }

  /// Cập nhật thông tin tourist
  ///
  /// **Parameters:**
  /// - [tourist]: Đối tượng Tourist với thông tin đã cập nhật
  ///
  /// **Business Rules:**
  /// - Validate theo BUSINESS_RULES.md (CCCD theo tuổi)
  /// - Chỉ cập nhật khi tourist tồn tại
  Future<void> updateTourist(Tourist tourist) async {
    try {
      if (tourist.touristId.trim().isEmpty) {
        throw Exception('ID du khách không được để trống');
      }

      // Kiểm tra tourist có tồn tại không
      final existingTourist = await getTouristById(tourist.touristId);
      if (existingTourist == null) {
        throw Exception('Không tìm thấy du khách với ID: ${tourist.touristId}');
      }

      // Validate theo business rules
      tourist.validate();

      // Cập nhật lên Firestore
      await _touristRef.doc(tourist.touristId).update(tourist.toMap());

      developer.log(
        'Cập nhật du khách thành công: ${tourist.touristId}',
        name: 'TouristRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật du khách ${tourist.touristId}: $e',
        name: 'TouristRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách tất cả tourists thuộc về một Booking cụ thể
  ///
  /// **Use Cases:**
  /// - Hiển thị danh sách tourists của một booking
  /// - Quản lý thông tin hành khách trong booking
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần lấy tourists
  ///
  /// **Returns:** Danh sách Tourist của booking, sắp xếp theo touristId
  Future<List<Tourist>> getTouristsByBookingId(String bookingId) async {
    try {
      if (bookingId.trim().isEmpty) {
        developer.log(
          'ID đặt tour không được để trống',
          name: 'TouristRepository',
        );
        return <Tourist>[];
      }

      final querySnapshot = await _touristRef
          .where('booking_id', isEqualTo: bookingId.trim())
          .orderBy(FieldPath.documentId) // Sắp xếp theo touristId để có thứ tự
          .get();

      final tourists = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        // Tuân thủ Quy tắc Vàng #2: Tourist.fromMap(doc.data(), doc.id)
        return Tourist.fromMap(data, doc.id);
      }).toList();

      developer.log(
        'Lấy thành công ${tourists.length} du khách cho booking $bookingId',
        name: 'TouristRepository',
      );

      return tourists;
    } catch (e) {
      developer.log(
        'Lỗi lấy du khách theo booking $bookingId: $e',
        name: 'TouristRepository',
      );
      return <Tourist>[];
    }
  }

  /// Lấy danh sách tourists thuộc về nhiều Booking cùng lúc
  ///
  /// **🎯 HÀM QUAN TRỌNG CHO TRIPREPOSITORY:**
  /// - Được TripRepository sử dụng trong getTouristsForTrip()
  /// - Sử dụng whereIn query để tối ưu performance
  /// - Hỗ trợ chunk processing cho nhiều hơn 10 bookingIds
  ///
  /// **Parameters:**
  /// - [bookingIds]: Danh sách booking IDs cần lấy tourists
  ///
  /// **Returns:** Danh sách Tourist từ tất cả bookings
  ///
  /// **Performance:** Optimized với whereIn và chunk processing
  Future<List<Tourist>> getTouristsByBookingIds(List<String> bookingIds) async {
    try {
      if (bookingIds.isEmpty) {
        developer.log(
          'Danh sách booking IDs rỗng',
          name: 'TouristRepository',
        );
        return <Tourist>[];
      }

      // Lọc bỏ các bookingId rỗng và trùng lặp
      final validBookingIds = bookingIds
          .where((id) => id.trim().isNotEmpty)
          .map((id) => id.trim())
          .toSet()
          .toList();

      if (validBookingIds.isEmpty) {
        developer.log(
          'Không có booking ID hợp lệ',
          name: 'TouristRepository',
        );
        return <Tourist>[];
      }

      developer.log(
        'Bắt đầu lấy du khách cho ${validBookingIds.length} bookings',
        name: 'TouristRepository',
      );

      final tourists = <Tourist>[];

      // Firestore whereIn hỗ trợ tối đa maxInClause items, cần split thành chunks
      const chunkSize = RepositoryConstants.maxInClause;
      for (int i = 0; i < validBookingIds.length; i += chunkSize) {
        final chunk = validBookingIds.skip(i).take(chunkSize).toList();

        final querySnapshot = await _touristRef
            .where('booking_id', whereIn: chunk)
            .orderBy(FieldPath.documentId) // Sắp xếp để có thứ tự nhất quán
            .get();

        // Chuyển đổi documents sang Tourist objects
        for (final doc in querySnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          // Tuân thủ Quy tắc Vàng #2: Tourist.fromMap(doc.data(), doc.id)
          final tourist = Tourist.fromMap(data, doc.id);
          tourists.add(tourist);
        }

        developer.log(
          'Xử lý chunk ${(i ~/ chunkSize) + 1}: ${querySnapshot.docs.length} du khách',
          name: 'TouristRepository',
        );
      }

      developer.log(
        'Hoàn thành lấy du khách: ${tourists.length} du khách từ ${validBookingIds.length} bookings',
        name: 'TouristRepository',
      );

      return tourists;
    } catch (e) {
      developer.log(
        'Lỗi lấy du khách theo danh sách booking IDs: $e',
        name: 'TouristRepository',
      );
      return <Tourist>[];
    }
  }

  /// Kiểm tra xem một booking có ít nhất một tourist đã được điểm danh hay không
  ///
  /// **🎯 QUAN TRỌNG CHO BOOKING AUTO-COMPLETE LOGIC:**
  /// - Được BookingRepository sử dụng trong _processAutoCompleteFlow()
  /// - Điều kiện bắt buộc để chuyển booking từ confirmed sang completed
  /// - Chỉ return true nếu có ít nhất 1 tourist với isCheckedIn = true
  ///
  /// **Business Logic:**
  /// - Booking chỉ được đánh dấu completed nếu:
  ///   1. Trip đã kết thúc (tripEndDate < now)
  ///   2. VÀ có ít nhất 1 tourist đã được HDV điểm danh
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần kiểm tra
  ///
  /// **Returns:** 
  /// - true: Có ít nhất 1 tourist đã điểm danh
  /// - false: Không có tourist nào điểm danh hoặc booking không tồn tại
  ///
  /// **Performance:** Optimized với limit(1) để dừng ngay khi tìm thấy
  Future<bool> hasAnyCheckedInTourist(String bookingId) async {
    try {
      if (bookingId.trim().isEmpty) {
        developer.log(
          'ID đặt tour không được để trống',
          name: 'TouristRepository',
        );
        return false;
      }

      developer.log(
        'Kiểm tra trạng thái điểm danh cho booking: $bookingId',
        name: 'TouristRepository',
      );

      // Tối ưu performance: chỉ cần tìm 1 tourist đã điểm danh
      final querySnapshot = await _touristRef
          .where('booking_id', isEqualTo: bookingId.trim())
          .where('is_checked_in', isEqualTo: true)
          .limit(1) // Chỉ cần 1 kết quả để xác nhận
          .get();

      final hasCheckedIn = querySnapshot.docs.isNotEmpty;

      developer.log(
        'Kết quả kiểm tra booking $bookingId: ${hasCheckedIn ? "Có" : "Không có"} du khách điểm danh',
        name: 'TouristRepository',
      );

      return hasCheckedIn;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra trạng thái điểm danh cho booking $bookingId: $e',
        name: 'TouristRepository',
      );
      // Return false khi có lỗi để an toàn (không auto-complete)
      return false;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy số lượng tourists của một booking
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking
  ///
  /// **Returns:** Số lượng tourists trong booking
  Future<int> getTouristCountByBookingId(String bookingId) async {
    try {
      if (bookingId.trim().isEmpty) {
        return 0;
      }

      final querySnapshot = await _touristRef
          .where('booking_id', isEqualTo: bookingId.trim())
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      developer.log(
        'Lỗi đếm du khách cho booking $bookingId: $e',
        name: 'TouristRepository',
      );
      return 0;
    }
  }

  /// Kiểm tra tourist có tồn tại không
  ///
  /// **Parameters:**
  /// - [touristId]: ID của tourist cần kiểm tra
  ///
  /// **Returns:** true nếu tồn tại, false nếu không
  Future<bool> isTouristExists(String touristId) async {
    try {
      final tourist = await getTouristById(touristId);
      return tourist != null;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra sự tồn tại của du khách $touristId: $e',
        name: 'TouristRepository',
      );
      return false;
    }
  }

  /// Xóa tất cả tourists của một booking
  ///
  /// **Use Cases:**
  /// - Khi booking bị hủy hoàn toàn
  /// - Cleanup data khi cần
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần xóa tourists
  ///
  /// **Note:** Sử dụng batch delete để đảm bảo atomic operation
  Future<void> deleteTouristsByBookingId(String bookingId) async {
    try {
      if (bookingId.trim().isEmpty) {
        throw Exception('ID đặt tour không được để trống');
      }

      // Lấy tất cả tourists của booking
      final tourists = await getTouristsByBookingId(bookingId);

      if (tourists.isEmpty) {
        developer.log(
          'Không có du khách nào để xóa cho booking $bookingId',
          name: 'TouristRepository',
        );
        return;
      }

      // Sử dụng batch delete để đảm bảo atomic operation
      final batch = _firestore.batch();

      for (final tourist in tourists) {
        final touristRef = _touristRef.doc(tourist.touristId);
        batch.delete(touristRef);
      }

      await batch.commit();

      developer.log(
        'Xóa thành công ${tourists.length} du khách cho booking $bookingId',
        name: 'TouristRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa du khách cho booking $bookingId: $e',
        name: 'TouristRepository',
      );
      rethrow;
    }
  }

  /// Stream theo dõi tourists của một booking real-time
  ///
  /// **Use Cases:**
  /// - UI cần cập nhật real-time khi có thay đổi
  /// - Admin monitoring tourists của booking
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần theo dõi
  ///
  /// **Returns:** Stream danh sách Tourist real-time
  Stream<List<Tourist>> watchTouristsByBookingId(String bookingId) {
    try {
      if (bookingId.trim().isEmpty) {
        developer.log(
          'ID đặt tour không được để trống',
          name: 'TouristRepository',
        );
        return Stream.value(<Tourist>[]);
      }

      return _touristRef
          .where('booking_id', isEqualTo: bookingId.trim())
          .orderBy(FieldPath.documentId)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Tuân thủ Quy tắc Vàng #2: Tourist.fromMap(doc.data(), doc.id)
          return Tourist.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream tourists cho booking $bookingId: $e',
        name: 'TouristRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Tourist>[]);
    }
  }

  /// Validate danh sách tourists trước khi tạo
  ///
  /// **Business Rules từ BUSINESS_RULES.md:**
  /// - Tourist dưới 14 tuổi không bắt buộc có CCCD
  /// - Tourist từ 14 tuổi trở lên bắt buộc có CCCD
  ///
  /// **Parameters:**
  /// - [touristsData]: Danh sách tourists cần validate
  ///
  /// **Returns:** Danh sách lỗi validation (rỗng nếu hợp lệ)
  ///
  /// **Use Case:** Validate trước khi gọi createTouristsForBooking()
  List<String> validateTouristsBeforeCreate(List<Tourist> touristsData) {
    final errors = <String>[];

    if (touristsData.isEmpty) {
      errors.add('Danh sách du khách không được rỗng');
      return errors;
    }

    for (int i = 0; i < touristsData.length; i++) {
      final tourist = touristsData[i];
      final index = i + 1;

      try {
        // Validate từng tourist
        tourist.validate();
      } catch (e) {
        errors.add('Du khách $index: $e');
      }

      // Kiểm tra tên không trống
      if (tourist.touristFullname.trim().isEmpty) {
        errors.add('Du khách $index: Tên không được để trống');
      }

      // Kiểm tra số điện thoại không trống
      if (tourist.touristPhone.trim().isEmpty) {
        errors.add('Du khách $index: Số điện thoại không được để trống');
      }
    }

    return errors;
  }

  /// Tạo nhiều tourists trong transaction
  ///
  /// [tourists] - Danh sách tourists cần tạo
  /// [transaction] - Transaction Firebase
  ///
  /// Returns: Future<void>
  Future<void> createTouristsInTransaction(
    List<Tourist> tourists,
    Transaction transaction,
  ) async {
    try {
      developer.log(
        'Tạo ${tourists.length} tourists trong transaction',
        name: 'TouristRepository',
      );

      for (final tourist in tourists) {
        final touristRef = _touristRef.doc(tourist.touristId);
        transaction.set(touristRef, tourist.toMap());
      }

      developer.log(
        'Đã thêm ${tourists.length} tourists vào transaction',
        name: 'TouristRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi tạo tourists trong transaction: $e',
        name: 'TouristRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra xem một người (dựa trên CCCD) đã được đăng ký cho một chuyến đi cụ thể chưa.
  ///
  /// **Business Rule:** Một hành khách (xác định bằng `touristNationalId`) chỉ có thể được đăng ký
  /// **MỘT LẦN DUY NHẤT** cho một `Trip` cụ thể.
  ///
  /// **Logic:**
  /// 1. Lấy tất cả các Booking CHƯA BỊ HỦY (`pending_payment`, `confirmed`, `completed`) cho `tripId`.
  /// 2. Từ các Booking đó, lấy danh sách các `bookingId`.
  /// 3. Query collection 'Tourist' để tìm xem có document nào có `booking_id` nằm trong danh sách trên
  ///    VÀ `tourist_national_id` trùng với `nationalId` được cung cấp hay không.
  /// 4. Nếu tìm thấy dù chỉ một, trả về `true`. Ngược lại, trả về `false`.
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi cần kiểm tra.
  /// - [nationalId]: Số CCCD của hành khách cần kiểm tra.
  ///
  /// **Returns:** `true` nếu đã tồn tại, `false` nếu chưa.
  ///
  /// **Use Case:** Được gọi trước khi tạo booking để kiểm tra duplicate tourists
  Future<bool> isTouristAlreadyInTrip({
    required String tripId,
    required String nationalId,
  }) async {
    try {
      // Validation input
      if (tripId.trim().isEmpty || nationalId.trim().isEmpty) {
        developer.log(
          'Trip ID hoặc CCCD không được để trống',
          name: 'TouristRepository',
        );
        return false;
      }

      developer.log(
        'Kiểm tra hành khách khách trùng lặp cho chuyến đi $tripId với CCCD $nationalId',
        name: 'TouristRepository',
      );

      // Bước 1: Lấy tất cả các Booking CHƯA BỊ HỦY và chưa hoàn thành cho tripId
      final bookingCollection =
          _firestore.collection(AppConstants.collectionBooking);
      final validBookingsSnapshot = await bookingCollection
          .where('trip_id', isEqualTo: tripId.trim())
          // SỬA LẠI Ở ĐÂY: Dùng các giá trị đúng từ enum BookingStatus
          .where('booking_status', whereIn: [
        BookingStatus.pending_payment.value,
        BookingStatus.confirmed.value,
      ]).get();

      if (validBookingsSnapshot.docs.isEmpty) {
        developer.log(
          'Không có booking hợp lệ nào cho chuyến đi $tripId',
          name: 'TouristRepository',
        );
        return false;
      }

      // Bước 2: Lấy danh sách bookingIds từ các booking hợp lệ
      final validBookingIds =
          validBookingsSnapshot.docs.map((doc) => doc.id).toList();

      developer.log(
        'Tìm thấy ${validBookingIds.length} booking hợp lệ cho chuyến đi $tripId',
        name: 'TouristRepository',
      );

      // Bước 3: Kiểm tra tourist với nationalId trong các booking này
      // Sử dụng chunk processing để xử lý whereIn limit
      const chunkSize = 10;
      for (int i = 0; i < validBookingIds.length; i += chunkSize) {
        final chunk = validBookingIds.skip(i).take(chunkSize).toList();

        final touristSnapshot = await _touristRef
            .where('booking_id', whereIn: chunk)
            .where('tourist_national_id', isEqualTo: nationalId.trim())
            .limit(1) // Chỉ cần tìm thấy 1 là đủ
            .get();

        // Nếu tìm thấy trong bất kỳ chunk nào, trả về true ngay lập tức
        if (touristSnapshot.docs.isNotEmpty) {
          developer.log(
            'Tìm thấy hành khách trùng lặp: CCCD $nationalId đã được đăng ký cho chuyến đi $tripId',
            name: 'TouristRepository',
          );
          return true;
        }
      }

      // Bước 4: Nếu duyệt qua tất cả các chunk mà không tìm thấy
      developer.log(
        'Không tìm thấy hành khách trùng lặp: CCCD $nationalId chưa được đăng ký cho chuyến đi $tripId',
        name: 'TouristRepository',
      );
      return false;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra hành khách trùng lặp cho chuyến đi $tripId với CCCD $nationalId: $e',
        name: 'TouristRepository',
      );
      // Trả về false trong trường hợp lỗi để không chặn booking một cách sai lầm
      return false;
    }
  }

  /// Lấy số lượng hành khách đã xác nhận (confirmed bookings) cho một trip
  ///
  /// **🎯 UNIFY LOGIC SOLUTION:**
  /// - Được AssignedTripsController sử dụng để cache consistent tourist counts
  /// - Chỉ đếm tourists từ các booking có status "confirmed" (đã thanh toán)
  /// - Đảm bảo TripCard hiển thị cùng số liệu với TouristCheckInScreen
  ///
  /// **Logic:**
  /// 1. Lấy tất cả bookings có status "confirmed" cho tripId
  /// 2. Từ danh sách bookingIds, đếm số tourists thuộc các booking này
  /// 3. Trả về số lượng chính xác (không bao gồm pending_payment)
  ///
  /// **Parameters:**
  /// - [tripId]: ID của trip cần đếm tourists
  ///
  /// **Returns:** Số lượng hành khách đã xác nhận (confirmed)
  ///
  /// **Use Case:** Cache vào AssignedTripsController để hiển thị consistent numbers
  Future<int> getConfirmedTouristCountForTrip(String tripId) async {
    try {
      if (tripId.trim().isEmpty) {
        developer.log(
          'Trip ID không được để trống',
          name: 'TouristRepository',
        );
        return 0;
      }

      developer.log(
        'Đếm hành khách đã xác nhận cho trip: $tripId',
        name: 'TouristRepository',
      );

      // Bước 1: Lấy tất cả bookings có status "confirmed" cho tripId
      final bookingCollection = 
          _firestore.collection(AppConstants.collectionBooking);
      final confirmedBookingsSnapshot = await bookingCollection
          .where('trip_id', isEqualTo: tripId.trim())
          .where('booking_status', isEqualTo: BookingStatus.confirmed.value)
          .get();

      if (confirmedBookingsSnapshot.docs.isEmpty) {
        developer.log(
          'Không có booking confirmed nào cho trip $tripId',
          name: 'TouristRepository',
        );
        return 0;
      }

      // Bước 2: Lấy danh sách bookingIds từ confirmed bookings
      final confirmedBookingIds = confirmedBookingsSnapshot.docs
          .map((doc) => doc.id)
          .toList();

      developer.log(
        'Tìm thấy ${confirmedBookingIds.length} bookings confirmed cho trip $tripId',
        name: 'TouristRepository',
      );

      // Bước 3: Đếm tourists thuộc các confirmed bookings
      int totalTourists = 0;

      // Sử dụng chunk processing để xử lý whereIn limit
      const chunkSize = 10;
      for (int i = 0; i < confirmedBookingIds.length; i += chunkSize) {
        final chunk = confirmedBookingIds.skip(i).take(chunkSize).toList();

        final touristSnapshot = await _touristRef
            .where('booking_id', whereIn: chunk)
            .get();

        totalTourists += touristSnapshot.docs.length;
      }

      developer.log(
        'Tổng số hành khách đã xác nhận cho trip $tripId: $totalTourists',
        name: 'TouristRepository',
      );

      return totalTourists;
    } catch (e) {
      developer.log(
        'Lỗi đếm hành khách đã xác nhận cho trip $tripId: $e',
        name: 'TouristRepository',
      );
      return 0; // Return 0 trong trường hợp lỗi để không crash UI
    }
  }

  /// Cập nhật trạng thái điểm danh cho một tourist
  ///
  /// **🎯 CHỨC NĂNG CỐT LÕI CHO HDV:**
  /// - Được gọi từ TouristListController khi HDV toggle check-in
  /// - Chỉ cho phép cập nhật khi trip status = on_going (validation ở controller)
  /// - Update trường is_checked_in trong document tourist
  ///
  /// **Business Logic:**
  /// - HDV có thể bật/tắt trạng thái điểm danh
  /// - Thống kê điểm danh được sử dụng trong auto-complete booking logic
  /// - Atomic operation để đảm bảo data consistency
  ///
  /// **Parameters:**
  /// - [touristId]: ID của tourist cần cập nhật
  /// - [status]: Trạng thái điểm danh mới (true = đã điểm danh, false = chưa điểm danh)
  ///
  /// **Returns:** Future<void> - Hoàn thành khi cập nhật thành công
  ///
  /// **Throws:** Exception nếu tourist không tồn tại hoặc cập nhật thất bại
  Future<void> updateCheckInStatus({
    required String touristId,
    required bool status,
  }) async {
    try {
      if (touristId.trim().isEmpty) {
        throw Exception('ID du khách không được để trống');
      }

      developer.log(
        'Cập nhật trạng thái điểm danh cho tourist $touristId: $status',
        name: 'TouristRepository',
      );

      // Kiểm tra tourist có tồn tại không
      final docSnapshot = await _touristRef.doc(touristId.trim()).get();
      if (!docSnapshot.exists) {
        throw Exception('Không tìm thấy thông tin du khách');
      }

      // Cập nhật trạng thái điểm danh
      await _touristRef.doc(touristId.trim()).update({
        'is_checked_in': status,
        'checked_in_at': status ? FieldValue.serverTimestamp() : null,
      });

      developer.log(
        'Đã cập nhật thành công trạng thái điểm danh cho tourist $touristId: $status',
        name: 'TouristRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái điểm danh cho tourist $touristId: $e',
        name: 'TouristRepository',
      );
      throw Exception('Không thể cập nhật trạng thái điểm danh: $e');
    }
  }
}
