import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'dart:developer' as developer;
import '../../../data/models/promotion_model.dart';
import '../../../data/repositories/promotion_repository.dart';
import '../../../data/repositories/applied_promotion_repository.dart';

/// DTO class để kết hợp promotion với số lượng tour được áp dụng
class PromotionWithTourCount {
  final Promotion promotion;
  final int tourCount;

  PromotionWithTourCount({
    required this.promotion,
    required this.tourCount,
  });
}

/// Controller quản lý màn hình danh sách khuyến mãi
///
/// **Chức năng chính:**
/// - Load và hiển thị danh sách promotion đang active
/// - Real-time update qua Stream
/// - Navigation đến chi tiết promotion
/// - Tích hợp số lượng tour được áp dụng cho mỗi promotion
class PromotionsController extends GetxController {
  // Dependencies
  late final PromotionRepository _promotionRepository;
  late final AppliedPromotionRepository _appliedPromotionRepository;

  // State
  final RxBool isLoading = false.obs;
  final RxList<PromotionWithTourCount> activePromotions = <PromotionWithTourCount>[].obs;
  final RxString errorMessage = ''.obs;

  // Stream subscription
  StreamSubscription<List<Promotion>>? _promotionsSubscription;

  @override
  void onInit() {
    super.onInit();
    _initializeRepository();
    _loadActivePromotions();
  }

  /// Khởi tạo repository với dependency injection
  void _initializeRepository() {
    _promotionRepository = PromotionRepository(
      firestore: FirebaseFirestore.instance,
      idGenerator: Get.find(),
    );
    _appliedPromotionRepository = AppliedPromotionRepository(
      firestore: FirebaseFirestore.instance,
    );
  }

  /// Load danh sách khuyến mãi đang active qua Stream
  void _loadActivePromotions() {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      developer.log(
        'Bắt đầu load danh sách khuyến mãi active',
        name: 'PromotionsController',
      );

      // Subscribe to real-time stream
      _promotionsSubscription =
          _promotionRepository.getActivePromotions().listen(
        (promotions) async {
          // Kết hợp promotion với tour count SONG SONG (tối ưu performance)
          developer.log(
            'Bắt đầu load tour counts cho ${promotions.length} promotions song song',
            name: 'PromotionsController',
          );
          
          try {
            // Tạo futures cho tất cả tour count queries
            final tourCountFutures = promotions.map((promotion) => 
              _appliedPromotionRepository.countToursUsingPromotion(promotion.promotionId)
            ).toList();
            
            // Chờ tất cả queries hoàn thành song song
            final tourCounts = await Future.wait(tourCountFutures);
            
            // Kết hợp kết quả
            final List<PromotionWithTourCount> promotionsWithCount = [];
            for (int i = 0; i < promotions.length; i++) {
              promotionsWithCount.add(PromotionWithTourCount(
                promotion: promotions[i],
                tourCount: tourCounts[i],
              ));
            }
            
            activePromotions.value = promotionsWithCount;
            
            developer.log(
              'Load thành công ${promotions.length} khuyến mãi active với tour counts song song',
              name: 'PromotionsController',
            );
          } catch (e) {
            developer.log(
              'Lỗi khi load tour counts song song: $e',
              name: 'PromotionsController',
            );
            // Fallback: set empty tour counts
            final promotionsWithCount = promotions.map((promotion) => 
              PromotionWithTourCount(promotion: promotion, tourCount: 0)
            ).toList();
            activePromotions.value = promotionsWithCount;
          }
          
          isLoading.value = false;
        },
        onError: (error) {
          developer.log(
            'Lỗi load khuyến mãi: $error',
            name: 'PromotionsController',
          );
          errorMessage.value = 'Không thể tải danh sách khuyến mãi';
          isLoading.value = false;
        },
      );
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream khuyến mãi: $e',
        name: 'PromotionsController',
      );
      errorMessage.value = 'Đã xảy ra lỗi khi tải dữ liệu';
      isLoading.value = false;
    }
  }

  /// Navigate đến màn hình chi tiết promotion
  void navigateToPromotionDetail(Promotion promotion) {
    developer.log(
      'Navigate đến chi tiết khuyến mãi: ${promotion.promotionId}',
      name: 'PromotionsController',
    );

    Get.toNamed(
      '/promotion-detail',
      arguments: promotion.promotionId,
    );
  }

  /// Refresh danh sách khuyến mãi
  Future<void> refreshPromotions() async {
    developer.log(
      'Refresh danh sách khuyến mãi',
      name: 'PromotionsController',
    );

    // Stream sẽ tự động update, chỉ cần reset error nếu có
    errorMessage.value = '';
  }

  /// Format hiển thị thời gian còn lại của khuyến mãi
  String getTimeRemaining(DateTime endDate) {
    final now = DateTime.now();
    final difference = endDate.difference(now);

    if (difference.isNegative) {
      return 'Đã kết thúc';
    }

    if (difference.inDays > 0) {
      return 'Còn ${difference.inDays} ngày';
    } else if (difference.inHours > 0) {
      return 'Còn ${difference.inHours} giờ';
    } else {
      return 'Còn ${difference.inMinutes} phút';
    }
  }

  /// Alias method for consistency with enhancement prompts
  String formatTimeRemaining(DateTime endDate) {
    return getTimeRemaining(endDate);
  }

  @override
  void onClose() {
    _promotionsSubscription?.cancel();
    super.onClose();
  }
}
