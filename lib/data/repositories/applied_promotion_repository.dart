//file: lib/data/repositories/applied_promotion_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/data/models/applied_promotion_model.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';

/// Repository class để quản lý tương tác với Applied_Promotion collection trong Firestore
/// Quản lý bảng quan hệ nhiều-nhiều giữa Promotion và Tour
/// 
/// **Bối cảnh nghiệp vụ:**
/// - AppliedPromotion là bảng quan hệ nhiều-nhiều, cấu hình Promotion nào được áp dụng cho Tour nào
/// - Logic này được quản lý bởi Admin (Admin gán promotion cho tour)
/// - ID được Firebase tự động tạo (Nhóm 1) - không cần IdGeneratorService
/// - Khách hàng xem tour sẽ thấy các promotion available được Admin đã cấu hình
/// 
/// **Dependencies:** FirebaseFirestore
/// **Use Cases:** Admin assigns promotions to tours, Customer sees available promotions per tour
class AppliedPromotionRepository {
  final FirebaseFirestore _firestore;

  static const String _collectionName = AppConstants.collectionAppliedPromotion;

  /// Collection reference cho Applied_Promotion
  CollectionReference get _collectionRef => _firestore.collection(_collectionName);

  /// Constructor với dependency injection
  /// 
  /// [firestore] - FirebaseFirestore instance (bắt buộc)
  AppliedPromotionRepository({
    required FirebaseFirestore firestore,
  }) : _firestore = firestore;

  // === CORE ADMIN METHODS ===

  /// Gán một khuyến mãi cho một tour
  /// Đây là hàm chính được Admin sử dụng để cấu hình promotion available cho tour
  /// 
  /// **Business Logic:**
  /// 1. Validate input parameters (promotionId, tourId not empty)
  /// 2. Kiểm tra duplicate - mối quan hệ này đã tồn tại chưa
  /// 3. Nếu chưa tồn tại, tạo AppliedPromotion record mới
  /// 4. Sử dụng Firebase auto-generated ID với .add()
  /// 
  /// **Use Case:** Admin UI - "Assign Promotion to Tour"
  /// Sau khi assign, khách hàng xem tour detail sẽ thấy promotion này
  /// 
  /// [promotionId] - ID của promotion cần gán (bắt buộc)
  /// [tourId] - ID của tour cần gán promotion (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi validation hoặc duplicate relationship
  Future<void> applyPromotionToTour({
    required String promotionId,
    required String tourId,
  }) async {
    try {
      // Input validation
      if (promotionId.trim().isEmpty) {
        throw Exception('Promotion ID không được để trống');
      }
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      developer.log(
        'Bắt đầu gán khuyến mãi $promotionId cho tour $tourId',
        name: 'AppliedPromotionRepository',
      );

      // Kiểm tra duplicate - mối quan hệ này đã tồn tại chưa
      final existingRelation = await _findPromotionTourRelation(
        promotionId: promotionId,
        tourId: tourId,
      );

      if (existingRelation != null) {
        throw Exception('Khuyến mãi này đã được gán cho tour này rồi');
      }

      // Tạo AppliedPromotion object
      // Sử dụng thời gian hiện tại làm startDate/endDate mặc định
      // Admin có thể cập nhật sau nếu cần
      final now = DateTime.now();
      final appliedPromotion = AppliedPromotion(
        id: '', // Firebase sẽ tự tạo ID
        promotionId: promotionId,
        tourId: tourId,
        startDate: now,
        endDate: now.add(const Duration(days: 30)), // Mặc định 30 ngày
        isActive: true, // Mặc định active
      );

      // Tạo document mới với Firebase auto-generated ID
      final docRef = await _collectionRef.add(appliedPromotion.toMap());

      developer.log(
        'Gán thành công khuyến mãi $promotionId cho tour $tourId với ID: ${docRef.id}',
        name: 'AppliedPromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi gán khuyến mãi $promotionId cho tour $tourId: $e',
        name: 'AppliedPromotionRepository',
      );
      rethrow;
    }
  }

