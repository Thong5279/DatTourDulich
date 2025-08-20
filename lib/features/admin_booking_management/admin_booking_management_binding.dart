import 'package:get/get.dart';
import 'controllers/admin_booking_management_controller.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/tour_repository.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/tour_image_repository.dart';
import '../../data/repositories/review_repository.dart';
import '../../data/repositories/tourist_repository.dart';

/// Binding cho Admin Booking Management feature
///
/// **🎯 RESPONSIBILITY:**
/// - Inject AdminBookingManagementController với các dependencies
/// - Sử dụng repositories đã được đăng ký từ main.dart
/// - Quản lý lifecycle của controllers
///
/// **🔗 DEPENDENCIES:**
/// - BookingRepository - Quản lý booking data
/// - TripRepository - Lấy thông tin trip
/// - TourRepository - Lấy thông tin tour
/// - CustomerRepository - Lấy thông tin khách hàng
/// - NotificationRepository - Gửi thông báo
/// - TourImageRepository - Lấy ảnh tour
/// - ReviewRepository - Kiểm tra review existence
/// - TouristRepository - Kiểm tra check-in status cho no-show logic
///
/// **💡 DESIGN PATTERN:**
/// - Sử dụng repositories có sẵn từ main.dart
/// - Chỉ tạo controllers mới với error handling
/// - Theo pattern GetX binding standard
class AdminBookingManagementBinding extends Bindings {
  @override
  void dependencies() {
    try {
      // Controller sử dụng repositories đã có sẵn
      Get.lazyPut<AdminBookingManagementController>(
        () {
          try {
            return AdminBookingManagementController(
              bookingRepository: Get.find<BookingRepository>(),
              tripRepository: Get.find<TripRepository>(),
              tourRepository: Get.find<TourRepository>(),
              customerRepository: Get.find<CustomerRepository>(),
              notificationRepository: Get.find<NotificationRepository>(),
              tourImageRepository: Get.find<TourImageRepository>(),
              reviewRepository: Get.find<ReviewRepository>(),
              touristRepository: Get.find<TouristRepository>(),
            );
          } catch (e) {
            throw Exception('Không thể khởi tạo AdminBookingManagementController: $e');
          }
        },
      );
    } catch (e) {
      throw Exception('AdminBookingManagementBinding dependencies failed: $e');
    }
  }
}