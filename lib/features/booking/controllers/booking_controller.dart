import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';

import '../../../data/models/booking_model.dart';
import '../../../data/models/tourist_model.dart';
import '../../../data/models/trip_model.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/promotion_model.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/models/notification_model.dart';
import '../../../data/repositories/booking_repository.dart';
import '../../../data/repositories/tourist_repository.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/repositories/tour_repository.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/repositories/promotion_repository.dart';
import '../../../data/repositories/applied_promotion_repository.dart';
import '../../../core/utils/enums/index.dart';
import '../../../core/services/id_generator_service.dart';
import '../../../core/constants/app_constants.dart';
//import '../../../core/utils/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/dialog_templates.dart';
import '../../../routes/app_routes.dart';
import '../../main/main_controller.dart';

/// Controller nhỏ để quản lý state của mỗi form hành khách
class TouristController extends GetxController {
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController nationalIdController = TextEditingController();
  final Rxn<DateTime> dateOfBirth = Rxn<DateTime>();
  final RxBool gender = true.obs;

  /// Form key cho validation
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  /// Getter để tính tuổi, phục vụ cho validation
  int get age {
    if (dateOfBirth.value == null) return 0;
    // Logic tính tuổi chính xác
    final now = DateTime.now(); // Hoặc ngày khởi hành của trip
    int age = now.year - dateOfBirth.value!.year;
    if (now.month < dateOfBirth.value!.month ||
        (now.month == dateOfBirth.value!.month &&
            now.day < dateOfBirth.value!.day)) {
      age--;
    }
    return age;
  }

  /// Build Tourist object từ data hiện tại
  Tourist buildTouristObject() {
    return Tourist(
      touristId: '', // Sẽ được generate sau trong TouristRepository
      bookingId: '', // Sẽ được gán sau trong TouristRepository
      touristFullname: fullNameController.text.trim(),
      touristPhone: phoneController.text.trim(),
      touristNationalId: nationalIdController.text.trim(),
      touristDateOfBirth: dateOfBirth.value!,
      touristGender: gender.value,
    );
  }

  @override
  void onClose() {
    fullNameController.dispose();
    phoneController.dispose();
    nationalIdController.dispose();
    super.onClose();
  }
}

class BookingController extends GetxController {
  // Dependencies
  final BookingRepository _bookingRepository;
  final TouristRepository _touristRepository;
  final TripRepository _tripRepository;
  final TourRepository _tourRepository;
  final CustomerRepository _customerRepository;
  final NotificationRepository _notificationRepository;
  final PromotionRepository _promotionRepository;
  final AppliedPromotionRepository _appliedPromotionRepository;
  final IdGeneratorService _idGenerator;
  final MainController _mainController;

  /// Constructor với dependency injection
  BookingController({
    required BookingRepository bookingRepository,
    required TouristRepository touristRepository,
    required TripRepository tripRepository,
    required TourRepository tourRepository,
    required CustomerRepository customerRepository,
    required NotificationRepository notificationRepository,
    required PromotionRepository promotionRepository,
    required AppliedPromotionRepository appliedPromotionRepository,
    required IdGeneratorService idGenerator,
    required MainController mainController,
  })  : _bookingRepository = bookingRepository,
        _touristRepository = touristRepository,
        _tripRepository = tripRepository,
        _tourRepository = tourRepository,
        _customerRepository = customerRepository,
        _notificationRepository = notificationRepository,
        _promotionRepository = promotionRepository,
        _appliedPromotionRepository = appliedPromotionRepository,
        _idGenerator = idGenerator,
        _mainController = mainController;

  // State Management
  final RxBool isLoading = false.obs;
  final Rxn<Trip> currentTrip = Rxn<Trip>();
  final Rxn<Tour> currentTour = Rxn<Tour>();

  // Payment requirement message (simplified)
  final RxString paymentRequirementMessage = ''.obs;

  // Computed Properties - Capacity
  int get availableCapacity =>
      (currentTour.value?.maxCapacity ?? 0) -
      (currentTrip.value?.currentCapacity ?? 0);

  bool get canIncrement =>
      (numberOfAdults.value + numberOfChildren.value + numberOfBabies.value) <
      availableCapacity;

  // Validation Error States
  final RxString capacityError = ''.obs;
  final RxString ratioError = ''.obs;

  // Warning messages when buttons are disabled (to prevent violations)
  String get incrementWarningMessage {
    final adults = numberOfAdults.value;
    final children = numberOfChildren.value;
    final babies = numberOfBabies.value;
    final totalMinors = children + babies;

    // Check capacity limit first
    if (!canIncrement) {
      return 'Đã đạt giới hạn chỗ trống cho chuyến đi này ($availableCapacity chỗ).';
    }

    // Kiểm tra nếu cả hai nút trẻ em và em bé đều bị disable vì cùng lý do tổng số (trẻ em + em bé)
    final cannotAddChildren = !canIncrementChildren && canIncrement;
    final cannotAddBabies = !canIncrementBabies && canIncrement;

    if (cannotAddChildren && cannotAddBabies) {
      // Kiểm tra xem lý do chính có phải là tổng số (trẻ em + em bé) không
      final maxTotalMinors = adults * 2;
      if (totalMinors >= maxTotalMinors) {
        return 'Không thể thêm trẻ em và em bé. Tối đa $maxTotalMinors (trẻ em + em bé) cho $adults người lớn.';
      }
    }

    // Check ratio warnings for children (chỉ khi em bé vẫn có thể thêm)
    if (cannotAddChildren && !cannotAddBabies) {
      // Kiểm tra xem lý do chính xác tại sao không thể thêm trẻ em
      final futureChildren = children + 1;
      final futureTotalMinors = totalMinors + 1;
      final maxChildren = adults * 2;
      final maxTotalMinors = adults * 2;

      if (futureChildren > maxChildren) {
        return 'Không thể thêm trẻ em. Tối đa $maxChildren trẻ em cho $adults người lớn.';
      } else if (futureTotalMinors > maxTotalMinors) {
        return 'Không thể thêm trẻ em. Tối đa $maxTotalMinors (trẻ em + em bé) cho $adults người lớn.';
      }
    }

    // Check ratio warnings for babies (chỉ khi trẻ em vẫn có thể thêm)
    if (cannotAddBabies && !cannotAddChildren) {
      // Kiểm tra xem lý do chính xác tại sao không thể thêm em bé
      final futureBabies = babies + 1;
      final futureTotalMinors = totalMinors + 1;
      final maxBabies = adults;
      final maxTotalMinors = adults * 2;

      if (futureBabies > maxBabies) {
        return 'Không thể thêm em bé. Tối đa $maxBabies em bé cho $adults người lớn.';
      } else if (futureTotalMinors > maxTotalMinors) {
        return 'Không thể thêm em bé. Tối đa $maxTotalMinors (trẻ em + em bé) cho $adults người lớn.';
      }
    }

    return ''; // No warning
  }

