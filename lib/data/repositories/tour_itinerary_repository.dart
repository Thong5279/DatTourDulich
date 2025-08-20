//file: lib/data/repositories/tour_itinerary_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/data/models/tour_itinerary_model.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';

/// Repository class để quản lý tương tác với Tour_Itinerary collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho TourItinerary data
/// Sử dụng WriteBatch cho các thao tác bulk operations để đảm bảo tính nhất quán
/// 
/// **Quy tắc ID:** TourItinerary sử dụng format [TOUR_ID]_DAY[X]_[Y] (Nhóm 10)
/// **Dependencies:** FirebaseFirestore, IdGeneratorService
/// **Composite Index Required:** Firestore cần tạo composite index cho (tour_id, date_number, visit_order)
class TourItineraryRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;

  static const String _collectionName = AppConstants.collectionTourItinerary;

  /// Constructor với dependency injection
  /// 
  /// [firestore] - FirebaseFirestore instance (bắt buộc)
  /// [idGenerator] - IdGeneratorService instance (bắt buộc)
  TourItineraryRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
  })  : _firestore = firestore,
        _idGenerator = idGenerator;

  /// Tạo hoặc cập nhật toàn bộ lịch trình cho một tour
  /// Đây là hàm chính được sử dụng trong màn hình "Thêm/Sửa Tour" của Admin
  /// 
  /// **Logic thực thi:**
  /// 1. Validate input parameters
  /// 2. Duyệt qua danh sách itineraries đầu vào
  /// 3. Với mỗi itinerary, gọi IdGeneratorService để tạo ID chính xác
  /// 4. Tạo đối tượng TourItinerary hoàn chỉnh với ID đã sinh ra
  /// 5. Sử dụng WriteBatch.set() để tạo hoặc ghi đè (upsert) dữ liệu
  /// 6. Commit batch operation
  /// 
  /// **Lưu ý:** Sử dụng WriteBatch để đảm bảo tính nguyên tử (atomicity)
  /// Nếu Admin sửa lại lịch trình, dữ liệu cũ sẽ được cập nhật an toàn
  /// 
  /// [tourId] - ID của tour cần tạo/cập nhật lịch trình (bắt buộc)
  /// [itineraries] - Danh sách lịch trình chi tiết (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình xử lý
  Future<void> createOrUpdateItinerariesForTour({
    required String tourId,
    required List<TourItinerary> itineraries,
  }) async {
    try {
      // Input validation  
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }
      if (itineraries.isEmpty) {
        throw Exception('Danh sách lịch trình không được để trống');
      }

      developer.log(
        'Bắt đầu tạo/cập nhật ${itineraries.length} lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );

      // Khởi tạo WriteBatch cho bulk operations
      final batch = _firestore.batch();
      int processedCount = 0;

      // Duyệt qua từng lịch trình và chuẩn bị batch operations
      for (final itinerary in itineraries) {
        // Validate từng itinerary
        if (itinerary.tourId != tourId) {
          throw Exception('Tour ID trong lịch trình không khớp với tour ID được cung cấp');
        }
        if (itinerary.dateNumber < 1 || itinerary.dateNumber > 30) {
          throw Exception('Số ngày phải từ 1 đến 30 (itinerary ngày ${itinerary.dateNumber})');
        }
        if (itinerary.visitOrder < 1 || itinerary.visitOrder > 20) {
          throw Exception('Thứ tự tham quan phải từ 1 đến 20 (itinerary thứ tự ${itinerary.visitOrder})');
        }
        if (itinerary.destId.trim().isEmpty) {
          throw Exception('Destination ID không được để trống (itinerary ngày ${itinerary.dateNumber})');
        }
        if (itinerary.activityDescription.trim().isEmpty) {
          throw Exception('Mô tả hoạt động không được để trống (itinerary ngày ${itinerary.dateNumber})');
        }

        // Tạo ID cho lịch trình bằng IdGeneratorService
        final generatedId = _idGenerator.generateForTourItinerary(
          tourId: tourId,
          dayNumber: itinerary.dateNumber,
          visitOrder: itinerary.visitOrder,
        );

        // Tạo đối tượng TourItinerary hoàn chỉnh với ID đã sinh ra
        final completeItinerary = itinerary.copyWith(
          tourItineraryId: generatedId,
        );

        // Sử dụng batch.set() để upsert (tạo mới hoặc ghi đè)
        final docRef = _firestore.collection(_collectionName).doc(generatedId);
        batch.set(docRef, completeItinerary.toMap());
        
        processedCount++;
        
        developer.log(
          'Đã chuẩn bị lịch trình $processedCount/${itineraries.length}: $generatedId',
          name: 'TourItineraryRepository',
        );
      }

      // Commit tất cả operations trong một lần
      await batch.commit();

      developer.log(
        'Tạo/cập nhật thành công $processedCount lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi tạo/cập nhật lịch trình cho tour $tourId: $e',
        name: 'TourItineraryRepository',
      );
      rethrow;
    }
  }

  /// Xóa toàn bộ lịch trình của một tour
  /// Được gọi khi một tour bị xóa để đảm bảo tính nhất quán dữ liệu
  /// 
  /// **Logic thực thi:**
  /// 1. Validate tour ID
  /// 2. Query tất cả document TourItinerary có tour_id trùng khớp
  /// 3. Duyệt qua kết quả và thêm lệnh delete() vào WriteBatch
  /// 4. Commit batch operation
  /// 
  /// **Lưu ý:** Sử dụng WriteBatch để đảm bảo tính nguyên tử
  /// Tất cả lịch trình sẽ được xóa cùng lúc hoặc không xóa gì cả
  /// 
  /// [tourId] - ID của tour cần xóa lịch trình (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình xử lý
  Future<void> deleteItinerariesForTour(String tourId) async {
    try {
      // Input validation
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      developer.log(
        'Bắt đầu xóa tất cả lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );

      // Query để lấy tất cả lịch trình của tour
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('tour_id', isEqualTo: tourId)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy lịch trình nào cho tour: $tourId',
          name: 'TourItineraryRepository',
        );
        return;
      }

      // Khởi tạo WriteBatch cho bulk delete operations
      final batch = _firestore.batch();
      int deleteCount = 0;

      // Duyệt qua kết quả và thêm lệnh delete vào batch
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
        deleteCount++;
        
        developer.log(
          'Đã chuẩn bị xóa lịch trình: ${doc.id}',
          name: 'TourItineraryRepository',
        );
      }

      // Commit tất cả delete operations trong một lần
      await batch.commit();

      developer.log(
        'Xóa thành công $deleteCount lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa lịch trình cho tour $tourId: $e',
        name: 'TourItineraryRepository',
      );
      rethrow;
    }
  }

  /// Lấy toàn bộ lịch trình của một tour theo thời gian thực
  /// Được sử dụng để hiển thị lịch trình chi tiết cho khách hàng
  /// 
  /// **Logic truy vấn:**
  /// 1. Filter theo tour_id
  /// 2. Sắp xếp theo date_number trước (Ngày 1, Ngày 2, Ngày 3...)
  /// 3. Sau đó sắp xếp theo visit_order (Hoạt động 1, Hoạt động 2...)
  /// 4. Đảm bảo lịch trình luôn hiển thị đúng thứ tự logic
  /// 
  /// **Composite Index Required:**
  /// Firestore yêu cầu tạo composite index cho query này:
  /// Collection: Tour_Itinerary
  /// Fields: tour_id (Ascending), date_number (Ascending), visit_order (Ascending)
  /// 
  /// **Error Handling:** Trả về empty stream nếu có lỗi để tránh crash UI
  /// 
  /// [tourId] - ID của tour cần lấy lịch trình (bắt buộc)
  /// 
  /// Returns: Stream<List<TourItinerary>> - Real-time stream của danh sách lịch trình
  Stream<List<TourItinerary>> getItineraryForTour(String tourId) {
    try {
      // Input validation
      if (tourId.trim().isEmpty) {
        developer.log(
          'Tour ID không được để trống',
          name: 'TourItineraryRepository',
        );
        return Stream.value([]);
      }

      developer.log(
        'Bắt đầu stream lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );

      // **QUAN TRỌNG:** Query với composite ordering
      // Firestore có thể yêu cầu tạo Composite Index cho truy vấn này
      // Index required: (tour_id ASC, date_number ASC, visit_order ASC)
      return _firestore
          .collection(_collectionName)
          .where('tour_id', isEqualTo: tourId)
          .orderBy('date_number') // Sắp xếp theo ngày trước
          .orderBy('visit_order') // Sau đó sắp xếp theo thứ tự tham quan
          .snapshots()
          .map((snapshot) {
        final itineraries = snapshot.docs
            .map((doc) => TourItinerary.fromMap(doc.data(), doc.id))
            .toList();

        developer.log(
          'Stream cập nhật: tìm thấy ${itineraries.length} lịch trình cho tour $tourId',
          name: 'TourItineraryRepository',
        );

        return itineraries;
      }).handleError((error) {
        developer.log(
          'Lỗi stream lịch trình cho tour $tourId: $error',
          name: 'TourItineraryRepository',
        );
        // Trả về empty list thay vì crash để UI có thể handle gracefully
        return <TourItinerary>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream lịch trình cho tour $tourId: $e',
        name: 'TourItineraryRepository',
      );
      // Trả về empty stream nếu có lỗi
      return Stream.value([]);
    }
  }

  /// Lấy một lịch trình cụ thể theo ID
  /// Trả về null nếu không tìm thấy
  /// 
  /// [itineraryId] - ID của lịch trình cần lấy (bắt buộc)
  /// 
  /// Returns: TourItinerary? - Đối tượng lịch trình hoặc null
  Future<TourItinerary?> getItineraryById(String itineraryId) async {
    try {
      if (itineraryId.trim().isEmpty) {
        developer.log(
          'Itinerary ID không được để trống',
          name: 'TourItineraryRepository',
        );
        return null;
      }

      developer.log(
        'Lấy lịch trình theo ID: $itineraryId',
        name: 'TourItineraryRepository',
      );

      final doc = await _firestore
          .collection(_collectionName)
          .doc(itineraryId)
          .get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy lịch trình với ID: $itineraryId',
          name: 'TourItineraryRepository',
        );
        return null;
      }

      final itinerary = TourItinerary.fromMap(doc.data()!, doc.id);
      
      developer.log(
        'Lấy thành công lịch trình: $itineraryId',
        name: 'TourItineraryRepository',
      );

      return itinerary;
    } catch (e) {
      developer.log(
        'Lỗi lấy lịch trình theo ID $itineraryId: $e',
        name: 'TourItineraryRepository',
      );
      return null;
    }
  }

  /// Đếm số lượng lịch trình của một tour
  /// Hữu ích cho analytics và validation
  /// 
  /// [tourId] - ID của tour cần đếm lịch trình (bắt buộc)
  /// 
  /// Returns: int - Số lượng lịch trình
  Future<int> getItineraryCountForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'Tour ID không được để trống',
          name: 'TourItineraryRepository',
        );
        return 0;
      }

      developer.log(
        'Đếm số lịch trình cho tour: $tourId',
        name: 'TourItineraryRepository',
      );

      final querySnapshot = await _firestore
          .collection(_collectionName)
          .where('tour_id', isEqualTo: tourId)
          .get();

      final count = querySnapshot.docs.length;

      developer.log(
        'Tour $tourId có $count lịch trình',
        name: 'TourItineraryRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm lịch trình cho tour $tourId: $e',
        name: 'TourItineraryRepository',
      );
      return 0;
    }
  }
}