  /// Gỡ một khuyến mãi khỏi một tour
  /// Đây là hàm Admin sử dụng để remove promotion assignment
  /// 
  /// **Business Logic:**
  /// 1. Validate input parameters
  /// 2. Tìm mối quan hệ promotion-tour
  /// 3. Nếu tồn tại, xóa document đó
  /// 4. Log kết quả
  /// 
  /// **Use Case:** Admin UI - "Remove Promotion from Tour"
  /// Sau khi remove, khách hàng sẽ không còn thấy promotion này cho tour
  /// 
  /// [promotionId] - ID của promotion cần gỡ (bắt buộc)
  /// [tourId] - ID của tour cần gỡ promotion (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi validation hoặc không tìm thấy relationship
  Future<void> removePromotionFromTour({
    required String promotionId,
    required String tourId,
  }) async {
    try {
      // Input validation
      if (promotionId.trim().isEmpty) {
        throw Exception('Promotion ID không được để trống');
      }
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      developer.log(
        'Bắt đầu gỡ khuyến mãi $promotionId khỏi tour $tourId',
        name: 'AppliedPromotionRepository',
      );

      // Tìm mối quan hệ cần xóa
      final existingRelation = await _findPromotionTourRelation(
        promotionId: promotionId,
        tourId: tourId,
      );

      if (existingRelation == null) {
        throw Exception('Không tìm thấy mối quan hệ khuyến mãi-tour để xóa');
      }

      // Xóa document
      await _collectionRef.doc(existingRelation.id).delete();

      developer.log(
        'Gỡ thành công khuyến mãi $promotionId khỏi tour $tourId',
        name: 'AppliedPromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi gỡ khuyến mãi $promotionId khỏi tour $tourId: $e',
        name: 'AppliedPromotionRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách các promotionId đang được áp dụng cho một Tour cụ thể
  /// Đây là hàm chính để hiển thị promotions available cho khách hàng
  /// 
  /// **Business Logic:**
  /// 1. Query tất cả AppliedPromotion có tourId matching
  /// 2. Filter chỉ lấy những record isActive = true
  /// 3. Extract promotionId từ kết quả
  /// 4. Return list của promotionId
  /// 
  /// **Use Case:** Customer xem tour detail → hiển thị available promotions
  /// Frontend sẽ dùng promotionIds này để fetch full Promotion objects
  /// 
  /// [tourId] - ID của tour cần lấy danh sách promotion (bắt buộc)
  /// 
  /// Returns: List<String> - Danh sách promotionId available cho tour
  Future<List<String>> getPromotionIdsForTour(String tourId) async {
    try {
      // Input validation
      if (tourId.trim().isEmpty) {
        developer.log(
          'Tour ID không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return [];
      }

      developer.log(
        'Lấy ID khuyến mãi cho tour: $tourId',
        name: 'AppliedPromotionRepository',
      );

      // Query AppliedPromotion cho tour này
      final querySnapshot = await _collectionRef
          .where('tour_id', isEqualTo: tourId)
          .where('is_active', isEqualTo: true) // Chỉ lấy active promotions
          .get();

      // Extract promotionId từ kết quả
      final promotionIds = querySnapshot.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['promotion_id'] as String? ?? '';
          })
          .where((id) => id.isNotEmpty) // Filter empty strings
          .toList();

      developer.log(
        'Tìm thấy ${promotionIds.length} khuyến mãi cho tour $tourId: $promotionIds',
        name: 'AppliedPromotionRepository',
      );

      return promotionIds;
    } catch (e) {
      developer.log(
        'Lỗi lấy ID khuyến mãi cho tour $tourId: $e',
        name: 'AppliedPromotionRepository',
      );
      return [];
    }
  }

  /// Lấy danh sách các tourId đang áp dụng một Promotion cụ thể
  /// Được sử dụng bởi Admin để quản lý promotion assignments
  /// 
  /// **Business Logic:**
  /// 1. Query tất cả AppliedPromotion có promotionId matching
  /// 2. Filter chỉ lấy những record isActive = true
  /// 3. Extract tourId từ kết quả
  /// 4. Return list của tourId
  /// 
  /// **Use Case:** Admin management - "Which tours are using this promotion?"
  /// Hữu ích khi Admin muốn review hoặc bulk update promotion assignments
  /// 
  /// [promotionId] - ID của promotion cần lấy danh sách tour (bắt buộc)
  /// 
  /// Returns: List<String> - Danh sách tourId đang sử dụng promotion
  Future<List<String>> getTourIdsForPromotion(String promotionId) async {
    try {
      // Input validation
      if (promotionId.trim().isEmpty) {
        developer.log(
          'ID khuyến mãi không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return [];
      }

      developer.log(
        'Lấy ID tour cho khuyến mãi: $promotionId',
        name: 'AppliedPromotionRepository',
      );

      // Query AppliedPromotion cho promotion này
      final querySnapshot = await _collectionRef
          .where('promotion_id', isEqualTo: promotionId)
          .where('is_active', isEqualTo: true) // Chỉ lấy active assignments
          .get();

      // Extract tourId từ kết quả
      final tourIds = querySnapshot.docs
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['tour_id'] as String? ?? '';
          })
          .where((id) => id.isNotEmpty) // Filter empty strings
          .toList();

      developer.log(
        'Tìm thấy ${tourIds.length} tour cho khuyến mãi $promotionId: $tourIds',
        name: 'AppliedPromotionRepository',
      );

      return tourIds;
    } catch (e) {
      developer.log(
        'Lỗi lấy ID tour cho khuyến mãi $promotionId: $e',
        name: 'AppliedPromotionRepository',
      );
      return [];
    }
  }

  /// Lấy tất cả AppliedPromotion objects cho một tour
  /// Trả về full objects thay vì chỉ IDs để có thêm metadata
  /// 
  /// [tourId] - ID của tour cần lấy applied promotions (bắt buộc)
  /// 
  /// Returns: List<AppliedPromotion> - Danh sách full objects
  Future<List<AppliedPromotion>> getAppliedPromotionsForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'Tour ID không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return [];
      }

