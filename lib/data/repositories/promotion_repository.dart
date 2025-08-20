//file: lib/data/repositories/promotion_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/data/models/promotion_model.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';
import 'package:dat_tour_du_lich/core/utils/enums/promotion_status.dart';
import 'package:dat_tour_du_lich/core/utils/enums/promotion_type.dart';
//import 'package:dat_tour_du_lich/core/utils/validators.dart';

/// Repository class để quản lý tương tác với Promotion collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho Promotion data
/// Sử dụng Transaction cho các thao tác tạo mới để đảm bảo tính nhất quán
///
/// **Quy tắc ID:** Promotion sử dụng Nhóm 3 - Reset theo năm (25_PR001, 25_PR002...)
/// **Dependencies:** FirebaseFirestore, IdGeneratorService
/// **Business Logic:** Admin tạo khuyến mãi, khách hàng xem danh sách active promotions
class PromotionRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;

  static const String _collectionName = AppConstants.collectionPromotion;

  /// Constructor với dependency injection
  ///
  /// [firestore] - FirebaseFirestore instance (bắt buộc)
  /// [idGenerator] - IdGeneratorService instance (bắt buộc)
  PromotionRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
  })  : _firestore = firestore,
        _idGenerator = idGenerator;

  // === CORE METHODS ===

  /// Tạo chương trình khuyến mãi mới
  /// Đây là hàm chính được Admin sử dụng để tạo các chương trình khuyến mãi
  ///
  /// **Logic thực thi (Transaction):**
  /// 1. Validate đầu vào (discountValue theo loại, endDate sau startDate)
  /// 2. Gọi IdGeneratorService.generateIdFromCounter() với counter 'promotion'
  /// 3. Xác định status ban đầu dựa trên startDate (active hoặc scheduled)
  /// 4. Tạo đối tượng Promotion và lưu trong transaction
  ///
  /// **Business Rules:**
  /// - Với percentage: discountValue phải từ 0.0 đến 1.0 (0% - 100%)
  /// - Với fixedAmount: discountValue phải > 0
  /// - maxDiscountAmount chỉ áp dụng cho percentage type
  /// - promotionEndDate phải sau promotionStartDate
  /// - promotionContent không được để trống
  /// - Status ban đầu: 'active' nếu startDate <= now, ngược lại 'inactive'
  ///
  /// [promotionTitle] - Tiêu đề khuyến mãi (bắt buộc)
  /// [promotionContent] - Nội dung mô tả khuyến mãi (bắt buộc)
  /// [promotionStartDate] - Ngày bắt đầu khuyến mãi (bắt buộc)
  /// [promotionEndDate] - Ngày kết thúc khuyến mãi (bắt buộc)
  /// [promotionType] - Loại khuyến mãi: percentage hoặc fixedAmount (bắt buộc)
  /// [discountValue] - Giá trị giảm (0.0-1.0 cho %, số tiền cho fixed) (bắt buộc)
  /// [maxDiscountAmount] - Giới hạn giảm tối đa (chỉ cho percentage) (tùy chọn)
  /// [promotionImageUrl] - URL ảnh khuyến mãi (tùy chọn)
  ///
  /// Returns: Đối tượng Promotion đã được tạo
  ///
  /// Throws: Exception nếu có lỗi trong quá trình validation hoặc tạo
  Future<Promotion> createPromotion({
    required String promotionTitle,
    required String promotionContent,
    required DateTime promotionStartDate,
    required DateTime promotionEndDate,
    required PromotionType promotionType,
    required double discountValue,
    double? maxDiscountAmount,
    String? promotionImageUrl,
  }) async {
    try {
      // Input validation
      if (promotionTitle.trim().isEmpty) {
        throw Exception('Tiêu đề khuyến mãi không được để trống');
      }
      if (promotionContent.trim().isEmpty) {
        throw Exception('Nội dung khuyến mãi không được để trống');
      }
      
      // Validation theo loại khuyến mãi
      if (promotionType == PromotionType.percentage) {
        if (discountValue < 0.0 || discountValue > 1.0) {
          throw Exception('Tỷ lệ giảm giá phải từ 0% đến 100%');
        }
        if (maxDiscountAmount != null && maxDiscountAmount <= 0) {
          throw Exception('Giới hạn giảm tối đa phải lớn hơn 0');
        }
      } else if (promotionType == PromotionType.fixedAmount) {
        if (discountValue <= 0) {
          throw Exception('Số tiền giảm phải lớn hơn 0');
        }
        if (maxDiscountAmount != null) {
          throw Exception('Giới hạn giảm tối đa chỉ áp dụng cho loại phần trăm');
        }
      }
      
      if (promotionEndDate.isBefore(promotionStartDate)) {
        throw Exception('Ngày kết thúc phải sau ngày bắt đầu');
      }
      if (promotionStartDate
          .isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        throw Exception('Ngày bắt đầu không được ở quá khứ');
      }

      final displayValue = promotionType == PromotionType.percentage
          ? '${(discountValue * 100).toStringAsFixed(1)}%'
          : '${discountValue.toStringAsFixed(0)}đ';
      
      developer.log(
        'Bắt đầu tạo khuyến mãi: $promotionTitle, loại: ${promotionType.value}, giảm: $displayValue',
        name: 'PromotionRepository',
      );

      // Sử dụng Transaction để đảm bảo tính nguyên tử
      return await _firestore.runTransaction<Promotion>((transaction) async {
        // Tạo ID cho promotion với mã phân loại theo loại khuyến mãi
        final promotionId = await _idGenerator.generateForPromotion(
          promotionType: promotionType,
          transaction: transaction,
        );

        // Status ban đầu luôn là active - Admin tạo thì mặc định cho phép chạy
        // Trạng thái thực tế (upcoming/active/expired) sẽ được tính toán bởi computedState
        final initialStatus = PromotionStatus.active;
        final now = DateTime.now(); // Định nghĩa now trong transaction scope

        // Tạo đối tượng Promotion hoàn chỉnh
        final promotion = Promotion(
          promotionId: promotionId,
          promotionTitle: promotionTitle.trim(),
          promotionContent: promotionContent.trim(),
          promotionStartDate: promotionStartDate,
          promotionEndDate: promotionEndDate,
          promotionType: promotionType,
          discountValue: discountValue,
          maxDiscountAmount: maxDiscountAmount,
          promotionImageUrl: promotionImageUrl?.trim(),
          promotionStatus: initialStatus,
          promotionCreatedAt: now,
          promotionUpdatedAt: null,
        );

        // Lưu promotion vào Firestore trong transaction
        final docRef = _firestore.collection(_collectionName).doc(promotionId);
        transaction.set(docRef, promotion.toMap());

        developer.log(
          'Tạo khuyến mãi thành công: $promotionId với trạng thái ${initialStatus.value}',
          name: 'PromotionRepository',
        );

        return promotion;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo khuyến mãi: $e',
        name: 'PromotionRepository',
      );
      rethrow;
    }
  }

  /// Tạo khuyến mãi với cú pháp cũ (backward compatibility)
  /// Mặc định sẽ tạo khuyến mãi loại percentage
  ///
  /// @deprecated Sử dụng createPromotion với promotionType parameter
  Future<Promotion> createPromotionLegacy({
    required String promotionTitle,
    required String promotionContent,
    required DateTime promotionStartDate,
    required DateTime promotionEndDate,
    required double discountRate,
    String? promotionImageUrl,
  }) async {
    return createPromotion(
      promotionTitle: promotionTitle,
      promotionContent: promotionContent,
      promotionStartDate: promotionStartDate,
      promotionEndDate: promotionEndDate,
      promotionType: PromotionType.percentage,
      discountValue: discountRate,
      maxDiscountAmount: null,
      promotionImageUrl: promotionImageUrl,
    );
  }

  /// Lấy một khuyến mãi theo ID
  /// Trả về null nếu không tìm thấy
  ///
  /// [promotionId] - ID của khuyến mãi cần lấy (bắt buộc)
  ///
  /// Returns: Promotion? - Đối tượng khuyến mãi hoặc null
  Future<Promotion?> getPromotionById(String promotionId) async {
    try {
      if (promotionId.trim().isEmpty) {
        developer.log(
          'Promotion ID không được để trống',
          name: 'PromotionRepository',
        );
        return null;
      }

      developer.log(
        'Lấy khuyến mãi theo ID: $promotionId',
        name: 'PromotionRepository',
      );

      final doc =
          await _firestore.collection(_collectionName).doc(promotionId).get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy khuyến mãi với ID: $promotionId',
          name: 'PromotionRepository',
        );
        return null;
      }

      final promotion = Promotion.fromMap(doc.data()!, doc.id);

      developer.log(
        'Lấy thành công khuyến mãi: $promotionId',
        name: 'PromotionRepository',
      );

      return promotion;
    } catch (e) {
      developer.log(
        'Lỗi lấy khuyến mãi theo ID $promotionId: $e',
        name: 'PromotionRepository',
      );
      return null;
    }
  }

  /// Cập nhật thông tin một khuyến mãi
  /// Tự động cập nhật promotionUpdatedAt thành thời gian hiện tại
  ///
  /// **Validation:**
  /// - Promotion phải tồn tại
  /// - discountValue phải hợp lệ theo loại promotion
  /// - promotionEndDate phải sau promotionStartDate
  /// - promotionContent không được để trống
  ///
  /// [promotion] - Đối tượng promotion với thông tin cập nhật (bắt buộc)
  ///
  /// Throws: Exception nếu có lỗi trong quá trình validation hoặc cập nhật
  Future<void> updatePromotion(Promotion promotion) async {
    try {
      // Input validation
      if (promotion.promotionId.trim().isEmpty) {
        throw Exception('Promotion ID không được để trống');
      }
      if (promotion.promotionTitle.trim().isEmpty) {
        throw Exception('Tiêu đề khuyến mãi không được để trống');
      }
      if (promotion.promotionContent.trim().isEmpty) {
        throw Exception('Nội dung khuyến mãi không được để trống');
      }
      
      // Validation theo loại khuyến mãi
      if (promotion.promotionType == PromotionType.percentage) {
        if (promotion.discountValue < 0.0 || promotion.discountValue > 1.0) {
          throw Exception('Tỷ lệ giảm giá phải từ 0% đến 100%');
        }
        if (promotion.maxDiscountAmount != null && promotion.maxDiscountAmount! <= 0) {
          throw Exception('Giới hạn giảm tối đa phải lớn hơn 0');
        }
      } else if (promotion.promotionType == PromotionType.fixedAmount) {
        if (promotion.discountValue <= 0) {
          throw Exception('Số tiền giảm phải lớn hơn 0');
        }
        if (promotion.maxDiscountAmount != null) {
          throw Exception('Giới hạn giảm tối đa chỉ áp dụng cho loại phần trăm');
        }
      }
      
      if (promotion.promotionEndDate.isBefore(promotion.promotionStartDate)) {
        throw Exception('Ngày kết thúc phải sau ngày bắt đầu');
      }

      developer.log(
        'Bắt đầu cập nhật khuyến mãi: ${promotion.promotionId}',
        name: 'PromotionRepository',
      );

      // Kiểm tra promotion có tồn tại không
      final existingDoc = await _firestore
          .collection(_collectionName)
          .doc(promotion.promotionId)
          .get();

      if (!existingDoc.exists) {
        throw Exception(
            'Promotion không tồn tại với ID: ${promotion.promotionId}');
      }

      // Tạo bản sao với promotionUpdatedAt mới
      final updatedPromotion = promotion.copyWith(
        promotionUpdatedAt: DateTime.now(),
      );

      // Cập nhật document
      await _firestore
          .collection(_collectionName)
          .doc(promotion.promotionId)
          .update(updatedPromotion.toMap());

      developer.log(
        'Cập nhật thành công khuyến mãi: ${promotion.promotionId}',
        name: 'PromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật khuyến mãi ${promotion.promotionId}: $e',
        name: 'PromotionRepository',
      );
      rethrow;
    }
  }

  // === STATE MANAGEMENT METHODS ===

  /// Cập nhật trạng thái của một khuyến mãi
  /// Hàm tiện ích để Admin có thể nhanh chóng thay đổi trạng thái
  ///
  /// **Use Cases:**
  /// - Admin tạm dừng khuyến mãi: active → inactive
  /// - Admin kích hoạt lại khuyến mãi: inactive → active
  /// - Hệ thống tự động đánh dấu hết hạn: active → expired
  ///
  /// [promotionId] - ID của khuyến mãi cần cập nhật trạng thái (bắt buộc)
  /// [newStatus] - Trạng thái mới (bắt buộc)
  ///
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updatePromotionStatus(
      String promotionId, PromotionStatus newStatus) async {
    try {
      // Input validation
      if (promotionId.trim().isEmpty) {
        throw Exception('Promotion ID không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật trạng thái khuyến mãi $promotionId thành ${newStatus.value}',
        name: 'PromotionRepository',
      );

      // Kiểm tra promotion có tồn tại không
      final existingDoc =
          await _firestore.collection(_collectionName).doc(promotionId).get();

      if (!existingDoc.exists) {
        throw Exception('Promotion không tồn tại với ID: $promotionId');
      }

      // Cập nhật status và updatedAt
      await _firestore.collection(_collectionName).doc(promotionId).update({
        'promotion_status': newStatus.value,
        'promotion_updated_at': DateTime.now(),
      });

      developer.log(
        'Cập nhật thành công trạng thái khuyến mãi $promotionId thành ${newStatus.value}',
        name: 'PromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái khuyến mãi $promotionId: $e',
        name: 'PromotionRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách tất cả các chương trình khuyến mãi có thể áp dụng
  /// Đây là hàm chính để hiển thị danh sách khuyến mãi cho khách hàng
  ///
  /// **Điều kiện lọc mới (Architecture v2.0):**
  /// 1. promotion_status = 'active' (Admin cho phép)
  /// 2. promotion_start_date <= hiện tại (đã bắt đầu)
  /// 3. promotion_end_date > hiện tại (chưa hết hạn)
  ///
  /// **Lưu ý:** Logic này trả về promotions có thể áp dụng, nhưng việc kiểm tra
  /// computedState == active vẫn cần được thực hiện ở tầng business logic
  ///
  /// **Sắp xếp:** Theo thời gian tạo mới nhất (promotion_created_at DESC)
  ///
  /// **Error Handling:** Trả về empty stream nếu có lỗi để tránh crash UI
  ///
  /// Returns: Stream<List<Promotion>> - Real-time stream danh sách khuyến mãi có thể áp dụng
  Stream<List<Promotion>> getActivePromotions() {
    try {
      developer.log(
        'Bắt đầu stream khuyến mãi có thể áp dụng (Architecture v2.0)',
        name: 'PromotionRepository',
      );

      final now = DateTime.now();

      // Query với ba điều kiện: Admin cho phép + đã bắt đầu + chưa hết hạn
      return _firestore
          .collection(_collectionName)
          .where('promotion_status', isEqualTo: PromotionStatus.active.value)
          .where('promotion_start_date', isLessThanOrEqualTo: now)
          .where('promotion_end_date', isGreaterThan: now)
          .orderBy('promotion_start_date') // Cần để tránh query conflict
          .orderBy('promotion_end_date')
          .orderBy('promotion_created_at', descending: true)
          .snapshots()
          .map((snapshot) {
        final promotions = snapshot.docs
            .map((doc) => Promotion.fromMap(doc.data(), doc.id))
            .toList();

        // Filter thêm ở code level để đảm bảo computedState == active
        final validPromotions = promotions
            .where((promotion) => promotion.canBeAppliedByCustomer)
            .toList();

        developer.log(
          'Stream cập nhật: ${promotions.length} promotions từ DB, ${validPromotions.length} hợp lệ để áp dụng',
          name: 'PromotionRepository',
        );

        return validPromotions;
      }).handleError((error) {
        developer.log(
          'Lỗi stream khuyến mãi có thể áp dụng: $error',
          name: 'PromotionRepository',
        );
        // Trả về empty list thay vì crash để UI có thể handle gracefully
        return <Promotion>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream khuyến mãi có thể áp dụng: $e',
        name: 'PromotionRepository',
      );
      // Trả về empty stream nếu có lỗi
      return Stream.value([]);
    }
  }

  /// Lấy toàn bộ danh sách khuyến mãi cho Admin quản lý
  /// Không phân biệt trạng thái, hiển thị tất cả promotions
  ///
  /// **Sắp xếp:** Theo thời gian tạo mới nhất (promotion_created_at DESC)
  ///
  /// **Use Case:** Giao diện quản lý của Admin để xem, chỉnh sửa tất cả promotions
  ///
  /// Returns: Stream<List<Promotion>> - Real-time stream toàn bộ danh sách khuyến mãi
  Stream<List<Promotion>> getAllPromotionsForAdmin() {
    try {
      developer.log(
        'Bắt đầu stream tất cả khuyến mãi cho quản trị viên',
        name: 'PromotionRepository',
      );

      return _firestore
          .collection(_collectionName)
          .orderBy('promotion_created_at', descending: true)
          .snapshots()
          .map((snapshot) {
        final promotions = snapshot.docs
            .map((doc) => Promotion.fromMap(doc.data(), doc.id))
            .toList();

        developer.log(
          'Stream cập nhật: tìm thấy ${promotions.length} khuyến mãi cho quản trị viên',
          name: 'PromotionRepository',
        );

        return promotions;
      }).handleError((error) {
        developer.log(
          'Lỗi stream tất cả khuyến mãi cho quản trị viên: $error',
          name: 'PromotionRepository',
        );
        // Trả về empty list thay vì crash để UI có thể handle gracefully
        return <Promotion>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream tất cả khuyến mãi cho quản trị viên: $e',
        name: 'PromotionRepository',
      );
      // Trả về empty stream nếu có lỗi
      return Stream.value([]);
    }
  }

  /// Lấy danh sách khuyến mãi theo trạng thái cụ thể
  /// Hữu ích cho Admin khi muốn filter theo status
  ///
  /// [status] - Trạng thái cần lọc (bắt buộc)
  ///
  /// Returns: Stream<List<Promotion>> - Real-time stream theo trạng thái
  Stream<List<Promotion>> getPromotionsByStatus(PromotionStatus status) {
    try {
      developer.log(
        'Bắt đầu stream khuyến mãi theo trạng thái: ${status.value}',
        name: 'PromotionRepository',
      );

      return _firestore
          .collection(_collectionName)
          .where('promotion_status', isEqualTo: status.value)
          .orderBy('promotion_created_at', descending: true)
          .snapshots()
          .map((snapshot) {
        final promotions = snapshot.docs
            .map((doc) => Promotion.fromMap(doc.data(), doc.id))
            .toList();

        developer.log(
          'Stream cập nhật: tìm thấy ${promotions.length} khuyến mãi với trạng thái ${status.value}',
          name: 'PromotionRepository',
        );

        return promotions;
      }).handleError((error) {
        developer.log(
          'Lỗi stream khuyến mãi theo trạng thái ${status.value}: $error',
          name: 'PromotionRepository',
        );
        return <Promotion>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream khuyến mãi theo trạng thái ${status.value}: $e',
        name: 'PromotionRepository',
      );
      return Stream.value([]);
    }
  }

  /// Đếm số lượng khuyến mãi theo trạng thái
  /// Hữu ích cho analytics và dashboard Admin
  ///
  /// [status] - Trạng thái cần đếm (tùy chọn, nếu null thì đếm tất cả)
  ///
  /// Returns: int - Số lượng khuyến mãi
  Future<int> getPromotionCount([PromotionStatus? status]) async {
    try {
      developer.log(
        'Đếm số khuyến mãi${status != null ? ' với trạng thái ${status.value}' : ''}',
        name: 'PromotionRepository',
      );

      Query query = _firestore.collection(_collectionName);

      if (status != null) {
        query = query.where('promotion_status', isEqualTo: status.value);
      }

      final querySnapshot = await query.get();
      final count = querySnapshot.docs.length;

      developer.log(
        'Tìm thấy $count khuyến mãi${status != null ? ' với trạng thái ${status.value}' : ''}',
        name: 'PromotionRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm khuyến mãi: $e',
        name: 'PromotionRepository',
      );
      return 0;
    }
  }

  /// Lấy nhiều khuyến mãi theo danh sách ID
  /// Hữu ích khi cần load nhiều promotion từ Applied_Promotion
  ///
  /// [promotionIds] - Danh sách ID của các khuyến mãi cần lấy
  ///
  /// Returns: List<Promotion> - Danh sách khuyến mãi tìm được (có thể ít hơn số ID)
  Future<List<Promotion>> getPromotionsByIds(List<String> promotionIds) async {
    try {
      if (promotionIds.isEmpty) {
        developer.log(
          'Danh sách promotion ID trống',
          name: 'PromotionRepository',
        );
        return [];
      }

      developer.log(
        'Lấy ${promotionIds.length} khuyến mãi theo ID',
        name: 'PromotionRepository',
      );

      // Firebase có giới hạn 10 items cho whereIn query
      final List<Promotion> allPromotions = [];
      
      // Chia thành chunks của 10
      for (int i = 0; i < promotionIds.length; i += 10) {
        final chunk = promotionIds.skip(i).take(10).toList();
        
        final querySnapshot = await _firestore
            .collection(_collectionName)
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
            
        final promotions = querySnapshot.docs
            .map((doc) => Promotion.fromMap(doc.data(), doc.id))
            .toList();
            
        allPromotions.addAll(promotions);
      }

      developer.log(
        'Lấy thành công ${allPromotions.length}/${promotionIds.length} khuyến mãi',
        name: 'PromotionRepository',
      );

      return allPromotions;
    } catch (e) {
      developer.log(
        'Lỗi lấy khuyến mãi theo danh sách ID: $e',
        name: 'PromotionRepository',
      );
      return [];
    }
  }

  /// Tính toán và so sánh giá trị giảm giá thực tế của nhiều promotion
  /// Trả về promotion có giá trị giảm cao nhất
  ///
  /// [promotions] - Danh sách các promotion cần so sánh
  /// [totalAmount] - Tổng tiền gốc để tính giảm giá
  ///
  /// Returns: Promotion? - Promotion có giá trị giảm cao nhất, null nếu không có
  Promotion? findBestPromotion(List<Promotion> promotions, double totalAmount) {
    if (promotions.isEmpty || totalAmount <= 0) {
      return null;
    }

    Promotion? bestPromotion;
    double bestDiscountAmount = 0;

    for (final promotion in promotions) {
      if (!promotion.canBeAppliedByCustomer) {
        continue;
      }

      final discountAmount = promotion.calculateDiscount(totalAmount);
      if (discountAmount > bestDiscountAmount) {
        bestDiscountAmount = discountAmount;
        bestPromotion = promotion;
      }
    }

    if (bestPromotion != null) {
      developer.log(
        'Khuyến mãi tốt nhất: ${bestPromotion.promotionId} - Giảm ${bestDiscountAmount.toStringAsFixed(0)}đ',
        name: 'PromotionRepository',
      );
    }

    return bestPromotion;
  }

  /// Xóa một khuyến mãi (Soft delete bằng cách đặt status = inactive)
  /// Không xóa vật lý để giữ lại dữ liệu lịch sử
  ///
  /// [promotionId] - ID của khuyến mãi cần xóa (bắt buộc)
  ///
  /// Throws: Exception nếu có lỗi trong quá trình xóa
  Future<void> deletePromotion(String promotionId) async {
    try {
      if (promotionId.trim().isEmpty) {
        throw Exception('Promotion ID không được để trống');
      }

      developer.log(
        'Bắt đầu xóa mềm khuyến mãi: $promotionId',
        name: 'PromotionRepository',
      );

      // Soft delete bằng cách đặt status = inactive
      await updatePromotionStatus(promotionId, PromotionStatus.inactive);

      developer.log(
        'Xóa mềm thành công khuyến mãi: $promotionId',
        name: 'PromotionRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa mềm khuyến mãi $promotionId: $e',
        name: 'PromotionRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra khuyến mãi có đang được áp dụng không
  /// Hữu ích trước khi xóa để tránh conflict với Applied_Promotion
  ///
  /// [promotionId] - ID của khuyến mãi cần kiểm tra (bắt buộc)
  ///
  /// Returns: bool - true nếu đang được áp dụng
  Future<bool> isPromotionInUse(String promotionId) async {
    try {
      if (promotionId.trim().isEmpty) {
        developer.log(
          'Promotion ID không được để trống',
          name: 'PromotionRepository',
        );
        return false;
      }

      developer.log(
        'Kiểm tra khuyến mãi $promotionId có đang được sử dụng',
        name: 'PromotionRepository',
      );

      // Kiểm tra trong Applied_Promotion collection
      final appliedPromotionsSnapshot = await _firestore
          .collection(AppConstants.collectionAppliedPromotion)
          .where('promotion_id', isEqualTo: promotionId)
          .limit(1)
          .get();

      final isInUse = appliedPromotionsSnapshot.docs.isNotEmpty;

      developer.log(
        'Khuyến mãi $promotionId ${isInUse ? 'đang' : 'không'} được sử dụng',
        name: 'PromotionRepository',
      );

      return isInUse;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra khuyến mãi $promotionId: $e',
        name: 'PromotionRepository',
      );
      return false;
    }
  }
}
