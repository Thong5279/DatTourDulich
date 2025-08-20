//file: lib/data/repositories/tour_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';
import 'package:dat_tour_du_lich/core/constants/repository_constants.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import 'package:dat_tour_du_lich/core/utils/enums/tour_status.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';

/// Repository class để quản lý tương tác với Tour collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho Tour data
/// Hỗ trợ maxCapacity và minCapacity cho quản lý sức chứa linh hoạt
class TourRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;
  final TourImageRepository _tourImageRepository;
  final ProvinceRepository _provinceRepository;

  static const String _collectionName = AppConstants.collectionTour;

  /// Constructor khởi tạo repository với dependency injection
  TourRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
    required TourImageRepository tourImageRepository,
    required ProvinceRepository provinceRepository,
  })  : _firestore = firestore,
        _idGenerator = idGenerator,
        _tourImageRepository = tourImageRepository,
        _provinceRepository = provinceRepository;

  /// Tạo tour mới với ID tự động và validation toàn diện
  ///
  /// [tourName] - Tên tour (bắt buộc)
  /// [departureProvinceId] - ID tỉnh khởi hành (bắt buộc)
  /// [arrivalProvinceId] - ID tỉnh đến (bắt buộc)
  /// [tourAreaCode] - Mã khu vực tour (bắt buộc)
  /// [numberOfDays] - Số ngày (bắt buộc)
  /// [numberOfNights] - Số đêm (bắt buộc)
  /// [tourPrice] - Giá tour (bắt buộc)
  /// [maxCapacity] - Số lượng khách tối đa (bắt buộc)
  /// [minCapacity] - Số lượng khách tối thiểu (bắt buộc)
  /// [tourDescription] - Mô tả tour (bắt buộc)
  /// [transportation] - Phương tiện (bắt buộc)
  /// [childPriceRatio] - Tỷ lệ giá trẻ em (mặc định 0.0)
  /// [babyPriceRatio] - Tỷ lệ giá em bé (mặc định 0.0)
  /// [isFeatured] - Tour nổi bật (mặc định false)
  /// [initialStatus] - Trạng thái ban đầu (mặc định draft)
  ///
  /// Returns: Đối tượng Tour đã được tạo
  ///
  /// Throws: Exception nếu có lỗi trong quá trình tạo hoặc validation
  Future<Tour> createTour({
    required String tourName,
    required String departureProvinceId,
    required String arrivalProvinceId,
    required String tourAreaCode,
    required int numberOfDays,
    required int numberOfNights,
    required double tourPrice,
    required int maxCapacity,
    required int minCapacity,
    required String tourDescription,
    required String transportation,
    double childPriceRatio = 0.0,
    double babyPriceRatio = 0.0,
    bool isFeatured = false,
    TourStatus initialStatus = TourStatus.draft, // 🔥 FIX: Allow controller to specify status
  }) async {
    try {
      // Validate capacity using centralized validator
      final capacityValidation = Validators.validateTourCapacity(
        minCapacity: minCapacity,
        maxCapacity: maxCapacity,
      );
      if (capacityValidation != null) {
        throw Exception(capacityValidation);
      }

      // Validate required fields using centralized approach
      if (tourName.trim().isEmpty) {
        throw Exception('Tên tour không được để trống');
      }
      if (departureProvinceId.trim().isEmpty) {
        throw Exception('Tỉnh khởi hành không được để trống');
      }
      if (arrivalProvinceId.trim().isEmpty) {
        throw Exception('Tỉnh đến không được để trống');
      }
      if (tourAreaCode.trim().isEmpty) {
        throw Exception('Mã khu vực tour không được để trống');
      }
      if (tourPrice <= 0) {
        throw Exception('Giá tour phải lớn hơn 0');
      }
      if (tourDescription.trim().isEmpty) {
        throw Exception('Mô tả tour không được để trống');
      }
      if (transportation.trim().isEmpty) {
        throw Exception('Phương tiện không được để trống');
      }

      // Use transaction to ensure atomicity
      return await _firestore.runTransaction<Tour>((transaction) async {
        // Generate tour ID within transaction
        final tourId = await _idGenerator.generateForTour(
          areaCode: tourAreaCode,
          numberOfDays: numberOfDays,
          numberOfNights: numberOfNights,
        );

        // Create tour object
        final tour = Tour(
          tourId: tourId,
          departureProvinceId: departureProvinceId,
          arrivalProvinceId: arrivalProvinceId,
          tourName: tourName,
          tourAreaCode: tourAreaCode,
          numberOfDays: numberOfDays,
          numberOfNights: numberOfNights,
          tourRatingAvg: 0.0,
          ratingCount: 0,
          bookingCount: 0,
          tourPrice: tourPrice,
          childPriceRatio: childPriceRatio,
          babyPriceRatio: babyPriceRatio,
          maxCapacity: maxCapacity,
          minCapacity: minCapacity,
          tourDescription: tourDescription,
          transportation: transportation,
          tourStatus: initialStatus, // 🔥 FIX: Use parameter instead of hard-coded active
          isFeatured: isFeatured,
          tourCreatedAt: DateTime.now(),
          tourUpdatedAt: null,
        );

        // Save to Firestore within transaction
        transaction.set(
          _firestore.collection(_collectionName).doc(tourId),
          tour.toMap(),
        );

        developer.log(
          'Tạo tour thành công với ID: $tourId',
          name: 'TourRepository',
        );
        return tour;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo tour: $e',
        name: 'TourRepository',
      );
      throw Exception('Không thể tạo tour: $e');
    }
  }

  /// Cập nhật thông tin tour
  ///
  /// [tourId] - ID của tour cần cập nhật (bắt buộc)
  /// [updateData] - Map chứa dữ liệu cần cập nhật
  ///
  /// Returns: Đối tượng Tour đã được cập nhật
  ///
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<Tour> updateTour({
    required String tourId,
    required Map<String, dynamic> updateData,
  }) async {
    try {
      // Validate capacity if provided
      if (updateData.containsKey('max_capacity') ||
          updateData.containsKey('min_capacity')) {
        final existingTour = await getTourById(tourId);
        if (existingTour == null) {
          throw Exception('Tour không tồn tại với ID: $tourId');
        }
        final newMaxCapacity =
            updateData['max_capacity'] ?? existingTour.maxCapacity;
        final newMinCapacity =
            updateData['min_capacity'] ?? existingTour.minCapacity;

        final capacityValidation = Validators.validateTourCapacity(
          minCapacity: newMinCapacity,
          maxCapacity: newMaxCapacity,
        );
        if (capacityValidation != null) {
          throw Exception(capacityValidation);
        }
      }

      // Add update timestamp
      updateData['tour_updated_at'] = DateTime.now();

      // Update in Firestore
      await _firestore
          .collection(_collectionName)
          .doc(tourId)
          .update(updateData);

      // Return updated tour
      final updatedTour = await getTourById(tourId);
      if (updatedTour == null) {
        throw Exception(
            'Tour đã được cập nhật nhưng không thể lấy lại thông tin');
      }
      return updatedTour;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật tour: $e',
        name: 'TourRepository',
      );
      throw Exception('Không thể cập nhật tour: $e');
    }
  }

  /// Lấy thông tin tour theo ID
  ///
  /// [tourId] - ID của tour (bắt buộc)
  ///
  /// Returns: Đối tượng Tour hoặc null nếu không tìm thấy
  Future<Tour?> getTourById(String tourId) async {
    try {
      final doc =
          await _firestore.collection(_collectionName).doc(tourId).get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy tour với ID: $tourId',
          name: 'TourRepository',
        );
        return null;
      }

      return Tour.fromMap(doc.data()!, doc.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour theo ID: $e',
        name: 'TourRepository',
      );
      throw Exception('Không thể lấy thông tin tour: $e');
    }
  }

  /// Xóa tour theo ID
  ///
  /// [tourId] - ID của tour cần xóa (bắt buộc)
  ///
  /// Returns: true nếu xóa thành công
  ///
  /// Throws: Exception nếu có lỗi trong quá trình xóa
  Future<bool> deleteTour(String tourId) async {
    try {
      await _firestore.collection(_collectionName).doc(tourId).delete();
      developer.log(
        'Xóa tour thành công: $tourId',
        name: 'TourRepository',
      );
      return true;
    } catch (e) {
      developer.log(
        'Lỗi xóa tour: $e',
        name: 'TourRepository',
      );
      throw Exception('Không thể xóa tour: $e');
    }
  }

  /// Lấy danh sách tour với phân trang
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định từ RepositoryConstants)
  /// [lastDocument] - Document cuối cùng từ lần query trước (để phân trang)
  /// [hideNearStartDateTrips] - Ẩn tour có trip bắt đầu trong 3 ngày tới (mặc định false)
  ///
  /// Returns: Danh sách Tour
  Future<List<Tour>> getTours({
    int? limit,
    DocumentSnapshot? lastDocument,
    bool hideNearStartDateTrips = false,
  }) async {
    final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
    try {
      Query query = _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('tour_created_at', descending: true)
          .limit(effectiveLimit);

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      final snapshot = await query.get();

      var tours = snapshot.docs
          .map(
              (doc) => Tour.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // Không cần lọc tour theo trip gần ngày khởi hành nữa - logic chuyển sang trip_repository

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách tour: $e',
        name: 'TourRepository',
      );
      throw Exception('Không thể lấy danh sách tour: $e');
    }
  }

  /// Stream để lắng nghe thay đổi của tour theo ID
  ///
  /// [tourId] - ID của tour (bắt buộc)
  ///
  /// Returns: Stream<Tour>
  Stream<Tour> getTourStream(String tourId) {
    return _firestore
        .collection(_collectionName)
        .doc(tourId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        throw Exception('Tour không tồn tại');
      }
      return Tour.fromMap(snapshot.data()!, snapshot.id);
    });
  }

  /// Stream để lắng nghe danh sách tour
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định từ RepositoryConstants)
  ///
  /// Returns: Stream<List<Tour>>
  Stream<List<Tour>> getToursStream({int? limit}) {
    final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
    return _firestore
        .collection(_collectionName)
        .where('tour_status', isEqualTo: TourStatus.active.value)
        .orderBy('tour_created_at', descending: true)
        .limit(effectiveLimit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Tour.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Stream lắng nghe danh sách tour nổi bật (realtime)
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định 5)
  ///
  /// Returns: Stream<List<Tour>>
  Stream<List<Tour>> watchFeaturedTours({int limit = 5}) {
    try {
      developer.log('Bắt đầu watch featured tours với limit: $limit', name: 'TourRepository');
      
      return _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .where('is_featured', isEqualTo: true)
          .orderBy('tour_rating_avg', descending: true)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
            final tours = snapshot.docs
                .map((doc) => Tour.fromMap(doc.data(), doc.id))
                .toList();
            
            // Làm giàu dữ liệu với ảnh đại diện
            return await _enrichToursWithDefaultImages(tours);
          })
          .handleError((error) {
            developer.log('Lỗi trong stream featured tours: $error', name: 'TourRepository');
            return <Tour>[];
          });
    } catch (e) {
      developer.log('Lỗi khởi tạo stream featured tours: $e', name: 'TourRepository');
      return Stream.value([]);
    }
  }

  /// Stream lắng nghe danh sách tour mới nhất (realtime)
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định 5)
  ///
  /// Returns: Stream<List<Tour>>
  Stream<List<Tour>> watchNewestTours({int limit = 5}) {
    try {
      developer.log('Bắt đầu watch newest tours với limit: $limit', name: 'TourRepository');
      
      return _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('tour_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
            final tours = snapshot.docs
                .map((doc) => Tour.fromMap(doc.data(), doc.id))
                .toList();
            
            // Làm giàu dữ liệu với ảnh đại diện
            return await _enrichToursWithDefaultImages(tours);
          })
          .handleError((error) {
            developer.log('Lỗi trong stream newest tours: $error', name: 'TourRepository');
            return <Tour>[];
          });
    } catch (e) {
      developer.log('Lỗi khởi tạo stream newest tours: $e', name: 'TourRepository');
      return Stream.value([]);
    }
  }

  /// Stream lắng nghe danh sách tour bán chạy nhất (realtime)
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định 5)
  ///
  /// Returns: Stream<List<Tour>>
  Stream<List<Tour>> watchBestSellerTours({int limit = 5}) {
    try {
      developer.log('Bắt đầu watch best seller tours với limit: $limit', name: 'TourRepository');
      
      return _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('booking_count', descending: true)
          .limit(limit)
          .snapshots()
          .asyncMap((snapshot) async {
            final tours = snapshot.docs
                .map((doc) => Tour.fromMap(doc.data(), doc.id))
                .toList();
            
            // Làm giàu dữ liệu với ảnh đại diện
            return await _enrichToursWithDefaultImages(tours);
          })
          .handleError((error) {
            developer.log('Lỗi trong stream best seller tours: $error', name: 'TourRepository');
            return <Tour>[];
          });
    } catch (e) {
      developer.log('Lỗi khởi tạo stream best seller tours: $e', name: 'TourRepository');
      return Stream.value([]);
    }
  }

  /// Lấy tất cả tour active (với ảnh đại diện cho search)
  ///
  /// Returns: Future<List<Tour>>
  Future<List<Tour>> getAllActiveTours() async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .get();

      final tours = snapshot.docs
          .map((doc) => Tour.fromMap(doc.data(), doc.id))
          .toList();

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log('Lỗi lấy tất cả tour active: $e', name: 'TourRepository');
      return [];
    }
  }

  /// Lấy tất cả tour active (không có ảnh, dùng cho tính toán)
  ///
  /// Returns: Future<List<Tour>>
  Future<List<Tour>> getAllActiveToursRaw() async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .get();

      return snapshot.docs
          .map((doc) => Tour.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      developer.log('Lỗi lấy tất cả tour active raw: $e', name: 'TourRepository');
      return [];
    }
  }

  /// Lấy danh sách tour nổi bật
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định 5)
  /// [hideNearStartDateTrips] - Ẩn tour có trip bắt đầu trong 3 ngày tới (mặc định false)
  ///
  /// Returns: Future<List<Tour>>
  Future<List<Tour>> getFeaturedTours({
    int limit = 5,
    bool hideNearStartDateTrips = false,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .where('is_featured', isEqualTo: true)
          .orderBy('tour_rating_avg', descending: true)
          .limit(limit)
          .get();

      var tours =
          snapshot.docs.map((doc) => Tour.fromMap(doc.data(), doc.id)).toList();

      // Không cần lọc tour theo trip gần ngày khởi hành nữa - logic chuyển sang trip_repository

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour nổi bật: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Lấy danh sách tour phổ biến (theo số lượng booking)
  ///
  /// [limit] - Số lượng tour tối đa trả về (mặc định 5)
  /// [hideNearStartDateTrips] - Ẩn tour có trip bắt đầu trong 3 ngày tới (mặc định false)
  ///
  /// Returns: Future<List<Tour>>
  Future<List<Tour>> getPopularTours({
    int limit = 5,
    bool hideNearStartDateTrips = false,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('booking_count', descending: true)
          .limit(limit)
          .get();

      var tours =
          snapshot.docs.map((doc) => Tour.fromMap(doc.data(), doc.id)).toList();

      // Không cần lọc tour theo trip gần ngày khởi hành nữa - logic chuyển sang trip_repository

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour phổ biến: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Tìm kiếm tour theo từ khóa
  ///
  /// [searchTerm] - Từ khóa tìm kiếm
  ///
  /// Logic tìm kiếm client-side:
  /// - Lấy tất cả tour active
  /// - Lọc theo từ khóa trong: tourName, tourDescription, tourAreaCode, tên tỉnh đến
  /// - Không phân biệt hoa thường
  ///
  /// Returns: Future<List<Tour>>
  Future<List<Tour>> searchTours(String searchTerm) async {
    try {
      developer.log(
        'Bắt đầu tìm kiếm tour với từ khóa: $searchTerm',
        name: 'TourRepository',
      );

      // Nếu không có từ khóa, trả về danh sách tour rỗng
      if (searchTerm.trim().isEmpty) {
        return [];
      }

      // Lấy tất cả tour active để tìm kiếm (temporary - sẽ tối ưu sau)
      final snapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .get();
      
      final allTours = snapshot.docs
          .map((doc) => Tour.fromMap(doc.data(), doc.id))
          .toList();

      // Chuyển từ khóa tìm kiếm thành chữ thường để so sánh
      final searchLower = searchTerm.toLowerCase().trim();

      // Danh sách kết quả tìm kiếm
      final List<Tour> matchedTours = [];

      // Lọc tour theo từ khóa
      for (final tour in allTours) {
        bool isMatched = false;

        // Kiểm tra trong tên tour
        if (tour.tourName.toLowerCase().contains(searchLower)) {
          isMatched = true;
        }

        // Kiểm tra trong mô tả tour
        if (!isMatched &&
            tour.tourDescription.toLowerCase().contains(searchLower)) {
          isMatched = true;
        }

        // Kiểm tra trong mã khu vực
        if (!isMatched &&
            tour.tourAreaCode.toLowerCase().contains(searchLower)) {
          isMatched = true;
        }

        // Kiểm tra trong tên tỉnh đến
        if (!isMatched) {
          // Lấy thông tin tỉnh đến
          final province =
              await _provinceRepository.getProvinceById(tour.arrivalProvinceId);
          if (province != null &&
              province.provinceName.toLowerCase().contains(searchLower)) {
            isMatched = true;
          }
        }

        // Thêm vào kết quả nếu khớp
        if (isMatched) {
          matchedTours.add(tour);
        }
      }

      developer.log(
        'Tìm thấy ${matchedTours.length} tour phù hợp với từ khóa: $searchTerm',
        name: 'TourRepository',
      );

      return matchedTours;
    } catch (e) {
      developer.log(
        'Lỗi tìm kiếm tour: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }


  /// Tăng booking_count cho một tour.
  /// BẮT BUỘC phải được gọi bên trong một Transaction.
  ///
  /// [tourId] - ID của tour cần cập nhật (bắt buộc)
  /// [transaction] - Đối tượng Transaction đang chạy (bắt buộc)
  ///
  /// Returns: void
  ///
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> incrementBookingCount({
    required String tourId,
    required Transaction transaction,
  }) async {
    try {
      developer.log(
        'Bắt đầu tăng số lượng đặt tour cho tour: $tourId',
        name: 'TourRepository',
      );

      final tourRef = _firestore.collection(_collectionName).doc(tourId);

      // Dùng FieldValue.increment để đảm bảo an toàn
      transaction.update(tourRef, {
        'booking_count': FieldValue.increment(1),
      });

      developer.log(
        'Tăng số lượng đặt tour thành công cho tour: $tourId',
        name: 'TourRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi khi tăng số lượng đặt tour cho tour $tourId: $e',
        name: 'TourRepository',
      );
      // Không rethrow vì đang ở trong transaction, để transaction cha xử lý
      throw e;
    }
  }

  /// Giảm booking_count cho một tour.
  /// BẮT BUỘC phải được gọi bên trong một Transaction.
  ///
  /// [tourId] - ID của tour cần cập nhật (bắt buộc)
  /// [transaction] - Đối tượng Transaction đang chạy (bắt buộc)
  ///
  /// Returns: void
  ///
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> decrementBookingCount({
    required String tourId,
    required Transaction transaction,
  }) async {
    try {
      developer.log(
        'Bắt đầu giảm số lượng đặt tour cho tour: $tourId',
        name: 'TourRepository',
      );

      final tourRef = _firestore.collection(_collectionName).doc(tourId);

      // Dùng FieldValue.increment với giá trị âm để giảm
      transaction.update(tourRef, {
        'booking_count': FieldValue.increment(-1),
      });

      developer.log(
        'Giảm số lượng đặt tour thành công cho tour: $tourId',
        name: 'TourRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi khi giảm số lượng đặt tour cho tour $tourId: $e',
        name: 'TourRepository',
      );
      // Không rethrow vì đang ở trong transaction, để transaction cha xử lý
      throw e;
    }
  }

  /// Cập nhật rating cho tour
  ///
  /// **🎯 CHỨC NĂNG QUAN TRỌNG:**
  /// - Cập nhật rating trung bình và số lượng đánh giá
  /// - Sử dụng Transaction để đảm bảo tính toàn vẹn
  /// - Hỗ trợ cho ReviewRepository khi create/delete reviews
  ///
  /// **Business Logic:**
  /// 1. Validate input parameters
  /// 2. Kiểm tra tour tồn tại
  /// 3. Cập nhật rating_count và tour_rating_avg
  /// 4. Thêm timestamp cập nhật
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour cần cập nhật (bắt buộc)
  /// - [newRatingAvg]: Rating trung bình mới (0.0 - 5.0)
  /// - [newRatingCount]: Số lượng đánh giá mới (>= 0)
  ///
  /// **Returns:** void
  ///
  /// **Throws:** Exception nếu validation failed hoặc tour không tồn tại
  Future<void> updateRating({
    required String tourId,
    required double newRatingAvg,
    required int newRatingCount,
  }) async {
    try {
      // Validation
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }
      if (newRatingAvg < 0.0 || newRatingAvg > 5.0) {
        throw Exception('Rating trung bình phải từ 0.0 đến 5.0');
      }
      if (newRatingCount < 0) {
        throw Exception('Số lượng đánh giá không được âm');
      }

      developer.log(
        'Bắt đầu cập nhật rating cho tour: $tourId - Avg: $newRatingAvg, Count: $newRatingCount',
        name: 'TourRepository',
      );

      // Sử dụng Transaction để đảm bảo tính toàn vẹn
      await _firestore.runTransaction((transaction) async {
        final tourRef = _firestore.collection(_collectionName).doc(tourId);

        // Kiểm tra tour tồn tại
        final tourSnapshot = await transaction.get(tourRef);
        if (!tourSnapshot.exists) {
          throw Exception('Tour không tồn tại với ID: $tourId');
        }

        // Cập nhật rating
        transaction.update(tourRef, {
          'tour_rating_avg': newRatingAvg,
          'rating_count': newRatingCount,
          'tour_updated_at': DateTime.now(),
        });

        developer.log(
          'Cập nhật rating trong transaction thành công cho tour: $tourId',
          name: 'TourRepository',
        );
      });

      developer.log(
        'Hoàn thành cập nhật rating cho tour: $tourId',
        name: 'TourRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật rating cho tour $tourId: $e',
        name: 'TourRepository',
      );
      rethrow;
    }
  }

  /// Helper method để làm giàu dữ liệu tour với URL ảnh đại diện
  ///
  /// [tours] - Danh sách tour cần làm giàu dữ liệu
  ///
  /// Returns: Danh sách tour đã được thêm defaultImageUrl
  Future<List<Tour>> _enrichToursWithDefaultImages(List<Tour> tours) async {
    try {
      developer.log(
        'Bắt đầu làm giàu dữ liệu cho ${tours.length} tour với ảnh đại diện',
        name: 'TourRepository',
      );

      // Sử dụng Future.wait để xử lý song song
      final enrichedTours = await Future.wait(
        tours.map((tour) async {
          try {
            // Lấy danh sách ảnh của tour
            final imagesStream =
                _tourImageRepository.getImagesForTour(tour.tourId);
            final images = await imagesStream.first;

            String? defaultImageUrl;
            if (images.isNotEmpty) {
              // Tìm ảnh có isDefault = true
              final defaultImage = images.firstWhere(
                (image) => image.isDefault,
                orElse: () => images
                    .first, // Fallback về ảnh đầu tiên nếu không có ảnh default
              );
              defaultImageUrl = defaultImage.tourImageUrl;
            }

            // Tạo tour mới với defaultImageUrl
            return tour.copyWith(defaultImageUrl: defaultImageUrl);
          } catch (e) {
            developer.log(
              'Lỗi lấy ảnh đại diện cho tour ${tour.tourId}: $e',
              name: 'TourRepository',
            );
            // Nếu lỗi, trả về tour gốc (không có ảnh)
            return tour;
          }
        }),
      );

      developer.log(
        'Hoàn thành làm giàu dữ liệu cho ${enrichedTours.length} tour',
        name: 'TourRepository',
      );

      return enrichedTours;
    } catch (e) {
      developer.log(
        'Lỗi trong quá trình làm giàu dữ liệu tour: $e',
        name: 'TourRepository',
      );
      // Trả về danh sách gốc nếu có lỗi
      return tours;
    }
  }

  /// Lấy thông tin tour dựa trên tripId
  ///
  /// [tripId] - ID của chuyến đi
  ///
  /// Returns: Future<Tour?> - Tour tương ứng hoặc null nếu không tìm thấy
  Future<Tour?> getTourByTripId(String tripId) async {
    try {
      developer.log(
        'Lấy tour theo tripId: $tripId',
        name: 'TourRepository',
      );

      // Đầu tiên lấy thông tin trip để biết tourId
      final tripSnapshot =
          await _firestore.collection('Trip').doc(tripId).get();

      if (!tripSnapshot.exists) {
        developer.log(
          'Không tìm thấy trip với ID: $tripId',
          name: 'TourRepository',
        );
        return null;
      }

      final tripData = tripSnapshot.data()!;
      final tourId = tripData['tour_id'] as String?;

      if (tourId == null) {
        developer.log(
          'Trip không có tourId',
          name: 'TourRepository',
        );
        return null;
      }

      // Lấy thông tin tour
      return await getTourById(tourId);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour theo tripId: $e',
        name: 'TourRepository',
      );
      return null;
    }
  }

  // Helper method đã được xóa vì logic chuyển sang trip_repository
  // Không cần lọc tour theo trip gần ngày khởi hành nữa

  /// Lấy danh sách tour bán chạy nhất
  ///
  /// [limit] - Giới hạn số lượng kết quả (mặc định 20)
  ///
  /// Returns: Future<List<Tour>> - Danh sách tour sắp xếp theo booking count
  Future<List<Tour>> getBestSellerTours({int limit = 20}) async {
    try {
      developer.log(
        'Lấy danh sách tour bán chạy nhất, limit: $limit',
        name: 'TourRepository',
      );

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('booking_count', descending: true)
          .limit(limit)
          .get();

      final tours = querySnapshot.docs
          .map(
              (doc) => Tour.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Đã lấy ${tours.length} tour bán chạy',
        name: 'TourRepository',
      );

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour bán chạy: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Lấy danh sách tour mới nhất
  ///
  /// [limit] - Giới hạn số lượng kết quả (mặc định 20)
  ///
  /// Returns: Future<List<Tour>> - Danh sách tour sắp xếp theo ngày tạo
  Future<List<Tour>> getNewestTours({int limit = 20}) async {
    try {
      developer.log(
        'Lấy danh sách tour mới nhất, limit: $limit',
        name: 'TourRepository',
      );

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('tour_created_at', descending: true)
          .limit(limit)
          .get();

      final tours = querySnapshot.docs
          .map(
              (doc) => Tour.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Đã lấy ${tours.length} tour mới nhất',
        name: 'TourRepository',
      );

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour mới nhất: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Lấy tất cả tour cho Admin (bao gồm cả draft, inactive)
  ///
  /// **🎯 DÀNH CHO ADMIN:**
  /// - Lấy tất cả tour không phân biệt trạng thái
  /// - Hỗ trợ filter theo status nếu cần
  /// - Không làm giàu với defaultImageUrl để tối ưu performance
  /// - Sắp xếp theo ngày tạo mới nhất
  ///
  /// [status] - Lọc theo trạng thái cụ thể (optional)
  /// [limit] - Giới hạn số lượng kết quả (optional)
  ///
  /// Returns: Future<List<Tour>> - Danh sách tour cho admin
  Future<List<Tour>> getAllToursForAdmin({
    TourStatus? status,
    int? limit,
  }) async {
    try {
      developer.log(
        'Lấy tất cả tour cho admin${status != null ? ' với status: ${status.value}' : ''}',
        name: 'TourRepository',
      );

      Query query = _firestore
          .collection(_collectionName)
          .orderBy('tour_created_at', descending: true);

      // Filter theo status nếu có
      if (status != null) {
        query = query.where('tour_status', isEqualTo: status.value);
      }

      // Limit nếu có
      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      final tours = snapshot.docs
          .map((doc) => Tour.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Đã lấy ${tours.length} tour cho admin',
        name: 'TourRepository',
      );

      return tours;
    } catch (e) {
      developer.log(
        'Lỗi lấy tour cho admin: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Stream lắng nghe tất cả tour cho Admin (realtime)
  ///
  /// **🎯 DÀNH CHO ADMIN DASHBOARD:**
  /// - Realtime updates cho admin tour management
  /// - Không filter theo trạng thái (lấy tất cả)
  /// - Performance optimized cho admin interface
  ///
  /// [limit] - Giới hạn số lượng tour (mặc định 50)
  ///
  /// Returns: Stream<List<Tour>> - Stream tour cho admin
  Stream<List<Tour>> getToursStreamForAdmin({int limit = 50}) {
    try {
      developer.log(
        'Bắt đầu stream tất cả tour cho admin với limit: $limit',
        name: 'TourRepository',
      );

      return _firestore
          .collection(_collectionName)
          .orderBy('tour_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
            final tours = snapshot.docs
                .map((doc) => Tour.fromMap(doc.data(), doc.id))
                .toList();
            
            developer.log(
              'Stream cập nhật: ${tours.length} tour cho admin',
              name: 'TourRepository',
            );
            
            return tours;
          })
          .handleError((error) {
            developer.log(
              'Lỗi trong stream tour admin: $error',
              name: 'TourRepository',
            );
            return <Tour>[];
          });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream tour admin: $e',
        name: 'TourRepository',
      );
      return Stream.value([]);
    }
  }

  /// Lấy danh sách tour theo tỉnh đến
  ///
  /// [provinceId] - ID của tỉnh đến
  /// [limit] - Giới hạn số lượng kết quả (mặc định không giới hạn)
  ///
  /// Returns: Future<List<Tour>> - Danh sách tour đến tỉnh được chỉ định
  Future<List<Tour>> getToursByProvince(String provinceId, {int? limit}) async {
    try {
      developer.log(
        'Lấy danh sách tour cho tỉnh: $provinceId',
        name: 'TourRepository',
      );

      Query query = _firestore
          .collection(_collectionName)
          .where('arrival_province_id', isEqualTo: provinceId)
          .where('tour_status', isEqualTo: TourStatus.active.value)
          .orderBy('tour_rating_avg', descending: true);

      if (limit != null) {
        query = query.limit(limit);
      }

      final querySnapshot = await query.get();

      final tours = querySnapshot.docs
          .map(
              (doc) => Tour.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Đã lấy ${tours.length} tour cho tỉnh $provinceId',
        name: 'TourRepository',
      );

      // Làm giàu dữ liệu với ảnh đại diện
      return await _enrichToursWithDefaultImages(tours);
    } catch (e) {
      developer.log(
        'Lỗi lấy tour theo tỉnh: $e',
        name: 'TourRepository',
      );
      return [];
    }
  }

  /// Lấy tất cả tour đang hoạt động và nhóm theo tỉnh đến (Performance Optimized)
  ///
  /// **🚀 PERFORMANCE OPTIMIZATION:**
  /// - Thay thế N queries getToursByProvince() bằng 1 query duy nhất
  /// - Giảm network calls và Firebase billing
  /// - Tối ưu cho ProvinceListController
  ///
  /// **Logic:**
  /// 1. Gọi getAllActiveToursRaw() để lấy tất cả tour (không cần images)
  /// 2. Group tours theo arrivalProvinceId locally
  /// 3. Trả về Map để lookup nhanh
  ///
  /// **Returns:** Map với key = provinceId, value = List<Tour> của tỉnh đó
  ///
  /// **Usage:** Dành cho tính toán thống kê provinces
  Future<Map<String, List<Tour>>> getAllActiveToursGroupedByProvince() async {
    try {
      developer.log(
        'Bắt đầu lấy tất cả tour active và group theo province',
        name: 'TourRepository',
      );

      // Lấy tất cả tour active (raw - không cần images để tối ưu)
      final allTours = await getAllActiveToursRaw();
      
      if (allTours.isEmpty) {
        developer.log('Không có tour active nào', name: 'TourRepository');
        return {};
      }

      // Group tours theo arrivalProvinceId
      final Map<String, List<Tour>> groupedTours = {};
      
      for (final tour in allTours) {
        final provinceId = tour.arrivalProvinceId;
        if (provinceId.isNotEmpty) {
          groupedTours.putIfAbsent(provinceId, () => []);
          groupedTours[provinceId]!.add(tour);
        }
      }

      // Log thống kê
      final totalProvinces = groupedTours.length;
      final totalTours = allTours.length;
      final tourDistribution = groupedTours.entries
          .map((entry) => '${entry.key}: ${entry.value.length}')
          .take(5) // Log top 5 để tránh spam
          .join(', ');

      developer.log(
        'Đã group $totalTours tours thành $totalProvinces provinces. Top provinces: $tourDistribution',
        name: 'TourRepository',
      );

      return groupedTours;
    } catch (e) {
      developer.log(
        'Lỗi group tours theo province: $e',
        name: 'TourRepository',
      );
      return {};
    }
  }

  // === STATISTICS METHODS ===

  /// Đếm tổng số tours theo filter status cho Admin Dashboard
  /// 
  /// **🎯 CHỨC NĂNG:**
  /// - Dành cho Admin Dashboard thống kê tổng quan
  /// - Hỗ trợ filter theo status hoặc tất cả (nếu không filter)
  /// - Hiệu năng cao với query tối ưu
  /// 
  /// **Business Logic theo BUSINESS_RULES.md:**
  /// - Đếm tours có status `active` + `inactive` (không tính `draft`)
  /// - Nếu có statusFilter thì chỉ đếm tours có status đó
  /// - Kết quả real-time từ Firestore
  /// 
  /// **Parameters:**
  /// - [statusFilter]: TourStatus để filter (optional). Nếu null thì đếm tất cả trừ draft
  /// 
  /// **Returns:** int - Tổng số tours theo filter
  /// 
  /// **Throws:** Exception nếu có lỗi query
  Future<int> getTotalCount({TourStatus? statusFilter}) async {
    try {
      developer.log(
        'Bắt đầu đếm tổng số tours${statusFilter != null ? ' với status ${statusFilter.value}' : ' (trừ draft)'}',
        name: 'TourRepository',
      );

      Query query = _firestore.collection(_collectionName);
      
      if (statusFilter != null) {
        // Đếm tours có status cụ thể
        query = query.where('tour_status', isEqualTo: statusFilter.value);
      } else {
        // Đếm tất cả tours trừ draft (theo BUSINESS_RULES.md)
        query = query.where('tour_status', isNotEqualTo: TourStatus.draft.value);
      }

      final querySnapshot = await query.count().get();
      final count = querySnapshot.count ?? 0;

      developer.log(
        'Đếm tổng số tours hoàn thành: $count tours${statusFilter != null ? ' (${statusFilter.value})' : ' (active + inactive)'}',
        name: 'TourRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm tổng số tours: $e',
        name: 'TourRepository',
      );
      rethrow;
    }
  }
}
