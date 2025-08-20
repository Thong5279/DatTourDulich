import 'package:get/get.dart';

// Import routes
import 'app_routes.dart';

// Import Splash feature
import '../features/splash/splash_screen.dart';
import '../features/splash/splash_binding.dart';

// Import Authentication feature
import '../features/authentication/views/login_screen.dart';
import '../features/authentication/views/register_screen.dart';
import '../features/authentication/auth_binding.dart';

// Import Home feature
import '../features/home/views/home_screen.dart';
import '../features/home/views/tour_list_screen.dart';
import '../features/home/views/province_list_screen.dart';
import '../features/home/home_binding.dart';
import '../features/home/tour_list_binding.dart';
import '../features/home/province_list_binding.dart';

// Import Tour Detail feature
import '../features/tour_detail/views/tour_detail_screen.dart';
import '../features/tour_detail/tour_detail_binding.dart';

// Import Admin Dashboard feature
import '../features/admin_dashboard/views/admin_dashboard_screen.dart';
import '../features/admin_dashboard/admin_dashboard_binding.dart';

// Import Admin Reports feature
import '../features/admin_reports/views/revenue_statistics_screen.dart';
import '../features/admin_reports/admin_reports_binding.dart';

// Import Admin User Statistics feature
import '../features/admin_user_statistics/views/user_statistics_screen.dart';
import '../features/admin_user_statistics/admin_user_statistics_binding.dart';

// Import Tour Guide Dashboard feature
import '../features/tour_guide_dashboard/views/tour_guide_dashboard_screen.dart';
import '../features/tour_guide_dashboard/views/assigned_trips_screen.dart';
import '../features/tour_guide_dashboard/views/tourist_checkin_screen.dart';
import '../features/tour_guide_dashboard/views/tourist_view_screen.dart';
import '../features/tour_guide_dashboard/tour_guide_dashboard_binding.dart';

// Import Booking feature
import '../features/booking/views/create_booking_screen.dart';
import '../features/booking/views/deposit_payment_screen.dart';
import '../features/booking/booking_binding.dart';
import '../features/booking/deposit_payment_binding.dart';

// Import Booking History feature
import '../features/booking_history/views/booking_history_screen.dart';
import '../features/booking_history/views/booking_detail_screen.dart';
import '../features/booking_history/booking_history_binding.dart';

// Import Search feature
import '../features/search/views/search_results_screen.dart';
import '../features/search/search_binding.dart';

// Import Promotions feature
import '../features/promotions/views/promotions_screen.dart';
import '../features/promotions/views/promotion_detail_screen.dart';
import '../features/promotions/promotions_binding.dart';
import '../features/promotions/promotion_detail_binding.dart';

// Import Notification feature
import '../features/notification/views/notification_screen.dart';
import '../features/notification/notification_binding.dart';

// Import Review feature
import '../features/review/views/add_review_screen.dart';
import '../features/review/views/view_review_screen.dart';
import '../features/review/views/custom_image_picker_screen.dart';
import '../features/review/review_binding.dart';
import '../features/review/custom_image_picker_binding.dart';

// Import Admin Tour Management feature
import '../features/admin_tour_management/views/admin_tour_list_screen.dart';
import '../features/admin_tour_management/views/add_edit_tour_screen.dart';
import '../features/admin_tour_management/admin_tour_management_binding.dart';

// Import Admin Trip Management feature
import '../features/admin_trip_management/views/admin_trip_list_screen.dart';
import '../features/admin_trip_management/views/add_edit_trip_screen.dart';
import '../features/admin_trip_management/views/trip_detail_screen.dart';
import '../features/admin_trip_management/admin_trip_management_binding.dart';

// Import Admin Booking Management feature
import '../features/admin_booking_management/views/admin_booking_list_screen.dart';
import '../features/admin_booking_management/views/admin_booking_detail_screen.dart';
import '../features/admin_booking_management/admin_booking_management_binding.dart';
import '../features/admin_booking_management/admin_booking_detail_binding.dart';

/// Quản lý tất cả các GetPage cho ứng dụng
///
/// **Cấu trúc:**
/// - Mỗi GetPage định nghĩa một route với:
///   - name: Tên route từ AppRoutes
///   - page: Widget screen tương ứng
///   - binding: Dependency injection binding
///   - transition: Animation chuyển trang (optional)
///
/// **Quy ước:**
/// - Group các routes theo feature
/// - Comment rõ ràng cho từng nhóm
/// - Sử dụng transition phù hợp với UX
class AppPages {
  AppPages._();

  /// Route khởi đầu của ứng dụng
  static const INITIAL = AppRoutes.SPLASH;