      developer.log(
        'Lấy khuyến mãi đã áp dụng cho tour: $tourId',
        name: 'AppliedPromotionRepository',
      );

      final querySnapshot = await _collectionRef
          .where('tour_id', isEqualTo: tourId)
          .where('is_active', isEqualTo: true)
          .get();

      final appliedPromotions = querySnapshot.docs
          .map((doc) => AppliedPromotion.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Tìm thấy ${appliedPromotions.length} khuyến mãi đã áp dụng cho tour $tourId',
        name: 'AppliedPromotionRepository',
      );

      return appliedPromotions;
    } catch (e) {
      developer.log(
        'Lỗi lấy khuyến mãi đã áp dụng cho tour $tourId: $e',
        name: 'AppliedPromotionRepository',
      );
      return [];
    }
  }

  /// Lấy tất cả AppliedPromotion objects cho một promotion
  /// Trả về full objects để Admin có thể xem chi tiết assignments
  /// 
  /// [promotionId] - ID của promotion cần lấy applied tours (bắt buộc)
  /// 
  /// Returns: List<AppliedPromotion> - Danh sách full objects
  Future<List<AppliedPromotion>> getAppliedPromotionsForPromotion(String promotionId) async {
    try {
      if (promotionId.trim().isEmpty) {
        developer.log(
          'ID khuyến mãi không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return [];
      }

      developer.log(
        'Lấy khuyến mãi đã áp dụng cho khuyến mãi: $promotionId',
        name: 'AppliedPromotionRepository',
      );

      final querySnapshot = await _collectionRef
          .where('promotion_id', isEqualTo: promotionId)
          .where('is_active', isEqualTo: true)
          .get();

      final appliedPromotions = querySnapshot.docs
          .map((doc) => AppliedPromotion.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      developer.log(
        'Tìm thấy ${appliedPromotions.length} khuyến mãi đã áp dụng cho khuyến mãi $promotionId',
        name: 'AppliedPromotionRepository',
      );

      return appliedPromotions;
    } catch (e) {
      developer.log(
        'Lỗi lấy khuyến mãi đã áp dụng cho khuyến mãi $promotionId: $e',
        name: 'AppliedPromotionRepository',
      );
      return [];
    }
  }

  // === UTILITY METHODS ===

  /// Cập nhật trạng thái isActive của một AppliedPromotion
  /// Soft enable/disable thay vì hard delete
  /// 
  /// [relationId] - ID của AppliedPromotion record (bắt buộc)
  /// [isActive] - Trạng thái mới (bắt buộc)
  /// 
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updateAppliedPromotionStatus(String relationId, bool isActive) async {
    try {
      if (relationId.trim().isEmpty) {
        throw Exception('Relation ID không được để trống');
      }

      developer.log(
        'Cập nhật status AppliedPromotion $relationId thành $isActive',
        name: 'AppliedPromotionRepository',
      );

      // Kiểm tra record có tồn tại không
      final doc = await _collectionRef.doc(relationId).get();
      if (!doc.exists) {
        throw Exception('Không tìm thấy AppliedPromotion với ID: $relationId');
      }

      // Cập nhật trạng thái
      await _collectionRef.doc(relationId).update({
        'is_active': isActive,
      });

      developer.log(
        'Cập nhật thành công status AppliedPromotion $relationId thành $isActive',
        name: 'AppliedPromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật status AppliedPromotion $relationId: $e',
        name: 'AppliedPromotionRepository',
      );
      rethrow;
    }
  }

  /// Lấy một AppliedPromotion theo ID
  /// 
  /// [relationId] - ID của AppliedPromotion record (bắt buộc)
  /// 
  /// Returns: AppliedPromotion? - Record tìm thấy hoặc null
  Future<AppliedPromotion?> getAppliedPromotionById(String relationId) async {
    try {
      if (relationId.trim().isEmpty) {
        developer.log(
          'Relation ID không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return null;
      }

      developer.log(
        'Lấy AppliedPromotion theo ID: $relationId',
        name: 'AppliedPromotionRepository',
      );

      final doc = await _collectionRef.doc(relationId).get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy AppliedPromotion với ID: $relationId',
          name: 'AppliedPromotionRepository',
        );
        return null;
      }

      final appliedPromotion = AppliedPromotion.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      developer.log(
        'Lấy thành công AppliedPromotion: $relationId',
        name: 'AppliedPromotionRepository',
      );

      return appliedPromotion;
    } catch (e) {
      developer.log(
        'Lỗi lấy AppliedPromotion theo ID $relationId: $e',
        name: 'AppliedPromotionRepository',
      );
      return null;
    }
  }

  /// Đếm số lượng tour đang sử dụng một promotion
  /// Hữu ích cho analytics và dashboard Admin
  /// 
  /// [promotionId] - ID của promotion cần đếm (bắt buộc)
  /// 
  /// Returns: int - Số lượng tour đang sử dụng promotion
  Future<int> countToursUsingPromotion(String promotionId) async {
    try {
      if (promotionId.trim().isEmpty) {
        developer.log(
          'ID khuyến mãi không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return 0;
      }

      developer.log(
        'Đếm tour sử dụng khuyến mãi: $promotionId',
        name: 'AppliedPromotionRepository',
      );

      final querySnapshot = await _collectionRef
          .where('promotion_id', isEqualTo: promotionId)
          .where('is_active', isEqualTo: true)
          .get();

      final count = querySnapshot.docs.length;

      developer.log(
        'Khuyến mãi $promotionId được sử dụng bởi $count tour',
        name: 'AppliedPromotionRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm tour cho khuyến mãi $promotionId: $e',
        name: 'AppliedPromotionRepository',
      );
      return 0;
    }
  }

  /// Đếm số lượng promotion đang được áp dụng cho một tour
  /// Hữu ích cho validation và analytics
  /// 
  /// [tourId] - ID của tour cần đếm (bắt buộc)
  /// 
  /// Returns: int - Số lượng promotion đang được áp dụng cho tour
  Future<int> countPromotionsForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'Tour ID không được để trống',
          name: 'AppliedPromotionRepository',
        );
        return 0;
      }

      developer.log(
        'Đếm khuyến mãi cho tour: $tourId',
        name: 'AppliedPromotionRepository',
      );

      final querySnapshot = await _collectionRef
          .where('tour_id', isEqualTo: tourId)
          .where('is_active', isEqualTo: true)
          .get();

      final count = querySnapshot.docs.length;

      developer.log(
        'Tour $tourId có $count khuyến mãi active',
        name: 'AppliedPromotionRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm khuyến mãi cho tour $tourId: $e',
        name: 'AppliedPromotionRepository',
      );
      return 0;
    }
  }

  // === PRIVATE HELPER METHODS ===

  /// Tìm mối quan hệ promotion-tour cụ thể
  /// Private helper method để tránh duplicate code
  /// 
  /// [promotionId] - ID của promotion (bắt buộc)
  /// [tourId] - ID của tour (bắt buộc)
  /// 
  /// Returns: AppliedPromotion? - Mối quan hệ tìm thấy hoặc null
  Future<AppliedPromotion?> _findPromotionTourRelation({
    required String promotionId,
    required String tourId,
  }) async {
    try {
      developer.log(
        'Tìm mối quan hệ khuyến mãi-tour: $promotionId - $tourId',
        name: 'AppliedPromotionRepository',
      );

      final querySnapshot = await _collectionRef
          .where('promotion_id', isEqualTo: promotionId)
          .where('tour_id', isEqualTo: tourId)
          .limit(1) // Chỉ cần 1 kết quả
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy mối quan hệ khuyến mãi-tour',
          name: 'AppliedPromotionRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final relation = AppliedPromotion.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      developer.log(
        'Tìm thấy mối quan hệ: ${relation.id}',
        name: 'AppliedPromotionRepository',
      );

      return relation;
    } catch (e) {
      developer.log(
        'Lỗi tìm mối quan hệ khuyến mãi-tour: $e',
        name: 'AppliedPromotionRepository',
      );
      return null;
    }
  }
}