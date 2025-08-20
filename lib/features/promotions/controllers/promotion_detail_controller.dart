import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../data/models/promotion_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/repositories/promotion_repository.dart';
import '../../../data/repositories/applied_promotion_repository.dart';
import '../../../data/repositories/tour_repository.dart';

/// Controller quản lý màn hình chi tiết khuyến mãi
///
/// **Chức năng chính:**
/// - Load thông tin chi tiết promotion
/// - Load danh sách tour được áp dụng khuyến mãi
/// - Navigation đến chi tiết tour
class PromotionDetailController extends GetxController {
  // Dependencies
  late final PromotionRepository _promotionRepository;
  late final AppliedPromotionRepository _appliedPromotionRepository;
  late final TourRepository _tourRepository;

  // State
  final RxBool isLoading = false.obs;
  final Rxn<Promotion> promotion = Rxn<Promotion>();
  final RxList<Tour> applicableTours = <Tour>[].obs;
  final RxString errorMessage = ''.obs;

  // Promotion ID từ arguments
  String? promotionId;

  @override
  void onInit() {
    super.onInit();
    _initializeRepositories();
    _loadPromotionData();
  }

  /// Khởi tạo các repository với dependency injection
  void _initializeRepositories() {
    // Sử dụng dependencies đã được inject trong main.dart
    _promotionRepository = Get.find<PromotionRepository>();
    _appliedPromotionRepository = Get.find<AppliedPromotionRepository>();
    _tourRepository = Get.find<TourRepository>();

    developer.log(
      'Khởi tạo thành công các repositories',
      name: 'PromotionDetailController',
    );
  }

  /// Load dữ liệu promotion và các tour liên quan
  Future<void> _loadPromotionData() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Lấy promotionId từ arguments
      promotionId = Get.arguments as String?;

      developer.log(
        'Arguments nhận được: ${Get.arguments} (type: ${Get.arguments.runtimeType})',
        name: 'PromotionDetailController',
      );

      if (promotionId == null || promotionId!.isEmpty) {
        throw Exception('Không tìm thấy mã khuyến mãi');
      }

      developer.log(
        'Bắt đầu load chi tiết khuyến mãi: $promotionId',
        name: 'PromotionDetailController',
      );

      // Sử dụng Future.wait để load song song
      final results = await Future.wait([
        _promotionRepository.getPromotionById(promotionId!),
        _appliedPromotionRepository.getTourIdsForPromotion(promotionId!),
      ]);

      // Parse kết quả
      final loadedPromotion = results[0] as Promotion?;
      final tourIds = results[1] as List<String>;

      if (loadedPromotion == null) {
        throw Exception('Không tìm thấy thông tin khuyến mãi');
      }

      promotion.value = loadedPromotion;

      developer.log(
        'Load thành công promotion và ${tourIds.length} tour IDs',
        name: 'PromotionDetailController',
      );

      // Load chi tiết các tour nếu có
      if (tourIds.isNotEmpty) {
        await _loadTours(tourIds);
      }

      isLoading.value = false;
    } catch (e) {
      developer.log(
        'Lỗi load chi tiết khuyến mãi: $e',
        name: 'PromotionDetailController',
      );
      errorMessage.value = e.toString();
      isLoading.value = false;
    }
  }

  /// Load thông tin chi tiết các tour
  Future<void> _loadTours(List<String> tourIds) async {
    try {
      developer.log(
        'Bắt đầu load ${tourIds.length} tours',
        name: 'PromotionDetailController',
      );

      // Load từng tour theo ID
      final List<Tour> tours = [];

      // Chia thành batches để tối ưu performance
      const batchSize = 10;
      for (int i = 0; i < tourIds.length; i += batchSize) {
        final end =
            (i + batchSize > tourIds.length) ? tourIds.length : i + batchSize;
        final batch = tourIds.sublist(i, end);

        // Load batch song song
        final batchResults = await Future.wait(
            batch.map((id) => _tourRepository.getTourById(id)));

        // Add non-null tours to list
        for (final tour in batchResults) {
          if (tour != null) {
            tours.add(tour);
          }
        }
      }

      applicableTours.value = tours;

      developer.log(
        'Load thành công ${tours.length}/${tourIds.length} tours',
        name: 'PromotionDetailController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load danh sách tour: $e',
        name: 'PromotionDetailController',
      );
      // Không throw error vì promotion detail vẫn có thể hiển thị
    }
  }

  /// Navigate đến màn hình chi tiết tour
  void navigateToTourDetail(Tour tour) {
    developer.log(
      'Navigate đến chi tiết tour: ${tour.tourId}',
      name: 'PromotionDetailController',
    );

    Get.toNamed(
      '/tour/detail',
      arguments: tour.tourId,
    );
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    developer.log(
      'Refresh chi tiết khuyến mãi',
      name: 'PromotionDetailController',
    );

    await _loadPromotionData();
  }

  /// Format hiển thị giá trị giảm giá
  String getDiscountDisplay() {
    if (promotion.value == null) return '';

    return promotion.value!.displayDescription;
  }

  /// Format hiển thị thời gian hiệu lực
  String getValidityPeriod() {
    if (promotion.value == null) return '';

    final start = promotion.value!.promotionStartDate;
    final end = promotion.value!.promotionEndDate;

    final startStr = '${start.day}/${start.month}/${start.year}';
    final endStr = '${end.day}/${end.month}/${end.year}';

    return '$startStr - $endStr';
  }
}
