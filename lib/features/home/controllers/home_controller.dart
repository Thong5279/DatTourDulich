import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:avatar_glow/avatar_glow.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/province_model.dart';
import 'package:dat_tour_du_lich/data/models/base/base_user_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import '../../main/main_controller.dart';
import 'tour_list_controller.dart'; // Import TourListType enum

/// Controller quản lý Home Screen - trang chủ ứng dụng
///
/// **Chức năng chính:**
/// - Stream-based realtime updates cho tour data
/// - Hiển thị tỉnh đến phổ biến  
/// - Xử lý tìm kiếm và voice search
/// - Quản lý Bottom Navigation Bar
///
/// **Kiến trúc:**
/// - Sử dụng Stream thay vì Future cho realtime updates
/// - Performance optimized với getProvincesByIds
/// - Clean resource management với proper disposal
class HomeController extends GetxController {
  // Dependencies - Sẽ được init trong onInit với error handling
  late TourRepository _tourRepository;
  late ProvinceRepository _provinceRepository;
  late MainController _mainController;

  /// Constructor mặc định - dependencies được resolve tự động
  HomeController();

  // Quản lý state
  final RxBool isLoading = true.obs;
  final RxList<Tour> bestSellerTours = RxList<Tour>();
  final RxList<Tour> featuredTours = RxList<Tour>();
  final RxList<Tour> newestTours = RxList<Tour>();
  final RxList<Province> popularProvinces = RxList<Province>();

  // Stream subscriptions cho realtime updates
  StreamSubscription<List<Tour>>? _featuredToursSubscription;
  StreamSubscription<List<Tour>>? _bestSellerSubscription;
  StreamSubscription<List<Tour>>? _newestToursSubscription;

  // State cho tìm kiếm giọng nói
  final SpeechToText speechToText = SpeechToText();
  final RxBool isListening = false.obs;
  final RxString recognizedText = ''.obs;
  late TextEditingController searchController;

  // State cho Bottom Navigation Bar
  final RxInt currentBottomNavIndex = 0.obs;

  // State cho CarouselSlider ("Tour Nổi Bật")
  final RxInt featuredTourCarouselIndex = 0.obs;

  // Cache cho tên tỉnh để tránh gọi Firebase mỗi lần
  final RxMap<String, String> _provinceNameCache = <String, String>{}.obs;

  // === CONVENIENCE GETTERS ===

  /// Trạng thái đăng nhập từ MainController
  bool get isLoggedIn => _mainController.isLoggedIn.value;

  /// Thông tin người dùng hiện tại từ MainController
  BaseUserModel? get currentUser => _mainController.currentUser.value;

