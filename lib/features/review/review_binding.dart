// file: lib/features/review/review_binding.dart
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'controllers/add_review_controller.dart';
import 'controllers/view_review_controller.dart';
import '../../data/repositories/review_repository.dart';
import '../../data/repositories/review_image_repository.dart';
import '../../data/repositories/trip_repository.dart';
import '../../data/repositories/tour_repository.dart';
import '../../data/repositories/customer_repository.dart';
import '../../core/services/cloudinary_service.dart';

/// Binding class cho Review feature
///
/// **Chức năng:**
/// - Khởi tạo và inject các dependencies cho AddReviewController
/// - Đảm bảo tất cả repositories được khởi tạo đúng cách
/// - Quản lý lifecycle của controller
///
/// **Tuân thủ:**
/// - GetX binding pattern
/// - Dependency injection với proper initialization
class ReviewBinding extends Bindings {
  @override
  void dependencies() {
    // === KHỞI TẠO SERVICES ===
    final firestore = FirebaseFirestore.instance;
    
    // CloudinaryService
    final cloudinaryService = Get.find<CloudinaryService>();
    
    // === KHỞI TẠO REPOSITORIES ===
    
    // TourRepository (dependency cho ReviewRepository)
    final tourRepository = Get.find<TourRepository>();
    
    // Lấy repositories đã được inject từ InitialBinding
    final reviewRepository = Get.find<ReviewRepository>();
    final reviewImageRepository = Get.find<ReviewImageRepository>();
    final tripRepository = Get.find<TripRepository>();
    
    // === KHỞI TẠO CONTROLLER ===
    Get.lazyPut<AddReviewController>(
      () => AddReviewController(
        reviewRepository: reviewRepository,
        reviewImageRepository: reviewImageRepository,
        tripRepository: tripRepository,
      ),
    );
  }
}

/// Binding riêng cho ViewReviewScreen
class ViewReviewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ViewReviewController>(
      () => ViewReviewController(
        reviewRepository: Get.find<ReviewRepository>(),
        reviewImageRepository: Get.find<ReviewImageRepository>(),
        customerRepository: Get.find<CustomerRepository>(),
      ),
    );
  }
}