  // Computed validation for specific passenger types
  bool get canIncrementAdults =>
      canIncrement; // Adults không có thêm quy tắc nào khác

  bool get canIncrementChildren {
    if (!canIncrement) return false;
    // Check if adding one more child would violate ratio rules
    final futureChildren = numberOfChildren.value + 1;
    final totalFutureMinors = futureChildren + numberOfBabies.value;

    // Rule 2: Tối đa 2 trẻ em cho mỗi 1 người lớn (preventive - disable trước khi vi phạm)
    if (futureChildren > numberOfAdults.value * 2) return false;

    // Rule 3: Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn (preventive - disable trước khi vi phạm)
    if (totalFutureMinors > numberOfAdults.value * 2) return false;

    return true;
  }

  bool get canIncrementBabies {
    if (!canIncrement) return false;
    // Check if adding one more baby would violate ratio rules
    final futureBabies = numberOfBabies.value + 1;
    final totalFutureMinors = numberOfChildren.value + futureBabies;

    // Rule 1: Tối đa 1 em bé cho mỗi 1 người lớn (preventive - disable trước khi vi phạm)
    if (futureBabies > numberOfAdults.value) return false;

    // Rule 3: Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn (preventive - disable trước khi vi phạm)
    if (totalFutureMinors > numberOfAdults.value * 2) return false;

    return true;
  }

  // Computed validation for decrement
  bool get canDecrementAdults {
    if (numberOfAdults.value <= 1) return false; // Phải có ít nhất 1 người lớn

    // Kiểm tra nếu giảm 1 người lớn thì tỷ lệ với trẻ em/em bé có bị vi phạm không
    final futureAdults = numberOfAdults.value - 1;
    final children = numberOfChildren.value;
    final babies = numberOfBabies.value;

    // Kiểm tra quy tắc tỷ lệ sau khi giảm adults
    if (babies > futureAdults)
      return false; // Rule 1: Tối đa 1 em bé cho mỗi 1 người lớn
    if (children > futureAdults * 2)
      return false; // Rule 2: Tối đa 2 trẻ em cho mỗi 1 người lớn
    if ((children + babies) > futureAdults * 2)
      return false; // Rule 3: Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn

    return true;
  }

  bool get canDecrementChildren => numberOfChildren.value > 0;
  bool get canDecrementBabies => numberOfBabies.value > 0;

  // Computed Properties - Passenger Counts
  int get totalPassengers =>
      numberOfAdults.value + numberOfChildren.value + numberOfBabies.value;

  // Computed Properties - Pricing
  double get adultTotal => numberOfAdults.value * adultPrice.value;
  double get childTotal => numberOfChildren.value * childPrice.value;
  double get babyTotal => numberOfBabies.value * babyPrice.value;
  double get depositAmount =>
      finalTotalAmount.value * BusinessRules.depositRatio;

  // Computed Properties - Display
  String get formattedFinalTotal =>
      Formatters.formatPrice(finalTotalAmount.value);
  String get formattedDeposit => Formatters.formatPrice(depositAmount);
  String get formattedDiscount => discountAmount.value > 0
      ? Formatters.formatPrice(discountAmount.value)
      : '';

  // Check if has valid promotion
  bool get hasActivePromotion => bestPromotion.value != null;

  // Check if all forms are ready
  bool get canCreateBooking =>
      totalPassengers > 0 &&
      capacityError.value.isEmpty &&
      ratioError.value.isEmpty &&
      !isLoading.value;

  // Booking Configuration
  final RxBool isBookerAttending = true.obs;

  // Passenger Counts
  final RxInt numberOfAdults = 1.obs;
  final RxInt numberOfChildren = 0.obs;
  final RxInt numberOfBabies = 0.obs;

  // Pricing
  final RxDouble adultPrice = 0.0.obs;
  final RxDouble childPrice = 0.0.obs;
  final RxDouble babyPrice = 0.0.obs;

  // Promotions & Totals
  final RxList<Promotion> availablePromotions = <Promotion>[].obs;
  final Rxn<Promotion> bestPromotion = Rxn<Promotion>();
  final RxDouble totalAmount = 0.0.obs;
  final RxDouble discountAmount = 0.0.obs;
  final RxDouble finalTotalAmount = 0.0.obs;

  // Tourists Management - Sử dụng TouristController để quản lý form
  final RxList<TouristController> touristControllers =
      <TouristController>[].obs;

  // Payment - Mặc định là chuyển khoản ngân hàng
  final Rx<PaymentMethod> selectedPaymentMethod =
      PaymentMethod.bankTransfer.obs;

