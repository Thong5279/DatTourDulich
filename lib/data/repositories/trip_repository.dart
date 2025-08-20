// file: lib/data/repositories/trip_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;
import '../models/trip_model.dart';
import '../models/tour_model.dart';
import '../models/tourist_model.dart';
import '../models/booking_model.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import '../../core/utils/enums/trip_status.dart';
import '../../core/utils/enums/booking_status.dart';
import 'tourist_repository.dart';
import 'tour_repository.dart';

/// Repository quản lý dữ liệu Trip với Firebase Firestore
///
/// **Bối cảnh nghiệp vụ:**
/// - Trip là một chuyến đi cụ thể cho một Tour với ngày khởi hành xác định
/// - Quản lý capacity, trạng thái và danh sách tourist của chuyến đi
/// - Tích hợp với TouristRepository và TourRepository, truy vấn trực tiếp Booking collection
///
/// **Tuân thủ:**
/// - Enhanced Enum Pattern cho TripStatus
/// - Quy tắc Vàng #2: `Trip.fromMap(doc.data(), doc.id)`
/// - Error handling và logging đầy đủ
/// - Dependency injection cho TouristRepository và TourRepository
class TripRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final TouristRepository _touristRepository;
  final TourRepository _tourRepository;

  /// Collection reference cho Trip
  CollectionReference get _tripRef =>
      _firestore.collection(AppConstants.collectionTrip);

  /// Constructor với dependency injection
  ///
  /// **Parameters:**
  /// - [touristRepository]: Repository để truy vấn tourists
  /// - [tourRepository]: Repository để truy vấn tours
  ///
  /// **Required for:**
  /// - Truy vấn phức hợp trong getTouristsForTrip()
  /// - Business logic liên quan đến tourist và tour
  TripRepository(
    this._firestore,
    this._idGenerator,
    this._touristRepository,
    this._tourRepository,
  );

  // === CORE METHODS (CRUD) ===

  /// Tạo chuyến đi mới cho một tour
  ///
  /// **Business Logic:**
  /// - Tạo ID theo format: TRIP_[MÃ TOUR RÚT GỌN]_[NGÀY KHỞI HÀNH YYYYMMDD]
  /// - Kiểm tra không trùng chuyến đi cho cùng tour và ngày
  /// - Tính endDate dựa trên startDate và tour.numberOfDays
  /// - Trạng thái ban đầu: upcoming
  /// - currentCapacity ban đầu: 0
  ///
  /// **Parameters:**
  /// - [tour]: Đối tượng Tour để tạo chuyến đi
  /// - [tourGuideId]: ID hướng dẫn viên được phân công
  /// - [startDate]: Ngày khởi hành chuyến đi
  ///
  /// **Returns:** Trip đã được tạo
  ///
  /// **Throws:** Exception nếu có chuyến đi trùng hoặc validation lỗi
  Future<Trip> createTrip({
    required Tour tour,
    required String tourGuideId,
    required DateTime startDate,
  }) async {
    try {
      // Validation input
      if (tour.tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }
      if (tourGuideId.trim().isEmpty) {
        throw Exception('Tour Guide ID không được để trống');
      }
      if (startDate.isBefore(DateTime.now())) {
        throw Exception('Ngày khởi hành phải sau ngày hiện tại');
      }

      // Tạo ID cho trip sử dụng IdGeneratorService
      final tripId = _idGenerator.generateForTrip(
        tourId: tour.tourId,
        startDate: startDate,
      );

      // Kiểm tra trip đã tồn tại chưa
      final existingTrip = await getTripById(tripId);
      if (existingTrip != null) {
        throw Exception(
            'Chuyến đi này đã tồn tại cho tour ${tour.tourName} vào ngày ${startDate.day}/${startDate.month}/${startDate.year}');
      }

      // Tính endDate dựa trên numberOfDays của tour
      final endDate = startDate.add(Duration(days: tour.numberOfDays - 1));

      // Tạo đối tượng Trip mới
      final newTrip = Trip(
        tripId: tripId,
        tourGuideId: tourGuideId.trim(),
        tourId: tour.tourId,
        tripStartDate: startDate,
        tripEndDate: endDate,
        currentCapacity: 0, // Ban đầu chưa có khách
        tripStatus: TripStatus.upcoming, // Trạng thái ban đầu
      );

      // Lưu lên Firestore
      // Tuân thủ Enhanced Enum Pattern: toMap() sử dụng .value cho enum
      await _tripRef.doc(tripId).set(newTrip.toMap());

      developer.log(
        'Tạo chuyến đi thành công: $tripId cho tour ${tour.tourName}',
        name: 'TripRepository',
      );

      return newTrip;
    } catch (e) {
      developer.log(
        'Lỗi tạo chuyến đi: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin chuyến đi theo ID
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi cần lấy
  ///
  /// **Returns:** Trip nếu tìm thấy, null nếu không tìm thấy
  Future<Trip?> getTripById(String tripId) async {
    try {
      if (tripId.trim().isEmpty) {
        developer.log(
          'ID chuyến đi không được để trống',
          name: 'TripRepository',
        );
        return null;
      }

      final docSnapshot = await _tripRef.doc(tripId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy chuyến đi với ID: $tripId',
          name: 'TripRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Trip.fromMap(doc.data(), doc.id)
      return Trip.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy chuyến đi theo ID $tripId: $e',
        name: 'TripRepository',
      );
      return null;
    }
  }

  /// Cập nhật thông tin chuyến đi
  ///
  /// **Parameters:**
  /// - [trip]: Đối tượng Trip với thông tin đã cập nhật
  ///
  /// **Business Rules:**
  /// - Chỉ cập nhật khi trip tồn tại
  /// - Sử dụng copyWith pattern để đảm bảo data integrity
  Future<void> updateTrip(Trip trip) async {
    try {
      if (trip.tripId.trim().isEmpty) {
        throw Exception('Trip ID không được để trống');
      }

      // Kiểm tra trip có tồn tại không
      final existingTrip = await getTripById(trip.tripId);
      if (existingTrip == null) {
        throw Exception('Không tìm thấy trip với ID: ${trip.tripId}');
      }

      // Cập nhật lên Firestore
      // Tuân thủ Enhanced Enum Pattern: toMap() sử dụng .value cho enum
      await _tripRef.doc(trip.tripId).update(trip.toMap());

      developer.log(
        'Cập nhật chuyến đi thành công: ${trip.tripId}',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật chuyến đi ${trip.tripId}: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Hủy chuyến đi với lý do
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi cần hủy
  /// - [reason]: Lý do hủy chuyến đi
  ///
  /// **Business Logic:**
  /// - Cập nhật tripStatus thành cancelled
  /// - Lưu lại lý do hủy (có thể mở rộng thêm trường cancel_reason sau)
  Future<void> cancelTrip(String tripId, String reason) async {
    try {
      if (tripId.trim().isEmpty) {
        throw Exception('Trip ID không được để trống');
      }
      if (reason.trim().isEmpty) {
        throw Exception('Lý do hủy chuyến không được để trống');
      }

      // Kiểm tra trip có tồn tại không
      final existingTrip = await getTripById(tripId);
      if (existingTrip == null) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      // Cập nhật status thành cancelled
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum
      await _tripRef.doc(tripId).update({
        'trip_status': TripStatus.cancelled.value,
      });

      developer.log(
        'Hủy chuyến đi thành công: $tripId, lý do: $reason',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi hủy chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  // === BUSINESS LOGIC METHODS ===

  /// Tăng số lượng khách của chuyến đi và kiểm tra trạng thái 'full'
  ///
  /// **🎯 PHƯƠNG THỨC ĐÃ ĐƯỢC CẢI TIẾN:**
  /// - Kiểm tra maxCapacity để tránh overbooking
  /// - Tự động cập nhật trạng thái 'full' khi đủ chỗ
  /// - PHẢI được gọi bên trong một transaction khi booking được xác nhận
  ///
  /// **Business Logic:**
  /// 1. Validate số lượng khách và kiểm tra trip tồn tại
  /// 2. Kiểm tra không cho phép đặt vượt quá maxCapacity
  /// 3. Cập nhật current_capacity
  /// 4. Tự động chuyển status thành 'full' nếu đạt maxCapacity
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi (required)
  /// - [numberOfTourists]: Số lượng khách cần tăng (required)
  /// - [transaction]: Transaction object từ caller (required)
  /// - [tour]: Thông tin Tour để lấy maxCapacity (required)
  ///
  /// **Usage:** Được gọi từ BookingRepository.updatePaymentStatus() trong transaction
  ///
  /// **Throws:** Exception nếu vượt quá maxCapacity hoặc có lỗi validation
  Future<void> incrementTripCapacity({
    required String tripId,
    required int numberOfTourists,
    required Transaction transaction,
    required Tour tour,
  }) async {
    try {
      if (numberOfTourists <= 0) {
        throw Exception('Số lượng khách phải lớn hơn 0');
      }

      final tripRef = _tripRef.doc(tripId);
      final tripSnapshot = await transaction.get(tripRef);

      if (!tripSnapshot.exists) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      final tripData = tripSnapshot.data() as Map<String, dynamic>;
      final currentCapacity = tripData['current_capacity'] ?? 0;
      final newCapacity = currentCapacity + numberOfTourists;

      // 🚨 KIỂM TRA ĐIỀU KIỆN: Không cho phép đặt vượt quá maxCapacity
      if (newCapacity > tour.maxCapacity) {
        throw Exception(
            'Số lượng khách vượt quá số chỗ còn lại của chuyến đi. Hiện tại: $currentCapacity/${tour.maxCapacity}, yêu cầu thêm: $numberOfTourists');
      }

      // Dữ liệu cần cập nhật
      final Map<String, dynamic> updateData = {
        'current_capacity': FieldValue.increment(numberOfTourists),
      };

      // 🎯 KIỂM TRA VÀ CẬP NHẬT TRẠNG THÁI 'FULL'
      if (newCapacity >= tour.maxCapacity) {
        updateData['trip_status'] = TripStatus.full.value;
        developer.log(
          '🔥 Chuyến đi $tripId đã FULL: $newCapacity/${tour.maxCapacity}',
          name: 'TripRepository',
        );
      }

      // Thực hiện cập nhật trong transaction
      transaction.update(tripRef, updateData);

      developer.log(
        'Tăng sức chứa chuyến đi $tripId: $currentCapacity -> $newCapacity (+$numberOfTourists)',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi tăng sức chứa chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Giảm số lượng khách của chuyến đi và cập nhật trạng thái
  ///
  /// **🎯 PHƯƠNG THỨC ĐÃ ĐƯỢC CẢI TIẾN (Matching với incrementTripCapacity):**
  /// - Nhận transaction từ caller để đảm bảo atomicity
  /// - Tự động chuyển từ 'full' về 'upcoming' khi có chỗ trống
  /// - PHẢI được gọi bên trong một transaction khi booking bị hủy
  ///
  /// **Business Logic:**
  /// 1. Validate số lượng khách và kiểm tra trip tồn tại
  /// 2. Đảm bảo currentCapacity không giảm xuống âm
  /// 3. Cập nhật current_capacity
  /// 4. Tự động chuyển status từ 'full' về 'upcoming' nếu có chỗ trống
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi (required)
  /// - [numberOfTourists]: Số lượng khách cần giảm (required)
  /// - [transaction]: Transaction object từ caller (required)
  ///
  /// **Usage:** Được gọi từ BookingRepository khi booking bị hủy trong transaction
  ///
  /// **Throws:** Exception nếu có lỗi validation hoặc trip không tồn tại
  Future<void> decrementTripCapacity({
    required String tripId,
    required int numberOfTourists,
    required Transaction transaction,
  }) async {
    try {
      if (numberOfTourists <= 0) {
        throw Exception('Số lượng khách phải lớn hơn 0');
      }

      final tripRef = _tripRef.doc(tripId);
      final tripSnapshot = await transaction.get(tripRef);

      if (!tripSnapshot.exists) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      final tripData = tripSnapshot.data() as Map<String, dynamic>;
      final currentCapacity = tripData['current_capacity'] ?? 0;
      final currentStatus =
          TripStatus.fromString(tripData['trip_status'] ?? 'upcoming');

      // Đảm bảo không giảm xuống âm
      final newCapacity = (currentCapacity - numberOfTourists)
          .clamp(0, double.infinity)
          .toInt();

      // Dữ liệu cần cập nhật
      final Map<String, dynamic> updateData = {
        'current_capacity': newCapacity,
      };

      // 🎯 KIỂM TRA VÀ CẬP NHẬT TRẠNG THÁI 'UPCOMING'
      // Nếu status đang là full và sau khi giảm có chỗ trống, chuyển về upcoming
      if (currentStatus.isFull && newCapacity < currentCapacity) {
        updateData['trip_status'] = TripStatus.upcoming.value;
        developer.log(
          '🔥 Chuyến đi $tripId chuyển từ FULL về UPCOMING: $newCapacity chỗ có sẵn',
          name: 'TripRepository',
        );
      }

      // Thực hiện cập nhật trong transaction
      transaction.update(tripRef, updateData);

      developer.log(
        'Giảm sức chứa chuyến đi $tripId: $currentCapacity -> $newCapacity (-$numberOfTourists)',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi giảm sức chứa chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật trạng thái chuyến đi
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi
  /// - [newStatus]: Trạng thái mới
  ///
  /// **Business Rules:**
  /// - Tuân thủ Enhanced Enum Pattern: sử dụng .value
  /// - Validate business logic transitions nếu cần
  Future<void> updateTripStatus(String tripId, TripStatus newStatus) async {
    try {
      if (tripId.trim().isEmpty) {
        throw Exception('Trip ID không được để trống');
      }

      // Kiểm tra trip có tồn tại không
      final existingTrip = await getTripById(tripId);
      if (existingTrip == null) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum
      await _tripRef.doc(tripId).update({
        'trip_status': newStatus.value,
      });

      developer.log(
        'Cập nhật trạng thái chuyến đi thành công: $tripId -> ${newStatus.value}',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách các chuyến đi sắp diễn ra
  ///
  /// **Business Logic:**
  /// - Lấy trip có status là upcoming hoặc full
  /// - Sắp xếp theo ngày khởi hành gần nhất
  /// - Hỗ trợ limit để tối ưu performance
  ///
  /// **Parameters:**
  /// - [limit]: Số lượng kết quả tối đa (mặc định RepositoryConstants.defaultPageSize)
  ///
  /// **Returns:** Stream danh sách Trip sắp diễn ra
  Stream<List<Trip>> getUpcomingTrips(
      {int limit = RepositoryConstants.defaultPageSize}) {
    try {
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum trong query
      return _tripRef
          .where(
            'trip_status',
            whereIn: [
              TripStatus.upcoming.value,
              TripStatus.full.value,
            ],
          )
          .orderBy('trip_start_date', descending: false) // Gần nhất trước
          .limit(limit)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              // Tuân thủ Quy tắc Vàng #2: Trip.fromMap(doc.data(), doc.id)
              return Trip.fromMap(data, doc.id);
            }).toList();
          });
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách chuyến đi sắp diễn ra: $e',
        name: 'TripRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Trip>[]);
    }
  }

  /// Lấy danh sách chuyến đi của một hướng dẫn viên
  ///
  /// **Use Cases:**
  /// - Hướng dẫn viên xem danh sách chuyến đi được phân công
  /// - Quản lý lịch trình cá nhân của tour guide
  ///
  /// **Parameters:**
  /// - [tourGuideId]: ID của hướng dẫn viên
  ///
  /// **Returns:** Stream danh sách Trip của tour guide
  Stream<List<Trip>> getTripsByTourGuide(String tourGuideId) {
    try {
      if (tourGuideId.trim().isEmpty) {
        developer.log(
          'ID hướng dẫn viên không được để trống',
          name: 'TripRepository',
        );
        return Stream.value(<Trip>[]);
      }

      return _tripRef
          .where('tour_guide_id', isEqualTo: tourGuideId.trim())
          .orderBy('trip_start_date', descending: false)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Tuân thủ Quy tắc Vàng #2: Trip.fromMap(doc.data(), doc.id)
          return Trip.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy chuyến đi theo hướng dẫn viên $tourGuideId: $e',
        name: 'TripRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Trip>[]);
    }
  }

  // === CHỨC NĂNG MỚI CỰC KỲ QUAN TRỌNG ===

  /// Lấy danh sách tất cả tourists đã được xác nhận tham gia một chuyến đi
  ///
  /// **🎯 CHỨC NĂNG QUAN TRỌNG NHẤT:**
  /// - Dùng cho "Xem danh sách khách hàng" của Hướng dẫn viên
  /// - Dùng cho "Điểm danh khách hàng" trong chuyến đi
  /// - Tích hợp với BookingRepository và TouristRepository
  ///
  /// **Business Logic (ĐÃ REFACTOR SỬ DỤNG TOURISTREPOSITORY):**
  /// 1. Lấy tất cả Booking có tripId trùng khớp VÀ status = confirmed/on_going/completed
  /// 2. Tập hợp tất cả bookingId vào danh sách
  /// 3. Sử dụng TouristRepository.getTouristsByBookingIds() để lấy tourists
  /// 4. Trả về List<Tourist> đầy đủ thông tin
  ///
  /// **Parameters:**
  /// - [tripId]: ID của chuyến đi cần lấy danh sách tourists
  ///
  /// **Returns:** List<Tourist> đã được xác nhận cho chuyến đi
  ///
  /// **Performance:** Optimized với TouristRepository integration
  Future<List<Tourist>> getTouristsForTrip(String tripId) async {
    try {
      if (tripId.trim().isEmpty) {
        throw Exception('Trip ID không được để trống');
      }

      developer.log(
        'Bắt đầu lấy danh sách du khách cho chuyến đi: $tripId',
        name: 'TripRepository',
      );

      // Bước 1: Lấy tất cả booking có tripId trùng khớp và status phù hợp
      final bookingQuery = await _firestore
          .collection(AppConstants.collectionBooking)
          .where('trip_id', isEqualTo: tripId.trim())
          .where(
        'booking_status',
        whereIn: [
          BookingStatus.confirmed.value,
          BookingStatus.completed.value,
        ],
      ).get();

      if (bookingQuery.docs.isEmpty) {
        developer.log(
          'Không có đặt tour nào được xác nhận cho chuyến đi $tripId',
          name: 'TripRepository',
        );
        return <Tourist>[];
      }

      // Bước 2: Tập hợp tất cả bookingId vào danh sách
      final bookingIds = <String>[];
      for (final doc in bookingQuery.docs) {
        final booking = Booking.fromMap(doc.data(), doc.id);
        if (booking.bookingId.isNotEmpty) {
          bookingIds.add(booking.bookingId);
        }
      }

      if (bookingIds.isEmpty) {
        developer.log(
          'Không có ID đặt tour hợp lệ trong các đặt tour của chuyến đi $tripId',
          name: 'TripRepository',
        );
        return <Tourist>[];
      }

      developer.log(
        'Tìm thấy ${bookingIds.length} đặt tour hợp lệ cho chuyến đi $tripId',
        name: 'TripRepository',
      );

      // Bước 3: Sử dụng TouristRepository để lấy tất cả Tourist
      // có booking_id trong danh sách (với chunk processing tự động)
      final tourists =
          await _touristRepository.getTouristsByBookingIds(bookingIds);

      developer.log(
        'Hoàn thành lấy danh sách du khách cho chuyến đi $tripId: ${tourists.length} du khách',
        name: 'TripRepository',
      );

      return tourists;
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách du khách cho chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy danh sách trip theo tour ID
  ///
  /// **Use Cases:**
  /// - Xem tất cả chuyến đi của một tour cụ thể
  /// - Quản lý lịch trình tour
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour
  /// - [hideNearStartDateTrips]: Ẩn trip có ngày khởi hành <= 3 ngày (mặc định false)
  ///
  /// **Returns:** Stream danh sách Trip của tour
  Stream<List<Trip>> getTripsByTour(String tourId,
      {bool hideNearStartDateTrips = false}) {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'ID tour không được để trống',
          name: 'TripRepository',
        );
        return Stream.value(<Trip>[]);
      }

      return _tripRef
          .where('tour_id', isEqualTo: tourId.trim())
          .orderBy('trip_start_date', descending: false)
          .snapshots()
          .map((snapshot) {
        final trips = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Trip.fromMap(data, doc.id);
        }).toList();

        // Lọc trip nếu cần ẩn trip gần ngày khởi hành
        if (hideNearStartDateTrips) {
          final now = DateTime.now();
          final threeDaysFromNow = now.add(const Duration(days: 3));
          return trips.where((trip) {
            return trip.tripStartDate.isAfter(threeDaysFromNow);
          }).toList();
        }

        return trips;
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy chuyến đi theo tour $tourId: $e',
        name: 'TripRepository',
      );
      return Stream.value(<Trip>[]);
    }
  }

  /// Lấy danh sách trip theo tour ID (Future version)
  ///
  /// **Use Cases:**
  /// - Dùng cho TourRepository khi cần lọc tour theo trip
  /// - Kiểm tra trip sắp bắt đầu
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour
  ///
  /// **Returns:** Future<List<Trip>> của tour
  Future<List<Trip>> getTripsByTourId(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'ID tour không được để trống',
          name: 'TripRepository',
        );
        return <Trip>[];
      }

      final snapshot = await _tripRef
          .where('tour_id', isEqualTo: tourId.trim())
          .orderBy('trip_start_date', descending: false)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Trip.fromMap(data, doc.id);
      }).toList();
    } catch (e) {
      developer.log(
        'Lỗi lấy chuyến đi theo tour $tourId: $e',
        name: 'TripRepository',
      );
      return <Trip>[];
    }
  }

  /// Kiểm tra trip có tồn tại không
  ///
  /// **Parameters:**
  /// - [tripId]: ID của trip cần kiểm tra
  ///
  /// **Returns:** true nếu tồn tại, false nếu không
  Future<bool> isTripExists(String tripId) async {
    try {
      final trip = await getTripById(tripId);
      return trip != null;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra tồn tại chuyến đi $tripId: $e',
        name: 'TripRepository',
      );
      return false;
    }
  }

  /// Lấy danh sách trip theo trạng thái
  ///
  /// **Parameters:**
  /// - [status]: Trạng thái trip cần lọc
  /// - [limit]: Số lượng kết quả tối đa (mặc định RepositoryConstants.defaultPageSize)
  ///
  /// **Returns:** Stream danh sách Trip theo status
  Stream<List<Trip>> getTripsByStatus(TripStatus status,
      {int limit = RepositoryConstants.defaultPageSize}) {
    try {
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum
      return _tripRef
          .where('trip_status', isEqualTo: status.value)
          .orderBy('trip_start_date', descending: false)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Trip.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy chuyến đi theo trạng thái ${status.value}: $e',
        name: 'TripRepository',
      );
      return Stream.value(<Trip>[]);
    }
  }

  /// Kiểm tra chuyến đi có đủ chỗ cho số lượng khách
  ///
  /// **🎯 CHỨC NĂNG QUAN TRỌNG:**
  /// - Kiểm tra capacity trước khi confirm booking
  /// - Đọc cả Trip và Tour để lấy maxCapacity
  /// - Tính toán xem có đủ chỗ không
  ///
  /// **Business Logic:**
  /// 1. Đọc Trip để lấy currentCapacity và tourId
  /// 2. Đọc Tour để lấy maxCapacity
  /// 3. Kiểm tra: currentCapacity + numberOfGuests <= maxCapacity
  ///
  /// **Parameters:**
  /// - [tripId]: ID của trip cần kiểm tra (bắt buộc)
  /// - [numberOfGuests]: Số lượng khách muốn đặt (bắt buộc)
  ///
  /// **Returns:** true nếu đủ chỗ, false nếu không đủ
  ///
  /// **Note:** Trả về false nếu trip/tour không tồn tại
  Future<bool> checkAvailableCapacity({
    required String tripId,
    required int numberOfGuests,
  }) async {
    try {
      if (tripId.trim().isEmpty) {
        developer.log(
          'Trip ID không được để trống',
          name: 'TripRepository',
        );
        return false;
      }
      if (numberOfGuests <= 0) {
        developer.log(
          'Số lượng khách phải lớn hơn 0',
          name: 'TripRepository',
        );
        return false;
      }

      developer.log(
        'Kiểm tra capacity cho trip $tripId với $numberOfGuests khách',
        name: 'TripRepository',
      );

      // Bước 1: Đọc Trip
      final trip = await getTripById(tripId);
      if (trip == null) {
        developer.log(
          'Không tìm thấy trip với ID: $tripId',
          name: 'TripRepository',
        );
        return false;
      }

      // Bước 2: Đọc Tour để lấy maxCapacity
      final tour = await _tourRepository.getTourById(trip.tourId);
      if (tour == null) {
        developer.log(
          'Không tìm thấy tour với ID: ${trip.tourId}',
          name: 'TripRepository',
        );
        return false;
      }

      // Bước 3: Kiểm tra capacity
      final currentCapacity = trip.currentCapacity;
      final maxCapacity = tour.maxCapacity;
      final availableSeats = maxCapacity - currentCapacity;
      final hasCapacity = (currentCapacity + numberOfGuests) <= maxCapacity;

      developer.log(
        'Capacity check - Current: $currentCapacity, Max: $maxCapacity, '
        'Available: $availableSeats, Requested: $numberOfGuests, '
        'Result: ${hasCapacity ? "ĐỦ CHỖ" : "KHÔNG ĐỦ CHỖ"}',
        name: 'TripRepository',
      );

      return hasCapacity;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra capacity cho trip $tripId: $e',
        name: 'TripRepository',
      );
      return false;
    }
  }

  /// Tăng capacity trong transaction
  ///
  /// [tripId] - ID của trip
  /// [numberOfTourists] - Số lượng khách cần tăng
  /// [transaction] - Transaction Firebase
  ///
  /// Returns: Future<void>
  Future<void> incrementCapacityInTransaction(
    String tripId,
    int numberOfTourists,
    Transaction transaction,
  ) async {
    try {
      developer.log(
        'Tăng capacity cho trip $tripId: +$numberOfTourists khách',
        name: 'TripRepository',
      );

      final tripRef = _tripRef.doc(tripId);
      final tripSnapshot = await transaction.get(tripRef);

      if (!tripSnapshot.exists) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      final tripData = tripSnapshot.data() as Map<String, dynamic>;
      final currentCapacity = tripData['current_capacity'] as int? ?? 0;
      final newCapacity = currentCapacity + numberOfTourists;

      transaction.update(tripRef, {
        'current_capacity': newCapacity,
        'updated_at': FieldValue.serverTimestamp(),
      });

      developer.log(
        'Đã thêm update capacity vào transaction: $currentCapacity -> $newCapacity',
        name: 'TripRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi tăng capacity trong transaction: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra trip overlap cho tour guide availability
  ///
  /// **Use Cases:**
  /// - Kiểm tra tour guide có bị trùng lịch không khi assign
  /// - Validation trước khi tạo hoặc cập nhật trip
  ///
  /// **Parameters:**
  /// - [guideId]: ID của tour guide
  /// - [startDate]: Ngày bắt đầu trip mới
  /// - [endDate]: Ngày kết thúc trip mới
  ///
  /// **Returns:** List<Trip> các trip bị overlap
  Future<List<Trip>> getOverlappingTrips(
    String guideId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      if (guideId.trim().isEmpty) {
        developer.log(
          'Guide ID không được để trống',
          name: 'TripRepository',
        );
        return <Trip>[];
      }

      developer.log(
        'Kiểm tra overlap cho guide $guideId từ ${startDate.toIso8601String()} đến ${endDate.toIso8601String()}',
        name: 'TripRepository',
      );

      // Query trips của guide trong khoảng thời gian
      final snapshot = await _tripRef
          .where('tour_guide_id', isEqualTo: guideId.trim())
          .where(
            'trip_status',
            whereIn: [
              TripStatus.upcoming.value,
              TripStatus.on_going.value,
            ],
          )
          .get();

      final overlappingTrips = <Trip>[];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final trip = Trip.fromMap(data, doc.id);

        // Kiểm tra overlap: trip.start <= endDate && trip.end >= startDate
        if (trip.tripStartDate.isBefore(endDate.add(const Duration(days: 1))) &&
            trip.tripEndDate.isAfter(startDate.subtract(const Duration(days: 1)))) {
          overlappingTrips.add(trip);
        }
      }

      developer.log(
        'Tìm thấy ${overlappingTrips.length} trip bị overlap cho guide $guideId',
        name: 'TripRepository',
      );

      return overlappingTrips;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra overlap trips cho guide $guideId: $e',
        name: 'TripRepository',
      );
      return <Trip>[];
    }
  }

  /// Lấy tất cả trips (cho admin trip management)
  ///
  /// **Use Cases:**
  /// - Admin xem tất cả trips trong hệ thống
  /// - Filtering và management
  ///
  /// **Returns:** List<Trip> tất cả trips
  Future<List<Trip>> getAllTrips() async {
    try {
      developer.log(
        'Lấy tất cả trips trong hệ thống',
        name: 'TripRepository',
      );

      final snapshot = await _tripRef
          .orderBy('trip_start_date', descending: false)
          .get();

      final trips = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Trip.fromMap(data, doc.id);
      }).toList();

      developer.log(
        'Lấy thành công ${trips.length} trips',
        name: 'TripRepository',
      );

      return trips;
    } catch (e) {
      developer.log(
        'Lỗi lấy tất cả trips: $e',
        name: 'TripRepository',
      );
      return <Trip>[];
    }
  }

  // === AUTOMATION SYSTEM ===

  /// **🤖 TRIP STATUS AUTOMATION SYSTEM**
  /// 
  /// Hệ thống bán tự động cập nhật tripStatus dựa trên ngày thực tế và capacity.
  /// Tương tự như BookingRepository automation, được trigger khi Admin đăng nhập.
  ///
  /// **2 Logic Flows chính:**
  /// 1. **Date-based Status**: upcoming → on_going → completed (theo ngày)
  /// 2. **Capacity-based Status**: upcoming ↔ full (theo currentCapacity)
  ///
  /// **Parameters:**
  /// - [limit]: Số lượng trips xử lý mỗi batch (mặc định 50 để tối ưu)
  ///
  /// **Returns:** Map<String, int> statistics để hiển thị cho Admin
  ///
  /// **Throws:** Exception nếu có lỗi nghiêm trọng
  Future<Map<String, int>> processTripAutomation({int limit = 50}) async {
    final statistics = {
      'processed': 0,
      'dateUpdated': 0,
      'capacityUpdated': 0,
      'errors': 0,
      'skipped': 0,
    };

    try {
      developer.log(
        'Bắt đầu hệ thống bán tự động cập nhật Trip Status với limit: $limit',
        name: 'TripRepository',
      );

      // Lấy tất cả trips cần xử lý (loại trừ cancelled và completed để tối ưu)
      final querySnapshot = await _tripRef
          .where(
            'trip_status',
            whereIn: [
              TripStatus.upcoming.value,
              TripStatus.full.value,
              TripStatus.on_going.value,
            ],
          )
          .limit(limit)
          .get();

      developer.log(
        'Tìm thấy ${querySnapshot.docs.length} trips cần xử lý',
        name: 'TripRepository',
      );

      // Xử lý từng batch để tránh timeout
      await _processTripBatch(querySnapshot.docs, statistics);

      developer.log(
        'Hoàn thành automation: Xử lý ${statistics['processed']}, '
        'Cập nhật ngày ${statistics['dateUpdated']}, '
        'Cập nhật capacity ${statistics['capacityUpdated']}, '
        'Lỗi ${statistics['errors']}, '
        'Bỏ qua ${statistics['skipped']}',
        name: 'TripRepository',
      );

      return statistics;
    } catch (e) {
      developer.log(
        'Lỗi trong processTripAutomation: $e',
        name: 'TripRepository',
      );
      statistics['errors'] = statistics['errors']! + 1;
      rethrow;
    }
  }

  /// Xử lý một batch trips theo 2 logic flows chính
  ///
  /// **🎯 2 LOGIC FLOWS:**
  /// 1. **Date-based Update**: Cập nhật status theo ngày hiện tại
  /// 2. **Capacity-based Update**: Cập nhật status theo capacity vs maxCapacity
  ///
  /// **Parameters:**
  /// - [batchDocs]: Danh sách DocumentSnapshot của trips trong batch
  /// - [statistics]: Map statistics để cập nhật counter
  ///
  /// **Returns:** void - Cập nhật trực tiếp statistics map
  Future<void> _processTripBatch(
    List<QueryDocumentSnapshot> batchDocs,
    Map<String, int> statistics,
  ) async {
    for (final doc in batchDocs) {
      try {
        statistics['processed'] = statistics['processed']! + 1;

        // Parse trip data
        final data = doc.data() as Map<String, dynamic>;
        final trip = Trip.fromMap(data, doc.id);

        developer.log(
          'Xử lý trip: ${trip.tripId} - Status: ${trip.tripStatus.displayName}',
          name: 'TripRepository',
        );

        // === LOGIC FLOW 1: DATE-BASED STATUS UPDATE ===
        final dateUpdated = await _processDateBasedStatusUpdate(trip);
        if (dateUpdated) {
          statistics['dateUpdated'] = statistics['dateUpdated']! + 1;
          continue; // Skip capacity logic nếu đã update theo ngày
        }

        // === LOGIC FLOW 2: CAPACITY-BASED STATUS UPDATE ===
        final capacityUpdated = await _processCapacityBasedStatusUpdate(trip);
        if (capacityUpdated) {
          statistics['capacityUpdated'] = statistics['capacityUpdated']! + 1;
        } else {
          statistics['skipped'] = statistics['skipped']! + 1;
        }

      } catch (e) {
        statistics['errors'] = statistics['errors']! + 1;
        developer.log(
          'Lỗi xử lý trip ${doc.id}: $e',
          name: 'TripRepository',
        );
        // Tiếp tục với trip tiếp theo, không throw
      }
    }
  }

  /// **LOGIC FLOW 1: DATE-BASED STATUS UPDATE**
  /// Tự động cập nhật trip status theo ngày hiện tại
  ///
  /// **Logic:**
  /// - upcoming → on_going (nếu hôm nay >= tripStartDate)
  /// - on_going → completed (nếu hôm nay > tripEndDate)
  /// - Bảo toàn cancelled và completed status
  ///
  /// **Parameters:**
  /// - [trip]: Trip object cần kiểm tra và cập nhật
  ///
  /// **Returns:** bool - true nếu đã cập nhật status
  Future<bool> _processDateBasedStatusUpdate(Trip trip) async {
    try {
      // Bảo toàn status đã hoàn tất hoặc bị hủy
      if (trip.tripStatus == TripStatus.cancelled || 
          trip.tripStatus == TripStatus.completed) {
        return false;
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tripStart = DateTime(
        trip.tripStartDate.year,
        trip.tripStartDate.month,
        trip.tripStartDate.day,
      );
      final tripEnd = DateTime(
        trip.tripEndDate.year,
        trip.tripEndDate.month,
        trip.tripEndDate.day,
      );

      TripStatus? newStatus;

      // Xác định status mới theo logic real-time
      if (today.isBefore(tripStart)) {
        // Giữ nguyên upcoming hoặc full (không thay đổi)
        return false;
      } else if (today.isAfter(tripEnd)) {
        // Đã kết thúc → completed
        newStatus = TripStatus.completed;
      } else {
        // Đang diễn ra → on_going
        if (trip.tripStatus != TripStatus.on_going) {
          newStatus = TripStatus.on_going;
        }
      }

      // Cập nhật nếu có thay đổi
      if (newStatus != null && newStatus != trip.tripStatus) {
        await updateTripStatus(trip.tripId, newStatus);
        developer.log(
          'Cập nhật ngày: ${trip.tripId} ${trip.tripStatus.displayName} → ${newStatus.displayName}',
          name: 'TripRepository',
        );
        return true;
      }

      return false;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật status theo ngày cho trip ${trip.tripId}: $e',
        name: 'TripRepository',
      );
      return false;
    }
  }

  /// **LOGIC FLOW 2: CAPACITY-BASED STATUS UPDATE**
  /// Tự động cập nhật trip status theo capacity vs maxCapacity
  ///
  /// **Logic:**
  /// - upcoming → full (nếu currentCapacity >= maxCapacity)
  /// - full → upcoming (nếu currentCapacity < maxCapacity do có người hủy)
  /// - Chỉ áp dụng cho trips chưa bắt đầu
  ///
  /// **Parameters:**
  /// - [trip]: Trip object cần kiểm tra và cập nhật
  ///
  /// **Returns:** bool - true nếu đã cập nhật status
  Future<bool> _processCapacityBasedStatusUpdate(Trip trip) async {
    try {
      // Chỉ xử lý upcoming và full status (chưa bắt đầu)
      if (trip.tripStatus != TripStatus.upcoming && 
          trip.tripStatus != TripStatus.full) {
        return false;
      }

      // Lấy thông tin Tour để biết maxCapacity
      final tour = await _tourRepository.getTourById(trip.tourId);
      if (tour == null) {
        developer.log(
          'Không tìm thấy tour ${trip.tourId} cho trip ${trip.tripId}',
          name: 'TripRepository',
        );
        return false;
      }

      TripStatus? newStatus;

      // Logic capacity-based status
      if (trip.currentCapacity >= tour.maxCapacity) {
        // Đã đầy → full
        if (trip.tripStatus != TripStatus.full) {
          newStatus = TripStatus.full;
        }
      } else {
        // Còn chỗ → upcoming
        if (trip.tripStatus != TripStatus.upcoming) {
          newStatus = TripStatus.upcoming;
        }
      }

      // Cập nhật nếu có thay đổi
      if (newStatus != null && newStatus != trip.tripStatus) {
        await updateTripStatus(trip.tripId, newStatus);
        developer.log(
          'Cập nhật capacity: ${trip.tripId} ${trip.tripStatus.displayName} → ${newStatus.displayName} '
          '(${trip.currentCapacity}/${tour.maxCapacity})',
          name: 'TripRepository',
        );
        return true;
      }

      return false;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật status theo capacity cho trip ${trip.tripId}: $e',
        name: 'TripRepository',
      );
      return false;
    }
  }

  /// **🔧 PHƯƠNG THỨC ĐỒNG BỘ CAPACITY**
  /// 
  /// Đồng bộ hóa currentCapacity của Trip với số booking active thực tế.
  /// Sử dụng để khắc phục tình trạng mất đồng bộ dữ liệu.
  ///
  /// **Business Logic:**
  /// 1. Đếm tổng số tourists từ TẤT CẢ bookings active (pending_payment + confirmed) của trip
  /// 2. So sánh với currentCapacity hiện tại 
  /// 3. Cập nhật nếu có sự khác biệt
  ///
  /// **Parameters:**
  /// - [tripId]: ID của trip cần đồng bộ (required)
  ///
  /// **Returns:** Map với thông tin:
  /// - 'oldCapacity': Capacity cũ
  /// - 'newCapacity': Capacity mới (sau đồng bộ)
  /// - 'difference': Chênh lệch 
  /// - 'updated': true nếu có cập nhật
  ///
  /// **Use Cases:**
  /// - Khắc phục data inconsistency
  /// - Maintenance operations
  /// - Debugging capacity issues
  Future<Map<String, dynamic>> synchronizeTripCapacity(String tripId) async {
    try {
      developer.log(
        'Bắt đầu đồng bộ capacity cho trip: $tripId',
        name: 'TripRepository',
      );

      // Bước 1: Lấy thông tin trip hiện tại
      final trip = await getTripById(tripId);
      if (trip == null) {
        throw Exception('Không tìm thấy trip với ID: $tripId');
      }

      final oldCapacity = trip.currentCapacity;

      // Bước 2: Đếm số tourists thực tế từ TẤT CẢ bookings active (pending_payment + confirmed)
      // Theo business logic mới: currentCapacity = tổng chỗ đã giữ (kể cả chưa đặt cọc)
      final bookingsSnapshot = await _firestore
          .collection(AppConstants.collectionBooking)
          .where('trip_id', isEqualTo: tripId)
          .where('booking_status', whereIn: [
            BookingStatus.pending_payment.value,
            BookingStatus.confirmed.value
          ])
          .get();

      int actualCapacity = 0;
      developer.log(
        'Tìm thấy ${bookingsSnapshot.docs.length} booking active cho trip $tripId',
        name: 'TripRepository',
      );
      
      for (final doc in bookingsSnapshot.docs) {
        final data = doc.data();
        final adultsCount = data['number_of_adults'] as int? ?? 0;
        final childrenCount = data['number_of_children'] as int? ?? 0; 
        final babiesCount = data['number_of_babies'] as int? ?? 0;
        final bookingTotal = adultsCount + childrenCount + babiesCount;
        actualCapacity += bookingTotal;
        
        developer.log(
          'Booking ${doc.id}: ${adultsCount}A + ${childrenCount}C + ${babiesCount}B = $bookingTotal tourists',
          name: 'TripRepository',
        );
      }

      final difference = actualCapacity - oldCapacity;
      bool needsUpdate = difference != 0;

      developer.log(
        'Capacity analysis - Trip: $tripId, Cũ: $oldCapacity, Thực tế (active bookings): $actualCapacity, Chênh lệch: $difference',
        name: 'TripRepository',
      );

      // Bước 3: Cập nhật nếu cần thiết
      if (needsUpdate) {
        await _tripRef.doc(tripId).update({
          'current_capacity': actualCapacity,
          'updated_at': FieldValue.serverTimestamp(),
        });

        developer.log(
          '✅ Đã đồng bộ capacity cho trip $tripId: $oldCapacity → $actualCapacity',
          name: 'TripRepository',
        );
      } else {
        developer.log(
          '✓ Trip $tripId đã đồng bộ, không cần cập nhật',
          name: 'TripRepository',
        );
      }

      return {
        'oldCapacity': oldCapacity,
        'newCapacity': actualCapacity,
        'difference': difference,
        'updated': needsUpdate,
      };
    } catch (e) {
      developer.log(
        'Lỗi đồng bộ capacity cho trip $tripId: $e',
        name: 'TripRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật trip
}
