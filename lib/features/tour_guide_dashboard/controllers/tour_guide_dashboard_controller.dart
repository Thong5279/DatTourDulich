import 'dart:async';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/enums/index.dart';
import '../../main/main_controller.dart';

/// Controller cho màn hình Tour Guide Dashboard
///
/// **Business Logic theo BUSINESS_RULES.md:**
/// - Tour Guide xem danh sách các chuyến đi (Trip) được phân công
/// - Không phải xem Tour (sản phẩm mẫu)
/// - Có thể xem danh sách khách hàng của từng Trip
/// - Có chức năng điểm danh cho Trip đang diễn ra
///
/// **Tuân thủ:**
/// - Dependency resolution từ InitialBinding
/// - Stream-based real-time updates cho danh sách trips
/// - Error handling và logging đầy đủ
class TourGuideDashboardController extends GetxController {
  // 🧪 DEBUG MODE: Temporary unlock check-in functionality for testing
  // Set to false before production deployment
  static const bool debugAllowCheckIn = true;
  // Dependencies - Sử dụng Get.find() để resolve từ InitialBinding
  late final TripRepository _tripRepository;
  late final TourRepository _tourRepository;
  late final MainController _mainController;

  // Observable states
  final RxBool isLoading = true.obs;
  final Rx<List<Trip>> assignedTrips = Rx<List<Trip>>([]);
  final RxMap<String, Tour> tourMap = <String, Tour>{}.obs;
  final RxInt upcomingTripsCount = 0.obs;
  final RxInt ongoingTripsCount = 0.obs;
  final RxInt completedTripsCount = 0.obs;

  // Stream subscription
  StreamSubscription<List<Trip>>? _tripsSubscription;

  /// Constructor mặc định - dependencies được resolve tự động
  TourGuideDashboardController();

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies từ InitialBinding
    _tripRepository = Get.find<TripRepository>();
    _tourRepository = Get.find<TourRepository>();
    _mainController = Get.find<MainController>();

    _initializeDashboard();
  }

  @override
  void onClose() {
    _tripsSubscription?.cancel();
    super.onClose();
  }

  /// Khởi tạo dashboard với stream subscription
  Future<void> _initializeDashboard() async {
    try {
      isLoading.value = true;

      // Lấy tourGuideId từ MainController
      final currentUser = _mainController.currentUser.value;
      if (currentUser == null) {
        throw Exception('Người dùng chưa đăng nhập');
      }

      final tourGuideId = currentUser.id;

      developer.log(
        'Khởi tạo dashboard cho HDV: $tourGuideId',
        name: 'TourGuideDashboardController',
      );

      // Subscribe vào stream trips của tour guide
      _tripsSubscription =
          _tripRepository.getTripsByTourGuide(tourGuideId).listen(
        (trips) async {
          assignedTrips.value = trips;

          // Load thông tin tour cho mỗi trip
          await _loadTourInfoForTrips(trips);

          // Tính toán thống kê
          _calculateStatistics(trips);

          isLoading.value = false;

          developer.log(
            'Nhận được ${trips.length} chuyến đi từ stream',
            name: 'TourGuideDashboardController',
          );
        },
        onError: (error) {
          developer.log(
            'Lỗi stream trips: $error',
            name: 'TourGuideDashboardController',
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
        'Lỗi khởi tạo dashboard: $e',
        name: 'TourGuideDashboardController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể khởi tạo dashboard: $e',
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
        name: 'TourGuideDashboardController',
      );
    }
  }

  /// Tính toán thống kê
  void _calculateStatistics(List<Trip> trips) {
    upcomingTripsCount.value =
        trips.where((t) => t.tripStatus == TripStatus.upcoming).length;

    ongoingTripsCount.value =
        trips.where((t) => t.tripStatus == TripStatus.on_going).length;

    completedTripsCount.value =
        trips.where((t) => t.tripStatus == TripStatus.completed).length;
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    await _initializeDashboard();
  }

  /// Lấy tên tour từ tourId
  String getTourName(String tourId) {
    final tour = tourMap[tourId];
    return tour?.tourName ?? 'Loading...';
  }

  /// Xem danh sách khách hàng của trip
  void viewTripCustomers(String tripId) {
    // Navigate đến màn hình danh sách khách hàng
    Get.toNamed(
      '/tour-customer-list',
      arguments: {'tripId': tripId},
    );
  }

  /// Điểm danh khách hàng (chỉ cho trip đang diễn ra)
  void checkInCustomers(String tripId) {
    final trip = assignedTrips.value.firstWhere(
      (t) => t.tripId == tripId,
      orElse: () => throw Exception('Không tìm thấy chuyến đi'),
    );

    if (trip.tripStatus != TripStatus.on_going) {
      SnackbarHelper.showWarning(
        title: 'Thông báo',
        message: 'Chỉ có thể điểm danh cho chuyến đi đang diễn ra',
      );
      return;
    }

    // Navigate đến màn hình điểm danh
    Get.toNamed(
      '/customer-check-in',
      arguments: {'tripId': tripId},
    );
  }

  /// Navigate đến màn hình danh sách chuyến đi được phân công (view-only context)
  void navigateToAssignedTrips() {
    Get.toNamed('/tour-guide/assigned-trips', arguments: {
      'source': 'view' // 🎯 Context: View-only navigation
    });
  }


  /// Navigate đến chức năng điểm danh hành khách với intelligent routing
  void navigateToCheckIn() async {
    try {
      isLoading.value = true;
      
      // 🧪 DEBUG MODE: Pass context cho check-in functionality
      if (debugAllowCheckIn) {
        Get.toNamed('/tour-guide/assigned-trips', arguments: {
          'initialTab': 0,
          'source': 'check-in' // 🎯 NEW: Context tracking để smart navigation
        });
        return;
      }
      
      // Lấy danh sách ongoing trips từ assignedTrips state
      final ongoingTrips = assignedTrips.value
          .where((trip) => trip.tripStatus == TripStatus.on_going)
          .toList();
          
      if (ongoingTrips.isEmpty) {
        SnackbarHelper.showWarning(
          title: 'Không thể điểm danh',
          message: 'Hiện không có chuyến đi nào đang diễn ra để điểm danh.',
        );
      } else if (ongoingTrips.length == 1) {
        // Điều hướng trực tiếp đến check-in screen của chuyến đi duy nhất
        final tripId = ongoingTrips.first.tripId;
        developer.log(
          'Điều hướng trực tiếp đến điểm danh cho trip: $tripId',
          name: 'TourGuideDashboardController',
        );
        Get.toNamed('/tour-guide/tourist-checkin', arguments: {'tripId': tripId});
      } else {
        // Nhiều ongoing trips - cho HDV chọn
        developer.log(
          'Có ${ongoingTrips.length} chuyến đi đang diễn ra, hiển thị danh sách để chọn',
          name: 'TourGuideDashboardController',
        );
        Get.toNamed('/tour-guide/assigned-trips', arguments: {'initialTab': 0});
      }
    } catch (e) {
      developer.log(
        'Lỗi điều hướng điểm danh: $e',
        name: 'TourGuideDashboardController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể mở chức năng điểm danh',
      );
    } finally {
      isLoading.value = false;
    }
  }


  /// Đăng xuất
  void logout() {
    _mainController.logout();
  }
}
