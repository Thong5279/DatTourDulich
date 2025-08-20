import 'dart:developer' as developer;
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/province_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';

/// Enum định nghĩa các loại danh sách tour
enum TourListType {
  byProvince, // Tour theo tỉnh
  featured, // Tour nổi bật
  bestSeller, // Tour bán chạy nhất
  newest // Tour mới nhất
}

/// Controller quản lý màn hình danh sách tour
///
/// **Chức năng chính:**
/// - Hiển thị danh sách tour theo nhiều tiêu chí khác nhau
/// - Hỗ trợ 4 loại danh sách: theo tỉnh, nổi bật, bán chạy, mới nhất
/// - Xử lý loading, refresh và navigation
///
/// **Design Pattern:**
/// - Single controller cho nhiều loại danh sách (DRY principle)
/// - Dynamic title và fetch logic dựa trên type
class TourListController extends GetxController {
  // Dependencies
  late final TourRepository _tourRepository;
  late final ProvinceRepository _provinceRepository;

  // State management
  final tours = <Tour>[].obs;
  final isLoading = true.obs;

  // Configuration từ arguments
  late TourListType type;
  dynamic data; // Province object cho type byProvince, null cho các type khác

  // Province caching để tránh multiple API calls
  final _provinceCache = <String, String>{}.obs; // provinceId -> provinceName

  // Getters
  String get title => _getTitle();
  int get tourCount => tours.length;

  @override
  void onInit() {
    super.onInit();
    developer.log('TourListController: Bắt đầu khởi tạo',
        name: 'TourListController');

    // Resolve dependencies
    _tourRepository = Get.find<TourRepository>();
    _provinceRepository = Get.find<ProvinceRepository>();

    // Lấy arguments
    final arguments = Get.arguments;
    if (arguments != null && arguments is Map) {
      type = arguments['type'] ?? TourListType.newest;
      data = arguments['data'];

      developer.log('Nhận arguments - Type: $type, Data: $data',
          name: 'TourListController');
    } else {
      // Default nếu không có arguments
      type = TourListType.newest;
      developer.log('Không có arguments, sử dụng type mặc định: $type',
          name: 'TourListController');
    }

    // Fetch tours
    fetchTours();
  }

  /// Lấy title động dựa trên type
  String _getTitle() {
    switch (type) {
      case TourListType.byProvince:
        if (data != null && data is Province) {
          final province = data as Province;
          return 'Tour đến ${province.provinceName}';
        }
        return 'Danh sách tour';

      case TourListType.featured:
        return 'Tour Nổi Bật';

      case TourListType.bestSeller:
        return 'Tour Bán Chạy Nhất';

      case TourListType.newest:
        return 'Tour Mới Nhất';
    }
  }

  /// Fetch tours dựa trên type
  Future<void> fetchTours() async {
    try {
      isLoading.value = true;
      developer.log('Bắt đầu fetch tours cho type: $type',
          name: 'TourListController');

      List<Tour> fetchedTours = [];

      switch (type) {
        case TourListType.byProvince:
          if (data != null && data is Province) {
            final province = data as Province;
            developer.log('Fetch tours cho tỉnh: ${province.provinceName}',
                name: 'TourListController');
            fetchedTours =
                await _tourRepository.getToursByProvince(province.provinceId);
          }
          break;

        case TourListType.featured:
          developer.log('Fetch featured tours', name: 'TourListController');
          // getFeaturedTours có tham số khác, cần pass đúng format
          fetchedTours = await _tourRepository.getFeaturedTours(
            limit: 20,
            hideNearStartDateTrips: false,
          );
          break;

        case TourListType.bestSeller:
          developer.log('Fetch best seller tours', name: 'TourListController');
          fetchedTours = await _tourRepository.getBestSellerTours(limit: 20);
          break;

        case TourListType.newest:
          developer.log('Fetch newest tours', name: 'TourListController');
          fetchedTours = await _tourRepository.getNewestTours(limit: 20);
          break;
      }

      tours.value = fetchedTours;
      developer.log('Đã fetch được ${fetchedTours.length} tours',
          name: 'TourListController');

      // Pre-load tất cả province names để tránh loading riêng lẻ
      await _preloadProvinceNames(fetchedTours);
    } catch (e) {
      developer.log('Lỗi fetch tours: $e', name: 'TourListController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải danh sách tour. Vui lòng thử lại.',
      );
      tours.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  /// Refresh danh sách tour
  Future<void> refreshTours() async {
    developer.log('Refresh tours', name: 'TourListController');
    await fetchTours();
  }

  /// Pre-load tất cả province names để hiển thị đồng bộ
  Future<void> _preloadProvinceNames(List<Tour> tours) async {
    try {
      developer.log('Bắt đầu pre-load province names', name: 'TourListController');
      
      // Lấy danh sách unique province IDs
      final provinceIds = tours
          .map((tour) => tour.arrivalProvinceId)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      // Batch load tất cả provinces cùng lúc
      final futures = provinceIds.map((provinceId) async {
        try {
          final province = await _provinceRepository.getProvinceById(provinceId);
          if (province != null) {
            _provinceCache[provinceId] = province.provinceName;
          }
        } catch (e) {
          developer.log('Lỗi load province $provinceId: $e', name: 'TourListController');
        }
      });

      await Future.wait(futures);
      developer.log('Đã pre-load ${_provinceCache.length} provinces', name: 'TourListController');
    } catch (e) {
      developer.log('Lỗi pre-load province names: $e', name: 'TourListController');
    }
  }

  /// Lấy tên tỉnh từ cache (synchronous)
  String getProvinceName(String provinceId) {
    return _provinceCache[provinceId] ?? '';
  }

  /// Xử lý khi người dùng nhấn vào tour
  void onTourTap(Tour tour) {
    developer.log('Người dùng nhấn vào tour: ${tour.tourName}',
        name: 'TourListController');
    Get.toNamed(AppRoutes.TOUR_DETAIL, arguments: tour);
  }

  /// Sort tours theo tiêu chí
  void sortTours(String criteria) {
    developer.log('Sort tours theo: $criteria', name: 'TourListController');

    switch (criteria) {
      case 'price_asc':
        tours.sort((a, b) => a.tourPrice.compareTo(b.tourPrice));
        break;
      case 'price_desc':
        tours.sort((a, b) => b.tourPrice.compareTo(a.tourPrice));
        break;
      case 'rating':
        tours.sort((a, b) => b.tourRatingAvg.compareTo(a.tourRatingAvg));
        break;
      case 'newest':
        tours.sort((a, b) => b.tourCreatedAt.compareTo(a.tourCreatedAt));
        break;
      case 'popular':
        tours.sort((a, b) => b.bookingCount.compareTo(a.bookingCount));
        break;
    }
  }
}