  /// Danh sách tất cả các routes
  static final routes = [
    // === SPLASH ROUTE ===
    GetPage(
      name: AppRoutes.SPLASH,
      page: () => const SplashScreen(),
      binding: SplashBinding(),
      transition: Transition.fade,
    ),

    // === AUTHENTICATION ROUTES ===
    GetPage(
      name: AppRoutes.LOGIN,
      page: () => const LoginScreen(),
      binding: AuthBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.REGISTER,
      page: () => const RegisterScreen(),
      binding: AuthBinding(),
      transition: Transition.rightToLeft,
    ),

    // === MAIN APP ROUTES ===
    GetPage(
      name: AppRoutes.HOME,
      page: () => const HomeScreen(),
      binding: HomeBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.TOUR_LIST_SCREEN,
      page: () => const TourListScreen(),
      binding: TourListBinding(), // Sử dụng TourListBinding riêng
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.PROVINCE_LIST_SCREEN,
      page: () => const ProvinceListScreen(),
      binding: ProvinceListBinding(), // Sử dụng ProvinceListBinding riêng
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.NOTIFICATIONS,
      page: () => const NotificationScreen(),
      binding: NotificationBinding(),
      transition: Transition.rightToLeft,
    ),

    // === DASHBOARD ROUTES (Role-based) ===
    GetPage(
      name: AppRoutes.ADMIN_DASHBOARD,
      page: () => const AdminDashboardScreen(),
      binding: AdminDashboardBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.ADMIN_REVENUE_STATISTICS,
      page: () => const RevenueStatisticsScreen(),
      binding: AdminReportsBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_USER_STATISTICS,
      page: () => const UserStatisticsScreen(),
      binding: AdminUserStatisticsBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.TOUR_GUIDE_DASHBOARD,
      page: () => const TourGuideDashboardScreen(),
      binding: TourGuideDashboardBinding(),
      transition: Transition.fadeIn,
    ),

    // === TOUR GUIDE ROUTES ===
    GetPage(
      name: AppRoutes.TOUR_GUIDE_ASSIGNED_TRIPS,
      page: () => const AssignedTripsScreen(),
      binding: TourGuideDashboardBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.TOUR_GUIDE_TOURIST_VIEW,
      page: () => const TouristViewScreen(),
      binding: TourGuideDashboardBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.TOUR_GUIDE_TOURIST_CHECKIN,
      page: () => const TouristCheckInScreen(),
      binding: TourGuideDashboardBinding(),
      transition: Transition.rightToLeft,
    ),
    // Legacy route (mapped to check-in screen for backward compatibility)
    GetPage(
      name: AppRoutes.TOUR_GUIDE_TOURIST_LIST,
      page: () => const TouristCheckInScreen(),
      binding: TourGuideDashboardBinding(),
      transition: Transition.rightToLeft,
    ),

    // === TOUR ROUTES ===
    GetPage(
      name: AppRoutes.TOUR_DETAIL,
      page: () => const TourDetailScreen(),
      binding: TourDetailBinding(),
      transition: Transition.rightToLeft,
    ),

    // === SEARCH ROUTES ===
    GetPage(
      name: AppRoutes.SEARCH_RESULTS,
      page: () => const SearchResultsScreen(),
      binding: SearchBinding(),
      transition: Transition.rightToLeft,
    ),

    // TODO: Add more tour routes
    // GetPage(
    //   name: AppRoutes.TOUR_LIST,
    //   page: () => const TourListScreen(),
    //   binding: TourBinding(),
    // ),

    // === BOOKING ROUTES ===
    GetPage(
      name: AppRoutes.BOOKING_CREATE,
      page: () => const CreateBookingScreen(),
      binding: BookingBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.DEPOSIT_PAYMENT,
      page: () => const DepositPaymentScreen(),
      binding: DepositPaymentBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.BOOKING_HISTORY,
      page: () => const BookingHistoryScreen(),
      binding: BookingHistoryBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.BOOKING_DETAIL,
      page: () => const BookingDetailScreen(),
      binding:
          BookingHistoryBinding(), // Dùng chung binding vì đã inject BookingDetailController
      transition: Transition.rightToLeft,
    ),
    // === PROMOTION ROUTES ===
    GetPage(
      name: AppRoutes.PROMOTIONS,
      page: () => const PromotionsScreen(),
      binding: PromotionsBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.PROMOTION_DETAIL,
      page: () => const PromotionDetailScreen(),
      binding: PromotionDetailBinding(),
      transition: Transition.rightToLeft,
    ),

    // === REVIEW ROUTES ===
    GetPage(
      name: AppRoutes.ADD_REVIEW,
      page: () => const AddReviewScreen(),
      binding: ReviewBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.VIEW_REVIEW,
      page: () => const ViewReviewScreen(),
      binding: ViewReviewBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.CUSTOM_IMAGE_PICKER,
      page: () => const CustomImagePickerScreen(),
      binding: CustomImagePickerBinding(),
      transition: Transition.downToUp, // Bottom sheet style
    ),

    // === ADMIN TOUR MANAGEMENT ROUTES ===
    GetPage(
      name: AppRoutes.ADMIN_TOUR_LIST,
      page: () => const AdminTourListScreen(),
      binding: AdminTourManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_TOUR_ADD,
      page: () => const AddEditTourScreen(),
      binding: AdminTourManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_TOUR_EDIT,
      page: () => const AddEditTourScreen(),
      binding: AdminTourManagementBinding(),
      transition: Transition.rightToLeft,
    ),

    // === ADMIN TRIP MANAGEMENT ROUTES ===
    GetPage(
      name: AppRoutes.ADMIN_TRIP_LIST,
      page: () => const AdminTripListScreen(),
      binding: AdminTripManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_TRIP_ADD,
      page: () => const AddEditTripScreen(),
      binding: AdminTripManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_TRIP_EDIT,
      page: () => const AddEditTripScreen(),
      binding: AdminTripManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_TRIP_DETAIL,
      page: () => const TripDetailScreen(),
      binding: AdminTripManagementBinding(),
      transition: Transition.rightToLeft,
    ),

    // === ADMIN BOOKING MANAGEMENT ROUTES ===
    GetPage(
      name: AppRoutes.ADMIN_BOOKING_MANAGEMENT,
      page: () => const AdminBookingListScreen(),
      binding: AdminBookingManagementBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.ADMIN_BOOKING_DETAIL,
      page: () => const AdminBookingDetailScreen(),
      binding: AdminBookingDetailBinding(),
      transition: Transition.rightToLeft,
    ),

    // === ADMIN ROUTES ===
    // GetPage(
    //   name: AppRoutes.ADMIN_DASHBOARD,
    //   page: () => const AdminDashboardScreen(),
    //   binding: AdminBinding(),
    //   middlewares: [AdminAuthMiddleware()],
    // ),
  ];
}
