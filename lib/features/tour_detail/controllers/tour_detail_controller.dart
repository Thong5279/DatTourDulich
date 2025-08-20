import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/data/models/tour_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_image_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_itinerary_model.dart';
import 'package:dat_tour_du_lich/data/models/review_model.dart';
import 'package:dat_tour_du_lich/data/models/trip_model.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_itinerary_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/review_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/customer_repository.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'package:dat_tour_du_lich/features/main/main_controller.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';

/// Controller quản lý chi tiết tour
///
/// **Chức năng chính:**
/// - Hiển thị thông tin chi tiết của một tour
/// - Lấy danh sách hình ảnh tour
/// - Lấy lịch trình chi tiết của tour
/// - Lấy danh sách đánh giá của tour
/// - Xử lý logic điều hướng đặt tour
///
/// **Kiến trúc:**
/// - Dependency resolution từ InitialBinding
/// - Reactive state management với GetX
/// - Parallel data fetching với Future.wait
class TourDetailController extends GetxController {
  // Dependencies - Sử dụng Get.find() để resolve từ InitialBinding
  late final TourRepository _tourRepository;
  late final TourImageRepository _tourImageRepository;
  late final TourItineraryRepository _tourItineraryRepository;
  late final ReviewRepository _reviewRepository;
  late final TripRepository _tripRepository;
  late final CustomerRepository _customerRepository;
  late final MainController _mainController;

  /// Constructor mặc định - dependencies được resolve tự động
  ///
  /// **Design Pattern:**
  /// - Dependencies được resolve từ InitialBinding
  /// - Controller chịu trách nhiệm UI state và tour detail logic
  TourDetailController();

  // === REACTIVE STATE ===

  /// Trạng thái loading
  final RxBool isLoading = true.obs;

  /// Thông tin tour hiện tại
  final Rxn<Tour> tour = Rxn<Tour>();

  /// Danh sách hình ảnh tour
  final Rx<List<TourImage>> tourImages = Rx<List<TourImage>>([]);

  /// Danh sách lịch trình tour
  final Rx<List<TourItinerary>> tourItineraries = Rx<List<TourItinerary>>([]);

  /// Danh sách đánh giá tour
  final Rx<List<Review>> tourReviews = Rx<List<Review>>([]);

  /// Danh sách chuyến đi của tour
  final Rx<List<Trip>> tourTrips = Rx<List<Trip>>([]);

  /// Chuyến đi được chọn
  final Rxn<Trip> selectedTrip = Rxn<Trip>();

  /// ID của tour hiện tại
  String? currentTourId;

  @override
  void onInit() {
    super.onInit();
    developer.log('TourDetailController: Bắt đầu khởi tạo',
        name: 'TourDetailController');

    // Resolve dependencies từ InitialBinding
    _tourRepository = Get.find<TourRepository>();
    _tourImageRepository = Get.find<TourImageRepository>();
    _tourItineraryRepository = Get.find<TourItineraryRepository>();
    _reviewRepository = Get.find<ReviewRepository>();
    _tripRepository = Get.find<TripRepository>();
    _customerRepository = Get.find<CustomerRepository>();
    _mainController = Get.find<MainController>();

    // Lấy tourId từ arguments
    final arguments = Get.arguments;
    if (arguments != null && arguments is Tour) {
      currentTourId = arguments.tourId;
      // Có thể set tour ngay từ arguments nếu đã có data
      tour.value = arguments;
      developer.log('Nhận tour từ arguments: ${arguments.tourName}',
          name: 'TourDetailController');
    } else if (arguments != null && arguments is String) {
      currentTourId = arguments;
      developer.log('Nhận tourId từ arguments: $arguments',
          name: 'TourDetailController');
    }

    // Fetch chi tiết tour
    if (currentTourId != null) {
      fetchTourDetails(currentTourId!);
    } else {
      developer.log('Lỗi: Không có tourId trong arguments',
          name: 'TourDetailController');
      isLoading.value = false;
    }
  }

