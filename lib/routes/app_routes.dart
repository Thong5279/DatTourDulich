/// Định nghĩa tất cả các route name trong ứng dụng
///
/// **Quy ước đặt tên:**
/// - Sử dụng UPPER_CASE với underscore
/// - Prefix theo feature (VD: AUTH_, TOUR_, BOOKING_)
/// - Tên route phải mô tả rõ màn hình
///
/// **Cấu trúc:**
/// - Authentication routes: /login, /register
/// - Main app routes: /home, /profile, etc
/// - Feature routes: /tour/*, /booking/*, etc
abstract class AppRoutes {
  // === INITIAL ROUTES ===
  static const String SPLASH = '/splash';

  // === AUTHENTICATION ROUTES ===
  static const String LOGIN = '/login';
  static const String REGISTER = '/register';
  static const String FORGOT_PASSWORD = '/forgot-password';

  // === MAIN APP ROUTES ===
  static const String HOME = '/home';
  static const String TOUR_LIST_SCREEN = '/home/tour-list'; // Danh sách tour từ HomeScreen
  static const String PROVINCE_LIST_SCREEN = '/home/provinces'; // Danh sách tất cả tỉnh từ HomeScreen
  static const String PROFILE = '/profile';
  static const String SETTINGS = '/settings';
  static const String NOTIFICATIONS = '/notifications';

  // === TOUR ROUTES ===
  static const String TOUR_LIST = '/tour/list';
  static const String TOUR_DETAIL = '/tour/detail';
  static const String TOUR_SEARCH = '/tour/search';

  // === SEARCH ROUTES ===
  static const String SEARCH_RESULTS = '/search/results';

  // === BOOKING ROUTES ===
  static const String BOOKING_CREATE = '/booking/create';
  static const String BOOKING_DETAIL = '/booking/detail';
  static const String BOOKING_LIST = '/booking/list';
  static const String BOOKING_HISTORY = '/booking-history';
  static const String BOOKING_PAYMENT = '/booking/payment';
  static const String DEPOSIT_PAYMENT = '/deposit-payment';

  // === DESTINATION ROUTES ===
  static const String DESTINATION_LIST = '/destination/list';
  static const String DESTINATION_DETAIL = '/destination/detail';

  // === PROMOTION ROUTES ===
  static const String PROMOTIONS = '/promotions';
  static const String PROMOTION_DETAIL = '/promotion-detail';

  // === REVIEW ROUTES ===
  static const String ADD_REVIEW = '/add-review';
  static const String VIEW_REVIEW = '/view-review';
  static const String REVIEW_LIST = '/review/list';
  static const String CUSTOM_IMAGE_PICKER = '/custom-image-picker';

  // === ADMIN ROUTES ===
  static const String ADMIN_DASHBOARD = '/admin-dashboard';
  static const String ADMIN_USERS = '/admin/users';
  static const String ADMIN_TOURS = '/admin/tours';
  static const String ADMIN_BOOKINGS = '/admin/bookings';
  static const String ADMIN_REVENUE_STATISTICS = '/admin/revenue-statistics';
  static const String ADMIN_USER_STATISTICS = '/admin/user-statistics';
  
  // === ADMIN BOOKING MANAGEMENT ROUTES ===
  static const String ADMIN_BOOKING_MANAGEMENT = '/admin/booking-management';
  static const String ADMIN_BOOKING_DETAIL = '/admin/booking-management/detail';
  
  // === ADMIN TOUR MANAGEMENT ROUTES ===
  static const String ADMIN_TOUR_LIST = '/admin/tour-management';
  static const String ADMIN_TOUR_ADD = '/admin/tour-management/add';
  static const String ADMIN_TOUR_EDIT = '/admin/tour-management/edit';
  
  // === ADMIN TRIP MANAGEMENT ROUTES ===
  static const String ADMIN_TRIP_LIST = '/admin/trip-management';
  static const String ADMIN_TRIP_ADD = '/admin/trip-management/add';
  static const String ADMIN_TRIP_EDIT = '/admin/trip-management/edit';
  static const String ADMIN_TRIP_DETAIL = '/admin/trip-management/detail';

  // === TOUR GUIDE ROUTES ===
  static const String TOUR_GUIDE_DASHBOARD = '/tour-guide-dashboard';
  static const String TOUR_GUIDE_ASSIGNED_TRIPS = '/tour-guide/assigned-trips';
  static const String TOUR_GUIDE_TOURIST_VIEW = '/tour-guide/tourist-view';      // View-only screen
  static const String TOUR_GUIDE_TOURIST_CHECKIN = '/tour-guide/tourist-checkin'; // Check-in enabled screen
  
  // Legacy route (keep for compatibility if needed)
  static const String TOUR_GUIDE_TOURIST_LIST = '/tour-guide/tourist-list';
}
