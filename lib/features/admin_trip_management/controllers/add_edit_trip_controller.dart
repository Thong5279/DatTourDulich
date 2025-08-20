import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'package:intl/intl.dart';

import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/tour_guide_model.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/tour_guide_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../data/repositories/province_repository.dart';
import '../../../data/models/province_model.dart';
import '../../../core/utils/enums/notification_type.dart';
import '../../../core/utils/enums/recipient_type.dart';
import '../../../core/utils/snackbar_helper.dart';

/// Controller cho thêm/sửa Trip
///
/// **Chức năng:**
/// - Form validation
/// - Tour guide availability check
/// - Date validation (future dates only)
/// - Trip ID generation
/// - Notification creation sau khi assign guide
/// - Transaction-safe operations
class AddEditTripController extends GetxController {
  // Dependencies
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final TourGuideRepository _tourGuideRepository;
  final NotificationRepository _notificationRepository;
  final ProvinceRepository _provinceRepository;

  AddEditTripController(
    this._tripRepository,
    this._tourRepository,
    this._tourGuideRepository,
    this._notificationRepository,
    this._provinceRepository,
  );

  // Form key
  final formKey = GlobalKey<FormState>();

  // ===== REACTIVE STATE =====
  
  /// Loading state
  final isLoading = false.obs;
  
  /// Edit mode flag
  final isEditMode = false.obs;
  
  /// Current tour (from arguments)
  final Rxn<Tour> currentTour = Rxn<Tour>();
  
  /// Current trip being edited (if edit mode)
  final Rxn<Trip> editingTrip = Rxn<Trip>();
  
  /// Available tour guides
  final RxList<TourGuide> availableGuides = <TourGuide>[].obs;
  
  /// Selected tour guide
  final Rxn<String> selectedGuideId = Rxn<String>();
  
  /// Selected start date
  final Rxn<DateTime> selectedStartDate = Rxn<DateTime>();
  
  /// Selected end date (auto calculated)
  final Rxn<DateTime> selectedEndDate = Rxn<DateTime>();
  
  /// Available tours (for dropdown when no tour provided)
  final RxList<Tour> availableTours = <Tour>[].obs;
  
  /// All tours (before province filter)
  final RxList<Tour> allTours = <Tour>[].obs;
  
  /// Available provinces
  final RxList<Province> availableProvinces = <Province>[].obs;
  
  /// Selected province ID (for filtering tours)
  final Rxn<String> selectedProvinceId = Rxn<String>();
  
  /// Selected tour ID (when choosing from dropdown)
  final Rxn<String> selectedTourId = Rxn<String>();
  
  /// Validation errors
  final dateError = ''.obs;
  final guideError = ''.obs;
  final tourError = ''.obs;
  
  /// Progressive disclosure state
  final showAdvancedFields = false.obs;

  @override
  void onInit() {
    super.onInit();
    _handleArguments();
    _loadTourGuides();
    _loadProvinces();
    _loadAllToursIfNeeded();
  }

  /// Xử lý arguments từ navigation
  void _handleArguments() {
    final args = Get.arguments;
    
    if (args is Tour) {
      // Add mode với tour được chọn
      currentTour.value = args;
      isEditMode.value = false;
    } else if (args is Map) {
      // Edit mode
      editingTrip.value = args['trip'] as Trip?;
      currentTour.value = args['tour'] as Tour?;
      isEditMode.value = true;
      
      // Pre-fill form nếu edit mode
      if (editingTrip.value != null) {
        selectedGuideId.value = editingTrip.value!.tourGuideId;
        selectedStartDate.value = editingTrip.value!.tripStartDate;
        selectedEndDate.value = editingTrip.value!.tripEndDate;
        
        // Show advanced fields ngay trong edit mode
        showAdvancedFields.value = true;
      }
    }
  }

