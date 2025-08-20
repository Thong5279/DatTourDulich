//file: lib/features/admin_tour_management/controllers/add_edit_tour_controller.dart
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_image_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_itinerary_model.dart';
import 'package:dat_tour_du_lich/data/models/province_model.dart';
import 'package:dat_tour_du_lich/data/models/destination_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_itinerary_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/destination_repository.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/core/utils/formatters.dart';
import 'package:dat_tour_du_lich/core/widgets/dialog_templates.dart';
import 'package:dat_tour_du_lich/core/utils/enums/tour_status.dart';

/// Controller cho màn hình thêm/sửa tour
///
/// **Chức năng:**
/// - Quản lý state cho form tạo/sửa tour
/// - Xử lý upload/delete ảnh
/// - Quản lý lịch trình theo ngày
/// - Validation đầy đủ theo business rules
/// - Tuân thủ Quy tắc VÀNG: Enhanced enums, transaction safety, logging
class AddEditTourController extends GetxController {
  final TourRepository _tourRepository;
  final TourImageRepository _tourImageRepository;
  final TourItineraryRepository _tourItineraryRepository;
  final ProvinceRepository _provinceRepository;
  final DestinationRepository _destinationRepository;
  final IdGeneratorService _idGenerator;

  AddEditTourController({
    required TourRepository tourRepository,
    required TourImageRepository tourImageRepository,
    required TourItineraryRepository tourItineraryRepository,
    required ProvinceRepository provinceRepository,
    required DestinationRepository destinationRepository,
    required IdGeneratorService idGenerator,
  })  : _tourRepository = tourRepository,
        _tourImageRepository = tourImageRepository,
        _tourItineraryRepository = tourItineraryRepository,
        _provinceRepository = provinceRepository,
        _destinationRepository = destinationRepository,
        _idGenerator = idGenerator;

  @override
  void onInit() {
    super.onInit();
    _initializeControllers();
    _setupListeners();
    
    // Load dữ liệu ban đầu trong microtask để không block UI
    Future.microtask(() => _loadInitialData());
  }

  @override
  void onClose() {
    _disposeControllers();
    super.onClose();
  }

  // =========================================================================
  // STATE MANAGEMENT (45 biến/controllers như kế hoạch)
  // =========================================================================

  /// Form validation key
  final formKey = GlobalKey<FormState>();

  /// Mode và loading states
  final RxBool isEditMode = false.obs;
  final RxString tourId = ''.obs;
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;

  /// TextEditingControllers (11 controllers)
  late final TextEditingController tourNameController;
  late final TextEditingController tourAreaCodeController;
  late final TextEditingController numberOfDaysController;
  late final TextEditingController numberOfNightsController;
  late final TextEditingController tourPriceController;
  late final TextEditingController childPriceRatioController;
  late final TextEditingController babyPriceRatioController;
  late final TextEditingController maxCapacityController;
  late final TextEditingController minCapacityController;
  late final TextEditingController tourDescriptionController;
  late final TextEditingController transportationController;

  /// Province và destination dropdowns
  final Rxn<Province> selectedDepartureProvince = Rxn<Province>();
  final Rxn<Province> selectedArrivalProvince = Rxn<Province>();
  final RxList<Province> provinceList = <Province>[].obs;
  final RxList<Destination> destinationList = <Destination>[].obs;

  /// Tour status và features
  final Rx<TourStatus> selectedTourStatus = TourStatus.draft.obs;
  final RxBool isFeatured = false.obs;

  /// Reactive text cho capacity calculation
  final RxString maxCapacityText = ''.obs;
  final RxInt currentMaxCapacity = 0.obs;

  /// Reactive tracking cho price ratios
  final RxInt currentChildPriceRatio = 70.obs;

  /// Reactive variable cho số ngày để update UI
  final RxInt numberOfDays = 3.obs; // Default 3 ngày như controller
  final RxInt currentNumberOfDays = 3.obs; // Tracking cho UI validation

  /// Transportation Management
  static const List<String> transportationOptions = [
    'Xe du lịch 45 chỗ',
    'Xe du lịch 35 chỗ',
    'Xe du lịch 29 chỗ',
    'Xe du lịch 16 chỗ',
    'Xe giường nằm 44 giường',
    'Máy bay',
  ];

  // Giá trị gợi ý khi auto-fill
  static const Map<String, int> transportationSuggestedCapacity = {
    'Xe du lịch 45 chỗ': 40,
    'Xe du lịch 35 chỗ': 30,
    'Xe du lịch 29 chỗ': 25,
    'Xe du lịch 16 chỗ': 13,
    'Xe giường nằm 44 giường': 38,
    'Máy bay': 40,
  };

  // Giới hạn tối đa thực tế theo số chỗ của phương tiện
  static const Map<String, int> transportationMaxCapacity = {
    'Xe du lịch 45 chỗ': 45,
    'Xe du lịch 35 chỗ': 35,
    'Xe du lịch 29 chỗ': 29,
    'Xe du lịch 16 chỗ': 16,
    'Xe giường nằm 44 giường': 44,
    'Máy bay': 45, // Bằng xe 45 chỗ theo yêu cầu
  };

  final Rx<String?> selectedTransportation = 'Xe du lịch 45 chỗ'.obs;

  /// Image Management (3 lists theo kế hoạch)
  final RxList<TourImage> existingImages = <TourImage>[].obs;
  final RxList<XFile> newImagesToUpload = <XFile>[].obs;
  final RxList<TourImage> imagesToDelete = <TourImage>[].obs;

  /// Itinerary Management - Mảng 2 chiều: [ngày][activities]
  final RxList<List<TourItinerary>> itinerariesByDay =
      <List<TourItinerary>>[].obs;

  /// Filtered destinations theo tỉnh đến
  final RxList<Destination> filteredDestinations = <Destination>[].obs;

  // =========================================================================
  // DATA LOADING METHODS
  // =========================================================================

  /// Load danh sách tỉnh/thành phố
  Future<void> _loadProvinces() async {
    try {
      final startTime = DateTime.now();
      developer.log(
        'Bắt đầu load danh sách tỉnh',
        name: 'AddEditTourController',
      );

      final provinces = await _provinceRepository.getAllProvinces();

      // Sắp xếp theo alphabetical tiếng Việt
      provinceList.value = provinces
        ..sort((a, b) => _vietnameseCompare(a.provinceName, b.provinceName));

      final duration = DateTime.now().difference(startTime).inMilliseconds;
      developer.log(
        'Load thành công ${provinces.length} tỉnh trong ${duration}ms',
        name: 'AddEditTourController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load danh sách tỉnh: $e',
        name: 'AddEditTourController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải danh sách tỉnh: $e',
      );
      rethrow;
    }
  }