  @override
  void onInit() {
    super.onInit();

    _initializeBooking();

    // Lắng nghe sự thay đổi của isBookerAttending
    ever(isBookerAttending, (_) => _syncTouristList());
  }

  @override
  void onClose() {
    // Dispose tất cả TouristController
    for (final controller in touristControllers) {
      controller.dispose();
    }
    super.onClose();
  }

  /// Reset tất cả data booking về trạng thái ban đầu
  void resetBookingData() {
    try {
      // Reset loading state
      isLoading.value = false;

      // Reset trip và tour data
      currentTrip.value = null;
      currentTour.value = null;

      // Reset booking configuration
      isBookerAttending.value = true;

      // Reset passenger counts về giá trị mặc định
      numberOfAdults.value = 1;
      numberOfChildren.value = 0;
      numberOfBabies.value = 0;

      // Reset pricing
      adultPrice.value = 0.0;
      childPrice.value = 0.0;
      babyPrice.value = 0.0;

      // Reset promotions & totals
      availablePromotions.clear();
      bestPromotion.value = null;
      totalAmount.value = 0.0;
      discountAmount.value = 0.0;
      finalTotalAmount.value = 0.0;

      // Reset payment method về mặc định
      selectedPaymentMethod.value = PaymentMethod.bankTransfer;

      // Reset errors
      capacityError.value = '';
      ratioError.value = '';

      // Dispose và clear tất cả tourist controllers
      for (final controller in touristControllers) {
        controller.dispose();
      }
      touristControllers.clear();

      developer.log('Đã reset tất cả booking data về trạng thái ban đầu',
          name: 'BookingController');
    } catch (e) {
      developer.log('Lỗi khi reset booking data: $e',
          name: 'BookingController');
    }
  }

