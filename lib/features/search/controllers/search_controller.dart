import 'dart:developer' as developer;
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/province_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';

/// Controller cho tính năng tìm kiếm tour
/// Quản lý logic tìm kiếm và state cho SearchResultsScreen
class SearchController extends GetxController {
  final TourRepository _tourRepository;
  final ProvinceRepository _provinceRepository;

  SearchController({
    required TourRepository tourRepository,
    required ProvinceRepository provinceRepository,
  })  : _tourRepository = tourRepository,
        _provinceRepository = provinceRepository;

  // State management
  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;
  final Rx<List<Tour>> searchResults = Rx<List<Tour>>([]);

  // Track search operations để tránh multiple concurrent searches
  bool _isSearching = false;

  // Cache cho province names
  final Map<String, String> _provinceNameCache = {};

  // Cache cho data search để cải thiện performance
  List<Tour>? _cachedAllTours;
  Map<String, String>? _cachedProvinceMap;
  DateTime? _cacheTimestamp;
  static const Duration _cacheValidDuration =
      Duration(minutes: 5); // Cache 5 phút

  @override
  void onInit() {
    super.onInit();

    // Reset state khi controller được tạo
    _resetState();
  }

  @override
  void onReady() {
    super.onReady();

    // Lấy từ khóa tìm kiếm từ arguments
    final String? query = Get.arguments as String?;
    if (query != null && query.isNotEmpty) {
      searchQuery.value = query;
      performSearch(query);
    } else {
      // Nếu không có từ khóa, set loading = false
      isLoading.value = false;
    }
  }

  /// Reset toàn bộ state của controller
  void _resetState() {
    isLoading.value = true;
    searchQuery.value = '';
    searchResults.value = [];
    _isSearching = false;
    _provinceNameCache.clear(); // Clear cache khi reset
    // Không clear search cache ở đây để tái sử dụng giữa các lần search
  }

  /// Kiểm tra cache có hợp lệ không
  bool get _isCacheValid {
    if (_cachedAllTours == null ||
        _cachedProvinceMap == null ||
        _cacheTimestamp == null) {
      return false;
    }
    return DateTime.now().difference(_cacheTimestamp!) < _cacheValidDuration;
  }

  /// Load và cache dữ liệu cơ bản
  Future<void> _loadAndCacheData() async {
    if (_isCacheValid) {
      developer.log('Sử dụng cache data hiện có', name: 'SearchController');
      return;
    }

    developer.log('Cache hết hạn, đang tải lại data...',
        name: 'SearchController');

    // Load tours và provinces song song để tăng tốc độ
    final results = await Future.wait([
      _tourRepository.getAllActiveTours(),
      _provinceRepository.getAllProvinces(),
    ]);

    final allTours = results[0] as List<Tour>;
    final allProvinces = results[1] as List<Province>;

    // Tạo Map tra cứu tên tỉnh
    final Map<String, String> provinceNameMap = {};
    for (final province in allProvinces) {
      provinceNameMap[province.provinceId] = province.provinceName;
    }

    // Cache data
    _cachedAllTours = allTours;
    _cachedProvinceMap = provinceNameMap;
    _cacheTimestamp = DateTime.now();

    developer.log(
      'Đã cache ${allTours.length} tours và ${allProvinces.length} provinces',
      name: 'SearchController',
    );
  }

  /// Thực hiện tìm kiếm tour với từ khóa (Client-side search)
  Future<void> performSearch(String query) async {
    // Ngăn multiple concurrent searches
    if (_isSearching) {
      developer.log('Search đang thực hiện, bỏ qua request mới',
          name: 'SearchController');
      return;
    }

    try {
      _isSearching = true;

      developer.log(
        'Bắt đầu tìm kiếm client-side với từ khóa: $query',
        name: 'SearchController',
      );

      // Reset state trước khi tìm kiếm mới
      isLoading.value = true;
      searchQuery.value = query;
      searchResults.value = []; // Clear kết quả cũ ngay lập tức

      // Nếu query rỗng, không tìm kiếm
      final trimmedQuery = query.trim();
      if (trimmedQuery.isEmpty) {
        searchResults.value = [];
        isLoading.value = false;
        return;
      }

      // Load và cache data cơ bản
      await _loadAndCacheData().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw Exception('Timeout: Lấy dữ liệu quá lâu');
        },
      );

