// main.dart

import 'dart:developer' as developer; // <-- Thêm logging
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Import file cấu hình firebase
import 'firebase_options.dart';

// Import hệ thống routing
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

// Import Controllers
import 'features/main/main_controller.dart';
import 'features/notification/controllers/notification_controller.dart';

// Import Services
import 'core/services/id_generator_service.dart';
import 'core/services/cloudinary_service.dart';

// Import Repositories
import 'package:cloud_firestore/cloud_firestore.dart';
import 'data/repositories/admin_repository.dart';
import 'data/repositories/customer_repository.dart';
import 'data/repositories/tour_guide_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/province_repository.dart';
import 'data/repositories/destination_image_repository.dart';
import 'data/repositories/tour_repository.dart';
import 'data/repositories/tour_image_repository.dart';
import 'data/repositories/tour_itinerary_repository.dart';
import 'data/repositories/trip_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/tourist_repository.dart';
import 'data/repositories/promotion_repository.dart';
import 'data/repositories/applied_promotion_repository.dart';
import 'data/repositories/review_repository.dart';
import 'data/repositories/review_image_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/broadcast_repository.dart';

Future<void> main() async {
  // Đảm bảo các binding của Flutter đã sẵn sàng
  WidgetsFlutterBinding.ensureInitialized();

  print('>>> MAIN: Bắt đầu khởi tạo ứng dụng...');
  developer.log('Main: Bắt đầu khởi tạo ứng dụng...', name: 'App');

  // Khởi tạo Firebase và chờ cho đến khi hoàn tất
  print('>>> MAIN: Đang khởi tạo Firebase...');
  developer.log('Main: Đang khởi tạo Firebase...', name: 'App');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  print('>>> MAIN: Firebase đã sẵn sàng!');
  developer.log('Main: Firebase đã sẵn sàng!', name: 'App');

  // Khởi tạo GetStorage
  print('>>> MAIN: Đang khởi tạo GetStorage...');
  developer.log('Main: Đang khởi tạo GetStorage...', name: 'App');
  await GetStorage.init();
  print('>>> MAIN: GetStorage đã sẵn sàng!');
  developer.log('Main: GetStorage đã sẵn sàng!', name: 'App');

  print('>>> MAIN: Khởi chạy ứng dụng với route khởi đầu: ${AppRoutes.SPLASH}');
  developer.log(
      'Main: Khởi chạy ứng dụng với route khởi đầu: ${AppRoutes.SPLASH}',
      name: 'App');

  // Chỉ chạy App SAU KHI Firebase đã sẵn sàng
  print('>>> MAIN: Gọi runApp(MyApp())...');
  runApp(const MyApp());
}

