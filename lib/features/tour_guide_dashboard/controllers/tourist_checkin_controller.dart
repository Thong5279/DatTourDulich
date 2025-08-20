import 'dart:async';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/tourist_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/tourist_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/enums/index.dart';

/// Controller cho màn hình TouristCheckInScreen
///
/// **Business Logic:**
/// - Hiển thị danh sách tourist của một trip cụ thể
/// - Chức năng điểm danh chỉ khi trip status = on_going (or debug mode)
/// - Real-time updates cho check-in status
/// - Integration với TouristRepository cho update operations
///
/// **Core Features:**
/// - Load trip info và tourist list
/// - Toggle check-in status với validation
/// - Smart enable/disable logic dựa trên trip status
/// - Error handling và user feedback
///
/// **Tuân thủ:**
/// - Business Rules về điểm danh HDV
/// - Repository pattern với dependency injection
/// - Reactive UI updates với Obx
class TouristCheckInController extends GetxController {
  // 🧪 DEBUG MODE: Temporary unlock check-in functionality for testing
  // Set to false before production deployment
  static const bool debugAllowCheckIn = true;
  // Dependencies
  late final TripRepository _tripRepository;
  late final TourRepository _tourRepository;
  late final TouristRepository _touristRepository;

  // Observable states
  final RxBool isLoading = true.obs;
  final Rxn<Trip> currentTrip = Rxn<Trip>();
  final Rxn<Tour> currentTour = Rxn<Tour>();
  final RxList<Tourist> tourists = <Tourist>[].obs;

  // Trip ID được truyền từ arguments
  late final String tripId;

  /// Constructor
  TouristCheckInController();

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies
    _tripRepository = Get.find<TripRepository>();
    _tourRepository = Get.find<TourRepository>();
    _touristRepository = Get.find<TouristRepository>();

    // Lấy tripId từ arguments
    final args = Get.arguments as Map<String, dynamic>?;
    tripId = args?['tripId'] ?? '';

    if (tripId.isEmpty) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không tìm thấy ID chuyến đi',
      );
      Get.back();
      return;
    }

    _initializeData();
  }

  /// Khởi tạo dữ liệu
  Future<void> _initializeData() async {
    try {
      isLoading.value = true;

      developer.log(
        'Khởi tạo dữ liệu cho trip: $tripId',
        name: 'TouristCheckInController',
      );

      // Load trip info
      final trip = await _tripRepository.getTripById(tripId);
      if (trip == null) {
        throw Exception('Không tìm thấy thông tin chuyến đi');
      }
      currentTrip.value = trip;

      // Load tour info
      final tour = await _tourRepository.getTourById(trip.tourId);
      if (tour == null) {
        throw Exception('Không tìm thấy thông tin tour');
      }
      currentTour.value = tour;

      // Load tourist list
      await _loadTourists();

      isLoading.value = false;

      developer.log(
        'Đã load thành công trip ${trip.tripId} với ${tourists.length} tourists',
        name: 'TouristCheckInController',
      );
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo dữ liệu: $e',
        name: 'TouristCheckInController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải dữ liệu: $e',
      );
      isLoading.value = false;
    }
  }

  /// Load danh sách tourists của trip
  Future<void> _loadTourists() async {
    try {
      final touristList = await _tripRepository.getTouristsForTrip(tripId);
      
      // Sắp xếp theo tên để dễ quản lý
      touristList.sort((a, b) => a.touristFullname.compareTo(b.touristFullname));
      
      tourists.value = touristList;

      developer.log(
        'Đã load ${touristList.length} tourists cho trip $tripId',
        name: 'TouristCheckInController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load tourists: $e',
        name: 'TouristCheckInController',
      );
      throw Exception('Không thể tải danh sách khách hàng');
    }
  }

  /// Kiểm tra có thể điểm danh không
  bool isCheckInEnabled() {
    // 🧪 DEBUG MODE: Allow check-in for testing purposes
    if (debugAllowCheckIn) return true;
    
    // Production logic: chỉ cho phép điểm danh khi trip đang diễn ra
    final trip = currentTrip.value;
    return trip?.tripStatus == TripStatus.on_going;
  }

  /// Lấy tên tour
  String getTourName() {
    final tour = currentTour.value;
    return tour?.tourName ?? 'Đang tải...';
  }

  /// Toggle check-in status cho tourist
  Future<void> toggleCheckIn(Tourist tourist) async {
    // 🧪 DEBUG MODE: Skip validation for testing
    if (!debugAllowCheckIn && !isCheckInEnabled()) {
      SnackbarHelper.showWarning(
        title: 'Thông báo',
        message: 'Chỉ có thể điểm danh khi chuyến đi đang diễn ra',
      );
      return;
    }

    try {
      final newStatus = !tourist.isCheckedIn;
      
      developer.log(
        'Toggle check-in cho tourist ${tourist.touristId}: $newStatus',
        name: 'TouristCheckInController',
      );

      // Update trong repository
      await _touristRepository.updateCheckInStatus(
        touristId: tourist.touristId,
        status: newStatus,
      );

      // Update local state
      final index = tourists.indexWhere((t) => t.touristId == tourist.touristId);
      if (index != -1) {
        tourists[index] = tourists[index].copyWith(isCheckedIn: newStatus);
        tourists.refresh(); // Trigger UI update
      }

      // Show feedback
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: newStatus 
          ? 'Đã điểm danh ${tourist.touristFullname}'
          : 'Đã hủy điểm danh ${tourist.touristFullname}',
      );

      developer.log(
        'Đã cập nhật check-in status cho ${tourist.touristFullname}: $newStatus',
        name: 'TouristCheckInController',
      );
    } catch (e) {
      developer.log(
        'Lỗi toggle check-in cho tourist ${tourist.touristId}: $e',
        name: 'TouristCheckInController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể cập nhật trạng thái điểm danh',
      );
    }
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    await _initializeData();
  }

  /// Navigate back
  void navigateBack() {
    Get.back();
  }
}