      // Sử dụng cached data
      final allTours = _cachedAllTours!;
      final provinceNameMap = _cachedProvinceMap!;

      // BƯỚC 3: Lọc tours theo từ khóa
      developer.log('Đang lọc ${allTours.length} tours...',
          name: 'SearchController');
      final searchLower = trimmedQuery.toLowerCase();
      final List<Tour> matchedTours = [];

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
          final provinceName = provinceNameMap[tour.arrivalProvinceId];
          if (provinceName != null &&
              provinceName.toLowerCase().contains(searchLower)) {
            isMatched = true;
          }
        }

        // Thêm vào kết quả nếu khớp
        if (isMatched) {
          matchedTours.add(tour);
        }
      }

      // BƯỚC 4: Cập nhật kết quả
      searchResults.value = matchedTours;

      developer.log(
        'Tìm thấy ${matchedTours.length} kết quả cho từ khóa: "$query" trong ${allTours.length} tours',
        name: 'SearchController',
      );
    } catch (e) {
      developer.log(
        'Lỗi khi tìm kiếm tour: $e',
        name: 'SearchController',
      );

      Get.snackbar(
        'Lỗi',
        'Không thể tìm kiếm tour. Vui lòng thử lại.',
        snackPosition: SnackPosition.BOTTOM,
      );

      // Clear results on error
      searchResults.value = [];
    } finally {
      isLoading.value = false;
      _isSearching = false;
    }
  }

  /// Refresh kết quả tìm kiếm và clear cache
  Future<void> refreshSearch() async {
    // Clear cache để load dữ liệu mới
    _clearCache();

    if (searchQuery.value.isNotEmpty) {
      await performSearch(searchQuery.value);
    }
  }

  /// Clear cache data
  void _clearCache() {
    _cachedAllTours = null;
    _cachedProvinceMap = null;
    _cacheTimestamp = null;
    developer.log('Đã clear search cache', name: 'SearchController');
  }

  /// Clear kết quả tìm kiếm
  void clearSearch() {
    searchQuery.value = '';
    searchResults.value = [];
  }

  /// Lấy tên tỉnh với cơ chế cache (tương tự HomeController)
  Future<String> getProvinceName(String provinceId) async {
    try {
      // Validate input
      if (provinceId.trim().isEmpty) {
        return '';
      }

      final trimmedId = provinceId.trim();

      // Kiểm tra cache trước
      if (_provinceNameCache.containsKey(trimmedId)) {
        developer.log('Cache hit for province: $trimmedId',
            name: 'SearchController');
        return _provinceNameCache[trimmedId]!;
      }

      // Nếu chưa có trong cache, gọi repository
      developer.log('Cache miss, fetching province: $trimmedId',
          name: 'SearchController');
      final province = await _provinceRepository.getProvinceById(trimmedId);

      if (province != null) {
        // Lưu vào cache
        _provinceNameCache[trimmedId] = province.provinceName;
        developer.log(
            'Cached province name: $trimmedId -> ${province.provinceName}',
            name: 'SearchController');
        return province.provinceName;
      } else {
        // Không tìm thấy, lưu cache với giá trị trống để tránh gọi lại
        _provinceNameCache[trimmedId] = '';
        developer.log('Province not found: $trimmedId',
            name: 'SearchController');
        return '';
      }
    } catch (e) {
      developer.log('Error getting province name for $provinceId: $e',
          name: 'SearchController');
      return '';
    }
  }

  @override
  void onClose() {
    // Cleanup khi controller bị hủy
    _isSearching = false;
    clearSearch();
    super.onClose();
  }
}
