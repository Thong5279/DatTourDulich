import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/core/services/id_generator_service.dart';
import 'package:dat_tour_du_lich/core/services/cloudinary_service.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/province_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_image_repository.dart';
import 'controllers/search_controller.dart' as search;

/// Binding cho tính năng tìm kiếm tour
/// Quản lý dependency injection cho SearchController
class SearchBinding extends Bindings {
  @override
  void dependencies() {
    // Inject services
    Get.lazyPut<IdGeneratorService>(
      () => IdGeneratorService(),
    );

    Get.lazyPut<CloudinaryService>(
      () => CloudinaryService(),
    );

    // Inject repositories
    Get.lazyPut<ProvinceRepository>(
      () => ProvinceRepository(
        firestore: FirebaseFirestore.instance,
        cloudinaryService: Get.find<CloudinaryService>(),
      ),
    );

    Get.lazyPut<TourImageRepository>(
      () => TourImageRepository(
        firestore: FirebaseFirestore.instance,
        cloudinaryService: Get.find<CloudinaryService>(),
      ),
    );

    Get.lazyPut<TourRepository>(
      () => TourRepository(
        firestore: FirebaseFirestore.instance,
        idGenerator: Get.find<IdGeneratorService>(),
        tourImageRepository: Get.find<TourImageRepository>(),
        provinceRepository: Get.find<ProvinceRepository>(),
      ),
    );

    // Inject controller (sử dụng put để tạo mới mỗi lần)
    Get.put<search.SearchController>(
      search.SearchController(
        tourRepository: Get.find<TourRepository>(),
        provinceRepository: Get.find<ProvinceRepository>(),
      ),
      permanent: false, // Cho phép controller bị xóa khi route bị hủy
    );
  }
}