  @override
  void onInit() {
    super.onInit();
    print('>>> HomeController: onInit() được gọi!');
    developer.log('HomeController: Bắt đầu khởi tạo...',
        name: 'HomeController');

    try {
      // Init dependencies với error handling
      print('>>> HomeController: Khởi tạo dependencies...');
      _tourRepository = Get.find<TourRepository>();
      _provinceRepository = Get.find<ProvinceRepository>();
      _mainController = Get.find<MainController>();
      print('>>> HomeController: Dependencies OK!');
      
      searchController = TextEditingController();

      print('>>> HomeController: Bắt đầu tải dữ liệu...');
      developer.log('HomeController: Bắt đầu setup streams...',
          name: 'HomeController');
      
      // Bắt đầu listen các Stream cho realtime updates
      _setupRealtimeStreams();
      
      // Load popular provinces (không cần realtime)
      _loadPopularProvinces().catchError((error) {
        print('>>> HomeController: Lỗi tải provinces: $error');
        developer.log('HomeController: Lỗi tải provinces: $error',
            name: 'HomeController');
      }).whenComplete(() {
        // Đảm bảo isLoading = false khi hoàn thành
        isLoading.value = false;
      });

      print('>>> HomeController: Bắt đầu khởi tạo speech...');
      developer.log('HomeController: Bắt đầu khởi tạo speech...',
          name: 'HomeController');
      _initSpeech().catchError((error) {
        print('>>> HomeController: Lỗi khởi tạo speech: $error');
        developer.log('HomeController: Lỗi khởi tạo speech: $error',
            name: 'HomeController');
      });

      developer.log('HomeController: Khởi tạo hoàn tất!',
          name: 'HomeController');
    } catch (e) {
      developer.log('HomeController: Lỗi khởi tạo: $e', name: 'HomeController');
      // Đảm bảo isLoading = false để UI không bị treo
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    
    // Hủy các stream subscriptions
    _featuredToursSubscription?.cancel();
    _bestSellerSubscription?.cancel();
    _newestToursSubscription?.cancel();
    
    super.onClose();
  }

  /// Thiết lập các stream listeners cho realtime updates
  void _setupRealtimeStreams() {
    try {
      developer.log('Thiết lập realtime streams...', name: 'HomeController');

      // Stream cho featured tours
      _featuredToursSubscription = _tourRepository
          .watchFeaturedTours(limit: 5)
          .listen(
            (tours) {
              developer.log('Cập nhật featured tours: ${tours.length} items', name: 'HomeController');
              featuredTours.assignAll(tours);
            },
            onError: (error) {
              developer.log('Lỗi stream featured tours: $error', name: 'HomeController');
              featuredTours.clear();
            },
          );

      // Stream cho best seller tours
      _bestSellerSubscription = _tourRepository
          .watchBestSellerTours(limit: 5)
          .listen(
            (tours) {
              developer.log('Cập nhật best seller tours: ${tours.length} items', name: 'HomeController');
              bestSellerTours.assignAll(tours);
            },
            onError: (error) {
              developer.log('Lỗi stream best seller tours: $error', name: 'HomeController');
              bestSellerTours.clear();
            },
          );

      // Stream cho newest tours
      _newestToursSubscription = _tourRepository
          .watchNewestTours(limit: 5)
          .listen(
            (tours) {
              developer.log('Cập nhật newest tours: ${tours.length} items', name: 'HomeController');
              newestTours.assignAll(tours);
            },
            onError: (error) {
              developer.log('Lỗi stream newest tours: $error', name: 'HomeController');
              newestTours.clear();
            },
          );

      developer.log('Hoàn thành thiết lập realtime streams', name: 'HomeController');
    } catch (e) {
      developer.log('Lỗi thiết lập streams: $e', name: 'HomeController');
      // Clear các danh sách nếu có lỗi
      featuredTours.clear();
      bestSellerTours.clear();
      newestTours.clear();
    }
  }

  // Tải danh sách tỉnh đến phổ biến (sử dụng getProvincesByIds để giải quyết N+1 query)
  Future<void> _loadPopularProvinces() async {
    try {
      developer.log('Bắt đầu tải popular provinces...', name: 'HomeController');

      // Lấy tất cả tour active để tính toán provinces (không cần images)
      final allTours = await _tourRepository.getAllActiveToursRaw();

      if (allTours.isEmpty) {
        developer.log('Không có tour nào để tính provinces',
            name: 'HomeController');
        popularProvinces.clear();
        return;
      }

      // Đếm số lần xuất hiện của mỗi province
      final Map<String, int> provinceCount = {};

      for (final tour in allTours) {
        final provinceId = tour.arrivalProvinceId;
        if (provinceId.isNotEmpty) {
          provinceCount[provinceId] = (provinceCount[provinceId] ?? 0) + 1;
        }
      }

      if (provinceCount.isEmpty) {
        developer.log('Không có province nào có tour', name: 'HomeController');
        popularProvinces.clear();
        return;
      }

      // Sắp xếp theo số lần xuất hiện giảm dần
      final sortedProvinceIds = provinceCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // Lấy top 4 province phổ biến nhất
      final topProvinceIds =
          sortedProvinceIds.take(4).map((entry) => entry.key).toList();

      // Sử dụng getProvincesByIds để lấy tất cả provinces trong 1 lần gọi (giải quyết N+1 query)
      final provinces = await _provinceRepository.getProvincesByIds(topProvinceIds);

      popularProvinces.assignAll(provinces);

      developer.log('Đã tải ${popularProvinces.length} tỉnh phổ biến',
          name: 'HomeController');
    } catch (e) {
      developer.log('Lỗi tải tỉnh phổ biến: $e', name: 'HomeController');
      popularProvinces.clear();
    }
  }

  // Hàm refresh data (cho pull-to-refresh)
  Future<void> refreshData() async {
    try {
      developer.log('Bắt đầu refresh data...', name: 'HomeController');
      
      // Làm mới popular provinces (streams tự động cập nhật)
      await _loadPopularProvinces();
      
      developer.log('Hoàn thành refresh data', name: 'HomeController');
    } catch (e) {
      developer.log('Lỗi refresh data: $e', name: 'HomeController');
      if (Get.context != null) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Không thể làm mới dữ liệu. Vui lòng thử lại.',
        );
      }
    }
  }

  // Xử lý Bottom Navigation Bar
  void changeBottomNav(int index) {
    currentBottomNavIndex.value = index;
    developer.log('Bottom nav changed to: $index', name: 'HomeController');

    // Xử lý navigation dựa vào index
    switch (index) {
      case 0:
        // Home - Đã ở trang chủ rồi, không cần làm gì
        break;
      case 1:
        // Khuyến mãi - Navigate to promotions page
        Get.toNamed('/promotions')?.then((_) {
          // Reset về tab Home khi quay lại
          currentBottomNavIndex.value = 0;
        });
        break;
      case 2:
        // Lịch sử - Kiểm tra đăng nhập trước
        if (isLoggedIn) {
          Get.toNamed(AppRoutes.BOOKING_HISTORY)?.then((_) {
            // Reset về tab Home khi quay lại
            currentBottomNavIndex.value = 0;
          });
        } else {
          // Chưa đăng nhập -> chuyển đến màn hình đăng nhập
          developer.log(
              'Người dùng chưa đăng nhập, chuyển đến màn hình đăng nhập',
              name: 'HomeController');
          // Lưu route cần redirect sau login, dùng offAndToNamed để thay thế HomeScreen
          Get.offAndToNamed(AppRoutes.LOGIN, 
              arguments: {'redirectRoute': AppRoutes.BOOKING_HISTORY});
          // Reset lại về tab Home
          currentBottomNavIndex.value = 0;
        }
        break;
      case 3:
        // Tài khoản - Kiểm tra đăng nhập trước
        if (isLoggedIn) {
          Get.toNamed('/profile')?.then((_) {
            // Reset về tab Home khi quay lại
            currentBottomNavIndex.value = 0;
          });
        } else {
          // Chưa đăng nhập -> chuyển đến màn hình đăng nhập với redirect route
          developer.log(
              'Người dùng chưa đăng nhập, chuyển đến màn hình đăng nhập với redirect đến Tài khoản',
              name: 'HomeController');
          Get.offAndToNamed(AppRoutes.LOGIN,
              arguments: {'redirectRoute': '/profile'});
          // Reset lại về tab Home
          currentBottomNavIndex.value = 0;
        }
        break;
    }
  }

  // Xử lý Featured Tour Carousel Slider
  void onFeaturedTourCarouselChanged(int index, dynamic reason) {
    featuredTourCarouselIndex.value = index;
    developer.log('Featured tour carousel changed to index: $index',
        name: 'HomeController');
  }

  // Navigation handlers cho "Xem tất cả" các tour sections
  void onSeeAllFeaturedTours() {
    developer.log('Điều hướng đến danh sách tour nổi bật', name: 'HomeController');
    Get.toNamed(AppRoutes.TOUR_LIST_SCREEN, arguments: {
      'type': TourListType.featured,
      'data': null
    });
  }

  void onSeeAllBestSellerTours() {
    developer.log('Điều hướng đến danh sách tour bán chạy', name: 'HomeController');
    Get.toNamed(AppRoutes.TOUR_LIST_SCREEN, arguments: {
      'type': TourListType.bestSeller,
      'data': null
    });
  }

  void onSeeAllNewestTours() {
    developer.log('Điều hướng đến danh sách tour mới nhất', name: 'HomeController');
    Get.toNamed(AppRoutes.TOUR_LIST_SCREEN, arguments: {
      'type': TourListType.newest,
      'data': null
    });
  }

  void onSeeAllProvinces() {
    developer.log('🚀 Bắt đầu điều hướng đến danh sách tỉnh thành', name: 'HomeController');
    
    try {
      developer.log('Route: ${AppRoutes.PROVINCE_LIST_SCREEN}', name: 'HomeController');
      final result = Get.toNamed(AppRoutes.PROVINCE_LIST_SCREEN);
      developer.log('📍 Get.toNamed() result: $result', name: 'HomeController');
    } catch (e) {
      developer.log('❌ Lỗi navigation: $e', name: 'HomeController');
    }
  }

  // Lấy tên tỉnh với cơ chế cache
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
            name: 'HomeController');
        return _provinceNameCache[trimmedId]!;
      }

      // Nếu chưa có trong cache, gọi repository
      developer.log('Cache miss, fetching province: $trimmedId',
          name: 'HomeController');
      final province = await _provinceRepository.getProvinceById(trimmedId);

      if (province != null) {
        // Lưu vào cache
        _provinceNameCache[trimmedId] = province.provinceName;
        developer.log(
            'Cached province name: $trimmedId -> ${province.provinceName}',
            name: 'HomeController');
        return province.provinceName;
      } else {
        // Không tìm thấy, lưu cache với giá trị trống để tránh gọi lại
        _provinceNameCache[trimmedId] = '';
        developer.log('Province not found: $trimmedId', name: 'HomeController');
        return '';
      }
    } catch (e) {
      developer.log('Error getting province name for $provinceId: $e',
          name: 'HomeController');
      return '';
    }
  }

  // Xử lý khi người dùng nhấn vào một tour
  void onTourTap(Tour tour) {
    developer.log('Người dùng nhấn vào tour: ${tour.tourId}',
        name: 'HomeController');
    Get.toNamed(AppRoutes.TOUR_DETAIL, arguments: tour);
  }

  // Xử lý khi người dùng nhấn vào một tỉnh
  void onProvinceTap(Province province) {
    developer.log('Người dùng nhấn vào tỉnh: ${province.provinceName}',
        name: 'HomeController');
    // Navigate to tour list screen với type byProvince
    Get.toNamed(AppRoutes.TOUR_LIST_SCREEN, arguments: {
      'type': TourListType.byProvince,
      'data': province,
    });
  }

  // Xử lý tìm kiếm
  void onSearch(String query) {
    developer.log('onSearch called với từ khóa: $query',
        name: 'HomeController');

    // Validate input trước
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      developer.log('Query trống, bỏ qua tìm kiếm', name: 'HomeController');
      return;
    }

    try {
      // Clear search field trước khi navigate
      searchController.clear();

      // Navigate using helper method
      _navigateToSearch(trimmedQuery);
    } catch (e) {
      developer.log('Lỗi khi điều hướng đến màn hình tìm kiếm: $e',
          name: 'HomeController');
      Get.snackbar(
        'Lỗi',
        'Không thể mở màn hình tìm kiếm. Vui lòng thử lại.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // Helper method để ensure navigation hoạt động reliably
  Future<void> _navigateToSearch(String query) async {
    developer.log('_navigateToSearch called with: $query',
        name: 'HomeController');

    // Đợi một frame để UI stable
    await Future.delayed(const Duration(milliseconds: 50));

    try {
      if (Get.currentRoute != AppRoutes.SEARCH_RESULTS) {
        await Get.toNamed(AppRoutes.SEARCH_RESULTS, arguments: query);
        developer.log('Direct navigation successful', name: 'HomeController');
      }
    } catch (e) {
      developer.log('Direct navigation failed, trying alternative: $e',
          name: 'HomeController');
      // Alternative approach
      Get.offAndToNamed(AppRoutes.SEARCH_RESULTS, arguments: query);
    }
  }

  // Khởi tạo speech-to-text
  Future<void> _initSpeech() async {
    try {
      developer.log('Bắt đầu khởi tạo speech to text...',
          name: 'HomeController');

      final available = await speechToText.initialize().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          developer.log('Timeout khởi tạo speech to text',
              name: 'HomeController');
          return false;
        },
      );

      developer.log('Speech to text khả dụng: $available',
          name: 'HomeController');
    } catch (e) {
      developer.log('Lỗi khởi tạo speech to text: $e', name: 'HomeController');
    }
  }

  // Bắt đầu lắng nghe giọng nói
  void startListening() async {
    if (!isListening.value && speechToText.isAvailable) {
      isListening.value = true;
      recognizedText.value = 'Đang nghe...';

      await speechToText.listen(
        onResult: onSpeechResult,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: 'vi_VN', // Ngôn ngữ tiếng Việt
      );

      developer.log('Bắt đầu lắng nghe giọng nói', name: 'HomeController');
    }
  }

  // Dừng lắng nghe giọng nói
  void stopListening() async {
    if (isListening.value) {
      isListening.value = false;
      await speechToText.stop();

      developer.log('Dừng lắng nghe giọng nói', name: 'HomeController');

      // Đóng dialog nếu đang mở
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
    }
  }

  // Xử lý kết quả nhận dạng giọng nói
  void onSpeechResult(SpeechRecognitionResult result) {
    recognizedText.value = result.recognizedWords;

    if (result.finalResult) {
      searchController.text = result.recognizedWords;
      developer.log('Kết quả nhận dạng: ${result.recognizedWords}',
          name: 'HomeController');

      // Dừng listening và đóng dialog
      isListening.value = false;
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      // Tự động tìm kiếm sau khi nhận dạng xong
      if (result.recognizedWords.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 300), () {
          onSearch(result.recognizedWords);
        });
      }
    }
  }

  // Hiển thị dialog lắng nghe với AvatarGlow
  void showListeningDialog() async {
    try {
      // Kiểm tra và khởi tạo speech nếu chưa có
      if (!speechToText.isAvailable) {
        bool initialized = await speechToText.initialize();
        if (!initialized) {
          SnackbarHelper.showError(
            title: 'Lỗi',
            message: 'Không thể khởi tạo tính năng nhận dạng giọng nói',
          );
          return;
        }
      }

      if (!isListening.value) {
        isListening.value = true;
        recognizedText.value = 'Đang nghe...';

        Get.dialog(
          AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: Obx(() => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "Bạn muốn tìm gì?",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AvatarGlow(
                      animate: isListening.value,
                      glowColor: Colors.blue,
                      duration: const Duration(milliseconds: 2000),
                      repeat: true,
                      child: const Icon(
                        Icons.mic,
                        size: 60,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isListening.value ? recognizedText.value : "Nhấn để nói",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                )),
            actions: [
              TextButton(
                onPressed: () {
                  stopListening();
                  Get.back();
                },
                style: TextButton.styleFrom(
                  foregroundColor: Colors.orange,
                  overlayColor: Colors.orange.withOpacity(0.1),
                ),
                child: const Text(
                  "Hủy",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          barrierDismissible: false,
        );

        // Bắt đầu lắng nghe
        await speechToText.listen(
          onResult: onSpeechResult,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
          localeId: 'vi_VN',
        );

        developer.log('Bắt đầu dialog lắng nghe giọng nói',
            name: 'HomeController');
      }
    } catch (e) {
      developer.log('Lỗi showListeningDialog: $e', name: 'HomeController');
      isListening.value = false;
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể mở dialog nhận dạng giọng nói',
      );
    }
  }
}