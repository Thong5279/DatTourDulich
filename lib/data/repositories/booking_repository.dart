// file: lib/data/repositories/booking_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import '../models/booking_model.dart';
import '../models/trip_model.dart';
import '../models/tour_model.dart';
import '../models/notification_model.dart';
import '../../core/utils/enums/booking_status.dart';
import '../../core/utils/enums/payment_status.dart';
import '../../core/utils/enums/payment_method.dart';
import '../../core/utils/enums/trip_status.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import 'tour_repository.dart';
import 'trip_repository.dart';
import 'notification_repository.dart';
import 'admin_repository.dart';
import 'tourist_repository.dart';
import '../../core/utils/enums/notification_type.dart';
import '../../core/utils/enums/recipient_type.dart';

/// Repository class để quản lý tương tác với Booking collection trong Firestore
/// Cung cấp các phương thức CRUD và quản lý trạng thái booking/payment với transaction safety
///
/// **Tuân thủ:**
/// - Quy tắc VÀNG #0: Dependency Injection cho TourRepository và TripRepository
/// - Quy tắc VÀNG #2: Transaction cho multi-document updates
/// - Enhanced Enum Pattern cho tất cả status operations
/// - Comprehensive error handling và logging
class BookingRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final TourRepository _tourRepository;
  final TripRepository _tripRepository;
  final NotificationRepository _notificationRepository;
  final AdminRepository _adminRepository;
  final TouristRepository _touristRepository;

  static const String _collectionName = AppConstants.collectionBooking;

  /// Constructor với dependency injection
  ///
  /// **Parameters:**
  /// - [firestore]: FirebaseFirestore instance (bắt buộc)
  /// - [idGenerator]: IdGeneratorService để tạo booking IDs (bắt buộc)
  /// - [tourRepository]: TourRepository để cập nhật booking_count (bắt buộc)
  /// - [tripRepository]: TripRepository để cập nhật current_capacity (bắt buộc)
  /// - [notificationRepository]: NotificationRepository để gửi thông báo (bắt buộc)
  /// - [adminRepository]: AdminRepository để lấy danh sách Admin IDs (bắt buộc)
  /// - [touristRepository]: TouristRepository để kiểm tra điểm danh (bắt buộc)
  ///
  /// **Required for:**
  /// - Tuân thủ Quy tắc VÀNG #0: Dependency Injection
  /// - Business logic tích hợp với Tour và Trip management
  /// - Semi-automatic notification system
  /// - Transaction safety cho denormalized data updates
  /// - Booking completion validation với tourist check-in status
  BookingRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
    required TourRepository tourRepository,
    required TripRepository tripRepository,
    required NotificationRepository notificationRepository,
    required AdminRepository adminRepository,
    required TouristRepository touristRepository,
  })  : _firestore = firestore,
        _idGenerator = idGenerator,
        _tourRepository = tourRepository,
        _tripRepository = tripRepository,
        _notificationRepository = notificationRepository,
        _adminRepository = adminRepository,
        _touristRepository = touristRepository;

  /// Tạo booking mới với ID tự động và tính toán chi phí
  ///
  /// Phương thức này thực hiện:
  /// - Validation toàn diện các tham số đầu vào
  /// - Tạo ID booking tự động sử dụng IdGeneratorService
  /// - Tính toán tổng tiền và áp dụng giảm giá
  /// - Thiết lập trạng thái ban đầu (pending_payment, pending_deposit)
  ///
  /// [tripId] - ID của trip được đặt (bắt buộc)
  /// [cusId] - ID của khách hàng đặt tour (bắt buộc)
  /// [numberOfAdults] - Số lượng người lớn (phải > 0)
  /// [numberOfChildren] - Số lượng trẻ em (>= 0)
  /// [numberOfBabies] - Số lượng em bé (>= 0)
  /// [adultPrice] - Giá cho người lớn (>= 0)
  /// [childPrice] - Giá cho trẻ em (>= 0)
  /// [babyPrice] - Giá cho em bé (>= 0)
  /// [paymentMethod] - Phương thức thanh toán (bắt buộc)
  /// [usedPromotionId] - ID promotion được sử dụng (tùy chọn)
  /// [discountAmount] - Số tiền giảm giá (mặc định 0.0)
  ///
  /// Returns: Đối tượng Booking đã được tạo với ID tự động
  ///
  /// Throws: Exception nếu validation thất bại hoặc có lỗi Firestore
  Future<Booking> createBooking({
    required String tripId,
    required String cusId,
    required int numberOfAdults,
    required int numberOfChildren,
    required int numberOfBabies,
    required double adultPrice,
    required double childPrice,
    required double babyPrice,
    required PaymentMethod paymentMethod,
    String? usedPromotionId,
    double discountAmount = 0.0,
  }) async {
    try {
      // Validate input
      if (numberOfAdults <= 0) {
        throw Exception('Số lượng người lớn phải lớn hơn 0');
      }

      if (numberOfAdults < 0 || numberOfChildren < 0 || numberOfBabies < 0) {
        throw Exception('Số lượng khách không được âm');
      }

      if (adultPrice < 0 || childPrice < 0 || babyPrice < 0) {
        throw Exception('Giá tour không được âm');
      }

      // Tính toán tổng tiền
      final totalAmount = (numberOfAdults * adultPrice) +
          (numberOfChildren * childPrice) +
          (numberOfBabies * babyPrice);

      final finalTotalAmount = totalAmount - discountAmount;

      if (finalTotalAmount < 0) {
        throw Exception('Tổng tiền cuối không được âm');
      }

      // Tạo ID booking sử dụng IdGeneratorService
      final bookingId = _idGenerator.generateForBooking();

      // Lấy Trip để có tripStartDate và tripEndDate (denormalization)
      final trip = await _tripRepository.getTripById(tripId);
      if (trip == null) {
        throw Exception('Trip không tồn tại với ID: $tripId');
      }

      // Tạo đối tượng booking
      final booking = Booking(
        bookingId: bookingId,
        tripId: tripId,
        cusId: cusId,
        usedPromotionId: usedPromotionId,
        tripStartDate: trip.tripStartDate, // DENORMALIZATION
        tripEndDate: trip.tripEndDate, // DENORMALIZATION
        numberOfAdults: numberOfAdults,
        numberOfChildren: numberOfChildren,
        numberOfBabies: numberOfBabies,
        adultPrice: adultPrice,
        childPrice: childPrice,
        babyPrice: babyPrice,
        totalAmount: totalAmount,
        discountAmount: discountAmount,
        finalTotalAmount: finalTotalAmount,
        bookingStatus: BookingStatus.pending_payment, // Trạng thái ban đầu
        paymentStatus: PaymentStatus.pending_deposit, // Chờ đặt cọc
        paymentMethod: paymentMethod,
        isConfirmedByCus: false, // Mặc định chưa xác nhận bởi khách hàng
        bookingCreatedAt: DateTime.now(),
        bookingUpdatedAt: null,
      );

      // Lưu vào Firestore và tăng currentCapacity trong transaction
      await _firestore.runTransaction((transaction) async {
        // 1. Lưu booking
        final bookingRef =
            _firestore.collection(_collectionName).doc(bookingId);
        transaction.set(bookingRef, booking.toMap());

        // 2. Tăng currentCapacity ngay khi tạo booking (giữ chỗ cho khách hàng 48h)
        final totalTourists =
            numberOfAdults + numberOfChildren + numberOfBabies;
        final tripRef =
            _firestore.collection(AppConstants.collectionTrip).doc(tripId);
        transaction.update(tripRef, {
          'current_capacity': FieldValue.increment(totalTourists),
          'updated_at': FieldValue.serverTimestamp(),
        });
      });

      final totalTourists = numberOfAdults + numberOfChildren + numberOfBabies;
      developer.log(
        '✅ Tạo đơn đặt tour thành công - ID: $bookingId, đã tăng currentCapacity +$totalTourists',
        name: 'BookingRepository',
      );

      // === GỬI THÔNG BÁO BOOKING CONFIRMATION ===
      developer.log(
        '🔔 BƯỚC 1: Chuẩn bị gửi notification cho Customer $cusId',
        name: 'BookingRepository',
      );
      
      try {
        developer.log(
          '🔔 BƯỚC 2: Vào try block gửi notification',
          name: 'BookingRepository',
        );

        // Lấy thông tin tour để có tên tour rút gọn
        String tourName = 'tour';
        developer.log(
          '🔔 BƯỚC 3: Bắt đầu lấy thông tin tour',
          name: 'BookingRepository',
        );
        
        try {
          final trip = await _tripRepository.getTripById(tripId);
          if (trip != null) {
            developer.log('🔔 BƯỚC 3.1: Tìm thấy trip $tripId', name: 'BookingRepository');
            final tour = await _tourRepository.getTourById(trip.tourId);
            if (tour != null) {
              tourName = _shortenTourName(tour.tourName);
              developer.log('🔔 BƯỚC 3.2: Lấy tên tour thành công: $tourName',
                  name: 'BookingRepository');
            } else {
              developer.log('🔔 BƯỚC 3.3: Không tìm thấy tour với ID: ${trip.tourId}',
                  name: 'BookingRepository');
            }
          } else {
            developer.log('🔔 BƯỚC 3.4: Không tìm thấy trip với ID: $tripId',
                name: 'BookingRepository');
          }
        } catch (e) {
          developer.log('❌ BƯỚC 3.5: Lỗi lấy thông tin tour cho thông báo: $e',
              name: 'BookingRepository');
        }

        developer.log(
          '🔔 BƯỚC 4: Tạo NotificationModel object',
          name: 'BookingRepository',
        );
        
        final notification = NotificationModel(
          notificationId: '', // Sẽ được tạo tự động bởi Firebase
          recipientType: RecipientType.customer,
          recipientId: cusId,
          notifTitle: 'Yêu cầu đặt tour của bạn đã được tiếp nhận!',
          notifMessage:
              'Cảm ơn bạn đã quan tâm đến "$tourName"! Để hoàn tất việc giữ chỗ, vui lòng thanh toán đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}% trong vòng 48 giờ nhé. Mã đơn: $bookingId',
          notifType: NotificationType.booking_pending,
          notifAction: 'view_booking',
          notifTargetEntity: 'booking',
          notifTargetEntityId: bookingId,
          notifIsRead: false,
          notifCreatedAt: DateTime.now(),
        );

        developer.log(
          '🔔 BƯỚC 5: NotificationModel đã tạo - Title: "${notification.notifTitle}"',
          name: 'BookingRepository',
        );

        developer.log(
          '🔔 BƯỚC 6: Gọi _notificationRepository.createNotification()',
          name: 'BookingRepository',
        );
        
        await _notificationRepository.createNotification(notification);

        developer.log(
          '✅ BƯỚC 7: Đã gửi thông báo thành công cho khách hàng: $cusId',
          name: 'BookingRepository',
        );
      } catch (e) {
        developer.log(
          '❌ LỖI GỬI THÔNG BÁO xác nhận booking:\n'
          'BookingId: $bookingId\n'
          'CustomerId: $cusId\n'
          'Error: $e\n'
          'StackTrace: ${StackTrace.current}',
          name: 'BookingRepository',
        );
        // KHÔNG throw error để không ảnh hưởng tới quá trình tạo booking chính
        // Booking vẫn được tạo thành công, chỉ thông báo thất bại
      }

      return booking;
    } catch (e) {
      developer.log(
        '❌ Lỗi tạo đơn đặt tour - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật trạng thái thanh toán với integrated transaction logic
  ///
  /// **🎯 PHƯƠNG THỨC ĐÃ ĐƯỢC TÁI CẤU TRÚC HOÀN TOÀN:**
  /// - BẮT BUỘC sử dụng FirebaseFirestore.runTransaction cho tất cả operations
  /// - Tích hợp logic cập nhật booking_count của Tour và current_capacity của Trip
  /// - Multi-document atomic updates để đảm bảo data consistency
  /// - Comprehensive business rules validation và error handling
  ///
  /// **Business Logic Transaction Flow:**
  /// 1. **Đọc Dữ liệu:** Booking → Trip → Tour documents
  /// 2. **Validate Nghiệp vụ:** Business rules và status transitions
  /// 3. **Multi-Document Updates:**
  ///    - Nếu newPaymentStatus = deposit_paid: Update Booking + Trip capacity + Tour booking_count
  ///    - Nếu newBookingStatus = canceled: Update Booking + Trip capacity (decrement)
  ///
  /// **[bookingId]** - ID của booking cần cập nhật (bắt buộc)
  /// **[newPaymentStatus]** - Trạng thái thanh toán mới (bắt buộc)
  ///
  /// **Returns:** true nếu tất cả updates thành công trong transaction
  ///
  /// **Throws:** Exception nếu có bất kỳ validation hoặc transaction nào failed
  Future<bool> updatePaymentStatus({
    required String bookingId,
    required PaymentStatus newPaymentStatus,
  }) async {
    try {
      // BẮT BUỘC sử dụng Transaction cho multi-document updates
      await _firestore.runTransaction((transaction) async {
        developer.log(
          '🔄 Bắt đầu transaction cập nhật payment status: $bookingId → ${newPaymentStatus.value}',
          name: 'BookingRepository',
        );

        // === BƯỚC 1: ĐỌC DỮ LIỆU ===

        // Đọc Booking document
        final bookingRef =
            _firestore.collection(_collectionName).doc(bookingId);
        final bookingSnapshot = await transaction.get(bookingRef);

        if (!bookingSnapshot.exists || bookingSnapshot.data() == null) {
          throw Exception('Đơn đặt tour không tồn tại với ID: $bookingId');
        }

        final currentBooking =
            Booking.fromMap(bookingSnapshot.data()!, bookingId);
        developer.log(
          '📖 Đọc đơn đặt tour: ${currentBooking.bookingId} - Status: ${currentBooking.bookingStatus.value}/${currentBooking.paymentStatus.value}',
          name: 'BookingRepository',
        );

        // Đọc Trip document
        final tripRef = _firestore
            .collection(AppConstants.collectionTrip)
            .doc(currentBooking.tripId);
        final tripSnapshot = await transaction.get(tripRef);

        if (!tripSnapshot.exists || tripSnapshot.data() == null) {
          throw Exception(
              'Trip không tồn tại với ID: ${currentBooking.tripId}');
        }

        final currentTrip =
            Trip.fromMap(tripSnapshot.data()!, currentBooking.tripId);
        developer.log(
          '📖 Đọc Trip: ${currentTrip.tripId} - Capacity: ${currentTrip.currentCapacity}',
          name: 'BookingRepository',
        );

        // Đọc Tour document
        final tourRef = _firestore
            .collection(AppConstants.collectionTour)
            .doc(currentTrip.tourId);
        final tourSnapshot = await transaction.get(tourRef);

        if (!tourSnapshot.exists || tourSnapshot.data() == null) {
          throw Exception('Tour không tồn tại với ID: ${currentTrip.tourId}');
        }

        final currentTour =
            Tour.fromMap(tourSnapshot.data()!, currentTrip.tourId);
        developer.log(
          '📖 Đọc Tour: ${currentTour.tourId} - BookingCount: ${currentTour.bookingCount}',
          name: 'BookingRepository',
        );

        // === BƯỚC 2: VALIDATE NGHIỆP VỤ ===

        // Business rule: Không thể chuyển từ deposit_paid về pending_deposit
        if (currentBooking.paymentStatus == PaymentStatus.deposit_paid &&
            newPaymentStatus == PaymentStatus.pending_deposit) {
          throw Exception('Không thể chuyển từ đã đặt cọc về chờ đặt cọc');
        }

        // === BƯỚC 3: THỰC HIỆN CÁC LỆNH CẬP NHẬT ===

        // Xác định booking status mới
        BookingStatus newBookingStatus = currentBooking.bookingStatus;
        bool shouldUpdateTripCapacity = false;
        bool shouldUpdateTourBookingCount = false;

        if (newPaymentStatus == PaymentStatus.deposit_paid &&
            currentBooking.bookingStatus == BookingStatus.pending_payment) {
          newBookingStatus = BookingStatus.confirmed;
          // CHỈ tăng bookingCount, KHÔNG tăng currentCapacity (đã tăng ở createBooking)
          shouldUpdateTripCapacity =
              false; // ✅ Đã tăng currentCapacity khi tạo booking
          shouldUpdateTourBookingCount =
              true; // ✅ Chỉ tăng bookingCount khi confirmed

          developer.log(
            '✅ Logic Confirm: Đơn đặt tour → confirmed, chỉ cập nhật Tour booking_count (currentCapacity đã tăng khi tạo booking)',
            name: 'BookingRepository',
          );
        }

        // Cập nhật Booking document
        transaction.update(bookingRef, {
          'payment_status': newPaymentStatus.value,
          'booking_status': newBookingStatus.value,
          'booking_updated_at': FieldValue.serverTimestamp(),
        });

        developer.log(
          '📝 Cập nhật đơn đặt tour: ${newBookingStatus.value}/${newPaymentStatus.value}',
          name: 'BookingRepository',
        );

        // Cập nhật Trip capacity nếu cần
        if (shouldUpdateTripCapacity) {
          final totalTourists = currentBooking.numberOfAdults +
              currentBooking.numberOfChildren +
              currentBooking.numberOfBabies;

          await _tripRepository.incrementTripCapacity(
            tripId: currentTrip.tripId,
            numberOfTourists: totalTourists,
            transaction: transaction,
            tour: currentTour,
          );

          developer.log(
            '📝 Cập nhật Trip capacity: +$totalTourists khách',
            name: 'BookingRepository',
          );
        }

        // Cập nhật Tour booking_count nếu cần
        if (shouldUpdateTourBookingCount) {
          await _tourRepository.incrementBookingCount(
            tourId: currentTour.tourId,
            transaction: transaction,
          );

          developer.log(
            '📝 Cập nhật Tour booking_count: +1',
            name: 'BookingRepository',
          );
        }

        developer.log(
          '🎉 Transaction hoàn thành thành công cho đơn đặt tour: $bookingId',
          name: 'BookingRepository',
        );
      });

      developer.log(
        '✅ Cập nhật payment status thành công - $bookingId → ${newPaymentStatus.displayName}',
        name: 'BookingRepository',
      );

      // Gửi thông báo nếu booking được xác nhận
      if (newPaymentStatus == PaymentStatus.deposit_paid) {
        try {
          // Lấy lại booking để có thông tin đầy đủ
          final updatedBooking = await getBookingById(bookingId);
          if (updatedBooking != null) {
            // Lấy thông tin tour để có tên tour rút gọn
            String tourName = 'tour';
            try {
              final trip =
                  await _tripRepository.getTripById(updatedBooking.tripId);
              if (trip != null) {
                final tour = await _tourRepository.getTourById(trip.tourId);
                if (tour != null) {
                  tourName = _shortenTourName(tour.tourName);
                }
              }
            } catch (e) {
              developer.log('Lỗi lấy thông tin tour cho thông báo: $e',
                  name: 'BookingRepository');
            }

            final notification = NotificationModel(
              notificationId: '', // Sẽ được tạo tự động bởi Firebase
              recipientType: RecipientType.customer,
              recipientId: updatedBooking.cusId,
              notifTitle: 'Đặt cọc thành công! Chỗ của bạn đã được giữ',
              notifMessage:
                  'Tuyệt vời! Chúng tôi đã nhận được khoản đặt cọc và xác nhận chỗ cho bạn trong chuyến đi "$tourName". Hãy chuẩn bị cho một hành trình đáng nhớ! Mã đơn: $bookingId',
              notifType: NotificationType.booking_confirmation,
              notifAction: 'view_booking',
              notifTargetEntity: 'booking',
              notifTargetEntityId: bookingId,
              notifIsRead: false,
              notifCreatedAt: DateTime.now(),
            );

            await _notificationRepository.createNotification(notification);
          }
        } catch (e) {
          developer.log('Lỗi gửi thông báo xác nhận booking: $e',
              name: 'BookingRepository');
        }
      }

      return true;
    } catch (e) {
      developer.log(
        '❌ Lỗi cập nhật payment status - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật trạng thái booking
  ///
  /// [bookingId] - ID của booking cần cập nhật
  /// [newBookingStatus] - Trạng thái booking mới
  ///
  /// Returns: true nếu cập nhật thành công
  Future<bool> updateBookingStatus({
    required String bookingId,
    required BookingStatus newBookingStatus,
  }) async {
    try {
      final docRef = _firestore.collection(_collectionName).doc(bookingId);

      await docRef.update({
        'booking_status': newBookingStatus.value,
        'booking_updated_at': FieldValue.serverTimestamp(),
      });

      developer.log(
        '✅ Cập nhật đơn đặt tour status thành công - $bookingId → ${newBookingStatus.displayName}',
        name: 'BookingRepository',
      );
      return true;
    } catch (e) {
      developer.log(
        '❌ Lỗi cập nhật đơn đặt tour status - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin booking theo ID với error handling an toàn
  ///
  /// Phương thức này sử dụng null-safe approach, trả về null thay vì throw exception
  /// khi không tìm thấy booking. Phù hợp để sử dụng trong UI và business logic.
  ///
  /// [bookingId] - ID của booking cần lấy (bắt buộc)
  ///
  /// Returns: Đối tượng Booking hoặc null nếu không tìm thấy
  ///
  /// Throws: Exception nếu có lỗi Firestore (không phải do không tìm thấy)
  Future<Booking?> getBookingById(String bookingId) async {
    try {
      final doc =
          await _firestore.collection(_collectionName).doc(bookingId).get();

      if (doc.exists && doc.data() != null) {
        return Booking.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy đơn đặt tour theo ID - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách booking của một khách hàng
  ///
  /// [cusId] - ID của khách hàng
  /// [limit] - Số lượng kết quả tối đa (mặc định 200 để bao quát gần như toàn bộ lịch sử)
  ///
  /// Returns: Danh sách Booking của khách hàng
  Future<List<Booking>> getBookingsByCustomer({
    required String cusId,
    int limit = 200, // Tăng giới hạn lên 200 để hiển thị đầy đủ lịch sử
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('cus_id', isEqualTo: cusId)
          .orderBy('booking_created_at', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Booking.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy đơn đặt tour theo khách hàng - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách booking theo trạng thái thanh toán
  ///
  /// [paymentStatus] - Trạng thái thanh toán cần lọc
  /// [limit] - Số lượng kết quả tối đa (mặc định từ RepositoryConstants)
  ///
  /// Returns: Danh sách Booking theo payment status
  Future<List<Booking>> getBookingsByPaymentStatus({
    required PaymentStatus paymentStatus,
    int? limit,
  }) async {
    final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('payment_status', isEqualTo: paymentStatus.value)
          .orderBy('booking_created_at', descending: true)
          .limit(effectiveLimit)
          .get();

      return querySnapshot.docs
          .map((doc) => Booking.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy đơn đặt tour theo payment status - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách booking theo Trip ID
  ///
  /// **Sử dụng:** Admin hoặc hệ thống cần xem tất cả bookings của một chuyến đi cụ thể
  /// để tính toán hoàn tiền khi hủy trip hoặc thống kê.
  ///
  /// [tripId] - ID của trip cần lấy bookings (bắt buộc)
  /// [limit] - Số lượng kết quả tối đa (mặc định không giới hạn)
  /// [activeOnly] - Chỉ lấy booking active (chưa bị hủy), default: false để backward compatibility
  ///
  /// Returns: Future<List<Booking>> - Danh sách booking của trip, được sắp xếp theo thời gian tạo
  ///
  /// Throws: Exception nếu có lỗi Firestore
  Future<List<Booking>> getBookingsByTripId(String tripId,
      {int? limit, bool activeOnly = false}) async {
    try {
      developer.log(
        'Đang lấy bookings cho trip: $tripId (activeOnly: $activeOnly)',
        name: 'BookingRepository',
      );

      Query query = _firestore
          .collection(_collectionName)
          .where('trip_id', isEqualTo: tripId);

      // Thêm filter cho active bookings nếu được yêu cầu
      if (activeOnly) {
        query = query.where('booking_status',
            isNotEqualTo: BookingStatus.canceled.value);
      }

      query = query.orderBy('booking_created_at', descending: true);

      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get();

      final bookings = querySnapshot.docs
          .map((doc) =>
              Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Lấy thành công ${bookings.length} bookings cho trip $tripId (activeOnly: $activeOnly)',
        name: 'BookingRepository',
      );

      return bookings;
    } catch (e) {
      developer.log(
        'Lỗi lấy bookings theo trip ID $tripId: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Stream theo dõi booking theo ID với real-time updates
  ///
  /// Cung cấp real-time monitoring cho trạng thái booking, phù hợp cho:
  /// - UI cập nhật tự động khi trạng thái thay đổi
  /// - Tracking payment và booking status
  /// - Notification system
  ///
  /// [bookingId] - ID của booking cần theo dõi (bắt buộc)
  ///
  /// Returns: Stream<Booking?> với real-time updates, null nếu booking bị xóa
  Stream<Booking?> watchBookingById(String bookingId) {
    return _firestore
        .collection(_collectionName)
        .doc(bookingId)
        .snapshots()
        .map((doc) {
      if (doc.exists && doc.data() != null) {
        return Booking.fromMap(doc.data()!, doc.id);
      }
      return null;
    });
  }

  /// Stream theo dõi bookings của một khách hàng
  ///
  /// [cusId] - ID của khách hàng
  /// [limit] - Số lượng kết quả tối đa (mặc định 300 để bao quát gần như toàn bộ lịch sử)
  ///
  /// Returns: Stream List<Booking> realtime
  Stream<List<Booking>> watchBookingsByCustomer({
    required String cusId,
    int limit = 300, // Tăng giới hạn lên 300 để hiển thị đầy đủ lịch sử
  }) {
    return _firestore
        .collection(_collectionName)
        .where('cus_id', isEqualTo: cusId)
        .orderBy('booking_created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final bookings = snapshot.docs.map((doc) {
        final data = doc.data();
        final bookingId = doc.id;
        final booking = Booking.fromMap(data, bookingId);
        return booking;
      }).toList();

      return bookings;
    });
  }

  /// Stream theo dõi TẤT CẢ bookings (dành cho Admin)
  ///
  /// **🎯 CHỨC NĂNG CHUYÊN BIỆT CHO ADMIN:**
  /// - Lắng nghe realtime TẤT CẢ bookings trong hệ thống
  /// - Hỗ trợ pagination để tối ưu performance
  /// - Sắp xếp theo thời gian tạo mới nhất trước
  /// - Dùng cho AdminBookingManagementController
  ///
  /// **Parameters:**
  /// [limit] - Số lượng bookings tối đa mỗi lần load (mặc định 100 để tối ưu performance)
  /// [orderBy] - Field để sắp xếp (mặc định 'booking_created_at')
  /// [descending] - Thứ tự sắp xếp (mặc định true - mới nhất trước)
  ///
  /// **Returns:** Stream<List<Booking>> với realtime updates
  ///
  /// **Performance Notes:**
  /// - Admin thường chỉ quan tâm bookings gần đây nhất
  /// - Pagination được implement bằng limit
  /// - Trong production, cân nhắc filter theo date range để giảm data transfer
  ///
  /// **Usage:**
  /// ```dart
  /// final adminController = AdminBookingManagementController();
  /// adminController.loadAllBookings(); // Sử dụng method này
  /// ```
  Stream<List<Booking>> watchAllBookings({
    int limit = 100,
    String orderBy = 'booking_created_at',
    bool descending = true,
  }) {
    try {
      developer.log(
        'Bắt đầu stream theo dõi tất cả bookings cho Admin (limit: $limit)',
        name: 'BookingRepository',
      );

      return _firestore
          .collection(_collectionName)
          .orderBy(orderBy, descending: descending)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        developer.log(
          'Stream Admin nhận ${snapshot.docs.length} bookings',
          name: 'BookingRepository',
        );

        final bookings = snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                final bookingId = doc.id;
                return Booking.fromMap(data, bookingId);
              } catch (e) {
                developer.log(
                  'Lỗi parse booking ${doc.id}: $e',
                  name: 'BookingRepository',
                );
                // Trả về null và sẽ được filter ra
                return null;
              }
            })
            .where((booking) => booking != null)
            .cast<Booking>()
            .toList();

        developer.log(
          'Đã parse thành công ${bookings.length} bookings cho Admin',
          name: 'BookingRepository',
        );

        return bookings;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream watchAllBookings: $e',
        name: 'BookingRepository',
      );

      // Trả về empty stream thay vì crash
      return Stream.value(<Booking>[]);
    }
  }

  /// Stream theo dõi bookings với filter nâng cao (cho Admin)
  ///
  /// **🎯 ADVANCED FILTERING CHO ADMIN DASHBOARD:**
  /// - Filter theo trạng thái booking cụ thể
  /// - Filter theo khoảng thời gian
  /// - Search theo Customer ID
  /// - Hỗ trợ compound queries
  ///
  /// **Parameters:**
  /// [bookingStatus] - Lọc theo trạng thái booking (optional)
  /// [paymentStatus] - Lọc theo trạng thái thanh toán (optional)
  /// [isConfirmedByCus] - Lọc theo xác nhận của khách hàng (optional)
  /// [dateFrom] - Từ ngày (optional)
  /// [dateTo] - Đến ngày (optional)
  /// [limit] - Giới hạn số lượng (mặc định 50)
  ///
  /// **Returns:** Stream<List<Booking>> với filters áp dụng
  ///
  /// **Usage Example:**
  /// ```dart
  /// // Lấy bookings chờ xác nhận từ Admin
  /// watchBookingsWithFilter(
  ///   paymentStatus: PaymentStatus.pending_deposit,
  ///   isConfirmedByCus: true,
  /// );
  /// ```
  Stream<List<Booking>> watchBookingsWithFilter({
    BookingStatus? bookingStatus,
    PaymentStatus? paymentStatus,
    bool? isConfirmedByCus,
    DateTime? dateFrom,
    DateTime? dateTo,
    int limit = 50,
  }) {
    try {
      Query<Map<String, dynamic>> query =
          _firestore.collection(_collectionName);

      // Apply filters
      if (bookingStatus != null) {
        query = query.where('booking_status', isEqualTo: bookingStatus.value);
      }

      if (paymentStatus != null) {
        query = query.where('payment_status', isEqualTo: paymentStatus.value);
      }

      if (isConfirmedByCus != null) {
        query = query.where('is_confirmed_by_cus', isEqualTo: isConfirmedByCus);
      }

      // Date range filters (nếu cần)
      if (dateFrom != null) {
        query = query.where('booking_created_at',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateFrom));
      }

      if (dateTo != null) {
        query = query.where('booking_created_at',
            isLessThanOrEqualTo: Timestamp.fromDate(dateTo));
      }

      // Apply ordering and limit
      query =
          query.orderBy('booking_created_at', descending: true).limit(limit);

      developer.log(
        'Tạo filtered stream cho Admin với các điều kiện filter',
        name: 'BookingRepository',
      );

      return query.snapshots().map((snapshot) {
        final bookings = snapshot.docs
            .map((doc) {
              try {
                return Booking.fromMap(doc.data(), doc.id);
              } catch (e) {
                developer.log(
                  'Lỗi parse filtered booking ${doc.id}: $e',
                  name: 'BookingRepository',
                );
                return null;
              }
            })
            .where((booking) => booking != null)
            .cast<Booking>()
            .toList();

        developer.log(
          'Filtered stream trả về ${bookings.length} bookings',
          name: 'BookingRepository',
        );

        return bookings;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo filtered stream: $e',
        name: 'BookingRepository',
      );
      return Stream.value(<Booking>[]);
    }
  }

  /// Hủy booking với comprehensive Transaction safety
  ///
  /// **🎯 PHƯƠNG THỨC ĐÃ ĐƯỢC TÁI CẤU TRÚC TOÀN DIỆN:**
  /// - BẮT BUỘC sử dụng FirebaseFirestore.runTransaction cho tất cả operations
  /// - Tích hợp đầy đủ business rules validation
  /// - Multi-document atomic updates: Booking + Trip capacity
  /// - Comprehensive error handling với Vietnamese messages
  ///
  /// **Business Logic Flow:**
  /// 1. **Validation Phase:** Kiểm tra booking tồn tại và trạng thái hợp lệ
  /// 2. **Read Phase:** Đọc Booking → Trip → Tour documents
  /// 3. **Update Phase:**
  ///    - Cập nhật booking status → canceled
  ///    - Nếu booking đã confirmed: Giảm Trip capacity
  ///
  /// **Business Rules:**
  /// - Chỉ cho phép hủy booking ở trạng thái: pending_payment, confirmed
  /// - Không thể hủy booking đã completed hoặc canceled
  /// - Nếu booking đã confirmed: PHẢI hoàn trả số chỗ cho Trip
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần hủy (bắt buộc)
  ///
  /// **Throws:** Exception với thông báo tiếng Việt chi tiết nếu:
  /// - Booking không tồn tại
  /// - Booking ở trạng thái không thể hủy
  /// - Trip/Tour không tồn tại
  /// - Transaction failed
  Future<void> cancelBooking({required String bookingId}) async {
    try {
      developer.log(
        '🚀 Bắt đầu quy trình hủy booking: $bookingId',
        name: 'BookingRepository',
      );

      // === THỰC HIỆN TRANSACTION TOÀN DIỆN ===
      await _firestore.runTransaction((transaction) async {
        developer.log(
          '📋 Transaction bắt đầu - ĐỌC TẤT CẢ DỮ LIỆU TRƯỚC',
          name: 'BookingRepository',
        );

        // === PHASE 1: READ ALL DATA FIRST ===
        
        // 1.1: Đọc Booking document
        final bookingDocRef =
            _firestore.collection(_collectionName).doc(bookingId);
        final bookingSnapshot = await transaction.get(bookingDocRef);

        if (!bookingSnapshot.exists || bookingSnapshot.data() == null) {
          throw Exception(
              'Không tìm thấy đơn đặt tour với mã: $bookingId. Vui lòng kiểm tra lại.');
        }

        final currentBooking = Booking.fromMap(
          bookingSnapshot.data()!,
          bookingSnapshot.id,
        );

        // 1.2: Đọc Trip document
        final tripDocRef = _firestore
            .collection(AppConstants.collectionTrip)
            .doc(currentBooking.tripId);
        final tripSnapshot = await transaction.get(tripDocRef);

        if (!tripSnapshot.exists || tripSnapshot.data() == null) {
          throw Exception(
              'Không tìm thấy thông tin chuyến đi: ${currentBooking.tripId}. '
              'Vui lòng liên hệ quản trị viên.');
        }

        final tripData = tripSnapshot.data()!;
        final currentCapacity = tripData['current_capacity'] ?? 0;
        final currentStatus = TripStatus.fromString(tripData['trip_status'] ?? 'upcoming');

        developer.log(
          '✅ Đã đọc tất cả dữ liệu: Booking(${currentBooking.bookingStatus.value}) + Trip($currentCapacity chỗ)',
          name: 'BookingRepository',
        );

        // === PHASE 2: VALIDATE BUSINESS RULES ===
        
        // Kiểm tra trạng thái có thể hủy
        final nonCancellableStatuses = [
          BookingStatus.completed,
          BookingStatus.canceled,
        ];

        if (nonCancellableStatuses.contains(currentBooking.bookingStatus)) {
          String errorMessage;
          switch (currentBooking.bookingStatus) {
            case BookingStatus.completed:
              errorMessage = 'Tour đã hoàn thành không thể hủy.';
              break;
            case BookingStatus.canceled:
              errorMessage = 'Tour đã được hủy trước đó.';
              break;
            default:
              errorMessage =
                  'Không thể hủy tour ở trạng thái ${currentBooking.bookingStatus.displayName}.';
          }
          throw Exception(errorMessage);
        }

        if (currentBooking.bookingStatus != BookingStatus.pending_payment &&
            currentBooking.bookingStatus != BookingStatus.confirmed) {
          throw Exception(
              'Chỉ có thể hủy tour ở trạng thái "Chờ thanh toán" hoặc "Đã xác nhận". '
              'Trạng thái hiện tại: ${currentBooking.bookingStatus.displayName}.');
        }

        // === PHASE 3: CALCULATE REFUND ===
        
        final tripStartDate = (tripData['trip_start_date'] as Timestamp).toDate();
        final now = DateTime.now();
        final daysUntilStart = tripStartDate.difference(now).inDays;

        double paidAmount = 0.0;
        if (currentBooking.paymentStatus == PaymentStatus.deposit_paid) {
          paidAmount = currentBooking.finalTotalAmount * BusinessRules.depositRatio;
        }

        double refundAmount = 0.0;
        PaymentStatus newPaymentStatus = currentBooking.paymentStatus;

        if (paidAmount > 0 && daysUntilStart >= BusinessRules.refundThresholdDays) {
          refundAmount = paidAmount * BusinessRules.customerCancelRefundRatio;
          newPaymentStatus = PaymentStatus.refund_required;
        }

        developer.log(
          '💰 Tính refund: days=$daysUntilStart, paid=$paidAmount → refund=$refundAmount',
          name: 'BookingRepository',
        );

        // === PHASE 4: WRITE ALL CHANGES ===

        // 4.1: Cập nhật Booking
        transaction.update(bookingDocRef, {
          'booking_status': BookingStatus.canceled.value,
          'payment_status': newPaymentStatus.value,
          'refund_amount': refundAmount,
          'booking_updated_at': FieldValue.serverTimestamp(),
        });

        // 4.2: Cập nhật Trip capacity (TẤT CẢ booking đều đã tăng capacity khi tạo)
        final totalPassengers = currentBooking.numberOfAdults +
            currentBooking.numberOfChildren +
            currentBooking.numberOfBabies;
            
        final newCapacity = (currentCapacity - totalPassengers).clamp(0, double.infinity).toInt();
        
        final tripUpdateData = <String, dynamic>{
          'current_capacity': newCapacity,
        };

        // Nếu Trip đang FULL và sau khi giảm có chỗ, chuyển về UPCOMING
        if (currentStatus.isFull && newCapacity < currentCapacity) {
          tripUpdateData['trip_status'] = TripStatus.upcoming.value;
          developer.log(
            '🔥 Trip chuyển từ FULL về UPCOMING: $newCapacity chỗ có sẵn',
            name: 'BookingRepository',
          );
        }

        transaction.update(tripDocRef, tripUpdateData);

        // 4.3: Giảm booking_count của Tour (CHỈ khi booking đã confirmed)
        if (currentBooking.bookingStatus == BookingStatus.confirmed) {
          final tourId = tripData['tour_id'] as String;
          final tourDocRef = _firestore.collection(AppConstants.collectionTour).doc(tourId);
          
          transaction.update(tourDocRef, {
            'booking_count': FieldValue.increment(-1),
          });

          developer.log(
            '📝 Đã lên lịch giảm booking_count cho tour $tourId',
            name: 'BookingRepository',
          );
        }

        developer.log(
          '🎯 Transaction chuẩn bị commit với ${totalPassengers} chỗ hoàn trả...',
          name: 'BookingRepository',
        );
      });

      // === TRANSACTION HOÀN THÀNH ===
      developer.log(
        '🎉 Hủy booking thành công: $bookingId',
        name: 'BookingRepository',
      );

      // Gửi thông báo cho khách hàng
      try {
        // Lấy lại booking để có refund amount
        final updatedBooking = await getBookingById(bookingId);
        if (updatedBooking != null) {
          // Lấy thông tin tour để có tên tour rút gọn
          String tourName = 'tour';
          try {
            final trip =
                await _tripRepository.getTripById(updatedBooking.tripId);
            if (trip != null) {
              final tour = await _tourRepository.getTourById(trip.tourId);
              if (tour != null) {
                tourName = _shortenTourName(tour.tourName);
              }
            }
          } catch (e) {
            developer.log('Lỗi lấy thông tin tour cho thông báo: $e',
                name: 'BookingRepository');
          }

          String notificationMessage =
              'Chúng tôi đã xử lý yêu cầu hủy "$tourName" của bạn (Mã: $bookingId).';
          if (updatedBooking.refundAmount != null &&
              updatedBooking.refundAmount! > 0) {
            notificationMessage +=
                ' Số tiền hoàn trả: ${_formatCurrency(updatedBooking.refundAmount!)}.';
          }
          notificationMessage +=
              ' Hy vọng sẽ được phục vụ bạn trong tương lai!';

          final notification = NotificationModel(
            notificationId: '', // Sẽ được tạo tự động bởi Firebase
            recipientType: RecipientType.customer,
            recipientId: updatedBooking.cusId,
            notifTitle: 'Đã hủy tour theo yêu cầu',
            notifMessage: notificationMessage,
            notifType: NotificationType.booking_canceled,
            notifAction: 'view_booking',
            notifTargetEntity: 'booking',
            notifTargetEntityId: bookingId,
            notifIsRead: false,
            notifCreatedAt: DateTime.now(),
          );

          await _notificationRepository.createNotification(notification);
        }
      } catch (e) {
        developer.log('Lỗi gửi thông báo: $e', name: 'BookingRepository');
      }
    } catch (e) {
      developer.log(
        '❌ Lỗi hủy booking $bookingId: $e',
        name: 'BookingRepository',
      );

      // Re-throw với error message thân thiện
      if (e.toString().startsWith('Exception:')) {
        rethrow;
      } else {
        throw Exception('Không thể hủy tour. Lỗi hệ thống: $e');
      }
    }
  }

  /// Lấy tổng số booking theo trạng thái thanh toán cho dashboard analytics
  ///
  /// Phương thức này tối ưu cho:
  /// - Dashboard admin hiển thị thống kê
  /// - Báo cáo doanh thu và thanh toán
  /// - Monitoring sức khỏe hệ thống
  ///
  /// [paymentStatus] - Trạng thái thanh toán cần đếm (bắt buộc)
  ///
  /// Returns: Số lượng booking với trạng thái tương ứng, 0 nếu có lỗi
  Future<int> getBookingCountByPaymentStatus(
      PaymentStatus paymentStatus) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('payment_status', isEqualTo: paymentStatus.value)
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      developer.log(
        '❌ Lỗi đếm đơn đặt tour theo payment status - $e',
        name: 'BookingRepository',
      );
      return 0;
    }
  }

  /// Tạo booking trong transaction
  ///
  /// [booking] - Đối tượng booking cần tạo
  /// [transaction] - Transaction Firebase
  ///
  /// Returns: Future<void>
  Future<void> createBookingInTransaction(
    Booking booking,
    Transaction transaction,
  ) async {
    try {
      developer.log(
        'Tạo booking trong transaction: ${booking.bookingId}',
        name: 'BookingRepository',
      );

      final bookingRef =
          _firestore.collection(_collectionName).doc(booking.bookingId);

      transaction.set(bookingRef, booking.toMap());

      developer.log(
        'Đã thêm booking vào transaction',
        name: 'BookingRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi tạo booking trong transaction: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Đánh dấu rằng khách hàng đã xác nhận đã chuyển khoản
  ///
  /// Phương thức này cập nhật trường is_confirmed_by_cus thành true,
  /// cho biết khách hàng đã thực hiện chuyển khoản qua QR code.
  ///
  /// [bookingId] - ID của booking cần cập nhật (bắt buộc)
  ///
  /// Returns: Future<void>
  ///
  /// Throws: Exception nếu booking không tồn tại hoặc có lỗi cập nhật
  Future<void> markAsPaymentConfirmedByCus(String bookingId) async {
    try {
      final docRef = _firestore.collection(_collectionName).doc(bookingId);

      // Kiểm tra booking tồn tại và lấy thông tin chi tiết
      final docSnapshot = await docRef.get();
      if (!docSnapshot.exists) {
        throw Exception('Đơn đặt tour không tồn tại với ID: $bookingId');
      }

      final bookingData = docSnapshot.data()!;
      final booking = Booking.fromMap(bookingData, docSnapshot.id);

      developer.log(
        'Khách hàng ${booking.cusId} xác nhận đã chuyển tiền cho booking $bookingId',
        name: 'BookingRepository',
      );

      // Cập nhật trường is_confirmed_by_cus
      await docRef.update({
        'is_confirmed_by_cus': true,
        'booking_updated_at': FieldValue.serverTimestamp(),
      });

      developer.log(
        '✅ Đánh dấu khách hàng đã xác nhận chuyển khoản thành công - $bookingId',
        name: 'BookingRepository',
      );

      // 🚀 TÍNH NĂNG MỚI: Gửi notification real-time cho TẤT CẢ Admin
      try {
        developer.log(
          '📢 Bắt đầu gửi thông báo cho Admin về xác nhận chuyển tiền - $bookingId',
          name: 'BookingRepository',
        );

        // Tạo nội dung thông báo chi tiết
        final totalAmount = booking.finalTotalAmount;
        final formattedAmount = totalAmount.toStringAsFixed(0).replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            );

        final title = 'Khách hàng báo đã chuyển tiền';
        final message =
            'Đơn đặt tour ${bookingId} đã được khách hàng xác nhận chuyển khoản số tiền: ${formattedAmount}đ\n'
            'Vui lòng kiểm tra tài khoản và xác nhận thanh toán.';

        // Gửi notification cho tất cả Admin
        final notificationResult =
            await _notificationRepository.notifyAllAdmins(
          title: title,
          message: message,
          notificationType: NotificationType.admin_warning,
          relatedEntityId: bookingId,
          adminRepository: _adminRepository,
        );

        final successCount = notificationResult['successCount'] ?? 0;
        final totalAdmins = notificationResult['totalAdmins'] ?? 0;

        if (successCount > 0) {
          developer.log(
            '🎯 Gửi thông báo thành công cho $successCount/$totalAdmins Admin về booking $bookingId',
            name: 'BookingRepository',
          );
        } else {
          developer.log(
            '⚠️ Không gửi được thông báo cho Admin nào về booking $bookingId',
            name: 'BookingRepository',
          );
        }

        // Log chi tiết nếu có lỗi
        if (notificationResult.containsKey('error')) {
          developer.log(
            '❌ Lỗi gửi notification: ${notificationResult['error']}',
            name: 'BookingRepository',
          );
        }
      } catch (notificationError) {
        // Log lỗi nhưng KHÔNG làm fail toàn bộ operation
        developer.log(
          '❌ Lỗi gửi thông báo cho Admin về booking $bookingId: $notificationError',
          name: 'BookingRepository',
        );

        // Notification failure KHÔNG được làm fail việc cập nhật booking
        // Vì việc khách hàng xác nhận chuyển tiền quan trọng hơn
      }
    } catch (e) {
      developer.log(
        '❌ Lỗi đánh dấu xác nhận chuyển khoản - $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Thực hiện cập nhật trạng thái bán tự động toàn diện cho booking
  ///
  /// **🎯 CHỨC NĂNG TOÀN DIỆN (Version 2.0):**
  /// - Cập nhật booking completed khi trip kết thúc (giữ nguyên)
  /// - Gửi tour reminder 3 ngày trước khởi hành (giữ nguyên)
  /// - Gửi payment reminder cho khách hàng (24h)
  /// - Gửi admin warning về booking sắp hết hạn (36h)
  /// - Tự động hủy booking quá hạn (48h)
  ///
  /// **🔧 KIẾN TRÚC LINH HOẠT:**
  /// - Hỗ trợ cả Customer-specific và System-wide processing
  /// - Feature flags để enable/disable từng tính năng
  /// - Batch processing để tối ưu performance
  /// - Comprehensive statistics tracking
  ///
  /// **Parameters:**
  /// - [customerId]: ID khách hàng (optional) - nếu có thì chỉ xử lý booking của customer đó
  ///
  /// **Returns:** Map<String, int> - Báo cáo thống kê chi tiết
  ///
  /// **Statistics Keys:**
  /// - 'processed': Tổng số booking đã xử lý
  /// - 'completed': Số booking được cập nhật thành completed
  /// - 'tourReminders': Số tour reminder đã gửi
  /// - 'paymentReminders': Số payment reminder đã gửi
  /// - 'adminWarnings': Số admin warning đã gửi
  /// - 'autoCanceled': Số booking đã bị hủy tự động
  /// - 'errors': Số lỗi gặp phải
  ///
  /// **Throws:** Exception nếu có lỗi nghiêm trọng
  Future<Map<String, int>> performSemiAutomaticStatusUpdates({
    String? customerId,
  }) async {
    // === KHỞI TẠO STATISTICS & TIMING ===
    final statistics = {
      'processed': 0,
      'completed': 0,
      'tourReminders': 0,
      'paymentReminders': 0,
      'adminWarnings': 0,
      'autoCanceled': 0,
      'errors': 0,
    };

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    try {
      developer.log(
        'Bắt đầu hệ thống bán tự động ${customerId != null ? "cho customer: $customerId" : "toàn hệ thống"}',
        name: 'BookingRepository',
      );

      // === QUERY STRATEGY: Linh hoạt theo customerId ===
      Query bookingQuery = _firestore.collection(_collectionName).where(
          'booking_created_at',
          isGreaterThan: Timestamp.fromDate(thirtyDaysAgo));

      if (customerId != null && customerId.isNotEmpty) {
        bookingQuery = bookingQuery.where('cus_id', isEqualTo: customerId);
        developer.log('Query booking của customer: $customerId',
            name: 'BookingRepository');
      } else {
        developer.log('Query tất cả booking trong 30 ngày',
            name: 'BookingRepository');
      }

      final querySnapshot = await bookingQuery.get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không có booking nào cần xử lý trong 30 ngày gần nhất',
          name: 'BookingRepository',
        );
        return statistics;
      }

      developer.log(
        'Tìm thấy ${querySnapshot.docs.length} booking cần kiểm tra',
        name: 'BookingRepository',
      );

      // === BATCH PROCESSING: 50 booking mỗi batch ===
      const batchSize = 50;
      final allBookings = querySnapshot.docs;

      for (int startIndex = 0;
          startIndex < allBookings.length;
          startIndex += batchSize) {
        final endIndex = (startIndex + batchSize < allBookings.length)
            ? startIndex + batchSize
            : allBookings.length;

        final batchDocs = allBookings.sublist(startIndex, endIndex);

        developer.log(
          'Xử lý batch ${startIndex + 1}-$endIndex/${allBookings.length}',
          name: 'BookingRepository',
        );

        await _processBatchBookings(batchDocs, now, statistics);
      }

      developer.log(
        '''Hoàn thành hệ thống bán tự động:
        - Processed: ${statistics['processed']}
        - Completed: ${statistics['completed']}
        - Tour reminders: ${statistics['tourReminders']}
        - Payment reminders: ${statistics['paymentReminders']}
        - Admin warnings: ${statistics['adminWarnings']}
        - Auto canceled: ${statistics['autoCanceled']}
        - Errors: ${statistics['errors']}''',
        name: 'BookingRepository',
      );

      return statistics;
    } catch (e) {
      statistics['errors'] = statistics['errors']! + 1;
      developer.log(
        'Lỗi nghiêm trọng trong hệ thống bán tự động: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Xử lý một batch booking theo 5 logic flow định nghĩa trong BUSINESS_RULES.md
  ///
  /// **🎯 5 LOGIC FLOWS:**
  /// 1. **Auto Complete**: Cập nhật booking completed khi trip kết thúc
  /// 2. **Tour Reminder**: Gửi nhắc nhở 3 ngày trước khởi hành
  /// 3. **Payment Reminder**: Gửi nhắc nhở thanh toán sau 24h
  /// 4. **Admin Warning**: Gửi cảnh báo Admin ở 36h (12h trước hết hạn)
  /// 5. **Auto Cancel**: Hủy booking quá 48h không thanh toán
  ///
  /// **Parameters:**
  /// - [batchDocs]: Danh sách DocumentSnapshot của booking trong batch
  /// - [now]: Thời điểm hiện tại để tính toán
  /// - [statistics]: Map statistics để cập nhật counter
  ///
  /// **Returns:** void - Cập nhật trực tiếp statistics map
  Future<void> _processBatchBookings(
    List<QueryDocumentSnapshot> batchDocs,
    DateTime now,
    Map<String, int> statistics,
  ) async {
    for (final doc in batchDocs) {
      try {
        statistics['processed'] = statistics['processed']! + 1;

        // Parse booking data
        final data = doc.data() as Map<String, dynamic>;
        final booking = Booking.fromMap(data, doc.id);

        developer.log(
          'Xử lý booking: ${booking.bookingId} - Status: ${booking.bookingStatus.displayName}',
          name: 'BookingRepository',
        );

        // === LOGIC FLOW 1: AUTO COMPLETE ===
        if (BusinessRules.enableAutoComplete) {
          final completed = await _processAutoCompleteFlow(booking, now);
          if (completed) {
            statistics['completed'] = statistics['completed']! + 1;
            continue; // Skip các logic khác nếu đã completed
          }
        }

        // === LOGIC FLOW 2: TOUR REMINDER ===
        if (BusinessRules.enableTourReminder) {
          final sent = await _processTourReminderFlow(booking, now);
          if (sent) {
            statistics['tourReminders'] = statistics['tourReminders']! + 1;
          }
        }

        // === LOGIC FLOW 3: PAYMENT REMINDER ===
        if (BusinessRules.enablePaymentReminder) {
          final sent = await _processPaymentReminderFlow(booking, now);
          if (sent) {
            statistics['paymentReminders'] =
                statistics['paymentReminders']! + 1;
          }
        }

        // === LOGIC FLOW 4: ADMIN WARNING ===
        if (BusinessRules.enableAdminWarning) {
          final sent = await _processAdminWarningFlow(booking, now);
          if (sent) {
            statistics['adminWarnings'] = statistics['adminWarnings']! + 1;
          }
        }

        // === LOGIC FLOW 5: AUTO CANCEL ===
        if (BusinessRules.enableAutoCancel) {
          final canceled = await _processAutoCancelFlow(booking, now);
          if (canceled) {
            statistics['autoCanceled'] = statistics['autoCanceled']! + 1;
          }
        }
      } catch (e) {
        statistics['errors'] = statistics['errors']! + 1;
        developer.log(
          'Lỗi xử lý booking ${doc.id}: $e',
          name: 'BookingRepository',
        );
        // Tiếp tục với booking tiếp theo, không throw
      }
    }
  }

  /// **LOGIC FLOW 1: AUTO COMPLETE**
  /// Tự động cập nhật booking status thành completed khi trip kết thúc và có tourist điểm danh
  ///
  /// **Conditions:**
  /// - Booking status: confirmed
  /// - Trip end_date đã qua (sử dụng denormalized tripEndDate)
  /// - **MỚI: Có ít nhất 1 tourist đã được HDV điểm danh**
  ///
  /// **Returns:** bool - true nếu đã cập nhật thành completed
  Future<bool> _processAutoCompleteFlow(Booking booking, DateTime now) async {
    try {
      // Chỉ xử lý booking confirmed
      if (booking.bookingStatus != BookingStatus.confirmed) {
        return false;
      }

      // Kiểm tra trip đã kết thúc chưa (sử dụng denormalized data)
      if (booking.tripEndDate.isAfter(now)) {
        return false; // Trip chưa kết thúc
      }

      // ĐIỀU KIỆN MỚI: Kiểm tra có ít nhất 1 tourist đã điểm danh
      final hasCheckedInTourist =
          await _touristRepository.hasAnyCheckedInTourist(booking.bookingId);
      if (!hasCheckedInTourist) {
        developer.log(
          'Booking ${booking.bookingId} không thể auto-complete: chưa có du khách nào điểm danh',
          name: 'BookingRepository',
        );
        return false; // Chưa có ai điểm danh, không auto-complete
      }

      developer.log(
        'Tự động cập nhật booking completed: ${booking.bookingId} (có du khách điểm danh)',
        name: 'BookingRepository',
      );

      // Cập nhật cả booking status và payment status trong transaction
      await _firestore.runTransaction((transaction) async {
        final bookingRef =
            _firestore.collection(_collectionName).doc(booking.bookingId);

        transaction.update(bookingRef, {
          'booking_status': BookingStatus.completed.value,
          'payment_status': PaymentStatus.fully_paid.value,
          'booking_updated_at': FieldValue.serverTimestamp(),
        });

        developer.log(
          '✅ Tự động cập nhật booking thành completed với payment fully_paid: ${booking.bookingId}',
          name: 'BookingRepository',
        );
      });

      // Lấy thông tin tour để có tên tour rút gọn (cần Trip để lấy tourId)
      final trip = await _tripRepository.getTripById(booking.tripId);
      String tourName = 'tour';
      if (trip != null) {
        final tour = await _tourRepository.getTourById(trip.tourId);
        tourName = tour != null ? _shortenTourName(tour.tourName) : 'tour';
      }

      // Gửi thông báo completed
      await _notificationRepository.createNotification(
        NotificationModel(
          notificationId: '',
          recipientType: RecipientType.customer,
          recipientId: booking.cusId,
          notifTitle: 'Cảm ơn bạn đã đồng hành cùng chúng tôi!',
          notifMessage:
              'Hy vọng bạn đã có những kỷ niệm tuyệt vời với "$tourName". Chúng tôi rất mong nhận được đánh giá từ bạn để cải thiện dịch vụ tốt hơn!',
          notifType: NotificationType.booking_completed,
          notifAction: 'navigate_to_review',
          notifTargetEntity: 'booking',
          notifTargetEntityId: booking.bookingId,
          notifIsRead: false,
          notifCreatedAt: now,
        ),
      );

      return true;
    } catch (e) {
      developer.log('Lỗi auto complete booking ${booking.bookingId}: $e',
          name: 'BookingRepository');
      return false;
    }
  }

  /// **LOGIC FLOW 2: TOUR REMINDER**
  /// Gửi nhắc nhở linh hoạt từ 0-3 ngày trước ngày khởi hành
  ///
  /// **Conditions:**
  /// - Booking status: confirmed
  /// - Từ 0-3 ngày trước trip start_date
  /// - Chưa gửi tour reminder trước đó
  ///
  /// **Returns:** bool - true nếu đã gửi reminder
  Future<bool> _processTourReminderFlow(Booking booking, DateTime now) async {
    try {
      // Chỉ xử lý booking confirmed
      if (booking.bookingStatus != BookingStatus.confirmed) {
        return false;
      }

      // Kiểm tra thời gian: linh hoạt từ 0-3 ngày trước khởi hành (sử dụng denormalized data)
      final daysUntilDeparture = booking.tripStartDate.difference(now).inDays;

      if (daysUntilDeparture > 3 || daysUntilDeparture < 0) {
        return false; // Không trong khoảng thời gian gửi thông báo
      }

      developer.log(
        'Booking ${booking.bookingId}: Còn $daysUntilDeparture ngày đến khởi hành, kiểm tra thông báo nhắc nhở',
        name: 'BookingRepository',
      );

      // Kiểm tra đã gửi reminder chưa
      final alreadySent = await _notificationRepository
          .hasDepartureReminderBeenSent(booking.bookingId);
      if (alreadySent) {
        developer.log(
          'Thông báo nhắc nhở đã được gửi trước đó cho booking ${booking.bookingId}',
          name: 'BookingRepository',
        );
        return false;
      }

      // Lấy và rút gọn tên tour (cần Trip để lấy tourId)
      String tourName = 'tour của bạn';
      String formattedStartDate =
          '${booking.tripStartDate.day.toString().padLeft(2, '0')}/${booking.tripStartDate.month.toString().padLeft(2, '0')}/${booking.tripStartDate.year}';

      final trip = await _tripRepository.getTripById(booking.tripId);
      if (trip != null) {
        final tour = await _tourRepository.getTourById(trip.tourId);
        if (tour != null) {
          tourName = _shortenTourName(tour.tourName);
        }
      }

      // Tạo nội dung thông báo thân thiện hơn
      String notifMessage;
      if (daysUntilDeparture == 0) {
        notifMessage =
            '"$tourName" sẽ khởi hành hôm nay ($formattedStartDate). Hãy sẵn sàng cho một kỳ nghỉ tuyệt vời nhé!';
      } else {
        notifMessage =
            '"$tourName" sẽ khởi hành trong $daysUntilDeparture ngày nữa ($formattedStartDate). Hãy chuẩn bị hành lý và sẵn sàng cho một kỳ nghỉ tuyệt vời nhé!';
      }

      developer.log(
        'Gửi tour reminder cho booking: ${booking.bookingId}',
        name: 'BookingRepository',
      );

      // Gửi thông báo reminder với nội dung mới
      await _notificationRepository.createNotification(
        NotificationModel(
          notificationId: '',
          recipientType: RecipientType.customer,
          recipientId: booking.cusId,
          notifTitle: 'Chuyến đi của bạn sắp bắt đầu!',
          notifMessage: notifMessage,
          notifType: NotificationType.tour_reminder,
          notifAction: 'view_trip_details',
          notifTargetEntity: 'booking',
          notifTargetEntityId: booking.bookingId,
          notifIsRead: false,
          notifCreatedAt: now,
        ),
      );

      developer.log(
        'Đã gửi thông báo nhắc nhở khởi hành cho booking ${booking.bookingId}',
        name: 'BookingRepository',
      );

      return true;
    } catch (e) {
      developer.log('Lỗi gửi tour reminder ${booking.bookingId}: $e',
          name: 'BookingRepository');
      return false;
    }
  }

  /// **LOGIC FLOW 3: PAYMENT REMINDER**
  /// Gửi nhắc nhở thanh toán cọc sau 24 giờ
  ///
  /// **Conditions:**
  /// - Booking status: pending_payment
  /// - Payment status: pending_deposit
  /// - Đã qua 24 giờ kể từ booking_created_at
  /// - Chưa gửi payment reminder trước đó
  ///
  /// **Returns:** bool - true nếu đã gửi reminder
  Future<bool> _processPaymentReminderFlow(
      Booking booking, DateTime now) async {
    try {
      // Chỉ xử lý booking pending_payment với pending_deposit
      if (booking.bookingStatus != BookingStatus.pending_payment ||
          booking.paymentStatus != PaymentStatus.pending_deposit) {
        return false;
      }

      // Kiểm tra đã qua 24 giờ chưa
      final twentyFourHoursAfter = booking.bookingCreatedAt.add(
          Duration(hours: BusinessRules.customerReminderHoursAfterCreation));
      if (now.isBefore(twentyFourHoursAfter)) {
        return false; // Chưa đến thời gian reminder
      }

      // Kiểm tra đã gửi payment reminder chưa
      final alreadySent = await _notificationRepository
          .hasPaymentReminderBeenSent(booking.bookingId);
      if (alreadySent) {
        return false;
      }

      // Lấy thông tin tour để có tên tour rút gọn
      String tourName = 'tour';
      try {
        final trip = await _tripRepository.getTripById(booking.tripId);
        if (trip != null) {
          final tour = await _tourRepository.getTourById(trip.tourId);
          if (tour != null) {
            tourName = _shortenTourName(tour.tourName);
          }
        }
      } catch (e) {
        developer.log('Lỗi lấy thông tin tour cho thông báo: $e',
            name: 'BookingRepository');
      }

      developer.log(
        'Gửi payment reminder cho booking: ${booking.bookingId}',
        name: 'BookingRepository',
      );

      // Gửi thông báo payment reminder
      await _notificationRepository.createNotification(
        NotificationModel(
          notificationId: '',
          recipientType: RecipientType.customer,
          recipientId: booking.cusId,
          notifTitle: 'Đừng bỏ lỡ chuyến đi của bạn!',
          notifMessage:
              'Chúng tôi vẫn đang giữ chỗ cho bạn trong "$tourName", nhưng thời hạn thanh toán sắp hết. Hãy hoàn tất đặt cọc để đảm bảo không mất chỗ trong chuyến đi tuyệt vời này nhé!',
          notifType: NotificationType.payment_reminder,
          notifAction: 'navigate_to_payment',
          notifTargetEntity: 'booking',
          notifTargetEntityId: booking.bookingId,
          notifIsRead: false,
          notifCreatedAt: now,
        ),
      );

      return true;
    } catch (e) {
      developer.log('Lỗi gửi payment reminder ${booking.bookingId}: $e',
          name: 'BookingRepository');
      return false;
    }
  }

  /// **LOGIC FLOW 4: ADMIN WARNING**
  /// Gửi cảnh báo Admin về booking sắp hết hạn (36 giờ = 12 giờ trước hết hạn)
  ///
  /// **Conditions:**
  /// - Booking status: pending_payment
  /// - Payment status: pending_deposit
  /// - Đã qua 36 giờ kể từ booking_created_at
  /// - Chưa gửi admin warning trước đó
  ///
  /// **Returns:** bool - true nếu đã gửi warning
  Future<bool> _processAdminWarningFlow(Booking booking, DateTime now) async {
    try {
      // Chỉ xử lý booking pending_payment với pending_deposit
      if (booking.bookingStatus != BookingStatus.pending_payment ||
          booking.paymentStatus != PaymentStatus.pending_deposit) {
        return false;
      }

      // Kiểm tra đã qua 36 giờ chưa (12 giờ trước hết hạn 48 giờ)
      final thirtyFourHoursAfter = booking.bookingCreatedAt.add(Duration(
          hours: BusinessRules.bookingHoldingHours -
              BusinessRules.adminWarningHoursBeforeExpiry));
      if (now.isBefore(thirtyFourHoursAfter)) {
        return false; // Chưa đến thời gian warning
      }

      // Kiểm tra đã gửi admin warning chưa
      final alreadySent = await _notificationRepository
          .hasAdminWarningBeenSent(booking.bookingId);
      if (alreadySent) {
        return false;
      }

      developer.log(
        'Gửi admin warning cho booking: ${booking.bookingId}',
        name: 'BookingRepository',
      );

      // Lấy danh sách tất cả Admin IDs
      final adminIds = await _adminRepository.getAllAdminIds();
      if (adminIds.isEmpty) {
        developer.log('Không tìm thấy Admin để gửi warning',
            name: 'BookingRepository');
        return false;
      }

      // Lấy thông tin tour để có tên tour rút gọn
      String tourName = 'tour';
      try {
        final trip = await _tripRepository.getTripById(booking.tripId);
        if (trip != null) {
          final tour = await _tourRepository.getTourById(trip.tourId);
          if (tour != null) {
            tourName = _shortenTourName(tour.tourName);
          }
        }
      } catch (e) {
        developer.log('Lỗi lấy thông tin tour cho thông báo admin: $e',
            name: 'BookingRepository');
      }

      // Gửi warning đến tất cả Admin
      await _notificationRepository.createBulkNotifications(
        recipientIds: adminIds,
        recipientType: RecipientType.admin,
        title: '⚠️ Đơn hàng cần xử lý ưu tiên',
        message:
            'Đơn đặt "$tourName" (${booking.bookingId}) sẽ hết hạn thanh toán trong 12 giờ nữa. Khách hàng có thể cần hỗ trợ để hoàn tất đặt cọc.',
        notificationType: NotificationType.admin_warning,
        action: 'review_booking',
        targetEntity: 'booking',
        targetEntityId: booking.bookingId,
      );

      return true;
    } catch (e) {
      developer.log('Lỗi gửi admin warning ${booking.bookingId}: $e',
          name: 'BookingRepository');
      return false;
    }
  }

  /// **LOGIC FLOW 5: AUTO CANCEL**
  /// Tự động hủy booking quá 48 giờ không thanh toán
  ///
  /// **Conditions:**
  /// - Booking status: pending_payment
  /// - Payment status: pending_deposit
  /// - Đã qua 48 giờ kể từ booking_created_at
  ///
  /// **Returns:** bool - true nếu đã hủy booking
  Future<bool> _processAutoCancelFlow(Booking booking, DateTime now) async {
    try {
      // Chỉ xử lý booking pending_payment với pending_deposit
      if (booking.bookingStatus != BookingStatus.pending_payment ||
          booking.paymentStatus != PaymentStatus.pending_deposit) {
        return false;
      }

      // Kiểm tra đã qua 48 giờ chưa
      final fortyEightHoursAfter = booking.bookingCreatedAt
          .add(Duration(hours: BusinessRules.bookingHoldingHours));
      if (now.isBefore(fortyEightHoursAfter)) {
        return false; // Chưa hết hạn
      }

      developer.log(
        'Tự động hủy booking quá hạn: ${booking.bookingId}',
        name: 'BookingRepository',
      );

      // Cập nhật status thành canceled với transaction
      await _firestore.runTransaction((transaction) async {
        // Cập nhật booking status
        final bookingRef =
            _firestore.collection(_collectionName).doc(booking.bookingId);
        transaction.update(bookingRef, {
          'booking_status': BookingStatus.canceled.value,
          'booking_updated_at': Timestamp.fromDate(now),
        });

        // ✅ Giảm currentCapacity khi auto-cancel (theo business logic mới)
        // Mọi booking đều đã tăng currentCapacity khi tạo, nên phải giảm khi hủy
        final totalPassengers = booking.numberOfAdults +
            booking.numberOfChildren +
            booking.numberOfBabies;
        await _tripRepository.decrementTripCapacity(
          tripId: booking.tripId,
          numberOfTourists: totalPassengers,
          transaction: transaction,
        );

        // Note: Không cần giảm bookingCount vì booking pending_payment chưa được đếm vào bookingCount
      });

      // Lấy thông tin tour để có tên tour rút gọn
      String tourName = 'tour';
      try {
        final trip = await _tripRepository.getTripById(booking.tripId);
        if (trip != null) {
          final tour = await _tourRepository.getTourById(trip.tourId);
          if (tour != null) {
            tourName = _shortenTourName(tour.tourName);
          }
        }
      } catch (e) {
        developer.log('Lỗi lấy thông tin tour cho thông báo: $e',
            name: 'BookingRepository');
      }

      // Gửi thông báo hủy
      await _notificationRepository.createNotification(
        NotificationModel(
          notificationId: '',
          recipientType: RecipientType.customer,
          recipientId: booking.cusId,
          notifTitle: 'Yêu cầu đặt tour đã hết hạn',
          notifMessage:
              'Rất tiếc, yêu cầu đặt "$tourName" của bạn đã hết hạn do không được đặt cọc trong vòng 48 giờ. Đừng lo, vẫn còn nhiều chuyến đi hấp dẫn khác đang chờ bạn khám phá!',
          notifType: NotificationType.booking_canceled,
          notifAction: 'view_booking_details',
          notifTargetEntity: 'booking',
          notifTargetEntityId: booking.bookingId,
          notifIsRead: false,
          notifCreatedAt: now,
        ),
      );

      return true;
    } catch (e) {
      developer.log('Lỗi auto cancel booking ${booking.bookingId}: $e',
          name: 'BookingRepository');
      return false;
    }
  }

  /// Kiểm tra booking có thể được đánh giá hay không
  ///
  /// **🎯 CHỨC NĂNG QUAN TRỌNG:**
  /// - Ngăn chặn việc review không hợp lệ (no-show customers)
  /// - Đảm bảo chỉ khách hàng thực sự tham gia tour mới có thể đánh giá
  ///
  /// **Business Logic:**
  /// 1. Booking phải có status = completed
  /// 2. Ít nhất một tourist trong booking phải có isCheckedIn = true
  /// 3. Trip phải đã kết thúc
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần kiểm tra
  ///
  /// **Returns:** Map chứa {canReview: bool, reason: String}
  ///
  /// **Throws:** Exception nếu booking không tồn tại
  Future<Map<String, dynamic>> canBookingBeReviewed(String bookingId) async {
    try {
      developer.log(
        'Kiểm tra quyền đánh giá cho booking: $bookingId',
        name: 'BookingRepository',
      );

      // 1. Lấy thông tin booking
      final booking = await getBookingById(bookingId);
      if (booking == null) {
        throw Exception('Không tìm thấy booking với ID: $bookingId');
      }

      // 2. Kiểm tra booking status
      if (booking.bookingStatus != BookingStatus.completed) {
        return {
          'canReview': false,
          'reason': 'Chỉ có thể đánh giá sau khi tour hoàn thành.',
        };
      }

      // 3. Lấy thông tin trip để kiểm tra ngày kết thúc
      final tripDoc = await _firestore
          .collection(AppConstants.collectionTrip)
          .doc(booking.tripId)
          .get();

      if (!tripDoc.exists) {
        return {
          'canReview': false,
          'reason': 'Không tìm thấy thông tin chuyến đi.',
        };
      }

      final tripData = tripDoc.data()!;
      final tripEndDate = (tripData['trip_end_date'] as Timestamp).toDate();

      // 4. Kiểm tra trip đã kết thúc chưa
      if (tripEndDate.isAfter(DateTime.now())) {
        return {
          'canReview': false,
          'reason': 'Chỉ có thể đánh giá sau khi tour kết thúc.',
        };
      }

      // 5. Kiểm tra có ít nhất một tourist được điểm danh
      final touristsQuery = await _firestore
          .collection(AppConstants.collectionTourist)
          .where('booking_id', isEqualTo: bookingId)
          .get();

      if (touristsQuery.docs.isEmpty) {
        return {
          'canReview': false,
          'reason': 'Không tìm thấy thông tin hành khách.',
        };
      }

      bool hasCheckedInTourist = false;
      for (final touristDoc in touristsQuery.docs) {
        final touristData = touristDoc.data();
        final isCheckedIn = touristData['is_checked_in'] ?? false;
        if (isCheckedIn) {
          hasCheckedInTourist = true;
          break;
        }
      }

      if (!hasCheckedInTourist) {
        return {
          'canReview': false,
          'reason': 'Chỉ khách hàng đã tham gia tour mới có thể đánh giá.',
        };
      }

      // 6. Tất cả điều kiện đều thỏa mãn
      developer.log(
        'Booking $bookingId được phép đánh giá',
        name: 'BookingRepository',
      );

      return {
        'canReview': true,
        'reason': 'Có thể đánh giá tour này.',
      };
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra quyền đánh giá cho booking $bookingId: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Xác nhận đã hoàn tiền cho booking
  ///
  /// **🎯 CHỨC NĂNG:**
  /// - Cập nhật payment_status từ refund_required → refunded
  /// - Chỉ Admin mới có quyền gọi phương thức này
  ///
  /// **Business Logic:**
  /// - Chỉ áp dụng cho booking có payment_status = refund_required
  /// - Booking phải ở trạng thái canceled
  /// - Phải có refund_amount > 0
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking đã hoàn tiền (bắt buộc)
  ///
  /// **Returns:** void
  ///
  /// **Throws:** Exception nếu:
  /// - Booking không tồn tại
  /// - Booking không ở trạng thái phù hợp
  /// - Không có tiền cần hoàn
  Future<void> confirmRefund({required String bookingId}) async {
    try {
      developer.log(
        'Bắt đầu xác nhận hoàn tiền cho booking: $bookingId',
        name: 'BookingRepository',
      );

      // Lấy thông tin booking
      final bookingDoc =
          await _firestore.collection(_collectionName).doc(bookingId).get();

      if (!bookingDoc.exists || bookingDoc.data() == null) {
        throw Exception('Không tìm thấy booking với ID: $bookingId');
      }

      final booking = Booking.fromMap(bookingDoc.data()!, bookingDoc.id);

      // Kiểm tra business rules
      if (booking.bookingStatus != BookingStatus.canceled) {
        throw Exception('Chỉ có thể hoàn tiền cho booking đã hủy');
      }

      if (booking.paymentStatus != PaymentStatus.refund_required) {
        throw Exception('Booking này không cần hoàn tiền');
      }

      if (booking.refundAmount == null || booking.refundAmount! <= 0) {
        throw Exception('Không có số tiền cần hoàn');
      }

      // Cập nhật payment status
      await _firestore.collection(_collectionName).doc(bookingId).update({
        'payment_status': PaymentStatus.refunded.value,
        'booking_updated_at': FieldValue.serverTimestamp(),
      });

      developer.log(
        'Đã xác nhận hoàn tiền ${booking.refundAmount!.toStringAsFixed(0)} VNĐ cho booking: $bookingId',
        name: 'BookingRepository',
      );

      // Gửi thông báo cho khách hàng về việc hoàn tiền
      try {
        final notification = NotificationModel(
          notificationId: '', // Sẽ được tạo tự động bởi Firebase
          recipientType: RecipientType.customer,
          recipientId: booking.cusId,
          notifTitle: 'Đã xử lý hoàn tiền cho bạn',
          notifMessage:
              'Chúng tôi đã hoàn trả ${_formatCurrency(booking.refundAmount!)} cho đơn hàng $bookingId. Số tiền sẽ về tài khoản của bạn trong 3-5 ngày làm việc. Cảm ơn bạn đã tin tưởng chúng tôi!',
          notifType: NotificationType.payment_refunded,
          notifAction: 'view_booking',
          notifTargetEntity: 'booking',
          notifTargetEntityId: bookingId,
          notifIsRead: false,
          notifCreatedAt: DateTime.now(),
        );

        await _notificationRepository.createNotification(notification);
      } catch (e) {
        developer.log('Lỗi gửi thông báo hoàn tiền: $e',
            name: 'BookingRepository');
      }
    } catch (e) {
      developer.log(
        'Lỗi xác nhận hoàn tiền cho booking $bookingId: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Helper method để format tiền tệ
  String _formatCurrency(double amount) {
    // Simple formatting - có thể thay bằng formatter phức tạp hơn
    final formatter = amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
    return '${formatter}đ';
  }

  /// Rút gọn tên tour cho thông báo
  ///
  /// Logic:
  /// - Nếu có dấu " - ": Lấy phần trước dấu "-" đầu tiên
  /// - Nếu không có "-": Giới hạn 30 ký tự, cắt tại từ cuối cùng + thêm "..."
  /// - Loại bỏ khoảng trắng thừa
  String _shortenTourName(String fullName) {
    try {
      // Loại bỏ khoảng trắng thừa
      final trimmed = fullName.trim();

      if (trimmed.isEmpty) {
        return 'tour của bạn';
      }

      // Kiểm tra có dấu " - " không
      if (trimmed.contains(' - ')) {
        // Lấy phần trước dấu "-" đầu tiên
        return trimmed.split(' - ').first.trim();
      }

      // Nếu không có "-", giới hạn 30 ký tự
      if (trimmed.length <= 30) {
        return trimmed;
      }

      // Cắt tại 30 ký tự, tìm khoảng trắng cuối cùng
      final substring = trimmed.substring(0, 30);
      final lastSpace = substring.lastIndexOf(' ');

      if (lastSpace > 0) {
        return substring.substring(0, lastSpace) + '...';
      }

      return substring + '...';
    } catch (e) {
      developer.log(
        'Lỗi rút gọn tên tour: $e',
        name: 'BookingRepository',
      );
      return 'tour của bạn';
    }
  }

  // === STATISTICS METHODS ===

  /// Lấy thống kê booking tháng hiện tại cho Admin Dashboard
  ///
  /// **🎯 CHỨC NĂNG:**
  /// - Dành cho Admin Dashboard thống kê theo tháng hiện tại
  /// - Trả về cả số lượng bookings và doanh thu tháng này
  /// - Chỉ tính bookings được tạo trong tháng hiện tại
  ///
  /// **Business Logic theo BUSINESS_RULES.md:**
  /// - Phạm vi thời gian: Từ ngày 1 đến ngày cuối cùng của tháng hiện tại
  /// - Bookings tháng: Tất cả bookings được tạo trong tháng (kể cả pending)
  /// - Doanh thu tháng: Chỉ tính bookings được tạo trong tháng + đã thanh toán ít nhất cọc
  ///
  /// **Returns:** Map với keys:
  /// - 'bookingCount': Số lượng booking tạo trong tháng
  /// - 'revenue': Doanh thu từ bookings đã thanh toán trong tháng
  ///
  /// **Throws:** Exception nếu có lỗi query
  Future<Map<String, dynamic>> getStatsForCurrentMonth() async {
    try {
      developer.log(
        'Bắt đầu tính thống kê booking tháng hiện tại',
        name: 'BookingRepository',
      );

      // Tính phạm vi tháng hiện tại (timezone Việt Nam)
      final now = DateTime.now();
      final firstDayOfMonth = DateTime(now.year, now.month, 1);
      final lastDayOfMonth =
          DateTime(now.year, now.month + 1, 0, 23, 59, 59, 999);

      developer.log(
        'Phạm vi thống kê: ${firstDayOfMonth.toIso8601String()} đến ${lastDayOfMonth.toIso8601String()}',
        name: 'BookingRepository',
      );

      // Query tất cả bookings được tạo trong tháng
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('booking_created_at', isGreaterThanOrEqualTo: firstDayOfMonth)
          .where('booking_created_at', isLessThanOrEqualTo: lastDayOfMonth)
          .get();

      final allBookingsThisMonth = querySnapshot.docs
          .map((doc) =>
              Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // Đếm tổng booking tháng này
      final bookingCount = allBookingsThisMonth.length;

      // Tính doanh thu từ bookings đã thanh toán (deposit_paid hoặc fully_paid)
      final paidBookings = allBookingsThisMonth
          .where((booking) =>
              booking.paymentStatus == PaymentStatus.deposit_paid ||
              booking.paymentStatus == PaymentStatus.fully_paid)
          .toList();

      final revenue = paidBookings.fold<double>(
        0.0,
        (sum, booking) => sum + booking.finalTotalAmount,
      );

      developer.log(
        'Thống kê tháng ${now.month}/${now.year}: ${bookingCount} bookings, ${paidBookings.length} đã thanh toán, doanh thu ${_formatCurrency(revenue)}',
        name: 'BookingRepository',
      );

      return {
        'bookingCount': bookingCount,
        'revenue': revenue,
        'paidBookingCount': paidBookings.length, // Bonus info
      };
    } catch (e) {
      developer.log(
        'Lỗi lấy thống kê booking tháng hiện tại: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy thống kê chi tiết theo payment status cho Admin Dashboard
  ///
  /// **Use Case:** Hiển thị thống kê tổng quan với phân tích chi tiết
  ///
  /// **Returns:** Map với count theo từng payment status
  Future<Map<String, int>> getDetailedBookingStats() async {
    try {
      developer.log(
        'Bắt đầu lấy thống kê chi tiết booking theo payment status',
        name: 'BookingRepository',
      );

      // Lấy count cho từng payment status
      final pendingCount =
          await getBookingCountByPaymentStatus(PaymentStatus.pending_deposit);
      final depositPaidCount =
          await getBookingCountByPaymentStatus(PaymentStatus.deposit_paid);
      final fullyPaidCount =
          await getBookingCountByPaymentStatus(PaymentStatus.fully_paid);
      final refundRequiredCount =
          await getBookingCountByPaymentStatus(PaymentStatus.refund_required);
      final refundedCount =
          await getBookingCountByPaymentStatus(PaymentStatus.refunded);

      // Tính tổng
      final totalCount = pendingCount +
          depositPaidCount +
          fullyPaidCount +
          refundRequiredCount +
          refundedCount;

      final stats = {
        'total': totalCount,
        'pending_deposit': pendingCount,
        'deposit_paid': depositPaidCount,
        'fully_paid': fullyPaidCount,
        'refund_required': refundRequiredCount,
        'refunded': refundedCount,
        'confirmed': depositPaidCount + fullyPaidCount, // Tổng đã xác nhận
      };

      developer.log(
        'Thống kê chi tiết: Tổng $totalCount (Chờ cọc: $pendingCount, Đã cọc: $depositPaidCount, Thanh toán đủ: $fullyPaidCount, Cần hoàn: $refundRequiredCount, Đã hoàn: $refundedCount)',
        name: 'BookingRepository',
      );

      return stats;
    } catch (e) {
      developer.log(
        'Lỗi lấy thống kê chi tiết booking: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy số lượng booking "vắng mặt" (no-show)
  ///
  /// **Logic:**
  /// - Booking có bookingStatus = confirmed
  /// - Tour đã kết thúc (tripEndDate < now)
  /// - Không có tourist nào check-in
  ///
  /// **Use Case:** Thống kê tổng quan cho Admin Dashboard
  ///
  /// **Returns:** Số lượng booking vắng mặt
  Future<int> getNoShowBookingCount() async {
    try {
      developer.log(
        'Bắt đầu đếm booking vắng mặt',
        name: 'BookingRepository',
      );

      final now = DateTime.now();

      // Lấy các booking đã xác nhận và tour đã kết thúc
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('booking_status', isEqualTo: BookingStatus.confirmed.value)
          .where('trip_end_date', isLessThan: now)
          .get();

      final confirmedEndedBookings = querySnapshot.docs
          .map((doc) =>
              Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // Kiểm tra từng booking xem có tourist nào check-in không
      int noShowCount = 0;
      for (final booking in confirmedEndedBookings) {
        final hasCheckedIn =
            await _touristRepository.hasAnyCheckedInTourist(booking.bookingId);
        if (!hasCheckedIn) {
          noShowCount++;
        }
      }

      developer.log(
        'Đếm booking vắng mặt hoàn thành: $noShowCount/${confirmedEndedBookings.length} booking',
        name: 'BookingRepository',
      );

      return noShowCount;
    } catch (e) {
      developer.log(
        'Lỗi đếm booking vắng mặt: $e',
        name: 'BookingRepository',
      );
      return 0; // Trả về 0 thay vì throw để tránh crash dashboard
    }
  }

  /// Lấy tổng số booking không filter
  ///
  /// **Use Case:** Thống kê tổng quan - đếm TẤT CẢ bookings
  ///
  /// **Returns:** Tổng số booking trong hệ thống
  Future<int> getTotalBookingCount() async {
    try {
      developer.log(
        'Bắt đầu đếm tổng số booking',
        name: 'BookingRepository',
      );

      final querySnapshot =
          await _firestore.collection(_collectionName).count().get();

      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm tổng booking hoàn thành: $count bookings',
        name: 'BookingRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm tổng booking: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  // === REVENUE STATISTICS METHODS ===

  /// Lấy thống kê doanh thu theo tháng trong năm
  ///
  /// **🎯 CHỨC NĂNG THỐNG KÊ DOANH THU:**
  /// - Tính tổng doanh thu từng tháng trong 1 năm
  /// - Chỉ tính booking có status confirmed hoặc completed
  /// - Sử dụng finalTotalAmount để đảm bảo tính đúng số tiền thực tế
  ///
  /// **Parameters:**
  /// - [year]: Năm cần thống kê (bắt buộc)
  ///
  /// **Returns:** Map<int, double> - key: tháng (1-12), value: tổng doanh thu
  ///
  /// **Throws:** Exception nếu có lỗi Firestore
  Future<Map<int, double>> getYearlyRevenueByMonth(int year) async {
    try {
      developer.log(
        'Bắt đầu thống kê doanh thu theo tháng cho năm: $year',
        name: 'BookingRepository',
      );

      // Tạo timestamp cho đầu và cuối năm
      final startOfYear = DateTime(year, 1, 1);
      final endOfYear = DateTime(year + 1, 1, 1);

      // Query bookings trong năm với status confirmed hoặc completed
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('booking_created_at',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfYear))
          .where('booking_created_at',
              isLessThan: Timestamp.fromDate(endOfYear))
          .where('booking_status',
              whereIn: [BookingStatus.confirmed.value, BookingStatus.completed.value])
          .get();

      // Khởi tạo map với 12 tháng, mỗi tháng = 0.0
      final Map<int, double> monthlyRevenue = {};
      for (int month = 1; month <= 12; month++) {
        monthlyRevenue[month] = 0.0;
      }

      // Tính tổng doanh thu cho từng tháng
      for (final doc in querySnapshot.docs) {
        final bookingData = doc.data();
        final bookingDate = (bookingData['booking_created_at'] as Timestamp).toDate();
        final finalAmount = (bookingData['final_total_amount'] as num?)?.toDouble() ?? 0.0;
        
        final month = bookingDate.month;
        monthlyRevenue[month] = (monthlyRevenue[month] ?? 0.0) + finalAmount;
      }

      developer.log(
        'Thống kê doanh thu theo tháng hoàn thành: ${querySnapshot.docs.length} booking được xử lý',
        name: 'BookingRepository',
      );

      return monthlyRevenue;
    } catch (e) {
      developer.log(
        'Lỗi thống kê doanh thu theo tháng cho năm $year: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy thống kê doanh thu theo tour trong khoảng thời gian
  ///
  /// **🎯 CHỨC NĂNG THỐNG KÊ DOANH THU THEO TOUR:**
  /// - Tính tổng doanh thu từng tour trong khoảng thời gian
  /// - Chỉ tính booking có status confirmed hoặc completed  
  /// - Kết hợp với thông tin tour để lấy tên tour
  ///
  /// **Parameters:**
  /// - [startDate]: Ngày bắt đầu (bắt buộc)
  /// - [endDate]: Ngày kết thúc (bắt buộc)
  ///
  /// **Returns:** Map<String, dynamic> với format:
  /// {
  ///   tourId: {
  ///     'tourName': 'Tên tour',
  ///     'revenue': double,
  ///     'bookingCount': int
  ///   }
  /// }
  ///
  /// **Throws:** Exception nếu có lỗi Firestore
  Future<Map<String, dynamic>> getRevenueByTour({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      developer.log(
        'Bắt đầu thống kê doanh thu theo tour từ ${startDate.day}/${startDate.month}/${startDate.year} đến ${endDate.day}/${endDate.month}/${endDate.year}',
        name: 'BookingRepository',
      );

      // Query bookings trong khoảng thời gian
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('booking_created_at',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('booking_created_at',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .where('booking_status',
              whereIn: [BookingStatus.confirmed.value, BookingStatus.completed.value])
          .get();

      // Tập hợp dữ liệu theo tripId
      final Map<String, Map<String, dynamic>> tripRevenue = {};

      for (final doc in querySnapshot.docs) {
        final bookingData = doc.data();
        final tripId = bookingData['trip_id'] as String;
        final finalAmount = (bookingData['final_total_amount'] as num?)?.toDouble() ?? 0.0;

        if (tripRevenue.containsKey(tripId)) {
          tripRevenue[tripId]!['revenue'] += finalAmount;
          tripRevenue[tripId]!['bookingCount'] += 1;
        } else {
          tripRevenue[tripId] = {
            'revenue': finalAmount,
            'bookingCount': 1,
            'tourId': '',
            'tourName': 'Loading...',
          };
        }
      }

      // Lấy thông tin tour từ trip
      final Map<String, dynamic> tourRevenue = {};
      
      for (final tripId in tripRevenue.keys) {
        try {
          // Lấy thông tin trip để có tourId
          final tripDoc = await _firestore
              .collection(AppConstants.collectionTrip)
              .doc(tripId)
              .get();

          if (tripDoc.exists) {
            final tripData = tripDoc.data()!;
            final tourId = tripData['tour_id'] as String;

            // Lấy thông tin tour
            final tour = await _tourRepository.getTourById(tourId);
            final tourName = tour?.tourName ?? 'Tour không xác định';

            // Gộp doanh thu theo tourId
            if (tourRevenue.containsKey(tourId)) {
              tourRevenue[tourId]['revenue'] += tripRevenue[tripId]!['revenue'];
              tourRevenue[tourId]['bookingCount'] += tripRevenue[tripId]!['bookingCount'];
            } else {
              tourRevenue[tourId] = {
                'tourName': tourName,
                'revenue': tripRevenue[tripId]!['revenue'],
                'bookingCount': tripRevenue[tripId]!['bookingCount'],
              };
            }
          }
        } catch (e) {
          developer.log(
            'Lỗi lấy thông tin tour cho trip $tripId: $e',
            name: 'BookingRepository',
          );
        }
      }

      developer.log(
        'Thống kê doanh thu theo tour hoàn thành: ${tourRevenue.length} tour có doanh thu',
        name: 'BookingRepository',
      );

      return tourRevenue;
    } catch (e) {
      developer.log(
        'Lỗi thống kê doanh thu theo tour: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách top tour có doanh thu cao nhất
  ///
  /// **🎯 CHỨC NĂNG TOP PERFORMING TOURS:**
  /// - Lấy top tours dựa theo doanh thu trong 365 ngày gần nhất
  /// - Sắp xếp theo doanh thu giảm dần
  /// - Chỉ tính booking có status confirmed hoặc completed
  ///
  /// **Parameters:**
  /// - [limit]: Số lượng tour muốn lấy (mặc định 10)
  ///
  /// **Returns:** List<Map<String, dynamic>> đã được sắp xếp theo doanh thu
  ///
  /// **Throws:** Exception nếu có lỗi Firestore
  Future<List<Map<String, dynamic>>> getTopPerformingTours({int limit = 10}) async {
    try {
      developer.log(
        'Bắt đầu lấy top $limit tour có doanh thu cao nhất',
        name: 'BookingRepository',
      );

      // Lấy doanh thu 365 ngày gần nhất
      final endDate = DateTime.now();
      final startDate = endDate.subtract(const Duration(days: 365));

      final tourRevenueMap = await getRevenueByTour(
        startDate: startDate,
        endDate: endDate,
      );

      // Chuyển Map thành List và sắp xếp theo doanh thu
      final List<Map<String, dynamic>> tourList = [];
      
      tourRevenueMap.forEach((tourId, data) {
        tourList.add({
          'tourId': tourId,
          'tourName': data['tourName'],
          'revenue': data['revenue'],
          'bookingCount': data['bookingCount'],
        });
      });

      // Sắp xếp theo doanh thu giảm dần
      tourList.sort((a, b) => (b['revenue'] as double).compareTo(a['revenue'] as double));

      // Giới hạn số lượng
      final topTours = tourList.take(limit).toList();

      developer.log(
        'Lấy top tour hoàn thành: ${topTours.length} tour',
        name: 'BookingRepository',
      );

      return topTours;
    } catch (e) {
      developer.log(
        'Lỗi lấy top performing tours: $e',
        name: 'BookingRepository',
      );
      rethrow;
    }
  }
}
