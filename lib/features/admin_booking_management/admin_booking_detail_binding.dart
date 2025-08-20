import 'package:get/get.dart';
import 'controllers/admin_booking_detail_controller.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/tour_repository.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/tourist_repository.dart';
import '../../data/repositories/tour_image_repository.dart';

/// Binding cho Admin Booking Detail feature
///
/// **🎯 RESPONSIBILITY:**
/// - Inject AdminBookingDetailController với các dependencies
/// - Sử dụng repositories đã được đăng ký từ main.dart
/// - Quản lý lifecycle của controller
///
/// **🔗 DEPENDENCIES:**
/// - BookingRepository - Quản lý booking data và actions
/// - TripRepository - Lấy thông tin trip
/// - TourRepository - Lấy thông tin tour
/// - CustomerRepository - Lấy thông tin khách hàng (Admin-specific)
/// - TouristRepository - Lấy danh sách hành khách
/// - TourImageRepository - Lấy ảnh tour
///
/// **💡 DESIGN PATTERN:**
/// - Sử dụng repositories có sẵn từ main.dart
/// - Chỉ tạo controllers mới với error handling
/// - Theo pattern GetX binding standard
class AdminBookingDetailBinding extends Bindings {
  @override
  void dependencies() {
    try {
      // Controller sử dụng repositories đã có sẵn
      Get.lazyPut<AdminBookingDetailController>(
        () {
          try {
            return AdminBookingDetailController(
              bookingRepository: Get.find<BookingRepository>(),
              tripRepository: Get.find<TripRepository>(),
              tourRepository: Get.find<TourRepository>(),
              customerRepository: Get.find<CustomerRepository>(),
              touristRepository: Get.find<TouristRepository>(),
              tourImageRepository: Get.find<TourImageRepository>(),
            );
          } catch (e) {
            throw Exception('Không thể khởi tạo AdminBookingDetailController: $e');
          }
        },
      );
    } catch (e) {
      throw Exception('AdminBookingDetailBinding dependencies failed: $e');
    }
  }
}