/// Binding toàn cục để inject TẤT CẢ các dependency "dài hạn" (Services, Repositories)
/// và MainController ngay khi ứng dụng khởi động.
/// Được sắp xếp theo đúng thứ tự phụ thuộc để tránh lỗi.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    developer.log('🚀 InitialBinding: Bắt đầu inject dependencies...',
        name: 'InitialBinding');
    print('🚀 InitialBinding: Bắt đầu inject dependencies...');
    final firestore = FirebaseFirestore.instance;

    // === BƯỚC 1: SERVICES (Không phụ thuộc gì) ===
    Get.lazyPut(() => IdGeneratorService(), fenix: true);
    Get.lazyPut(() => CloudinaryService(), fenix: true);
    Get.lazyPut(() => GetStorage(), fenix: true);

    // === BƯỚC 2: REPOSITORIES CƠ BẢN (Không phụ thuộc repo khác) ===
    Get.lazyPut(
        () => AdminRepository(
              firestore: firestore,
              idGenerator: Get.find(),
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => CustomerRepository(
              firestore: firestore,
              idGenerator: Get.find(),
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => TourGuideRepository(
              firestore: firestore,
              idGenerator: Get.find(),
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => TouristRepository(
              firestore: firestore,
              idGenerator: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => ProvinceRepository(
              firestore: firestore,
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => PromotionRepository(
              firestore: firestore,
              idGenerator: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => AppliedPromotionRepository(
              firestore: firestore,
            ),
        fenix: true);
    Get.lazyPut(
        () => TourImageRepository(
              firestore: firestore,
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => DestinationImageRepository(
              firestore: firestore,
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => ReviewImageRepository(
              firestore: firestore,
              cloudinaryService: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => TourItineraryRepository(
              firestore: firestore,
              idGenerator: Get.find(),
            ),
        fenix: true);
    Get.lazyPut(
        () => NotificationRepository(
              firestore: firestore,
            ),
        fenix: true);

    // === BƯỚC 3: REPOSITORIES PHỤ THUỘC ===
    Get.lazyPut(
        () => BroadcastRepository(
              firestore: firestore,
              notificationRepository: Get.find(),
              customerRepository: Get.find(),
              tourGuideRepository: Get.find(),
            ),
        fenix: true);

    Get.lazyPut(
        () => AuthRepository(
              customerRepository: Get.find(),
              adminRepository: Get.find(),
              tourGuideRepository: Get.find(),
            ),
        fenix: true);

    // Khởi tạo TourRepository trước (không cần TripRepository trong constructor)
    Get.lazyPut(
        () => TourRepository(
              firestore: firestore,
              idGenerator: Get.find(),
              tourImageRepository: Get.find(),
              provinceRepository: Get.find(),
            ),
        fenix: true);

    // Khởi tạo TripRepository sau (sử dụng TourRepository)
    Get.lazyPut(
        () => TripRepository(
              firestore,
              Get.find<IdGeneratorService>(),
              Get.find<TouristRepository>(),
              Get.find<TourRepository>(),
            ),
        fenix: true);

    Get.lazyPut(
        () => BookingRepository(
              firestore: firestore,
              idGenerator: Get.find<IdGeneratorService>(),
              tourRepository: Get.find(),
              tripRepository: Get.find(),
              notificationRepository: Get.find(),
              adminRepository: Get.find(),
              touristRepository: Get.find(),
            ),
        fenix: true);

    Get.lazyPut(
        () => ReviewRepository(
              firestore: firestore,
              tourRepository: Get.find(),
            ),
        fenix: true);

    // === BƯỚC 4: MAIN CONTROLLER ===
    developer.log('🎯 InitialBinding: Đang tạo MainController...', name: 'InitialBinding');
    print('🎯 InitialBinding: Đang tạo MainController...');
    
    final mainController = MainController(
      storage: Get.find(),
      bookingRepository: Get.find(),
      tripRepository: Get.find(),
    );
    
    Get.put(mainController, permanent: true);

    // === BƯỚC 5: NOTIFICATION CONTROLLER (GLOBAL INJECTION) ===
    developer.log('🔔 InitialBinding: Đang inject NotificationController globally...', name: 'InitialBinding');
    print('🔔 InitialBinding: Đang inject NotificationController globally...');
    
    Get.lazyPut(() => NotificationController(
      notificationRepository: Get.find(),
      mainController: Get.find(),
    ), fenix: true);
    
    developer.log('✅ NotificationController đã được inject globally', name: 'InitialBinding');

    developer.log('✅ InitialBinding: Hoàn thành inject tất cả dependencies!', name: 'InitialBinding');
    print('✅ InitialBinding: Hoàn thành inject tất cả dependencies!');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('>>> MyApp: build() được gọi');
    return GetMaterialApp(
      title: 'Du lịch Việt',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        textTheme: GoogleFonts.beVietnamProTextTheme(),
        fontFamily: GoogleFonts.beVietnamPro().fontFamily,
        // Cấu hình màu nền cho page transitions
        scaffoldBackgroundColor: Colors.grey[100],
        canvasColor: Colors.grey[100],
        // Cấu hình transition theme
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),

      // Cấu hình routing - SỬ DỤNG SPLASH ĐỂ XỬ LÝ ROLE-BASED NAVIGATION
      initialRoute: AppRoutes.SPLASH,
      getPages: AppPages.routes,

      // Binding toàn cục cho dependency injection
      initialBinding: InitialBinding(),

      // Localization delegates cho DatePicker và các widget khác
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // Hỗ trợ tiếng Việt
      supportedLocales: const [
        Locale('vi', 'VN'), // Tiếng Việt
        Locale('en', 'US'), // Tiếng Anh (fallback)
      ],

      locale: const Locale('vi', 'VN'), // Mặc định tiếng Việt

      debugShowCheckedModeBanner: false,
    );
  }
}
