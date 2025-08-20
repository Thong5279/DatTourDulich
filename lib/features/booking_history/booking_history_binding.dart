import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/features/booking_history/controllers/booking_history_controller.dart';
import 'package:dat_tour_du_lich/features/booking_history/controllers/booking_detail_controller.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tourist_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/review_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/notification_repository.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/services/cloudinary_service.dart';
import 'package:dat_tour_du_lich/features/main/main_controller.dart';

/// Binding để inject controllers cho tính năng booking history
/// Dependencies đã được setup sẵn trong InitialBinding
class BookingHistoryBinding extends Bindings {
  @override
  void dependencies() {
    print('🔗 BookingHistoryBinding: Bắt đầu inject controllers...');
    
    // Verify dependencies exist first
    try {
      print('🔍 BookingHistoryBinding: Kiểm tra dependencies...');
      
      // Check if dependencies exist
      final bookingRepo = Get.find<BookingRepository>();
      final mainController = Get.find<MainController>();
      final tourImageRepo = Get.find<TourImageRepository>();
      final touristRepo = Get.find<TouristRepository>();
      print('✅ BookingHistoryBinding: Dependencies OK - BookingRepository, MainController, TourImageRepository và TouristRepository tồn tại');
      
      // Inject BookingHistoryController with immediate instantiation
      Get.put<BookingHistoryController>(
        BookingHistoryController(
          bookingRepository: bookingRepo,
          mainController: mainController,
          tourImageRepository: tourImageRepo,
          touristRepository: touristRepo,
        ),
        permanent: false,
      );
      
      print('📋 BookingHistoryBinding: BookingHistoryController đã được inject (put)');

      // Inject BookingDetailController with lazyPut
      Get.lazyPut<BookingDetailController>(
        () {
          print('📋 BookingHistoryBinding: Tạo BookingDetailController...');
          return BookingDetailController(
            bookingRepository: Get.find<BookingRepository>(),
            tripRepository: Get.find<TripRepository>(),
            tourRepository: Get.find<TourRepository>(),
            touristRepository: Get.find<TouristRepository>(),
            reviewRepository: Get.find<ReviewRepository>(),
            tourImageRepository: Get.find<TourImageRepository>(),
          );
        },
      );
      
      print('✅ BookingHistoryBinding: Hoàn thành inject controllers!');
    } catch (e) {
      print('💥 BookingHistoryBinding: Lỗi inject controllers: $e');
      // Log dependency status manually
      print('📊 Checking dependency status:');
      try {
        Get.find<BookingRepository>();
        print('  ✅ BookingRepository: OK');
      } catch (_) {
        print('  ❌ BookingRepository: MISSING');
      }
      try {
        Get.find<MainController>();
        print('  ✅ MainController: OK');
      } catch (_) {
        print('  ❌ MainController: MISSING');
      }
      try {
        Get.find<TourImageRepository>();
        print('  ✅ TourImageRepository: OK');
      } catch (_) {
        print('  ❌ TourImageRepository: MISSING');
      }
      try {
        Get.find<TouristRepository>();
        print('  ✅ TouristRepository: OK');
      } catch (_) {
        print('  ❌ TouristRepository: MISSING');
      }
      rethrow;
    }
  }
}
