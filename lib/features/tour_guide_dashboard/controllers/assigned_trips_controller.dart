import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/tour_image_repository.dart';
import '../../../data/repositories/tourist_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/enums/index.dart';
import '../../../core/theme/app_colors.dart';
import '../../main/main_controller.dart';
import '../../../routes/app_routes.dart';

/// Controller cho màn hình AssignedTripsScreen
///
/// **Business Logic:**
/// - Hiển thị danh sách chuyến đi được phân công cho HDV
/// - Phân nhóm theo trạng thái: Ongoing → Upcoming → Completed
/// - Navigation đến TouristListScreen để xem khách hàng
/// - Priority-based UX: chuyến đi đang diễn ra được ưu tiên cao nhất
///
/// **Data Management:**
/// - Stream-based real-time updates cho trip list
/// - Cache tour information để hiển thị tên tour
/// - Reactive sorting và filtering theo TripStatus
///
/// **Tuân thủ:**
/// - Dependency injection from InitialBinding
/// - Error handling và logging đầy đủ
/// - Business Rules compliance
class AssignedTripsController extends GetxController {
  // Dependencies
  late final TripRepository _tripRepository;
  late final TourRepository _tourRepository;
  late final TourImageRepository _tourImageRepository;
  late final TouristRepository _touristRepository;
  late final MainController _mainController;

  // Observable states
  final RxBool isLoading = true.obs;
  final Rx<List<Trip>> allTrips = Rx<List<Trip>>([]);
  final RxMap<String, Tour> tourMap = <String, Tour>{}.obs;
  
  // Tour image cache system (ported from BookingHistoryController)
  final RxMap<String, String> tourImageCache = <String, String>{}.obs;
  
  // Confirmed tourist count cache for consistent display
  final RxMap<String, int> confirmedTouristCountCache = <String, int>{}.obs;

  // Filtered trip lists by status
  final Rx<List<Trip>> ongoingTrips = Rx<List<Trip>>([]);
  final Rx<List<Trip>> upcomingTrips = Rx<List<Trip>>([]);
  final Rx<List<Trip>> completedTrips = Rx<List<Trip>>([]);

  // Stream subscription
  StreamSubscription<List<Trip>>? _tripsSubscription;

  // Tab system state
  final RxInt currentTabIndex = 0.obs;
  final RxInt initialTab = 0.obs;
  
  // 🎯 NEW: Navigation context tracking
  final RxString navigationSource = 'view'.obs; // 'check-in' vs 'view'

  /// Constructor
  AssignedTripsController();

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies
    _tripRepository = Get.find<TripRepository>();
    _tourRepository = Get.find<TourRepository>();
    _tourImageRepository = Get.find<TourImageRepository>();
    _touristRepository = Get.find<TouristRepository>();
    _mainController = Get.find<MainController>();

