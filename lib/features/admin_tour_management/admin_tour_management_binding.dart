//file: lib/features/admin_tour_management/admin_tour_management_binding.dart
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/services/cloudinary_service.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_itinerary_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/destination_repository.dart';
import 'controllers/admin_tour_list_controller.dart';
import 'controllers/add_edit_tour_controller.dart';

/// Binding cho Admin Tour Management Feature
/// 
/// **Chức năng:**
/// - Inject tất cả dependencies cần thiết cho tour management
/// - Khởi tạo controllers theo từng route cụ thể
/// - Tuân thủ Quy tắc VÀNG #0: Dependency Injection
/// 
/// **Dependencies được inject:**
/// - Tất cả repositories liên quan: Tour, TourImage, TourItinerary, Province, Destination
/// - Core services: IdGenerator, Cloudinary
/// - FirebaseFirestore instance
class AdminTourManagementBinding extends Bindings {
  @override
  void dependencies() {
    // === CORE SERVICES ===
    // FirebaseFirestore (nếu chưa có)
    if (!Get.isRegistered<FirebaseFirestore>()) {
      Get.lazyPut<FirebaseFirestore>(() => FirebaseFirestore.instance);
    }

    // IdGeneratorService (nếu chưa có)
    if (!Get.isRegistered<IdGeneratorService>()) {
      Get.lazyPut<IdGeneratorService>(() => IdGeneratorService());
    }

    // CloudinaryService (nếu chưa có)
    if (!Get.isRegistered<CloudinaryService>()) {
      Get.lazyPut<CloudinaryService>(() => CloudinaryService());
    }

    // === REPOSITORIES ===
    // ProvinceRepository (nếu chưa có) - cần khởi tạo trước TourRepository
    if (!Get.isRegistered<ProvinceRepository>()) {
      Get.lazyPut<ProvinceRepository>(() => ProvinceRepository(
        firestore: Get.find<FirebaseFirestore>(),
        cloudinaryService: Get.find<CloudinaryService>(),
      ));
    }

    // TourImageRepository (nếu chưa có) - cần khởi tạo trước TourRepository
    if (!Get.isRegistered<TourImageRepository>()) {
      Get.lazyPut<TourImageRepository>(() => TourImageRepository(
        firestore: Get.find<FirebaseFirestore>(),
        cloudinaryService: Get.find<CloudinaryService>(),
      ));
    }

    // TourItineraryRepository (nếu chưa có)
    if (!Get.isRegistered<TourItineraryRepository>()) {
      Get.lazyPut<TourItineraryRepository>(() => TourItineraryRepository(
        firestore: Get.find<FirebaseFirestore>(),
        idGenerator: Get.find<IdGeneratorService>(),
      ));
    }


    // DestinationRepository (nếu chưa có)
    if (!Get.isRegistered<DestinationRepository>()) {
      Get.lazyPut<DestinationRepository>(() => DestinationRepository(
        firestore: Get.find<FirebaseFirestore>(),
        idGenerator: Get.find<IdGeneratorService>(),
      ));
    }

    // TourRepository (nếu chưa có) - cần ProvinceRepository và TourImageRepository
    if (!Get.isRegistered<TourRepository>()) {
      Get.lazyPut<TourRepository>(() => TourRepository(
        firestore: Get.find<FirebaseFirestore>(),
        idGenerator: Get.find<IdGeneratorService>(),
        tourImageRepository: Get.find<TourImageRepository>(),
        provinceRepository: Get.find<ProvinceRepository>(),
      ));
    }

    // === CONTROLLERS ===
    // AdminTourListController - cho route ADMIN_TOUR_LIST
    Get.lazyPut<AdminTourListController>(() => AdminTourListController(
      tourRepository: Get.find<TourRepository>(),
    ));

    // AddEditTourController - cho routes ADMIN_TOUR_ADD & ADMIN_TOUR_EDIT
    Get.lazyPut<AddEditTourController>(() => AddEditTourController(
      tourRepository: Get.find<TourRepository>(),
      tourImageRepository: Get.find<TourImageRepository>(),
      tourItineraryRepository: Get.find<TourItineraryRepository>(),
      provinceRepository: Get.find<ProvinceRepository>(),
      destinationRepository: Get.find<DestinationRepository>(),
      idGenerator: Get.find<IdGeneratorService>(),
    ));
  }
}