  /// Load provinces có tour (tương tự HomeScreen)
  Future<void> _loadProvinces() async {
    try {
      // Sử dụng logic tương tự HomeScreen - chỉ lấy provinces có tour
      final results = await Future.wait([
        _provinceRepository.getAllProvinces(),
        _tourRepository.getAllActiveToursGroupedByProvince(),
      ]);
      
      final allProvinces = results[0] as List<Province>;
      final groupedTours = results[1] as Map<String, List<Tour>>;
      
      // Chỉ lấy provinces có ít nhất 1 tour active
      final provincesWithTours = allProvinces
          .where((province) => groupedTours.containsKey(province.provinceId))
          .toList();
      
      // Sắp xếp theo tên tiếng Việt
      provincesWithTours.sort((a, b) => 
        _compareVietnamese(a.provinceName, b.provinceName)
      );
      
      availableProvinces.assignAll(provincesWithTours);
      developer.log('Lấy được ${provincesWithTours.length} provinces có tour', 
          name: 'AddEditTripController');
    } catch (e) {
      developer.log('Lỗi load provinces: $e', name: 'AddEditTripController');
    }
  }

  /// Load tất cả tours nếu không có tour được cung cấp
  Future<void> _loadAllToursIfNeeded() async {
    if (currentTour.value == null && !isEditMode.value) {
      try {
        final tours = await _tourRepository.getAllToursForAdmin();
        // Chỉ lấy các tour có status active
        final activeTours = tours.where((tour) => tour.tourStatus.value == 'active').toList();
        // Sắp xếp tours theo tên tiếng Việt
        activeTours.sort((a, b) => _compareVietnamese(a.tourName, b.tourName));
        
        allTours.assignAll(activeTours);
        availableTours.assignAll(activeTours); // Ban đầu hiển thị tất cả
      } catch (e) {
        developer.log('Lỗi load tours: $e', name: 'AddEditTripController');
      }
    }
  }

  /// Chọn province để lọc tours
  void selectProvince(String? provinceId) {
    selectedProvinceId.value = provinceId;
    
    if (provinceId == null || provinceId.isEmpty) {
      // Hiển thị tất cả tours nếu không chọn province
      availableTours.assignAll(allTours);
    } else {
      // Lọc tours theo arrivalProvinceId (tỉnh đến)
      final filteredTours = allTours.where((tour) {
        return tour.arrivalProvinceId == provinceId;
      }).toList();
      
      availableTours.assignAll(filteredTours);
      
      final provinceName = getProvinceName(provinceId);
      developer.log(
        'Lọc tours có điểm đến tại "$provinceName" (ID: $provinceId): ${filteredTours.length}/${allTours.length} tours', 
        name: 'AddEditTripController'
      );
    }
    
    // Clear tour selection khi đổi province
    selectedTourId.value = null;
    currentTour.value = null;
    selectedStartDate.value = null;
    selectedEndDate.value = null;
    
    // Hide advanced fields khi đổi province (tour selection vẫn hiện)
    showAdvancedFields.value = false;
  }

  /// Chọn tour từ dropdown
  void selectTour(String? tourId) {
    if (tourId != null) {
      selectedTourId.value = tourId;
      final selectedTour = availableTours.firstWhere((tour) => tour.tourId == tourId);
      currentTour.value = selectedTour;
      tourError.value = '';
      
      // Clear date when tour changes
      selectedStartDate.value = null;
      selectedEndDate.value = null;
      
      // Show advanced fields with animation (Date & Guide)
      showAdvancedFields.value = true;
      
      developer.log('Tour được chọn: ${selectedTour.tourName}, hiển thị các trường nâng cao (Date & Guide)', 
          name: 'AddEditTripController');
    } else {
      selectedTourId.value = null;
      currentTour.value = null;
      
      // Clear related fields
      selectedStartDate.value = null;
      selectedEndDate.value = null;
      selectedGuideId.value = null;
      
      // Hide advanced fields (Date & Guide)
      showAdvancedFields.value = false;
      
      developer.log('Tour bị bỏ chọn, ẩn các trường nâng cao', 
          name: 'AddEditTripController');
    }
  }