    // Xử lý arguments từ navigation
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic>) {
      // Set initial tab
      if (args['initialTab'] != null) {
        initialTab.value = args['initialTab'] as int;
        currentTabIndex.value = args['initialTab'] as int;
      }
      
      // 🎯 NEW: Set navigation source context
      if (args['source'] != null) {
        navigationSource.value = args['source'] as String;
        developer.log(
          'NavigationSource set to: ${navigationSource.value}',
          name: 'AssignedTripsController',
        );
      }
    }

    _initializeTripsStream();
  }

  @override
  void onClose() {
    _tripsSubscription?.cancel();
    super.onClose();
  }

  /// Computed property: kiểm tra có trip nào không
  bool get hasNoTrips => allTrips.value.isEmpty;

  /// Khởi tạo stream subscription cho trips
  Future<void> _initializeTripsStream() async {
    try {
      isLoading.value = true;

      // Lấy tourGuideId từ MainController
      final currentUser = _mainController.currentUser.value;
      if (currentUser == null) {
        throw Exception('Người dùng chưa đăng nhập');
      }

      final tourGuideId = currentUser.id;

      developer.log(
        'Khởi tạo stream trips cho HDV: $tourGuideId',
        name: 'AssignedTripsController',
      );

      // Subscribe vào stream trips của tour guide
      _tripsSubscription =
          _tripRepository.getTripsByTourGuide(tourGuideId).listen(
        (trips) async {
          allTrips.value = trips;

          // Load thông tin tour cho mỗi trip
          await _loadTourInfoForTrips(trips);

          // Preload tour images cho performance
          await _preloadTourImages(trips);

          // Load confirmed tourist counts cho consistent display
          await _loadConfirmedTouristCounts(trips);

          // Phân loại trips theo status
          _categorizeTrips(trips);

          isLoading.value = false;

          developer.log(
            'Nhận được ${trips.length} chuyến đi từ stream',
            name: 'AssignedTripsController',
          );
        },
        onError: (error) {
          developer.log(
            'Lỗi stream trips: $error',
            name: 'AssignedTripsController',
          );
          SnackbarHelper.showError(
            title: 'Lỗi',
            message: 'Không thể tải danh sách chuyến đi',
          );
          isLoading.value = false;
        },
      );
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo trips stream: $e',
        name: 'AssignedTripsController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể khởi tạo danh sách chuyến đi: $e',
      );
      isLoading.value = false;
    }
  }

  /// Load thông tin tour cho các trips
  Future<void> _loadTourInfoForTrips(List<Trip> trips) async {
    try {
      final uniqueTourIds = trips.map((t) => t.tourId).toSet();

      for (final tourId in uniqueTourIds) {
        if (!tourMap.containsKey(tourId)) {
          final tour = await _tourRepository.getTourById(tourId);
          if (tour != null) {
            tourMap[tourId] = tour;
          }
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi load tour info: $e',
        name: 'AssignedTripsController',
      );
    }
  }

  /// Phân loại trips theo status với priority ordering
  void _categorizeTrips(List<Trip> trips) {
    // Sắp xếp theo ngày khởi hành (gần nhất trước)
    final sortedTrips = [...trips];
    sortedTrips.sort((a, b) => a.tripStartDate.compareTo(b.tripStartDate));

    // Phân loại theo status
    ongoingTrips.value = sortedTrips
        .where((t) => t.tripStatus == TripStatus.on_going)
        .toList();

    upcomingTrips.value = sortedTrips
        .where((t) => t.tripStatus == TripStatus.upcoming)
        .toList();

    completedTrips.value = sortedTrips
        .where((t) => t.tripStatus == TripStatus.completed)
        .toList()
        .reversed // Completed trips: mới nhất trước
        .toList();

    developer.log(
      'Phân loại trips: ${ongoingTrips.value.length} ongoing, ${upcomingTrips.value.length} upcoming, ${completedTrips.value.length} completed',
      name: 'AssignedTripsController',
    );
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    await _initializeTripsStream();
  }

  /// Lấy tên tour từ tourId
  String getTourName(String tourId) {
    final tour = tourMap[tourId];
    return tour?.tourName ?? 'Đang tải...';
  }

  /// Navigate đến màn hình danh sách tourist của trip (view-only)
  void navigateToTouristView(String tripId) {
    developer.log(
      'Navigate đến tourist view cho trip: $tripId',
      name: 'AssignedTripsController',
    );

    Get.toNamed(
      AppRoutes.TOUR_GUIDE_TOURIST_VIEW,
      arguments: {'tripId': tripId},
    );
  }

  /// Navigate đến màn hình điểm danh tourist của trip (check-in enabled)
  void navigateToTouristCheckIn(String tripId) {
    developer.log(
      'Navigate đến tourist check-in cho trip: $tripId',
      name: 'AssignedTripsController',
    );

    Get.toNamed(
      AppRoutes.TOUR_GUIDE_TOURIST_CHECKIN,
      arguments: {'tripId': tripId},
    );
  }
  
  /// 🎯 NEW: Smart navigation dựa trên context, tab, và debug mode
  /// 
  /// **BUSINESS LOGIC:**
  /// - **From check-in button**: Navigate to check-in screen (có switches)
  /// - **From view button**: Navigate to view screen (contextual badges)  
  /// 
  /// **DEBUG MODE SUPPORT:**
  /// - **Debug mode + check-in context**: Allow check-in cho TẤT CẢ trips (tất cả tabs)
  /// - **Normal mode**: Check-in chỉ cho ongoing trips, view cho còn lại
  void navigateBasedOnContext(String tripId) {
    final isFromCheckIn = navigationSource.value == 'check-in';
    
    // 🧪 Import debug constant
    const debugAllowCheckIn = true; // Same as TouristCheckInController
    
    developer.log(
      'Smart navigation - Source: ${navigationSource.value}, Tab: ${currentTabIndex.value}, Trip: $tripId, Debug: $debugAllowCheckIn',
      name: 'AssignedTripsController',
    );
    
    // 🎯 ENHANCED DECISION LOGIC:
    if (isFromCheckIn) {
      if (debugAllowCheckIn) {
        // 🧪 DEBUG MODE: Allow check-in cho tất cả trips (all tabs)
        developer.log(
          'DEBUG MODE: Routing to CHECK-IN screen (switches enabled for all trips)',
          name: 'AssignedTripsController',
        );
        navigateToTouristCheckIn(tripId);
      } else {
        // PRODUCTION MODE: Check-in chỉ cho ongoing trips
        final isOngoingTab = currentTabIndex.value == 0;
        if (isOngoingTab) {
          developer.log(
            'PRODUCTION: Routing to CHECK-IN screen (ongoing trips only)',
            name: 'AssignedTripsController',
          );
          navigateToTouristCheckIn(tripId);
        } else {
          developer.log(
            'PRODUCTION: Routing to VIEW-ONLY screen (upcoming/completed trips)',
            name: 'AssignedTripsController',
          );
          navigateToTouristView(tripId);
        }
      }
    } else {
      // View flow → Always view-only screen  
      developer.log(
        'Routing to VIEW-ONLY screen (view context)',
        name: 'AssignedTripsController',
      );
      navigateToTouristView(tripId);
    }
  }

  /// Navigate về Dashboard
  void navigateBack() {
    Get.back();
  }

  /// Thay đổi tab
  void changeTab(int index) {
    currentTabIndex.value = index;
  }

  /// Lấy số lượng trip cho mỗi tab (cho badge system)
  int getTabCount(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return ongoingTrips.value.length; // Đang diễn ra
      case 1:
        return upcomingTrips.value.length; // Sắp diễn ra
      case 2:
        return completedTrips.value.length; // Đã hoàn thành
      default:
        return 0;
    }
  }

  /// Lấy màu cho tab badge
  Color getTabBadgeColor(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return AppColors.success; // Đang diễn ra - Xanh lá
      case 1:
        return AppColors.primaryOrange; // Sắp diễn ra - Cam
      case 2:
        return AppColors.primaryBlue; // Đã hoàn thành - Xanh dương
      default:
        return AppColors.textGrey;
    }
  }

  /// Lấy danh sách trips theo tab index
  List<Trip> getTripsByTab(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return ongoingTrips.value; // Đang diễn ra
      case 1:
        return upcomingTrips.value; // Sắp diễn ra
      case 2:
        return completedTrips.value; // Đã hoàn thành
      default:
        return [];
    }
  }

  /// Preload tour images cho performance (ported from BookingHistoryController)
  Future<void> _preloadTourImages(List<Trip> trips) async {
    try {
      if (trips.isEmpty) {
        developer.log('Không có trip nào để preload ảnh', name: 'AssignedTripsController');
        return;
      }

      // Extract unique tour IDs từ trips
      final tourIds = trips
          .map((trip) => trip.tourId)
          .where((tourId) => tourId.trim().isNotEmpty)
          .toSet()
          .toList();

      if (tourIds.isEmpty) {
        developer.log('Không có tour ID hợp lệ để preload ảnh', name: 'AssignedTripsController');
        return;
      }

      developer.log(
        'Bắt đầu preload ảnh cho ${tourIds.length} unique tours từ ${trips.length} trips',
        name: 'AssignedTripsController',
      );

      // Load default tour images cho tất cả tours
      final tourImageFutures = tourIds.map((tourId) => 
          _tourImageRepository.getDefaultImageForTour(tourId)
      );
      
      final tourImageResults = await Future.wait(tourImageFutures);
      
      // Build image map từ results
      final Map<String, String> imageMap = {};
      for (int i = 0; i < tourIds.length; i++) {
        final tourId = tourIds[i];
        final tourImage = tourImageResults[i];
        
        if (tourImage != null && tourImage.tourImageUrl.isNotEmpty) {
          imageMap[tourId] = tourImage.tourImageUrl;
          developer.log('Preload ảnh cho tour $tourId: ${tourImage.tourImageUrl}', name: 'AssignedTripsController');
        } else {
          imageMap[tourId] = '';
          developer.log('Tour $tourId không có ảnh đại diện', name: 'AssignedTripsController');
        }
      }

      // Cache tất cả kết quả vào tourImageCache
      tourImageCache.addAll(imageMap);
      
      developer.log(
        'Preload hoàn thành: ${imageMap.length} tour images cached',
        name: 'AssignedTripsController',
      );

    } catch (e) {
      developer.log(
        'Lỗi preload tour images: $e',
        name: 'AssignedTripsController',
      );
    }
  }

  /// Lấy tour image URL từ cache (ported from BookingHistoryController)
  String getTourImageUrl(String tourId) {
    // Kiểm tra cache trước (preloaded trong _preloadTourImages)
    if (tourImageCache.containsKey(tourId)) {
      final imageUrl = tourImageCache[tourId]!;
      if (imageUrl.isNotEmpty) {
        return imageUrl;
      }
    }
    
    // Cache miss - trả về empty string để tránh loading delay
    developer.log(
      'Cache miss cho tour $tourId - có thể tour không có ảnh đại diện',
      name: 'AssignedTripsController',
    );
    
    return '';
  }
  
  /// Load confirmed tourist counts for trips để đảm bảo consistency với TouristList
  /// 
  /// **🎯 UNIFY LOGIC SOLUTION:**
  /// - Cache số lượng hành khách đã xác nhận (confirmed bookings) cho mỗi trip
  /// - Đảm bảo TripCard hiển thị cùng số liệu với TouristCheckInScreen
  /// - Tránh discrepancy giữa trip.currentCapacity và actual tourist list
  Future<void> _loadConfirmedTouristCounts(List<Trip> trips) async {
    try {
      if (trips.isEmpty) {
        developer.log('Không có trip nào để load confirmed tourist counts', name: 'AssignedTripsController');
        return;
      }

      developer.log(
        'Bắt đầu load confirmed tourist counts cho ${trips.length} trips',
        name: 'AssignedTripsController',
      );

      // Load confirmed tourist counts cho tất cả trips
      final tripIds = trips.map((trip) => trip.tripId).toList();
      final countFutures = tripIds.map((tripId) => 
          _touristRepository.getConfirmedTouristCountForTrip(tripId)
      );
      
      final countResults = await Future.wait(countFutures);
      
      // Build count map từ results
      final Map<String, int> countMap = {};
      for (int i = 0; i < tripIds.length; i++) {
        final tripId = tripIds[i];
        final count = countResults[i];
        
        countMap[tripId] = count;
        developer.log('Trip $tripId có $count hành khách đã xác nhận', name: 'AssignedTripsController');
      }

      // Cache tất cả kết quả vào confirmedTouristCountCache
      confirmedTouristCountCache.addAll(countMap);
      
      developer.log(
        'Load confirmed tourist counts hoàn thành: ${countMap.length} trips cached',
        name: 'AssignedTripsController',
      );

    } catch (e) {
      developer.log(
        'Lỗi load confirmed tourist counts: $e',
        name: 'AssignedTripsController',
      );
      // Không throw exception để không ảnh hưởng đến việc hiển thị trips
    }
  }
  
  /// Lấy số lượng hành khách đã xác nhận cho trip từ cache
  /// 
  /// **Return Value:**
  /// - Trả về số lượng từ cache nếu có
  /// - Fallback về trip.currentCapacity nếu cache miss
  /// - Đảm bảo không bao giờ crash UI
  int getConfirmedTouristCount(String tripId) {
    // Kiểm tra cache trước
    if (confirmedTouristCountCache.containsKey(tripId)) {
      return confirmedTouristCountCache[tripId]!;
    }
    
    // Cache miss - fallback về currentCapacity từ trip data
    final trip = allTrips.value.firstWhereOrNull((t) => t.tripId == tripId);
    final fallbackCount = trip?.currentCapacity ?? 0;
    
    developer.log(
      'Cache miss cho trip $tripId - fallback to currentCapacity: $fallbackCount',
      name: 'AssignedTripsController',
    );
    
    return fallbackCount;
  }
}