  /// Khởi tạo thông tin booking
  Future<void> _initializeBooking() async {
    try {
      isLoading.value = true;

      // Lấy tripId từ arguments
      final String? tripId = Get.arguments as String?;
      if (tripId == null) {
        throw Exception('Không tìm thấy thông tin chuyến đi.');
      }

      // Lấy song song thông tin Trip và Tour
      final results = await Future.wait([
        _tripRepository.getTripById(tripId),
        _tourRepository.getTourByTripId(tripId),
      ]);

      final trip = results[0] as Trip?;
      final tour = results[1] as Tour?;

      if (trip == null || tour == null) {
        throw Exception('Không tìm thấy thông tin tour hoặc chuyến đi.');
      }

      currentTrip.value = trip;
      currentTour.value = tour;

      // Kiểm tra yêu cầu thanh toán 100% dựa trên thời gian đặt tour
      _checkPaymentRequirement(trip);

      // Tính toán giá vé
      adultPrice.value = tour.tourPrice;
      childPrice.value = tour.tourPrice * tour.childPriceRatio;
      babyPrice.value = tour.tourPrice * tour.babyPriceRatio;

      // Lấy danh sách khuyến mãi khả dụng
      await _loadAvailablePromotions(tour.tourId);

      // Khởi tạo danh sách hành khách
      _syncTouristList();

      // Tính tổng tiền lần đầu
      _calculateFinalAmount();

      // Validate initial state
      _validateAllPassengerRules();
    } catch (e) {
      developer.log('Lỗi khởi tạo booking: $e', name: 'BookingController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin đặt tour: $e',
      );
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  /// Thiết lập thông báo thanh toán (simplified)
  void _checkPaymentRequirement(Trip trip) {
    final now = DateTime.now();
    final tripStartDate = trip.tripStartDate;
    final daysUntilTrip = tripStartDate.difference(now).inDays;

    // Thông báo về refund policy dựa trên thời gian
    if (daysUntilTrip < BusinessRules.refundThresholdDays) {
      paymentRequirementMessage.value =
          'Bạn cần đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}% để giữ chỗ. Lưu ý: Do đặt tour trong vòng ${BusinessRules.refundThresholdDays} ngày trước ngày khởi hành nên sẽ không được hoàn tiền nếu hủy tour.';
    } else {
      paymentRequirementMessage.value =
          'Bạn cần đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}% để giữ chỗ. Có thể hoàn ${(BusinessRules.customerCancelRefundRatio * 100).toInt()}% nếu hủy trước ${BusinessRules.refundThresholdDays} ngày.';
    }

    developer.log(
      'Thiết lập thông báo thanh toán - Còn $daysUntilTrip ngày đến ngày khởi hành',
      name: 'BookingController',
    );
  }

  /// Lấy và tự động chọn khuyến mãi tốt nhất cho tour
  Future<void> _loadAvailablePromotions(String tourId) async {
    try {
      // Lấy danh sách promotion IDs được áp dụng cho tour
      final promotionIds =
          await _appliedPromotionRepository.getPromotionIdsForTour(tourId);

      if (promotionIds.isNotEmpty) {
        // Lấy chi tiết các promotions
        final promotions = await Future.wait(promotionIds
            .map((id) => _promotionRepository.getPromotionById(id)));

        // Lọc chỉ lấy promotions active và còn hiệu lực
        final activePromotions = promotions
            .where((p) => p != null && _isPromotionActive(p))
            .cast<Promotion>()
            .toList();

        availablePromotions.value = activePromotions;

        // Tìm khuyến mãi tốt nhất dựa trên giá trị giảm giá thực tế
        if (activePromotions.isNotEmpty && totalAmount.value > 0) {
          Promotion? bestFound;
          double maxDiscountAmount = 0.0;

          for (final promotion in activePromotions) {
            // Tính giá trị giảm giá thực tế của từng khuyến mãi
            final discountAmount =
                promotion.calculateDiscount(totalAmount.value);

            // Chọn khuyến mãi có giá trị giảm cao nhất
            if (discountAmount > maxDiscountAmount) {
              maxDiscountAmount = discountAmount;
              bestFound = promotion;
            }
          }

          if (bestFound != null) {
            bestPromotion.value = bestFound;
            developer.log(
                'Đã tự động chọn khuyến mãi tốt nhất: ${bestFound.promotionTitle} - ${bestFound.displayDescription}',
                name: 'BookingController');
          }
        }
      }
    } catch (e) {
      developer.log('Lỗi tải khuyến mãi: $e', name: 'BookingController');
    }
  }

  /// Kiểm tra promotion có đang active không
  bool _isPromotionActive(Promotion promotion) {
    final now = DateTime.now();
    return promotion.promotionStatus == PromotionStatus.active &&
        now.isAfter(promotion.promotionStartDate) &&
        now.isBefore(promotion.promotionEndDate);
  }

  /// Toggle người đặt có tham gia không
  void toggleBookerAttendance(bool? value) {
    isBookerAttending.value = value ?? false;
    _syncTouristList(); // Gọi lại để áp dụng logic mới
  }

  /// Tăng số lượng người lớn
  void incrementAdults() {
    numberOfAdults.value++;
    _validateAllPassengerRules();
    _syncTouristList();
    _calculateFinalAmount();
  }

  /// Giảm số lượng người lớn
  void decrementAdults() {
    if (numberOfAdults.value > 1) {
      numberOfAdults.value--;
      _validateAllPassengerRules();
      _syncTouristList();
      _calculateFinalAmount();
    }
  }

  /// Tăng số lượng trẻ em
  void incrementChildren() {
    numberOfChildren.value++;
    _validateAllPassengerRules();
    _syncTouristList();
    _calculateFinalAmount();
  }

  /// Giảm số lượng trẻ em
  void decrementChildren() {
    if (numberOfChildren.value > 0) {
      numberOfChildren.value--;
      _validateAllPassengerRules();
      _syncTouristList();
      _calculateFinalAmount();
    }
  }

  /// Tăng số lượng em bé
  void incrementBabies() {
    numberOfBabies.value++;
    _validateAllPassengerRules();
    _syncTouristList();
    _calculateFinalAmount();
  }

  /// Giảm số lượng em bé
  void decrementBabies() {
    if (numberOfBabies.value > 0) {
      numberOfBabies.value--;
      _validateAllPassengerRules();
      _syncTouristList();
      _calculateFinalAmount();
    }
  }

  /// Đồng bộ danh sách hành khách với số lượng đã chọn
  void _syncTouristList() {
    final totalPassengers =
        numberOfAdults.value + numberOfChildren.value + numberOfBabies.value;

    // Đồng bộ số lượng controller
    while (touristControllers.length < totalPassengers) {
      touristControllers.add(TouristController());
    }
    while (touristControllers.length > totalPassengers) {
      touristControllers.removeLast().dispose();
    }

    // Logic điền/xóa thông tin cho hành khách đầu tiên
    if (touristControllers.isNotEmpty) {
      final firstController = touristControllers[0];
      final user = _mainController.currentUser.value;

      if (isBookerAttending.value &&
          _mainController.isLoggedIn.value &&
          user != null) {
        // Checkbox ĐƯỢC CHỌN -> ĐIỀN thông tin
        firstController.fullNameController.text = user.fullName;
        firstController.phoneController.text = user.phone;
        firstController.gender.value = user.gender;
        // Ngày sinh và CCCD người dùng phải tự nhập
      } else {
        // Checkbox KHÔNG ĐƯỢC CHỌN -> XÓA SẠCH thông tin
        firstController.fullNameController.clear();
        firstController.phoneController.clear();
        firstController.nationalIdController.clear();
        firstController.dateOfBirth.value = null;
        firstController.gender.value = true; // Reset về mặc định
      }
    }

    developer.log(
        'Đã đồng bộ danh sách hành khách. Tổng: $totalPassengers, Checkbox: ${isBookerAttending.value}',
        name: 'BookingController');
  }

  /// Update tourist data khi form được save
  void updateTouristData(int index, Tourist tourist) {
    // Cập nhật data cho controller tại index
    if (index < touristControllers.length) {
      final controller = touristControllers[index];
      controller.fullNameController.text = tourist.touristFullname;
      controller.phoneController.text = tourist.touristPhone;
      controller.nationalIdController.text = tourist.touristNationalId ?? '';
      controller.dateOfBirth.value = tourist.touristDateOfBirth;
      controller.gender.value = tourist.touristGender;
    }
  }

  /// Tính tổng tiền và tự động áp dụng khuyến mãi tốt nhất
  void _calculateFinalAmount() {
    // Tính tổng tiền gốc
    final adultTotal = numberOfAdults.value * adultPrice.value;
    final childTotal = numberOfChildren.value * childPrice.value;
    final babyTotal = numberOfBabies.value * babyPrice.value;

    totalAmount.value = adultTotal + childTotal + babyTotal;

    // Tìm và áp dụng khuyến mãi tốt nhất
    _findAndApplyBestPromotion();

    // Tính tổng tiền cuối cùng
    finalTotalAmount.value = totalAmount.value - discountAmount.value;

    developer.log(
        'Đã tính chi phí: Tổng tiền: ${Formatters.formatPrice(totalAmount.value)}, '
        'Giảm giá: ${Formatters.formatPrice(discountAmount.value)}, '
        'Thành tiền: ${Formatters.formatPrice(finalTotalAmount.value)}',
        name: 'BookingController');
  }

  /// Tìm và áp dụng khuyến mãi tốt nhất từ danh sách available promotions
  void _findAndApplyBestPromotion() {
    if (availablePromotions.isEmpty || totalAmount.value <= 0) {
      bestPromotion.value = null;
      discountAmount.value = 0.0;
      return;
    }

    Promotion? bestFound;
    double maxDiscountAmount = 0.0;

    for (final promotion in availablePromotions) {
      // Tính giá trị giảm giá thực tế của từng khuyến mãi
      final discount = promotion.calculateDiscount(totalAmount.value);

      // Chọn khuyến mãi có giá trị giảm cao nhất
      if (discount > maxDiscountAmount) {
        maxDiscountAmount = discount;
        bestFound = promotion;
      }
    }

    // Áp dụng khuyến mãi tốt nhất
    bestPromotion.value = bestFound;
    discountAmount.value = maxDiscountAmount;

    if (bestFound != null) {
      developer.log(
          'Tự động áp dụng: ${bestFound.promotionTitle} - ${bestFound.displayDescription}',
          name: 'BookingController');
    }
  }

  /// Validate tất cả quy tắc hành khách và cập nhật error states
  void _validateAllPassengerRules() {
    // Check capacity
    final totalPassengers =
        numberOfAdults.value + numberOfChildren.value + numberOfBabies.value;

    if (totalPassengers > availableCapacity) {
      final newCapacityError =
          'Đã hết chỗ trống cho chuyến đi này. Chỉ còn $availableCapacity chỗ.';
      capacityError.value = newCapacityError;
      // Bỏ snackbar để tránh trùng lặp với thông báo tĩnh phía dưới
    } else {
      capacityError.value = '';
    }

    // Check passenger ratios
    final adults = numberOfAdults.value;
    final children = numberOfChildren.value;
    final babies = numberOfBabies.value;

    String newRatioError = '';

    // Nếu không có người lớn
    if (adults == 0) {
      newRatioError = 'Phải có ít nhất 1 người lớn trong đoàn.';
    }
    // Rule 1: Tối đa 1 em bé cho mỗi 1 người lớn
    else if (babies > adults) {
      newRatioError =
          'Số em bé không được vượt quá số người lớn. Tối đa 1 em bé cho mỗi 1 người lớn.';
    }
    // Rule 2: Tối đa 2 trẻ em cho mỗi 1 người lớn
    else if (children > adults * 2) {
      newRatioError =
          'Số trẻ em không được vượt quá ${adults * 2}. Tối đa 2 trẻ em cho mỗi 1 người lớn.';
    }
    // Rule 3: Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn
    else {
      final totalMinors = children + babies;
      if (totalMinors > adults * 2) {
        newRatioError =
            'Tổng số trẻ em và em bé không được vượt quá ${adults * 2}. Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn.';
      }
    }

    // Cập nhật error state mà không hiển thị snackbar (để tránh trùng lặp với thông báo tĩnh)
    ratioError.value = newRatioError;
  }

  /// Hiển thị error snackbar
  void _showErrorSnackbar(String title, String message, IconData icon) {
    SnackbarHelper.showWarning(
      title: title,
      message: message,
      duration: const Duration(seconds: 4),
    );
  }

  /// Validate tỷ lệ hành khách theo business rules (for createBooking)
  String? _validatePassengerRatios() {
    final adults = numberOfAdults.value;
    final children = numberOfChildren.value;
    final babies = numberOfBabies.value;

    // Nếu không có người lớn
    if (adults == 0) {
      return 'Phải có ít nhất 1 người lớn trong đơn đặt tour.';
    }

    // Rule 1: Tối đa 1 em bé cho mỗi 1 người lớn
    if (babies > adults) {
      return 'Số em bé không được vượt quá số người lớn. Tối đa 1 em bé cho mỗi 1 người lớn.';
    }

    // Rule 2: Tối đa 2 trẻ em cho mỗi 1 người lớn
    if (children > adults * 2) {
      return 'Số trẻ em không được vượt quá ${adults * 2}. Tối đa 2 trẻ em cho mỗi 1 người lớn.';
    }

    // Rule 3: Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn
    final totalMinors = children + babies;
    if (totalMinors > adults * 2) {
      return 'Tổng số trẻ em và em bé không được vượt quá ${adults * 2}. Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn.';
    }

    return null; // Hợp lệ
  }

  /// Validate phân loại tuổi của hành khách so với số lượng vé đã chọn
  String? _validateAgeCategories() {
    final trip = currentTrip.value;
    if (trip == null) return null;

    final totalExpectedPassengers =
        numberOfAdults.value + numberOfChildren.value + numberOfBabies.value;

    // Kiểm tra xem có hành khách nào chưa điền đầy đủ thông tin không
    int completedForms = 0;
    for (int i = 0; i < touristControllers.length; i++) {
      final controller = touristControllers[i];
      // Kiểm tra các trường bắt buộc cơ bản
      final fullName = controller.fullNameController.text.trim();
      final phone = controller.phoneController.text.trim();
      final dateOfBirth = controller.dateOfBirth.value;

      // Kiểm tra họ tên và ngày sinh (bắt buộc cho tất cả)
      if (fullName.isEmpty || dateOfBirth == null) {
        // Chưa điền đủ thông tin cơ bản
        continue;
      }

      // Tính tuổi để kiểm tra các trường bắt buộc theo độ tuổi
      final age = trip.tripStartDate.year - dateOfBirth.year;
      final monthDiff = trip.tripStartDate.month - dateOfBirth.month;
      final dayDiff = trip.tripStartDate.day - dateOfBirth.day;

      int finalAge = age;
      if (monthDiff < 0 || (monthDiff == 0 && dayDiff < 0)) {
        finalAge--;
      }

      // Kiểm tra SĐT bắt buộc chỉ cho hành khách đầu tiên (index 0)
      if (i == 0 && phone.isEmpty) {
        // Chưa điền SĐT khi bắt buộc cho hành khách đầu tiên
        continue;
      }

      // Kiểm tra CCCD bắt buộc cho người >= 14 tuổi
      if (finalAge >= 14 &&
          controller.nationalIdController.text.trim().isEmpty) {
        // Chưa điền CCCD khi bắt buộc
        continue;
      }

      // Form này đã hoàn thành đầy đủ
      completedForms++;
    } // Nếu chưa điền đủ form thì yêu cầu điền
    if (completedForms < totalExpectedPassengers) {
      return 'Vui lòng điền đầy đủ vào form Thông tin hành khách trước khi đặt tour.';
    }

    // Kiểm tra trùng lặp số CCCD
    final Map<String, int> usedNationalIds = <String, int>{};
    for (int i = 0; i < touristControllers.length; i++) {
      final controller = touristControllers[i];
      final nationalId = controller.nationalIdController.text.trim();
      if (nationalId.isNotEmpty) {
        if (usedNationalIds.containsKey(nationalId)) {
          final firstPassengerIndex = usedNationalIds[nationalId]! + 1;
          final currentPassengerIndex = i + 1;
          return 'Số CCCD "$nationalId" bị trùng lặp giữa hành khách $firstPassengerIndex và hành khách $currentPassengerIndex. Vui lòng kiểm tra lại.';
        }
        usedNationalIds[nationalId] = i;
      }
    }

    // Đếm số lượng thực tế theo từng loại tuổi
    int actualAdults = 0;
    int actualChildren = 0;
    int actualBabies = 0;

    for (final controller in touristControllers) {
      final dateOfBirth = controller.dateOfBirth.value;
      if (dateOfBirth == null) continue;

      // Tính tuổi dựa trên ngày khởi hành
      final age = trip.tripStartDate.year - dateOfBirth.year;
      final monthDiff = trip.tripStartDate.month - dateOfBirth.month;
      final dayDiff = trip.tripStartDate.day - dateOfBirth.day;

      int finalAge = age;
      if (monthDiff < 0 || (monthDiff == 0 && dayDiff < 0)) {
        finalAge--;
      }

      // Phân loại theo tuổi
      if (finalAge < 5) {
        actualBabies++;
      } else if (finalAge < 12) {
        actualChildren++;
      } else {
        actualAdults++;
      }
    }

    // So sánh với số lượng đã khai báo
    if (actualAdults != numberOfAdults.value) {
      return 'Số lượng người lớn thực tế được điền vào form Thông tin hành khách là ($actualAdults) không khớp với số vé người lớn đã chọn là (${numberOfAdults.value}).';
    }

    if (actualChildren != numberOfChildren.value) {
      return 'Số lượng trẻ em thực tế được điền vào form Thông tin hành khách là ($actualChildren) không khớp với số vé trẻ em đã chọn là (${numberOfChildren.value}).';
    }

    if (actualBabies != numberOfBabies.value) {
      return 'Số lượng em bé thực tế được điền vào form Thông tin hành khách là ($actualBabies) không khớp với số vé em bé đã chọn là (${numberOfBabies.value}).';
    }

    return null; // Khớp
  }

  /// Tạo booking với logic dialog 2 bước cho yêu cầu thanh toán 100%
  Future<void> createBooking() async {
    try {
      isLoading.value = true;

      // Validate: Kiểm tra đăng nhập
      if (!_mainController.isLoggedIn.value) {
        throw Exception('Vui lòng đăng nhập để đặt tour.');
      }

      final customer = _mainController.currentUser.value as Customer?;
      if (customer == null) {
        throw Exception('Không tìm thấy thông tin khách hàng.');
      }

      // Validate tất cả quy tắc hành khách một lần cuối
      _validateAllPassengerRules();

      // Check capacity error
      if (capacityError.value.isNotEmpty) {
        throw Exception(capacityError.value);
      }

      // Check ratio error
      if (ratioError.value.isNotEmpty) {
        throw Exception(ratioError.value);
      }

      // Validate: Kiểm tra phân loại tuổi
      final ageCategoryError = _validateAgeCategories();
      if (ageCategoryError != null) {
        throw Exception(ageCategoryError);
      }

      // Validate: Kiểm tra thông tin hành khách bằng form validation
      for (int i = 0; i < touristControllers.length; i++) {
        final controller = touristControllers[i];

        // Validate form
        if (!(controller.formKey.currentState?.validate() ?? false)) {
          throw Exception(
              'Vui lòng kiểm tra lại thông tin hành khách thứ ${i + 1}.');
        }

        // Validate ngày sinh
        if (controller.dateOfBirth.value == null) {
          throw Exception('Vui lòng chọn ngày sinh hành khách thứ ${i + 1}.');
        }
      }

      // Validate: Kiểm tra capacity
      final trip = currentTrip.value;
      final tour = currentTour.value;
      if (trip == null || tour == null) {
        throw Exception('Không tìm thấy thông tin tour.');
      }

      final totalPassengers =
          numberOfAdults.value + numberOfChildren.value + numberOfBabies.value;
      final availableCapacity = tour.maxCapacity - trip.currentCapacity;

      if (totalPassengers > availableCapacity) {
        throw Exception(
            'Số lượng hành khách vượt quá số chỗ còn lại ($availableCapacity chỗ).');
      }

      // VALIDATE: Kiểm tra trùng lặp hành khách (Business Rule)
      developer.log(
        'Bắt đầu kiểm tra trùng lặp hành khách cho trip ${trip.tripId}',
        name: 'BookingController',
      );

      for (int i = 0; i < touristControllers.length; i++) {
        final controller = touristControllers[i];
        final nationalId = controller.nationalIdController.text.trim();

        // Chỉ kiểm tra nếu có CCCD
        if (nationalId.isNotEmpty) {
          final isDuplicate = await _touristRepository.isTouristAlreadyInTrip(
            tripId: trip.tripId,
            nationalId: nationalId,
          );

          if (isDuplicate) {
            // Format ngày khởi hành để hiển thị trong thông báo
            final tripStartDate = Formatters.formatDate(trip.tripStartDate);

            throw Exception(
              'Hành khách có số CCCD "$nationalId" đã được đăng ký cho chuyến đi ngày "$tripStartDate". '
              'Một người chỉ có thể tham gia chuyến đi ngày "$tripStartDate" một lần duy nhất. '
              'Vui lòng kiểm tra lại thông tin hành khách thứ ${i + 1}.',
            );
          }
        }
      }

      developer.log(
        'Hoàn thành kiểm tra trùng lặp hành khách - Không có trùng lặp',
        name: 'BookingController',
      );

      // Simplified: Chỉ cần kiểm tra xác nhận thông tin booking

      // Tạo Booking ID trước khi vào transaction
      final bookingId = _idGenerator.generateForBooking();

      // Thực hiện transaction
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        // === PHA 1: TẤT CẢ CÁC THAO TÁC ĐỌC (READS) ===

        // 1. Đọc Trip document để chuẩn bị cho việc cập nhật capacity
        final tripRef = FirebaseFirestore.instance
            .collection(AppConstants.collectionTrip)
            .doc(trip.tripId);
        final tripSnapshot = await transaction.get(tripRef);
        if (!tripSnapshot.exists) {
          throw Exception('Chuyến đi không còn tồn tại.');
        }
        final currentTripData = Trip.fromMap(tripSnapshot.data()!, trip.tripId);

        // 2. Đọc Tour document để lấy maxCapacity
        final tourRef = FirebaseFirestore.instance
            .collection(AppConstants.collectionTour)
            .doc(tour.tourId);
        final tourSnapshot = await transaction.get(tourRef);
        if (!tourSnapshot.exists) {
          throw Exception('Tour không còn tồn tại.');
        }
        final currentTourData = Tour.fromMap(tourSnapshot.data()!, tour.tourId);

        // === PHA 2: VALIDATE DỮ LIỆU ĐÃ ĐỌC ===

        // 3. Kiểm tra lại capacity một lần cuối bên trong transaction
        final newCapacity = currentTripData.currentCapacity + totalPassengers;
        if (newCapacity > currentTourData.maxCapacity) {
          throw Exception(
              'Số chỗ đã hết trong lúc bạn đang đặt. Vui lòng thử lại.');
        }

        // === PHA 3: TẤT CẢ CÁC THAO TÁC GHI (WRITES) ===

        // 4. Chuẩn bị dữ liệu Booking để ghi (bookingId đã được tạo ở trên)
        // Simplified: Tất cả booking đều bắt đầu với pending_deposit
        final initialPaymentStatus = PaymentStatus.pending_deposit;

        final booking = Booking(
          bookingId: bookingId,
          tripId: trip.tripId,
          cusId: customer.cusId,
          usedPromotionId: bestPromotion.value?.promotionId,
          tripStartDate: trip.tripStartDate,
          tripEndDate: trip.tripEndDate,
          numberOfAdults: numberOfAdults.value,
          numberOfChildren: numberOfChildren.value,
          numberOfBabies: numberOfBabies.value,
          adultPrice: adultPrice.value,
          childPrice: childPrice.value,
          babyPrice: babyPrice.value,
          totalAmount: totalAmount.value,
          discountAmount: discountAmount.value,
          finalTotalAmount: finalTotalAmount.value,
          bookingStatus: BookingStatus.pending_payment,
          paymentStatus: initialPaymentStatus,
          paymentMethod: selectedPaymentMethod.value,
          isConfirmedByCus: false,
          bookingCreatedAt: DateTime.now(),
        );

        final bookingRef = FirebaseFirestore.instance
            .collection(AppConstants.collectionBooking)
            .doc(bookingId);
        transaction.set(bookingRef, booking.toMap());

        // 5. Chuẩn bị dữ liệu Tourists để ghi
        final List<Tourist> touristsToCreate =
            touristControllers.asMap().entries.map((entry) {
          final index = entry.key;
          final controller = entry.value;
          final tourist = controller.buildTouristObject();

          // Gán bookingId và touristId
          return Tourist(
            touristId: _idGenerator.generateForTourist(
              bookingId: bookingId,
              touristIndex: index + 1,
            ),
            bookingId: bookingId,
            touristFullname: tourist.touristFullname,
            touristPhone: tourist.touristPhone,
            touristNationalId: tourist.touristNationalId,
            touristDateOfBirth: tourist.touristDateOfBirth,
            touristGender: tourist.touristGender,
          );
        }).toList();

        // Ghi tourists vào transaction
        for (final tourist in touristsToCreate) {
          final touristRef = FirebaseFirestore.instance
              .collection(AppConstants.collectionTourist)
              .doc(tourist.touristId);
          transaction.set(touristRef, tourist.toMap());
        }

        // 6. Cập nhật Trip capacity và status nếu cần
        final updateData = <String, dynamic>{
          'current_capacity': FieldValue.increment(totalPassengers),
        };

        // Cập nhật trip_status nếu đầy
        if (newCapacity >= currentTourData.maxCapacity) {
          updateData['trip_status'] = TripStatus.full.value;
        }

        transaction.update(tripRef, updateData);

        developer.log(
            'Đã tạo booking $bookingId với $totalPassengers hành khách',
            name: 'BookingController');
      });

      // Tạo booking object để điều hướng
      // Simplified: Tất cả booking đều bắt đầu với pending_deposit
      final initialPaymentStatus = PaymentStatus.pending_deposit;

      final newBooking = Booking(
        bookingId: bookingId,
        tripId: trip.tripId,
        cusId: customer.cusId,
        usedPromotionId: bestPromotion.value?.promotionId,
        tripStartDate: trip.tripStartDate, // DENORMALIZATION
        tripEndDate: trip.tripEndDate, // DENORMALIZATION
        numberOfAdults: numberOfAdults.value,
        numberOfChildren: numberOfChildren.value,
        numberOfBabies: numberOfBabies.value,
        adultPrice: adultPrice.value,
        childPrice: childPrice.value,
        babyPrice: babyPrice.value,
        totalAmount: totalAmount.value,
        discountAmount: discountAmount.value,
        finalTotalAmount: finalTotalAmount.value,
        bookingStatus: BookingStatus.pending_payment,
        paymentStatus: initialPaymentStatus,
        paymentMethod: selectedPaymentMethod.value,
        isConfirmedByCus: false,
        bookingCreatedAt: DateTime.now(),
      );

      // Thành công
      final successMessage = 'Vui lòng đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}% để xác nhận đơn đặt tour.';

      SnackbarHelper.showSuccess(
        title: 'Đặt tour thành công!',
        message: successMessage,
      );

      // === GỬI THÔNG BÁO ===
      // Gửi thông báo xác nhận booking cho khách hàng
      try {
        developer.log(
          '🔔 Gửi thông báo xác nhận booking cho khách hàng: ${customer.cusId}',
          name: 'BookingController',
        );
        
        // Lấy tên tour rút gọn
        String tourName = tour.tourName;
        if (tourName.length > 30) {
          tourName = '${tourName.substring(0, 30)}...';
        }
        
        final notification = NotificationModel(
          notificationId: '', // Firebase auto-generate
          recipientType: RecipientType.customer,
          recipientId: customer.cusId,
          notifTitle: 'Yêu cầu đặt tour của bạn đã được tiếp nhận!',
          notifMessage:
              'Cảm ơn bạn đã quan tâm đến "$tourName"! Để hoàn tất việc giữ chỗ, vui lòng thanh toán đặt cọc ${(BusinessRules.depositRatio * 100).toInt()}% trong vòng 48 giờ nhé. Mã đơn: $bookingId',
          notifType: NotificationType.booking_pending,
          notifAction: 'view_booking',
          notifTargetEntity: 'booking',
          notifTargetEntityId: bookingId,
          notifIsRead: false,
          notifCreatedAt: DateTime.now(),
        );
        
        await _notificationRepository.createNotification(notification);
        
        developer.log(
          '✅ Đã gửi thông báo xác nhận booking thành công',
          name: 'BookingController',
        );
      } catch (e) {
        developer.log(
          '❌ Lỗi gửi thông báo booking: $e',
          name: 'BookingController',
        );
        // Không throw error vì booking đã tạo thành công
      }

      // Điều hướng đến màn hình thanh toán với arguments
      Get.toNamed(AppRoutes.DEPOSIT_PAYMENT, arguments: newBooking);
    } catch (e) {
      developer.log('Lỗi tạo booking: $e', name: 'BookingController');
      SnackbarHelper.showError(
        title: 'Đặt tour thất bại',
        message: e.toString().replaceFirst('Exception: ', ''),
        duration: const Duration(seconds: 6),
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Cập nhật thông tin profile của khách hàng nếu thiếu dateOfBirth/nationalId
  Future<void> _updateCustomerProfileIfNeeded(
    Customer customer,
    List<Tourist> tourists,
  ) async {
    try {
      // Kiểm tra xem customer đã có ngày sinh và CCCD chưa
      final bool needsUpdate = customer.cusDateOfBirth == null ||
          customer.cusNationalId == null ||
          customer.cusNationalId!.isEmpty;

      if (!needsUpdate) return;

      // Nếu người đặt có tham gia và là hành khách đầu tiên
      if (isBookerAttending.value && tourists.isNotEmpty) {
        final firstTourist = tourists[0];

        // Chỉ cập nhật nếu họ tên khớp và có thông tin mới
        if (firstTourist.touristFullname == customer.cusFullname) {
          developer.log(
            'Cập nhật profile khách hàng với thông tin từ booking',
            name: 'BookingController',
          );

          await _customerRepository.updateCustomerAdditionalInfo(
            customerId: customer.cusId,
            dateOfBirth:
                customer.cusDateOfBirth ?? firstTourist.touristDateOfBirth,
            nationalId: customer.cusNationalId?.isEmpty ?? true
                ? firstTourist.touristNationalId
                : customer.cusNationalId,
          );

          // Cập nhật local state trong MainController
          final updatedCustomer =
              await _customerRepository.getCustomerById(customer.cusId);
          if (updatedCustomer != null) {
            _mainController.updateCurrentUser(updatedCustomer);
          }
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi cập nhật profile khách hàng: $e',
        name: 'BookingController',
      );
      // Không throw lỗi vì đây chỉ là tính năng bổ sung
    }
  }

  /// Đánh dấu booking đã được khách hàng xác nhận thanh toán
  Future<void> markAsPaymentConfirmed(String bookingId) async {
    try {
      isLoading.value = true;

      // Gọi repository để cập nhật trạng thái
      await _bookingRepository.markAsPaymentConfirmedByCus(bookingId);

      // Hiển thị thông báo thành công
      SnackbarHelper.showSuccess(
        title: 'Xác nhận thành công!',
        message:
            'Đã gửi xác nhận thanh toán. Admin sẽ sớm duyệt đơn đặt tour của bạn.',
        duration: const Duration(seconds: 4),
      ); // Điều hướng đến trang lịch sử booking
      // TODO: Implement BookingHistoryScreen
      Get.offAllNamed('/home'); // Tạm thời về home
    } catch (e) {
      developer.log('Lỗi xác nhận thanh toán: $e', name: 'BookingController');
      SnackbarHelper.showError(
        title: 'Xác nhận thất bại',
        message: 'Không thể gửi xác nhận thanh toán. Vui lòng thử lại.',
        duration: const Duration(seconds: 4),
      );
    } finally {
      isLoading.value = false;
    }
  }

}