  /// Load danh sách tour guides
  Future<void> _loadTourGuides() async {
    try {
      // Convert stream to future - lấy snapshot đầu tiên
      final guidesStream = _tourGuideRepository.getAllTourGuides();
      final guides = await guidesStream.first;
      
      // Sắp xếp theo tên HDV
      guides.sort((a, b) => _compareVietnamese(a.tgFullname, b.tgFullname));
      
      availableGuides.assignAll(guides);
    } catch (e) {
      developer.log('Lỗi load tour guides: $e', name: 'AddEditTripController');
    }
  }

  /// Chọn ngày khởi hành
  Future<void> selectStartDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedStartDate.value ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(), // Chỉ cho phép chọn từ hôm nay
      lastDate: DateTime.now().add(const Duration(days: 365)), // Trong vòng 1 năm
      locale: const Locale('vi', 'VN'),
    );

    if (picked != null) {
      selectedStartDate.value = picked;
      
      // Auto calculate end date based on tour duration
      if (currentTour.value != null) {
        final duration = currentTour.value!.numberOfDays - 1;
        selectedEndDate.value = picked.add(Duration(days: duration));
      }
      
      // Clear validation errors
      dateError.value = '';
      
      // Re-check guide availability
      _validateGuideAvailability();
    }
  }

  /// Chọn tour guide
  void selectTourGuide(String? guideId) {
    selectedGuideId.value = guideId;
    guideError.value = '';
    _validateGuideAvailability();
  }

  /// Validate guide availability
  Future<void> _validateGuideAvailability() async {
    if (selectedGuideId.value == null || selectedStartDate.value == null) {
      return;
    }

    try {
      final isAvailable = await _isGuideAvailable(
        selectedGuideId.value!,
        selectedStartDate.value!,
        selectedEndDate.value!,
      );

      if (!isAvailable) {
        guideError.value = 'Hướng dẫn viên đã có lịch trong thời gian này.';
      } else {
        guideError.value = '';
      }
    } catch (e) {
      developer.log('Lỗi kiểm tra availability: $e', name: 'AddEditTripController');
    }
  }

  /// Kiểm tra guide có available không
  Future<bool> _isGuideAvailable(String guideId, DateTime startDate, DateTime endDate) async {
    // Skip check nếu đang edit cùng trip
    if (isEditMode.value && editingTrip.value?.tourGuideId == guideId) {
      return true;
    }

    final overlappingTrips = await _tripRepository.getOverlappingTrips(
      guideId,
      startDate,
      endDate,
    );

    return overlappingTrips.isEmpty;
  }

  /// Validate form
  bool _validateForm() {
    bool isValid = true;

    // Validate tour
    if (currentTour.value == null) {
      tourError.value = 'Vui lòng chọn tour.';
      isValid = false;
      return false; // Dừng validation sớm nếu chưa có tour
    } else {
      tourError.value = '';
    }

    // Validate start date
    if (selectedStartDate.value == null) {
      dateError.value = 'Vui lòng chọn ngày khởi hành.';
      isValid = false;
    } else if (selectedStartDate.value!.isBefore(DateTime.now())) {
      dateError.value = 'Ngày khởi hành phải từ hôm nay trở đi.';
      isValid = false;
    } else {
      dateError.value = '';
    }

    // Validate guide selection
    if (selectedGuideId.value == null) {
      guideError.value = 'Vui lòng chọn hướng dẫn viên.';
      isValid = false;
    }

    // Check guide availability error
    if (guideError.value.isNotEmpty) {
      isValid = false;
    }

    return isValid;
  }

  /// Lưu trip
  Future<void> saveTrip() async {
    if (!_validateForm()) {
      return;
    }

    try {
      isLoading.value = true;

      if (isEditMode.value) {
        await _updateTrip();
      } else {
        await _createTrip();
      }

      Get.back(result: true);
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: isEditMode.value ? 'Cập nhật chuyến đi thành công.' : 'Tạo chuyến đi thành công.',
      );
    } catch (e) {
      developer.log('Lỗi lưu trip: $e', name: 'AddEditTripController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể lưu chuyến đi: ${e.toString()}',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Tạo trip mới
  Future<void> _createTrip() async {
    final createdTrip = await _tripRepository.createTrip(
      tour: currentTour.value!,
      tourGuideId: selectedGuideId.value ?? '',
      startDate: selectedStartDate.value!,
    );
    
    // Send notification to assigned guide
    if (selectedGuideId.value != null) {
      await _sendGuideAssignmentNotification(
        selectedGuideId.value!,
        createdTrip,
        currentTour.value!,
      );
    }
  }

  /// Cập nhật trip
  Future<void> _updateTrip() async {
    final updatedTrip = editingTrip.value!.copyWith(
      tourGuideId: selectedGuideId.value,
      tripStartDate: selectedStartDate.value!,
      tripEndDate: selectedEndDate.value!,
    );

    await _tripRepository.updateTrip(updatedTrip);
    
    // Send notification if guide changed
    if (editingTrip.value!.tourGuideId != selectedGuideId.value && selectedGuideId.value != null) {
      await _sendGuideAssignmentNotification(
        selectedGuideId.value!,
        updatedTrip,
        currentTour.value!,
      );
    }
  }

  /// Gửi notification cho guide được assign
  Future<void> _sendGuideAssignmentNotification(
    String guideId,
    Trip trip,
    Tour tour,
  ) async {
    try {
      final notification = NotificationModel(
        notificationId: '', // Will be generated
        recipientType: RecipientType.tour_guide,
        recipientId: guideId,
        notifTitle: 'Bạn được phân công hướng dẫn',
        notifMessage: 'Tour: ${tour.tourName}\nNgày khởi hành: ${DateFormat('dd/MM/yyyy').format(trip.tripStartDate)}',
        notifType: NotificationType.tour_guide_assignment,
        notifAction: 'view_trip',
        notifTargetEntity: 'trip',
        notifTargetEntityId: trip.tripId,
        notifMetadata: {
          'tour_id': tour.tourId,
          'tour_name': tour.tourName,
          'start_date': trip.tripStartDate.toIso8601String(),
        },
        notifIsRead: false,
        notifCreatedAt: DateTime.now(),
      );

      await _notificationRepository.createNotification(notification);
    } catch (e) {
      developer.log('Lỗi gửi notification: $e', name: 'AddEditTripController');
      // Don't throw error - notification failure shouldn't block trip creation
    }
  }

  /// Get tour guide name by ID
  String getTourGuideName(String guideId) {
    final guide = availableGuides.cast<TourGuide?>().firstWhere(
      (g) => g?.tgId == guideId, 
      orElse: () => null
    );
    return guide?.tgFullname ?? 'Unknown';
  }

  /// Get province name by ID
  String getProvinceName(String provinceId) {
    final province = availableProvinces.cast<Province?>().firstWhere(
      (p) => p?.provinceId == provinceId, 
      orElse: () => null
    );
    return province?.provinceName ?? 'Unknown';
  }
  
  /// So sánh chuỗi tiếng Việt (bỏ dấu)
  int _compareVietnamese(String a, String b) {
    // Remove Vietnamese accents for sorting
    final normalizedA = _removeVietnameseAccents(a.toLowerCase());
    final normalizedB = _removeVietnameseAccents(b.toLowerCase());
    return normalizedA.compareTo(normalizedB);
  }
  
  /// Loại bỏ dấu tiếng Việt
  String _removeVietnameseAccents(String str) {
    const vietnameseMap = {
      'àáạảãâầấậhẩẫăằắetẳẵ': 'a',
      'èéẹẻẽêềếệểễ': 'e',
      'ìíịỉĩ': 'i',
      'òóọỏõôồốộổỗơờớợởỡ': 'o',
      'ùúụủũưừứựửữ': 'u',
      'ỳýỵỷỹ': 'y',
      'đ': 'd'
    };
    
    String result = str;
    vietnameseMap.forEach((accented, plain) {
      for (int i = 0; i < accented.length; i++) {
        result = result.replaceAll(accented[i], plain);
      }
    });
    return result;
  }
}