  /// Load danh sách destinations
  Future<void> _loadDestinations() async {
    try {
      final startTime = DateTime.now();
      developer.log(
        'Bắt đầu load danh sách destination',
        name: 'AddEditTourController',
      );

      // Subscribe đến stream destinations và lấy first event
      final destinationsStream = _destinationRepository.getAllDestinations();
      final destinations = await destinationsStream.first;
      destinationList.value =
          destinations.where((d) => d.destStatus.value == 'active').toList();

      final duration = DateTime.now().difference(startTime).inMilliseconds;
      developer.log(
        'Load thành công ${destinationList.length} destinations trong ${duration}ms',
        name: 'AddEditTourController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load danh sách destination: $e',
        name: 'AddEditTourController',
      );
      // Không cần show error cho destinations vì không critical
      rethrow;
    }
  }

  /// Set Cần Thơ làm tỉnh khởi hành mặc định (chỉ cho Create mode)
  void _setDefaultDepartureProvince() {
    try {
      // Chỉ set default trong Create mode và khi chưa có selection
      if (!isEditMode.value && selectedDepartureProvince.value == null && provinceList.isNotEmpty) {
        Province? canThoProvince;
        try {
          canThoProvince = provinceList
              .where((p) =>
                  p.provinceName.toLowerCase().contains('cần thơ') ||
                  p.provinceId.toUpperCase().contains('CT') ||
                  p.provinceId == 'PROV_CT')
              .first;
        } catch (e) {
          // Không có tỉnh Cần Thơ
          canThoProvince = null;
        }

        if (canThoProvince != null) {
          selectedDepartureProvince.value = canThoProvince;
          developer.log(
            'Đã set tỉnh khởi hành mặc định: ${canThoProvince.provinceName}',
            name: 'AddEditTourController',
          );
        } else {
          developer.log(
            'Không tìm thấy tỉnh Cần Thơ để set mặc định',
            name: 'AddEditTourController',
          );
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi set tỉnh khởi hành mặc định: $e',
        name: 'AddEditTourController',
      );
    }
  }

  // =========================================================================
  // LISTENERS & REAL-TIME VALIDATION
  // =========================================================================

  /// Listener khi số ngày thay đổi
  void _onDaysChanged() {
    final daysText = numberOfDaysController.text;
    if (daysText.isNotEmpty) {
      final days = int.tryParse(daysText);
      if (days != null && days > 0) {
        // Cập nhật reactive variable để UI Obx nhận diện được
        numberOfDays.value = days;
        currentNumberOfDays.value = days;

        // Tự động set số đêm = số ngày - 1
        final suggestedNights = (days - 1).toString();
        numberOfNightsController.text = suggestedNights;

        // Nếu số đêm hiện tại vượt quá số ngày, điều chỉnh
        final currentNights = int.tryParse(numberOfNightsController.text) ?? 0;
        if (currentNights > days) {
          numberOfNightsController.text = days.toString();
        }

        // Cập nhật itinerary theo số ngày mới
        _adjustItineraryToNumberOfDays(days);
      }
    } else {
      // Reset về default nếu text rỗng
      numberOfDays.value = 1;
      currentNumberOfDays.value = 1;
    }
  }

  /// Validation mối quan hệ ngày/đêm
  void _validateDaysNights() {
    // Logic validation sẽ được handle trong form validator
    // Listener này chỉ để log debug nếu cần
  }

  /// Gợi ý minCapacity dựa trên maxCapacity
  void _suggestMinCapacity() {
    final maxText = maxCapacityController.text;
    if (maxText.isNotEmpty) {
      final max = int.tryParse(maxText);
      if (max != null && max > 0) {
        // Luôn gợi ý minCapacity = 65% của maxCapacity (theo business rule)
        final suggestedMin = (max * 0.65).round();
        minCapacityController.text = suggestedMin.toString();

        developer.log(
          'Gợi ý minCapacity = $suggestedMin (65% của maxCapacity = $max)',
          name: 'AddEditTourController',
        );
      }
    }
  }

  /// Lấy giới hạn capacity từ phương tiện hiện tại
  int? getTransportCapacityLimit() {
    final transportation = selectedTransportation.value;
    if (transportation != null &&
        transportationMaxCapacity.containsKey(transportation)) {
      return transportationMaxCapacity[transportation];
    }
    return null;
  }

  /// Listener khi phương tiện thay đổi -> auto-fill capacity
  void _onTransportationChanged(String? transportation) {
    if (transportation != null &&
        transportationSuggestedCapacity.containsKey(transportation)) {
      final capacity = transportationSuggestedCapacity[transportation]!;

      // Luôn auto-fill khi chọn phương tiện mới
      maxCapacityController.text = capacity.toString();
      maxCapacityText.value = capacity.toString();

      // Trigger minCapacity suggestion
      _suggestMinCapacity();

      developer.log(
        'Auto-fill capacity cho "$transportation": $capacity người',
        name: 'AddEditTourController',
      );
    }
  }

  /// Listener khi tỉnh đến thay đổi -> filter destinations
  void _onArrivalProvinceChanged(Province? province) {
    if (province != null) {
      filteredDestinations.value = destinationList
          .where((dest) => dest.provinceId == province.provinceId)
          .toList()
        ..sort((a, b) => _vietnameseCompare(a.destName, b.destName));

      developer.log(
        'Filtered destinations cho tỉnh ${province.provinceName}: ${filteredDestinations.length} địa điểm',
        name: 'AddEditTourController',
      );
    } else {
      filteredDestinations.clear();
      developer.log(
        'Cleared filtered destinations - chưa chọn tỉnh đến',
        name: 'AddEditTourController',
      );
    }
  }

  /// Format area code thành uppercase
  void _formatAreaCode() {
    final text = tourAreaCodeController.text;
    final upperText = text.toUpperCase();
    if (text != upperText) {
      tourAreaCodeController.value = tourAreaCodeController.value.copyWith(
        text: upperText,
        selection: TextSelection.collapsed(offset: upperText.length),
      );
    }
  }

  /// Điều chỉnh itinerary theo số ngày
  void _adjustItineraryToNumberOfDays(int newDays) {
    final currentDays = itinerariesByDay.length;

    if (newDays > currentDays) {
      // Thêm ngày mới
      for (int i = currentDays; i < newDays; i++) {
        itinerariesByDay.add([]);
      }
      developer.log(
        'Thêm ${newDays - currentDays} ngày vào itinerary',
        name: 'AddEditTourController',
      );
    } else if (newDays < currentDays) {
      // Xóa ngày thừa
      itinerariesByDay.removeRange(newDays, currentDays);
      developer.log(
        'Xóa ${currentDays - newDays} ngày từ itinerary',
        name: 'AddEditTourController',
      );
    }
  }

  // =========================================================================
  // LOAD DATA FOR EDIT MODE
  // =========================================================================

  /// Load toàn bộ dữ liệu tour để edit - theo kế hoạch chi tiết
  Future<void> _loadTourDataForEdit(String tourId) async {
    try {
      isLoading.value = true;

      developer.log(
        'Bắt đầu load dữ liệu tour để edit: $tourId',
        name: 'AddEditTourController',
      );

      // Load song song 3 thứ: tour info, images, itineraries theo kế hoạch
      final results = await Future.wait<dynamic>([
        _tourRepository.getTourById(tourId),
        _tourImageRepository.getImagesForTour(tourId).first,
        _tourItineraryRepository.getItineraryForTour(tourId).first,
      ]);

      final tour = results[0] as Tour?;
      final images = results[1] as List<TourImage>;
      final itineraries = results[2] as List<TourItinerary>;

      if (tour == null) {
        throw Exception('Tour không tồn tại hoặc đã bị xóa');
      }

      developer.log(
        'Load thành công: tour + ${images.length} ảnh + ${itineraries.length} lịch trình',
        name: 'AddEditTourController',
      );

      // Fill data vào controllers theo kế hoạch chi tiết
      _fillTourDataToControllers(tour);

      // Set dropdown selections
      _selectProvincesFromTour(tour);

      // Set tour status và features
      selectedTourStatus.value = tour.tourStatus;
      isFeatured.value = tour.isFeatured;

      // Set images
      existingImages.value = images;

      // Organize itineraries by day
      _organizeItinerariesByDay(itineraries, tour.numberOfDays);

      developer.log(
        'Hoàn thành load dữ liệu edit tour: ${tour.tourName}',
        name: 'AddEditTourController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load dữ liệu tour để edit: $e',
        name: 'AddEditTourController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải dữ liệu tour: $e',
      );

      // Navigate back nếu không load được dữ liệu
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  /// Fill dữ liệu tour vào các controllers
  void _fillTourDataToControllers(Tour tour) {
    tourNameController.text = tour.tourName;
    tourAreaCodeController.text = tour.tourAreaCode;
    numberOfDaysController.text = tour.numberOfDays.toString();
    numberOfNightsController.text = tour.numberOfNights.toString();

    // Sync reactive variable để UI cập nhật ngay lập tức
    numberOfDays.value = tour.numberOfDays;

    // Format giá tour với thousand separators cho hiển thị
    final formatter = NumberFormat('#,###', 'vi_VN');
    tourPriceController.text = formatter.format(tour.tourPrice.toInt());

    // Convert ratios sang phần trăm (0.7 -> 70)
    childPriceRatioController.text =
        (tour.childPriceRatio * 100).toStringAsFixed(0);
    babyPriceRatioController.text =
        (tour.babyPriceRatio * 100).toStringAsFixed(0);

    maxCapacityController.text = tour.maxCapacity.toString();
    minCapacityController.text = tour.minCapacity.toString();
    tourDescriptionController.text = tour.tourDescription;
    transportationController.text = tour.transportation;

    // Sync reactive variable cho transportation (nếu có trong options)
    if (transportationOptions.contains(tour.transportation)) {
      selectedTransportation.value = tour.transportation;
    } else {
      // Nếu transportation cũ không có trong dropdown, giữ nguyên trong textfield
      selectedTransportation.value = null;
    }

    developer.log(
      'Đã fill dữ liệu vào controllers: giá=${tour.tourPrice}, childRatio=${tour.childPriceRatio}',
      name: 'AddEditTourController',
    );
  }

  /// Chọn tỉnh từ tour data
  void _selectProvincesFromTour(Tour tour) {
    // Tìm departure province
    try {
      selectedDepartureProvince.value = provinceList
          .where(
            (p) => p.provinceId == tour.departureProvinceId,
          )
          .first;
    } catch (e) {
      selectedDepartureProvince.value = null;
    }

    // Tìm arrival province
    try {
      selectedArrivalProvince.value = provinceList
          .where(
            (p) => p.provinceId == tour.arrivalProvinceId,
          )
          .first;
    } catch (e) {
      selectedArrivalProvince.value = null;
    }

    if (selectedDepartureProvince.value == null) {
      developer.log(
        'Cảnh báo: Không tìm thấy tỉnh khởi hành ${tour.departureProvinceId}',
        name: 'AddEditTourController',
      );
    }

    if (selectedArrivalProvince.value == null) {
      developer.log(
        'Cảnh báo: Không tìm thấy tỉnh đến ${tour.arrivalProvinceId}',
        name: 'AddEditTourController',
      );
    }
  }

  /// Tổ chức lịch trình theo ngày
  void _organizeItinerariesByDay(
      List<TourItinerary> itineraries, int numberOfDays) {
    // Clear existing
    itinerariesByDay.clear();

    // Khởi tạo mảng rỗng cho mỗi ngày
    for (int day = 1; day <= numberOfDays; day++) {
      itinerariesByDay.add([]);
    }

    // Phân loại itineraries vào từng ngày
    for (final itinerary in itineraries) {
      final dayIndex = itinerary.dateNumber - 1; // Convert 1-based to 0-based
      if (dayIndex >= 0 && dayIndex < itinerariesByDay.length) {
        itinerariesByDay[dayIndex].add(itinerary);
      }
    }

    // Sort activities trong mỗi ngày theo visitOrder
    for (int i = 0; i < itinerariesByDay.length; i++) {
      itinerariesByDay[i].sort((a, b) => a.visitOrder.compareTo(b.visitOrder));
    }

    developer.log(
      'Tổ chức lịch trình: ${itineraries.length} activities -> $numberOfDays ngày',
      name: 'AddEditTourController',
    );
  }

  // =========================================================================
  // IMAGE MANAGEMENT METHODS
  // =========================================================================

  /// Chọn ảnh mới từ Gallery sử dụng CustomImagePickerScreen
  Future<void> pickNewImages() async {
    try {
      final int currentImageCount = totalImageCount;
      const int maxImagesAllowed = 12; // Giới hạn 12 ảnh cho mỗi tour

      if (currentImageCount >= maxImagesAllowed) {
        SnackbarHelper.showWarning(
          title: 'Giới hạn ảnh',
          message:
              'Bạn chỉ có thể chọn tối đa $maxImagesAllowed ảnh cho một tour',
        );
        return;
      }

      final int remainingSlots = maxImagesAllowed - currentImageCount;

      developer.log(
        'Mở CustomImagePickerScreen. Có thể chọn: $remainingSlots ảnh',
        name: 'AddEditTourController',
      );

      // Điều hướng đến custom image picker
      final result = await Get.toNamed(
        '/custom-image-picker',
        arguments: {
          'maxImages': remainingSlots,
          'currentImages':
              newImagesToUpload.map((xFile) => File(xFile.path)).toList(),
        },
      );

      // Xử lý kết quả trả về
      if (result != null && result is List<File>) {
        if (result.isNotEmpty) {
          // Convert File sang XFile và thêm vào danh sách
          final List<XFile> newXFiles =
              result.map((file) => XFile(file.path)).toList();

          // Lọc bỏ các ảnh đã được chọn trước đó
          final List<XFile> uniqueNewImages = [];
          for (final xFile in newXFiles) {
            final alreadyExists = newImagesToUpload.any(
              (existingXFile) => existingXFile.path == xFile.path,
            );

            if (!alreadyExists) {
              uniqueNewImages.add(xFile);
            }
          }

          // Thêm ảnh mới vào danh sách
          if (uniqueNewImages.isNotEmpty) {
            newImagesToUpload.addAll(uniqueNewImages);

            developer.log(
              'Đã chọn ${uniqueNewImages.length} ảnh mới. Tổng: $totalImageCount',
              name: 'AddEditTourController',
            );
          }
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi chọn ảnh: $e',
        name: 'AddEditTourController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể chọn ảnh: $e',
      );
    }
  }

  /// Xóa ảnh mới khỏi danh sách (chưa upload)
  void removeNewImage(int index) {
    try {
      if (index >= 0 && index < newImagesToUpload.length) {
        final removedImage = newImagesToUpload[index];
        newImagesToUpload.removeAt(index);

        developer.log(
          'Đã xóa ảnh mới tại index $index: ${removedImage.path}',
          name: 'AddEditTourController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi xóa ảnh mới: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Đánh dấu ảnh existing để xóa
  void deleteExistingImage(int index) {
    try {
      if (index >= 0 && index < existingImages.length) {
        final imageToDelete = existingImages[index];

        // Thêm vào danh sách xóa
        imagesToDelete.add(imageToDelete);

        // Xóa khỏi danh sách hiển thị
        existingImages.removeAt(index);

        developer.log(
          'Đánh dấu xóa ảnh existing: ${imageToDelete.tourImageId}',
          name: 'AddEditTourController',
        );

        SnackbarHelper.showSuccess(
          title: 'Thành công',
          message: 'Đã đánh dấu xóa ảnh (sẽ xóa khi lưu)',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi đánh dấu xóa ảnh: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Set ảnh existing làm default
  Future<void> setDefaultImage(TourImage image) async {
    try {
      if (!isEditMode.value || tourId.value.isEmpty) {
        SnackbarHelper.showWarning(
          title: 'Cảnh báo',
          message: 'Chỉ có thể set ảnh mặc định cho tour đã lưu',
        );
        return;
      }

      developer.log(
        'Set ảnh default: ${image.tourImageId}',
        name: 'AddEditTourController',
      );

      // Gọi repository để set default image
      await _tourImageRepository.setDefaultImageForTour(
        tourId: tourId.value,
        newDefaultImageId: image.tourImageId,
      );

      // Cập nhật trạng thái local
      for (int i = 0; i < existingImages.length; i++) {
        existingImages[i] = existingImages[i].copyWith(
          isDefault: existingImages[i].tourImageId == image.tourImageId,
        );
      }

      developer.log(
        'Đã set ảnh default thành công: ${image.tourImageId}',
        name: 'AddEditTourController',
      );

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Đã đặt làm ảnh đại diện',
      );
    } catch (e) {
      developer.log(
        'Lỗi set ảnh default: $e',
        name: 'AddEditTourController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể đặt ảnh đại diện: $e',
      );
    }
  }

  /// Lấy tổng số ảnh (existing + new)
  int get totalImageCount => existingImages.length + newImagesToUpload.length;

  // =========================================================================
  // ITINERARY MANAGEMENT METHODS
  // =========================================================================

  /// Thêm activity mới vào ngày cụ thể
  void addActivityToDay(int dayIndex) {
    try {
      if (dayIndex >= 0 && dayIndex < itinerariesByDay.length) {
        // Tạo activity mới với visitOrder tiếp theo
        final newActivity = TourItinerary.empty().copyWith(
          dateNumber: dayIndex + 1, // Convert 0-based to 1-based
          visitOrder: itinerariesByDay[dayIndex].length + 1,
        );

        itinerariesByDay[dayIndex].add(newActivity);

        // Trigger reactive update cho UI
        itinerariesByDay.refresh();

        developer.log(
          'Thêm activity mới vào ngày ${dayIndex + 1}, visitOrder: ${newActivity.visitOrder}',
          name: 'AddEditTourController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi thêm activity: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Xóa activity khỏi ngày cụ thể với confirmation dialog
  Future<void> removeActivityFromDay(int dayIndex, int activityIndex) async {
    try {
      if (dayIndex >= 0 &&
          dayIndex < itinerariesByDay.length &&
          activityIndex >= 0 &&
          activityIndex < itinerariesByDay[dayIndex].length) {
        final activityToDelete = itinerariesByDay[dayIndex][activityIndex];

        developer.log(
          'Yêu cầu xóa activity từ ngày ${dayIndex + 1}: ${activityToDelete.activityDescription}',
          name: 'AddEditTourController',
        );

        // Show confirmation dialog
        final confirmed = await DialogTemplates.showDeleteActivityDialog(
          activityName: activityToDelete.activityDescription,
        );

        if (!confirmed) {
          developer.log(
            'Người dùng hủy xóa activity: ${activityToDelete.activityDescription}',
            name: 'AddEditTourController',
          );
          return;
        }

        // Proceed with deletion if confirmed
        itinerariesByDay[dayIndex].removeAt(activityIndex);

        // Cập nhật lại visitOrder cho các activities còn lại
        _reorderActivitiesInDay(dayIndex);

        // Trigger reactive update cho UI
        itinerariesByDay.refresh();

        developer.log(
          'Xóa activity thành công từ ngày ${dayIndex + 1}: ${activityToDelete.activityDescription}',
          name: 'AddEditTourController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi xóa activity: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Di chuyển activity lên/xuống trong cùng ngày
  void moveActivity(int dayIndex, int oldIndex, int newIndex) {
    try {
      if (dayIndex >= 0 && dayIndex < itinerariesByDay.length) {
        final activities = itinerariesByDay[dayIndex];

        if (oldIndex >= 0 &&
            oldIndex < activities.length &&
            newIndex >= 0 &&
            newIndex < activities.length) {
          // Di chuyển activity
          final activity = activities.removeAt(oldIndex);
          activities.insert(newIndex, activity);

          // Cập nhật lại visitOrder
          _reorderActivitiesInDay(dayIndex);

          // Trigger reactive update cho UI
          itinerariesByDay.refresh();

          developer.log(
            'Di chuyển activity trong ngày ${dayIndex + 1}: $oldIndex -> $newIndex',
            name: 'AddEditTourController',
          );
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi di chuyển activity: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Cập nhật thông tin activity
  void updateActivity(
    int dayIndex,
    int activityIndex, {
    String? destId,
    String? activityDescription,
  }) {
    try {
      if (dayIndex >= 0 &&
          dayIndex < itinerariesByDay.length &&
          activityIndex >= 0 &&
          activityIndex < itinerariesByDay[dayIndex].length) {
        final currentActivity = itinerariesByDay[dayIndex][activityIndex];
        final updatedActivity = currentActivity.copyWith(
          destId: destId ?? currentActivity.destId,
          activityDescription:
              activityDescription ?? currentActivity.activityDescription,
        );

        itinerariesByDay[dayIndex][activityIndex] = updatedActivity;

        // Trigger reactive update cho UI
        itinerariesByDay.refresh();

        developer.log(
          'Cập nhật activity ngày ${dayIndex + 1}, activity ${activityIndex + 1}',
          name: 'AddEditTourController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi cập nhật activity: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Sắp xếp lại visitOrder cho activities trong một ngày
  void _reorderActivitiesInDay(int dayIndex) {
    if (dayIndex >= 0 && dayIndex < itinerariesByDay.length) {
      for (int i = 0; i < itinerariesByDay[dayIndex].length; i++) {
        final activity = itinerariesByDay[dayIndex][i];
        itinerariesByDay[dayIndex][i] = activity.copyWith(visitOrder: i + 1);
      }
    }
  }

  /// Lấy tổng số activities trong tất cả các ngày
  int get totalActivityCount {
    int total = 0;
    for (final dayActivities in itinerariesByDay) {
      total += dayActivities.length;
    }
    return total;
  }

  /// Kiểm tra xem có activity nào chưa điền destination hay description không
  bool get hasIncompleteActivities {
    for (final dayActivities in itinerariesByDay) {
      for (final activity in dayActivities) {
        if (activity.destId.isEmpty || activity.activityDescription.isEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  /// Lấy destination name từ ID
  String getDestinationName(String destId) {
    if (destId.isEmpty) return '';

    try {
      final destination = destinationList
          .where(
            (d) => d.destId == destId,
          )
          .first;
      return destination.destName;
    } catch (e) {
      return 'Destination không tìm thấy';
    }
  }

  // =========================================================================
  // MAIN SAVE METHOD
  // =========================================================================

  /// Xử lý khi nhấn nút Save (tạo mới hoặc cập nhật)
  ///
  /// **Workflow mới:**
  /// - Create mode: Nhận parameter isPublishing để xác định draft hay active
  /// - Edit mode: Luôn validation nghiêm ngặt, status lấy từ selectedTourStatus
  ///
  /// **Tuân thủ Quy tắc VÀNG:**
  /// - Transaction safety cho multi-document operations
  /// - Comprehensive validation theo business rules
  /// - Enhanced enum usage với .value và .fromString()
  /// - Vietnamese error messages
  /// - Detailed logging
  Future<void> onSaveButtonPressed({bool isPublishing = false}) async {
    try {
      // 1. Xác định validation level và status dựa trên target status
      TourStatus targetStatus;
      bool useStrictValidation;

      if (isEditMode.value) {
        // Edit mode: Validation dựa trên target status được chọn trong dropdown
        targetStatus = selectedTourStatus.value;
        useStrictValidation = (targetStatus != TourStatus.draft);

        developer.log(
          'Edit mode: Target status = ${targetStatus.value}, Validation level = ${useStrictValidation ? "Strict" : "Basic"}',
          name: 'AddEditTourController',
        );

        developer.log(
          'Logic: Draft allows incomplete data, Active/Inactive requires full validation',
          name: 'AddEditTourController',
        );
      } else {
        // Create mode: Validation và status dựa trên isPublishing (giữ nguyên logic cũ)
        useStrictValidation = isPublishing;
        targetStatus = isPublishing ? TourStatus.active : TourStatus.draft;

        developer.log(
          'Create mode: isPublishing = $isPublishing, Target status = ${targetStatus.value}, Validation level = ${useStrictValidation ? "Strict" : "Basic"}',
          name: 'AddEditTourController',
        );
      }

      // 2. Validation phù hợp với mode
      if (!_validateFields(useStrictValidation)) {
        return; // Error messages đã được show trong _validateFields()
      }

      isSaving.value = true;

      // 3. Set status trước khi lưu
      selectedTourStatus.value = targetStatus;

      developer.log(
        'Bắt đầu lưu tour - Mode: ${isEditMode.value ? "Edit" : "Create"}, Status: ${targetStatus.value}',
        name: 'AddEditTourController',
      );

      if (isEditMode.value) {
        await _updateExistingTour();
      } else {
        await _createNewTour();
      }

      developer.log(
        'Lưu tour thành công với status: ${targetStatus.value}',
        name: 'AddEditTourController',
      );

      // 4. Success message phù hợp với status đích
      String successMessage;
      if (isEditMode.value) {
        final statusName = targetStatus == TourStatus.active
            ? 'hoạt động'
            : targetStatus == TourStatus.inactive
                ? 'tạm dừng'
                : 'nháp';
        successMessage = 'Đã cập nhật tour (trạng thái: $statusName)';
      } else {
        successMessage =
            isPublishing ? 'Đã tạo và đăng tour' : 'Đã lưu tour nháp';
      }

      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: successMessage,
      );

      // Navigate to specific tab based on tour status
      _navigateToTourListWithTab();
    } catch (e) {
      developer.log(
        'Lỗi lưu tour: $e',
        name: 'AddEditTourController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể lưu tour: $e',
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Validation fields theo level (nghiêm ngặt hoặc lỏng lẻo)
  ///
  /// [useStrictValidation] = true: Validate tất cả (cho active/edit)
  /// [useStrictValidation] = false: Validate cơ bản (cho draft)
  bool _validateFields(bool useStrictValidation) {
    // 1. Basic validation - luôn bắt buộc
    if (!formKey.currentState!.validate()) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Vui lòng kiểm tra và điền các trường bị tô đỏ',
      );
      return false;
    }

    // 2. Validate dropdowns - luôn bắt buộc
    if (selectedDepartureProvince.value == null) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Vui lòng chọn tỉnh khởi hành',
      );
      return false;
    }

    if (selectedArrivalProvince.value == null) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Vui lòng chọn tỉnh đến',
      );
      return false;
    }

    // 3. Validate price ratios relationship - luôn bắt buộc
    final childRatio = double.tryParse(childPriceRatioController.text) ?? 0;
    final babyRatio = double.tryParse(babyPriceRatioController.text) ?? 0;

    if (childRatio < babyRatio) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Tỷ lệ giá trẻ em không được thấp hơn tỷ lệ giá em bé',
      );
      return false;
    }

    // 4. Validate capacity relationship - luôn bắt buộc
    final maxCap = int.tryParse(maxCapacityController.text) ?? 0;
    final minCap = int.tryParse(minCapacityController.text) ?? 0;

    if (minCap > maxCap) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Sức chứa tối thiểu không được lớn hơn sức chứa tối đa',
      );
      return false;
    }

    // 5. Strict validation cho publish/edit - có thể bỏ qua cho draft
    if (useStrictValidation) {
      // 5.1. Validate images (ít nhất 1 ảnh)
      if (totalImageCount == 0) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Tour phải có ít nhất 1 ảnh để đăng',
        );
        return false;
      }

      // 5.2. Validate itinerary (ít nhất 1 activity)
      if (totalActivityCount == 0) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Tour phải có ít nhất 1 hoạt động trong lịch trình để đăng',
        );
        return false;
      }

      // 5.3. Validate incomplete activities
      if (hasIncompleteActivities) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message:
              'Vui lòng điền đầy đủ thông tin cho tất cả hoạt động trong lịch trình để đăng',
        );
        return false;
      }
    }

    developer.log(
      'Validation thành công - Level: ${useStrictValidation ? "Strict" : "Basic"}',
      name: 'AddEditTourController',
    );

    return true;
  }

  /// Tạo tour mới
  Future<void> _createNewTour() async {
    try {
      // 1. Build Tour object
      final newTour = await _buildTourFromForm();

      // 2. Tạo tour trong database với đúng status từ form
      final createdTour = await _tourRepository.createTour(
        tourName: newTour.tourName,
        departureProvinceId: newTour.departureProvinceId,
        arrivalProvinceId: newTour.arrivalProvinceId,
        tourAreaCode: newTour.tourAreaCode,
        numberOfDays: newTour.numberOfDays,
        numberOfNights: newTour.numberOfNights,
        tourPrice: newTour.tourPrice,
        maxCapacity: newTour.maxCapacity,
        minCapacity: newTour.minCapacity,
        tourDescription: newTour.tourDescription,
        transportation: newTour.transportation,
        childPriceRatio: newTour.childPriceRatio,
        babyPriceRatio: newTour.babyPriceRatio,
        isFeatured: newTour.isFeatured,
        initialStatus: newTour.tourStatus, // 🔥 FIX: Pass target status from form
      );

      // 3. Upload và save images
      await _saveImages(createdTour.tourId);

      // 4. Save itineraries
      await _saveItineraries(createdTour.tourId);

      // Update local state
      tourId.value = createdTour.tourId;
      isEditMode.value = true;
    } catch (e) {
      developer.log(
        'Lỗi tạo tour: $e',
        name: 'AddEditTourController',
      );
      rethrow;
    }
  }

  /// Cập nhật tour existing với selective field update
  Future<void> _updateExistingTour() async {
    try {
      // 1. Build selective update data instead of full tour object
      final updateData = await _buildSelectiveUpdateData();

      developer.log(
        'Cập nhật tour với selective fields: ${updateData.keys.join(', ')}',
        name: 'AddEditTourController',
      );

      // 2. Update tour trong database với chỉ những field có thể edit
      await _tourRepository.updateTour(
        tourId: tourId.value,
        updateData: updateData,
      );

      // 3. Handle image changes
      await _handleImageChanges();

      // 4. Update itineraries
      await _updateItineraries();
    } catch (e) {
      developer.log(
        'Lỗi cập nhật tour: $e',
        name: 'AddEditTourController',
      );
      rethrow;
    }
  }

  /// Build selective update data chỉ với những field có thể edit
  /// 
  /// **🔥 CRITICAL FIX**: Chỉ update những field được phép chỉnh sửa,
  /// KHÔNG touch vào những field lịch sử như tourRatingAvg, bookingCount, ratingCount
  /// 
  /// **Fields được phép edit:**
  /// - Basic info: tourName, tourAreaCode, numberOfDays, numberOfNights
  /// - Pricing: tourPrice, childPriceRatio, babyPriceRatio  
  /// - Capacity: maxCapacity, minCapacity
  /// - Content: tourDescription, transportation
  /// - Business: tourStatus, isFeatured
  /// - Location: departureProvinceId, arrivalProvinceId
  /// 
  /// **Fields KHÔNG được touch (preserved):**
  /// - Historical data: tourRatingAvg, bookingCount, ratingCount
  /// - Audit fields: tourCreatedAt (chỉ update tourUpdatedAt)
  Future<Map<String, dynamic>> _buildSelectiveUpdateData() async {
    // Parse form data
    final priceText = tourPriceController.text.replaceAll('.', '');
    final tourPrice = double.parse(priceText);
    final childRatio = double.parse(childPriceRatioController.text) / 100;
    final babyRatio = double.parse(babyPriceRatioController.text) / 100;

    // Build ONLY editable fields
    final updateData = <String, dynamic>{
      // Basic tour info
      'tour_name': tourNameController.text.trim(),
      'tour_area_code': tourAreaCodeController.text.trim().toUpperCase(),
      'number_of_days': int.parse(numberOfDaysController.text),
      'number_of_nights': int.parse(numberOfNightsController.text),
      
      // Pricing info  
      'tour_price': tourPrice,
      'child_price_ratio': childRatio,
      'baby_price_ratio': babyRatio,
      
      // Capacity info
      'max_capacity': int.parse(maxCapacityController.text),
      'min_capacity': int.parse(minCapacityController.text),
      
      // Content info
      'tour_description': tourDescriptionController.text.trim(),
      'transportation': selectedTransportation.value ?? transportationController.text.trim(),
      
      // Business info
      'tour_status': selectedTourStatus.value.value, // Using enhanced enum .value
      'is_featured': isFeatured.value,
      
      // Location info
      'departure_province_id': selectedDepartureProvince.value!.provinceId,
      'arrival_province_id': selectedArrivalProvince.value!.provinceId,
      
      // Audit field - only update timestamp
      'tour_updated_at': DateTime.now(),
    };

    developer.log(
      'Built selective update data với ${updateData.length} fields có thể edit',
      name: 'AddEditTourController',
    );

    return updateData;
  }

  /// Build Tour object từ form data
  Future<Tour> _buildTourFromForm() async {
    // Loại bỏ dấu phân cách nghìn trước khi parse
    final priceText = tourPriceController.text.replaceAll('.', '');
    final tourPrice = double.parse(priceText);
    final childRatio = double.parse(childPriceRatioController.text) / 100;
    final babyRatio = double.parse(babyPriceRatioController.text) / 100;

    // Lấy original tour để preserve historical data
    Tour? originalTour;
    if (isEditMode.value && tourId.value.isNotEmpty) {
      try {
        originalTour = await _tourRepository.getTourById(tourId.value);
      } catch (e) {
        developer.log(
          'Cảnh báo: Không thể lấy original tour để preserve history: $e',
          name: 'AddEditTourController',
        );
      }
    }

    return Tour(
      tourId: tourId.value, // Empty cho create mode
      departureProvinceId: selectedDepartureProvince.value!.provinceId,
      arrivalProvinceId: selectedArrivalProvince.value!.provinceId,
      tourName: tourNameController.text.trim(),
      tourAreaCode: tourAreaCodeController.text.trim().toUpperCase(),
      numberOfDays: int.parse(numberOfDaysController.text),
      numberOfNights: int.parse(numberOfNightsController.text),
      // 🔥 CRITICAL FIX: Preserve historical data for edit mode
      tourRatingAvg: originalTour?.tourRatingAvg ?? 0.0,
      ratingCount: originalTour?.ratingCount ?? 0,
      bookingCount: originalTour?.bookingCount ?? 0,
      tourPrice: tourPrice,
      childPriceRatio: childRatio,
      babyPriceRatio: babyRatio,
      maxCapacity: int.parse(maxCapacityController.text),
      minCapacity: int.parse(minCapacityController.text),
      tourDescription: tourDescriptionController.text.trim(),
      transportation:
          selectedTransportation.value ?? transportationController.text.trim(),
      tourStatus: selectedTourStatus.value,
      isFeatured: isFeatured.value,
      // 🔥 CRITICAL FIX: Preserve creation date for edit mode
      tourCreatedAt: originalTour?.tourCreatedAt ?? DateTime.now(),
      tourUpdatedAt: DateTime.now(),
    );
  }

  /// Xử lý upload/delete images
  Future<void> _saveImages(String tourId) async {
    // Upload new images
    if (newImagesToUpload.isNotEmpty) {
      await _tourImageRepository.uploadAndCreateImages(
        tourId: tourId,
        filePaths: newImagesToUpload.map((xFile) => xFile.path).toList(),
      );
      newImagesToUpload.clear();
    }
  }

  /// Xử lý thay đổi ảnh trong edit mode
  Future<void> _handleImageChanges() async {
    // 1. Delete marked images
    if (imagesToDelete.isNotEmpty) {
      for (final image in imagesToDelete) {
        await _tourImageRepository.deleteImage(image);
      }
      imagesToDelete.clear();
    }

    // 2. Upload new images
    await _saveImages(tourId.value);
  }

  /// Lưu itineraries cho tour mới
  Future<void> _saveItineraries(String tourId) async {
    final allItineraries = <TourItinerary>[];

    // Collect all activities with proper tourId
    for (int dayIndex = 0; dayIndex < itinerariesByDay.length; dayIndex++) {
      for (final activity in itinerariesByDay[dayIndex]) {
        allItineraries.add(activity.copyWith(tourId: tourId));
      }
    }

    // Batch create all itineraries
    if (allItineraries.isNotEmpty) {
      await _tourItineraryRepository.createOrUpdateItinerariesForTour(
        tourId: tourId,
        itineraries: allItineraries,
      );
    }
  }

  /// Cập nhật itineraries cho tour existing
  Future<void> _updateItineraries() async {
    // Simple approach: Delete all existing và recreate
    // Tối ưu hơn: Compare và chỉ update differences, nhưng phức tạp hơn

    // 1. Delete all existing itineraries
    await _tourItineraryRepository.deleteItinerariesForTour(tourId.value);

    // 2. Create new ones
    await _saveItineraries(tourId.value);
  }

  // =========================================================================
  // SETUP METHODS
  // =========================================================================

  /// Khởi tạo tất cả TextEditingControllers
  void _initializeControllers() {
    tourNameController = TextEditingController();
    tourAreaCodeController = TextEditingController();
    numberOfDaysController = TextEditingController(text: '3'); // Default 3 ngày
    numberOfNightsController =
        TextEditingController(text: '2'); // Default 2 đêm
    tourPriceController = TextEditingController();
    childPriceRatioController =
        TextEditingController(text: '70'); // Default 70%
    babyPriceRatioController = TextEditingController(text: '0'); // Default 0%
    maxCapacityController = TextEditingController();
    minCapacityController = TextEditingController();
    tourDescriptionController = TextEditingController();
    transportationController = TextEditingController();

    // Auto-fill capacity với phương tiện mặc định
    _onTransportationChanged(selectedTransportation.value);

    developer.log(
      'Khởi tạo thành công tất cả TextEditingController và auto-fill capacity',
      name: 'AddEditTourController',
    );
  }

  /// Setup listeners cho reactive behavior
  void _setupListeners() {
    // Listener cho số ngày thay đổi -> tự động cập nhật số đêm và itinerary
    numberOfDaysController.addListener(_onDaysChanged);
    numberOfNightsController.addListener(_validateDaysNights);

    // Listener cho maxCapacity -> gợi ý minCapacity và update reactive text cho UI
    maxCapacityController.addListener(() {
      maxCapacityText.value = maxCapacityController.text;
      // Update reactive maxCapacity cho validation
      final max = int.tryParse(maxCapacityController.text);
      currentMaxCapacity.value = max ?? 0;
      _suggestMinCapacity();
    });

    // Listener cho area code -> tự động uppercase
    tourAreaCodeController.addListener(_formatAreaCode);

    // Listener cho childPriceRatio -> update reactive tracking
    childPriceRatioController.addListener(() {
      final childRatio = int.tryParse(childPriceRatioController.text);
      currentChildPriceRatio.value = childRatio ?? 70;
    });

    // Listener cho transportation -> auto-fill capacity
    selectedTransportation.listen(_onTransportationChanged);

    // Listener cho arrival province -> filter destinations
    selectedArrivalProvince.listen(_onArrivalProvinceChanged);

    // Trigger ngay lập tức nếu đã có tỉnh đến được chọn
    if (selectedArrivalProvince.value != null) {
      _onArrivalProvinceChanged(selectedArrivalProvince.value);
    }

    developer.log(
      'Setup listeners cho các TextEditingController và reactive variables',
      name: 'AddEditTourController',
    );
  }

  /// Load dữ liệu ban đầu với parallel loading optimization
  Future<void> _loadInitialData() async {
    try {
      final totalStartTime = DateTime.now();
      
      // Kiểm tra edit mode từ arguments trước
      final args = Get.arguments;
      if (args != null && args['tourId'] != null) {
        isEditMode.value = true;
        tourId.value = args['tourId'];
        developer.log(
          'Edit mode: tourId = ${tourId.value}',
          name: 'AddEditTourController',
        );
        
        // SEQUENTIAL loading cho Edit mode (để đảm bảo dependencies)
        developer.log(
          'Edit mode: Sử dụng sequential loading để đảm bảo an toàn dependencies',
          name: 'AddEditTourController',
        );
        
        await _loadProvinces();
        await _loadDestinations();
        await _loadTourDataForEdit(tourId.value);
        
      } else {
        // PARALLEL loading cho Create mode (an toàn và nhanh hơn)
        developer.log(
          'Create mode: Sử dụng parallel loading để tối ưu hiệu năng',
          name: 'AddEditTourController',
        );
        
        // Load provinces và destinations song song
        await Future.wait([
          _loadProvinces(),
          _loadDestinations(),
        ]);
        
        // Set default province sau khi load xong
        _setDefaultDepartureProvince();
        
        // Khởi tạo itinerary cho số ngày mặc định
        final defaultDays = int.tryParse(numberOfDaysController.text) ?? 3;
        _initializeItineraryForDays(defaultDays);
        
        developer.log(
          'Create mode: khởi tạo itinerary cho $defaultDays ngày',
          name: 'AddEditTourController',
        );
      }
      
      // Log tổng thời gian
      final totalDuration = DateTime.now().difference(totalStartTime).inMilliseconds;
      developer.log(
        'Hoàn thành load dữ liệu ban đầu trong ${totalDuration}ms (${isEditMode.value ? "Edit" : "Create"} mode)',
        name: 'AddEditTourController',
      );
      
    } catch (e) {
      developer.log(
        'Lỗi load dữ liệu ban đầu: $e',
        name: 'AddEditTourController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải dữ liệu. Vui lòng thử lại.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Khởi tạo itinerary rỗng cho số ngày chỉ định
  void _initializeItineraryForDays(int numberOfDays) {
    try {
      // Clear existing itineraries
      itinerariesByDay.clear();

      // Tạo itinerary rỗng cho số ngày chỉ định
      for (int i = 0; i < numberOfDays; i++) {
        itinerariesByDay.add([]);
      }

      developer.log(
        'Khởi tạo itinerary cho $numberOfDays ngày',
        name: 'AddEditTourController',
      );
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo itinerary: $e',
        name: 'AddEditTourController',
      );
    }
  }

  /// Dispose tất cả controllers
  void _disposeControllers() {
    tourNameController.dispose();
    tourAreaCodeController.dispose();
    numberOfDaysController.dispose();
    numberOfNightsController.dispose();
    tourPriceController.dispose();
    childPriceRatioController.dispose();
    babyPriceRatioController.dispose();
    maxCapacityController.dispose();
    minCapacityController.dispose();
    tourDescriptionController.dispose();
    transportationController.dispose();
  }

  // =========================================================================
  // HELPER METHODS
  // =========================================================================

  /// Helper method để so sánh chuỗi tiếng Việt theo thứ tự alphabetical
  int _vietnameseCompare(String a, String b) {
    // Chuẩn hóa chuỗi để so sánh đúng với tiếng Việt có dấu
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  /// Kiểm tra địa điểm có bị trùng trong toàn bộ tour không
  ///
  /// Returns: Map với 'day' và 'activity' nếu tìm thấy trùng, null nếu không trùng
  Map<String, int>? findDuplicateDestination(
    String destId,
    int currentDay,
    int currentActivity,
  ) {
    try {
      for (int day = 0; day < itinerariesByDay.length; day++) {
        for (int activity = 0;
            activity < itinerariesByDay[day].length;
            activity++) {
          // Skip chính activity đang edit
          if (day == currentDay && activity == currentActivity) continue;

          final activityDestId = itinerariesByDay[day][activity].destId;
          if (activityDestId != null && activityDestId == destId) {
            return {
              'day': day + 1, // Convert 0-based to 1-based for display
              'activity': activity + 1,
            };
          }
        }
      }

      return null; // Không tìm thấy trùng lặp
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra địa điểm trùng: $e',
        name: 'AddEditTourController',
      );
      return null;
    }
  }

  /// Điều hướng đến AdminTourListScreen với tab tương ứng
  void _navigateToTourListWithTab() {
    // Xác định tab index dựa trên selectedTourStatus
    int tabIndex;
    switch (selectedTourStatus.value) {
      case TourStatus.active:
        tabIndex = 0; // Tab "Hoạt động"
        break;
      case TourStatus.inactive:
        tabIndex = 1; // Tab "Tạm dừng"
        break;
      case TourStatus.draft:
        tabIndex = 2; // Tab "Bản nháp"
        break;
    }

    // Navigate với tab index
    Get.offAllNamed(
      '/admin/tour-management',
      arguments: {'initialTabIndex': tabIndex},
    );
  }
}
