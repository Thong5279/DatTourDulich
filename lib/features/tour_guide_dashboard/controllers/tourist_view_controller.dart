import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/tourist_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/enums/index.dart';
import '../../../core/theme/app_colors.dart';

/// Controller cho màn hình TouristViewScreen (view-only)
///
/// **Business Logic:**
/// - Hiển thị danh sách tourist của một trip cụ thể (read-only)
/// - KHÔNG có chức năng check-in (view-only purpose)
/// - Real-time updates từ stream tourist data
/// - Load trip information và tourist list
///
/// **Data Management:**
/// - Load trip information và tourist list
/// - Stream-based updates cho tourist data (read-only)
/// - NO integration với TouristRepository cho check-in operations
///
/// **Tuân thủ:**
/// - Business Rules compliance (view-only access)
/// - Error handling và user feedback
/// - Repository pattern với dependency injection
/// - NO check-in validation (not needed)
class TouristViewController extends GetxController {
  // Dependencies
  late final TripRepository _tripRepository;
  late final TourRepository _tourRepository;

  // Observable states
  final RxBool isLoading = true.obs;
  final Rxn<Trip> currentTrip = Rxn<Trip>();
  final Rxn<Tour> currentTour = Rxn<Tour>();
  final RxList<Tourist> tourists = <Tourist>[].obs;

  @override
  void onInit() {
    super.onInit();

    // Resolve dependencies
    _tripRepository = Get.find<TripRepository>();
    _tourRepository = Get.find<TourRepository>();

    // Load data dựa trên tripId từ arguments
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic> && args['tripId'] != null) {
      final tripId = args['tripId'] as String;
      _loadTripAndTourists(tripId);
    } else {
      developer.log('Không có tripId trong arguments', name: 'TouristViewController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không tìm thấy thông tin chuyến đi',
      );
    }
  }

  /// Load thông tin trip và danh sách tourists
  Future<void> _loadTripAndTourists(String tripId) async {
    try {
      isLoading.value = true;

      developer.log(
        'Bắt đầu load trip và tourists cho trip: $tripId',
        name: 'TouristViewController',
      );

      // Load trip information
      final trip = await _tripRepository.getTripById(tripId);
      if (trip == null) {
        throw Exception('Không tìm thấy chuyến đi với ID: $tripId');
      }
      currentTrip.value = trip;

      // Load tour information
      final tour = await _tourRepository.getTourById(trip.tourId);
      currentTour.value = tour;

      // Load tourists for trip (one-time load, no stream needed for view-only)
      final touristList = await _tripRepository.getTouristsForTrip(tripId);
      tourists.value = touristList;
      
      developer.log(
        'Đã load ${touristList.length} tourists cho trip',
        name: 'TouristViewController',
      );

      isLoading.value = false;

      developer.log(
        'Load trip và tourists thành công',
        name: 'TouristViewController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load trip và tourists: $e',
        name: 'TouristViewController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin chuyến đi: $e',
      );
      isLoading.value = false;
    }
  }

  /// Lấy tên tour
  String getTourName() {
    final tour = currentTour.value;
    return tour?.tourName ?? 'Đang tải...';
  }

  /// Refresh dữ liệu
  Future<void> refreshData() async {
    final trip = currentTrip.value;
    if (trip != null) {
      await _loadTripAndTourists(trip.tripId);
    }
  }

  /// Navigate về màn hình trước
  void navigateBack() {
    Get.back();
  }
  
  /// Lấy text hiển thị cho attendance status dựa trên trip status
  /// 
  /// **🎯 CONTEXTUAL SEMANTIC LOGIC:**
  /// - **Upcoming**: Không hiển thị badge (check-in chưa applicable)
  /// - **Ongoing**: "Đã điểm danh" / "Chưa điểm danh" (real-time status)
  /// - **Completed**: "Có mặt" / "Vắng mặt" (final attendance record)
  /// 
  /// **Business Value:**
  /// - Clear distinction giữa current check-in status vs final attendance
  /// - "Vắng mặt" = definitive absence record cho completed trips
  /// - "Có mặt" = confirmed participation trong chuyến đi
  String? getAttendanceStatusText(bool isCheckedIn) {
    final trip = currentTrip.value;
    if (trip == null) return null;
    
    switch (trip.tripStatus) {
      case TripStatus.upcoming:
        return null; // No badge cho upcoming trips
        
      case TripStatus.on_going:
        return isCheckedIn ? 'Đã điểm danh' : 'Chưa điểm danh';
        
      case TripStatus.completed:
        // 🎯 KEY ENHANCEMENT: Semantic clarity cho completed trips
        return isCheckedIn ? 'Có mặt' : 'Vắng mặt';
        
      default:
        return null;
    }
  }
  
  /// Lấy màu sắc cho attendance status badge
  /// 
  /// **🎨 VISUAL FEEDBACK LOGIC:**
  /// - Completed + vắng mặt: Red (definitive absence)
  /// - Completed + có mặt: Green (confirmed attendance)  
  /// - Ongoing: Standard green/grey logic
  Color? getAttendanceStatusColor(bool isCheckedIn) {
    final trip = currentTrip.value;
    if (trip == null) return null;
    
    switch (trip.tripStatus) {
      case TripStatus.upcoming:
        return null; // No color cho upcoming trips
        
      case TripStatus.on_going:
        return isCheckedIn ? AppColors.success : Colors.grey;
        
      case TripStatus.completed:
        // 🎯 ENHANCED: Red cho vắng mặt, Green cho có mặt
        return isCheckedIn ? AppColors.success : AppColors.iconRed;
        
      default:
        return null;
    }
  }
  
  /// Kiểm tra có nên hiển thị attendance status badge không
  /// 
  /// **Logic:** Chỉ hiển thị badge cho ongoing và completed trips
  bool shouldShowAttendanceStatus() {
    final trip = currentTrip.value;
    if (trip == null) return false;
    
    return trip.tripStatus == TripStatus.on_going || 
           trip.tripStatus == TripStatus.completed;
  }
}