  /// Lấy chi tiết tour bao gồm thông tin, hình ảnh và lịch trình
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour cần lấy chi tiết
  ///
  /// **Business Logic:**
  /// - Sử dụng Future.wait để fetch song song 3 loại dữ liệu
  /// - Stream subscription cho hình ảnh và lịch trình
  /// - Error handling riêng cho từng loại dữ liệu
  Future<void> fetchTourDetails(String tourId) async {
    try {
      isLoading.value = true;
      developer.log('Bắt đầu lấy chi tiết tour: $tourId',
          name: 'TourDetailController');

      // Bước 1: Fetch thông tin tour trước (cần có để các hàm khác sử dụng)
      await _fetchTourInfo(tourId);

      // Bước 2: Fetch song song các dữ liệu khác
      await Future.wait([
        _fetchTourImages(tourId),
        _fetchTourItineraries(tourId),
        _fetchTourReviews(tourId),
        _fetchTourTrips(tourId),
      ]);

      developer.log('Hoàn tất lấy chi tiết tour: $tourId',
          name: 'TourDetailController');
    } catch (e) {
      developer.log('Lỗi lấy chi tiết tour: $e', name: 'TourDetailController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin tour. Vui lòng thử lại.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Lấy thông tin cơ bản của tour
  Future<void> _fetchTourInfo(String tourId) async {
    try {
      // Nếu chưa có tour info từ arguments, fetch từ repository
      if (tour.value == null) {
        final tourData = await _tourRepository.getTourById(tourId);
        if (tourData != null) {
          tour.value = tourData;
          developer.log('Đã lấy thông tin tour: ${tourData.tourName}',
              name: 'TourDetailController');
        } else {
          throw Exception('Không tìm thấy tour với ID: $tourId');
        }
      }
    } catch (e) {
      developer.log('Lỗi lấy thông tin tour: $e', name: 'TourDetailController');
      rethrow;
    }
  }

  /// Subscribe stream hình ảnh tour
  Future<void> _fetchTourImages(String tourId) async {
    try {
      // Subscribe to stream
      _tourImageRepository.getImagesForTour(tourId).listen(
        (images) {
          // Sắp xếp ảnh default lên đầu
          if (images.isNotEmpty) {
            final sortedImages = List<TourImage>.from(images);
            
            // Tìm index của ảnh default
            final defaultIndex = sortedImages.indexWhere((img) => img.isDefault);
            
            // Nếu tìm thấy ảnh default và không phải ở vị trí đầu
            if (defaultIndex > 0) {
              // Di chuyển ảnh default lên đầu
              final defaultImage = sortedImages.removeAt(defaultIndex);
              sortedImages.insert(0, defaultImage);
            }
            
            tourImages.value = sortedImages;
            developer.log('Nhận được ${images.length} hình ảnh tour, ảnh default ở vị trí đầu',
                name: 'TourDetailController');
          } else {
            tourImages.value = images;
          }
        },
        onError: (error) {
          developer.log('Lỗi stream hình ảnh: $error',
              name: 'TourDetailController');
          tourImages.value = [];
        },
      );
    } catch (e) {
      developer.log('Lỗi lấy hình ảnh tour: $e', name: 'TourDetailController');
      tourImages.value = [];
    }
  }

  /// Subscribe stream lịch trình tour
  Future<void> _fetchTourItineraries(String tourId) async {
    try {
      // Subscribe to stream
      _tourItineraryRepository.getItineraryForTour(tourId).listen(
        (itineraries) {
          // Sắp xếp theo date_number và visit_order
          itineraries.sort((a, b) {
            final dayCompare = a.dateNumber.compareTo(b.dateNumber);
            if (dayCompare != 0) return dayCompare;
            return a.visitOrder.compareTo(b.visitOrder);
          });

          tourItineraries.value = itineraries;
          developer.log('Nhận được ${itineraries.length} lịch trình tour',
              name: 'TourDetailController');
        },
        onError: (error) {
          developer.log('Lỗi stream lịch trình: $error',
              name: 'TourDetailController');
          tourItineraries.value = [];
        },
      );
    } catch (e) {
      developer.log('Lỗi lấy lịch trình tour: $e',
          name: 'TourDetailController');
      tourItineraries.value = [];
    }
  }

  /// Hàm chọn chuyến đi
  void onTripSelected(Trip trip) {
    selectedTrip.value = trip;
    developer.log('Đã chọn chuyến đi: ${trip.tripId}',
        name: 'TourDetailController');
  }

  /// Xử lý khi người dùng nhấn nút Đặt Tour
  void onBookTourPressed() {
    if (tour.value == null) {
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể đặt tour lúc này. Vui lòng thử lại.',
      );
      return;
    }

    // Kiểm tra đăng nhập
    if (_mainController.currentUser.value == null) {
      SnackbarHelper.showWarning(
        title: 'Thông báo',
        message: 'Vui lòng đăng nhập để đặt tour',
      );
      // Giữ nguyên toNamed vì sau login cần quay lại tour detail để tiếp tục đặt tour
      Get.toNamed(AppRoutes.LOGIN);
      return;
    }

    // Kiểm tra đã chọn chuyến đi chưa
    if (selectedTrip.value == null) {
      SnackbarHelper.showWarning(
        title: 'Thông báo',
        message: 'Vui lòng chọn một chuyến đi.',
      );
      return;
    }

    developer.log(
        'Người dùng nhấn Đặt Tour: ${tour.value!.tourName} - Trip: ${selectedTrip.value!.tripId}',
        name: 'TourDetailController');

    // Điều hướng đến màn hình đặt tour với tripId đã chọn
    Get.toNamed(
      AppRoutes.BOOKING_CREATE,
      arguments: selectedTrip.value!.tripId,
    );
  }

  /// Hiển thị dialog chọn chuyến đi
  void _showTripSelectionDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Chọn chuyến đi'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: tourTrips.value.length,
            itemBuilder: (context, index) {
              final trip = tourTrips.value[index];
              final tourInfo = tour.value!;
              final availableSlots =
                  tourInfo.maxCapacity - trip.currentCapacity;

              return ListTile(
                title: Text(
                  'Khởi hành: ${trip.tripStartDate.day}/${trip.tripStartDate.month}/${trip.tripStartDate.year}',
                ),
                subtitle: Text('Còn trống: $availableSlots chỗ'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Get.back(); // Đóng dialog
                  // Chuyển đến màn hình đặt tour với tripId
                  Get.toNamed(
                    AppRoutes.BOOKING_CREATE,
                    arguments: trip.tripId,
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Hủy'),
          ),
        ],
      ),
    );
  }

  /// Refresh dữ liệu tour
  Future<void> refreshTourDetails() async {
    if (currentTourId != null) {
      await fetchTourDetails(currentTourId!);
    }
  }

  /// Lấy tên cho tab ngày trong lịch trình
  String getDayTabName(int dayNumber) {
    return 'Ngày $dayNumber';
  }

  /// Nhóm lịch trình theo ngày
  Map<int, List<TourItinerary>> getItinerariesByDay() {
    final Map<int, List<TourItinerary>> groupedItineraries = {};

    for (final itinerary in tourItineraries.value) {
      if (!groupedItineraries.containsKey(itinerary.dateNumber)) {
        groupedItineraries[itinerary.dateNumber] = [];
      }
      groupedItineraries[itinerary.dateNumber]!.add(itinerary);
    }

    return groupedItineraries;
  }

  /// Subscribe stream đánh giá tour
  Future<void> _fetchTourReviews(String tourId) async {
    try {
      // Subscribe to stream
      _reviewRepository.getReviewsForTour(tourId).listen(
        (reviews) {
          // Sắp xếp theo thời gian mới nhất
          reviews.sort((a, b) {
            return b.reviewCreatedAt.compareTo(a.reviewCreatedAt);
          });

          tourReviews.value = reviews;
          developer.log('Nhận được ${reviews.length} đánh giá tour',
              name: 'TourDetailController');
        },
        onError: (error) {
          developer.log('Lỗi stream đánh giá: $error',
              name: 'TourDetailController');
          tourReviews.value = [];
        },
      );
    } catch (e) {
      developer.log('Lỗi lấy đánh giá tour: $e', name: 'TourDetailController');
      tourReviews.value = [];
    }
  }

  /// Lấy thông tin customer từ cusId
  /// 
  /// **Parameters:**
  /// - [cusId]: ID của customer cần lấy thông tin
  /// 
  /// **Returns:**
  /// - Customer object hoặc null nếu không tìm thấy
  Future<dynamic> getCustomerInfo(String cusId) async {
    try {
      final customer = await _customerRepository.getCustomerById(cusId);
      return customer;
    } catch (e) {
      developer.log('Lỗi lấy thông tin customer cho cusId $cusId: $e',
          name: 'TourDetailController');
      return null;
    }
  }

  /// Lấy danh sách chuyến đi của tour
  Future<void> _fetchTourTrips(String tourId) async {
    try {
      // Subscribe to stream để lắng nghe thay đổi real-time
      // Sử dụng hideNearStartDateTrips = true để ẩn trip trong vòng 3 ngày
      _tripRepository
          .getTripsByTour(tourId, hideNearStartDateTrips: true)
          .listen(
        (trips) {
          // Kiểm tra tour info có sẵn chưa
          final tourInfo = tour.value;
          if (tourInfo == null) {
            developer.log('Tour info chưa sẵn sàng, bỏ qua việc lọc trips',
                name: 'TourDetailController');
            tourTrips.value = trips; // Hiển thị tất cả trips tạm thời
            return;
          }

          // Lọc chỉ lấy các chuyến đi còn chỗ và chưa khởi hành
          final now = DateTime.now();
          final availableTrips = trips.where((trip) {
            final hasAvailableSpace =
                trip.currentCapacity < tourInfo.maxCapacity;
            final notDeparted = trip.tripStartDate.isAfter(now);
            final isUpcoming = trip.tripStatus == TripStatus.upcoming;

            return hasAvailableSpace && notDeparted && isUpcoming;
          }).toList();

          // Sắp xếp theo ngày khởi hành
          availableTrips
              .sort((a, b) => a.tripStartDate.compareTo(b.tripStartDate));

          tourTrips.value = availableTrips;
          developer.log('Nhận được ${availableTrips.length} chuyến đi khả dụng',
              name: 'TourDetailController');

          // Tự động chọn chuyến đi đầu tiên nếu có
          if (availableTrips.isNotEmpty && selectedTrip.value == null) {
            selectedTrip.value = availableTrips.first;
            developer.log(
                'Đã chọn chuyến đi mặc định: ${selectedTrip.value!.tripId}',
                name: 'TourDetailController');
          }
        },
        onError: (error) {
          developer.log('Lỗi stream chuyến đi: $error',
              name: 'TourDetailController');
          tourTrips.value = [];
        },
      );
    } catch (e) {
      developer.log('Lỗi lấy danh sách chuyến đi: $e',
          name: 'TourDetailController');
      tourTrips.value = [];
    }
  }
}
