class AppConstants {
  // ===== APP INFORMATION =====
  static const String appName = 'Du Lịch Việt';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Ứng dụng đặt tour du lịch Việt Nam';

  // ===== API CONFIGURATION =====
  static const String baseUrl = 'https://api.dulichviet.com';
  static const String apiVersion = '/v1';
  static const int apiTimeout = 30000; // milliseconds
  static const int maxRetries = 3;

  // ===== STORAGE KEYS =====
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String themeKey = 'app_theme';
  static const String languageKey = 'app_language';
  static const String firstLaunchKey = 'first_launch';
  static const String notificationKey = 'notification_settings';

  // ===== FIRESTORE COLLECTIONS =====
  static const String collectionAdmin = 'Admin';
  static const String collectionCustomer = 'Customer';
  static const String collectionTourGuide = 'Tour_Guide';
  static const String collectionTour = 'Tour';
  static const String collectionTrip = 'Trip';
  static const String collectionBooking = 'Booking';
  static const String collectionTourist = 'Tourist';
  static const String collectionDestination = 'Destination';
  static const String collectionProvince = 'Province';
  static const String collectionPromotion = 'Promotion';
  static const String collectionAppliedPromotion = 'Applied_Promotion';
  static const String collectionReview = 'Review';
  static const String collectionNotification = 'Notification';
  static const String collectionBroadcast = 'Broadcast';
  static const String collectionCounter = 'Counter';
  static const String collectionTourImage = 'Tour_Image';
  static const String collectionDestinationImage = 'Destination_Image';
  static const String collectionReviewImage = 'Review_Image';
  static const String collectionTourItinerary = 'Tour_Itinerary';

  // ===== PAGINATION =====
  static const int defaultPageSize = 10;
  static const int maxPageSize = 50;
  static const int minPageSize = 5;

  // ===== IMAGE CONFIGURATION =====
  static const String defaultAvatar = 'assets/images/default_avatar.png';
  static const String defaultTourImage = 'assets/images/default_tour.png';
  static const String defaultDestinationImage =
      'assets/images/default_destination.png';
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'webp'];

  // ===== VALIDATION RULES =====
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 20;
  static const int minPhoneLength = 10;
  static const int maxPhoneLength = 11;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int minFullNameLength = 2;
  static const int maxFullNameLength = 50;

  // ===== CURRENCY =====
  static const String defaultCurrency = 'VND';
  static const String currencySymbol = '₫';

  // ===== DATE FORMATS =====
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String timeFormat = 'HH:mm';
  static const String apiDateFormat = 'yyyy-MM-dd';
  static const String apiDateTimeFormat = 'yyyy-MM-dd HH:mm:ss';

  // ===== ERROR MESSAGES =====
  static const String networkError = 'Lỗi kết nối mạng. Vui lòng thử lại.';
  static const String serverError = 'Lỗi máy chủ. Vui lòng thử lại sau.';
  static const String unknownError = 'Đã xảy ra lỗi không xác định.';
  static const String invalidCredentials =
      'Tên đăng nhập hoặc mật khẩu không đúng.';
  static const String sessionExpired =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  // ===== SUCCESS MESSAGES =====
  static const String loginSuccess = 'Đăng nhập thành công!';
  static const String registerSuccess = 'Đăng ký thành công!';
  static const String updateSuccess = 'Cập nhật thành công!';
  static const String deleteSuccess = 'Xóa thành công!';
  static const String saveSuccess = 'Lưu thành công!';

  // ===== VALIDATION MESSAGES =====
  static const String requiredField = 'Trường này là bắt buộc.';
  static const String invalidEmail = 'Email không hợp lệ.';
  static const String invalidPhone = 'Số điện thoại không hợp lệ.';
  static const String passwordTooShort =
      'Mật khẩu phải có ít nhất $minPasswordLength ký tự.';
  static const String passwordTooLong =
      'Mật khẩu không được quá $maxPasswordLength ký tự.';
  static const String passwordMismatch = 'Mật khẩu xác nhận không khớp.';

  // ===== FILE UPLOAD =====
  static const int maxFileSize = 10 * 1024 * 1024; // 10MB
  static const List<String> allowedFileTypes = [
    'pdf',
    'doc',
    'docx',
    'jpg',
    'jpeg',
    'png'
  ];

  // ===== CACHE CONFIGURATION =====
  static const int cacheExpiryHours = 24;
  static const int imageCacheExpiryDays = 7;

  // ===== ANIMATION DURATIONS =====
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration longAnimation = Duration(milliseconds: 500);

  // ===== UI CONSTANTS =====
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double defaultRadius = 8.0;
  static const double largeRadius = 16.0;
  static const double defaultElevation = 2.0;
  static const double largeElevation = 8.0;

  // ===== MAP CONFIGURATION =====
  static const double defaultLatitude = 21.0285; // Hanoi
  static const double defaultLongitude = 105.8542;
  static const double defaultZoom = 10.0;
  static const double maxZoom = 18.0;
  static const double minZoom = 5.0;

  // ===== SEARCH CONFIGURATION =====
  static const int searchDebounceMs = 500;
  static const int maxSearchResults = 20;
  static const int searchHistoryLimit = 10;

  // ===== RATING =====
  static const int maxRating = 5;
  static const int minRating = 1;

  // ===== TIME CONSTANTS =====
  static const int secondsInMinute = 60;
  static const int minutesInHour = 60;
  static const int hoursInDay = 24;
  static const int daysInWeek = 7;

  // ===== PRICE RANGES =====
  static const double minPrice = 0.0;
  static const double maxPrice = 10000000.0; // 10 million VND
  static const List<double> priceRanges = [
    0,
    500000,
    1000000,
    2000000,
    5000000,
    10000000,
  ];

  // ===== TOUR FEATURES =====
  static const String featureHotel = 'hotel';
  static const String featureTransport = 'transport';
  static const String featureMeals = 'meals';
  static const String featureGuide = 'guide';
  static const String featureInsurance = 'insurance';
  static const String featureEntrance = 'entrance';

  // ===== LANGUAGES =====
  static const String languageVietnamese = 'vi';
  static const String languageEnglish = 'en';
  static const String languageChinese = 'zh';
  static const String languageKorean = 'ko';
  static const String languageJapanese = 'ja';

  // ===== TIMEZONE =====
  static const String defaultTimezone = 'Asia/Ho_Chi_Minh';

  // ===== SOCIAL MEDIA =====
  static const String facebookUrl = 'https://facebook.com/dulichviet';
  static const String instagramUrl = 'https://instagram.com/dulichviet';
  static const String youtubeUrl = 'https://youtube.com/dulichviet';
  static const String websiteUrl = 'https://dulichviet.com';

  // ===== SUPPORT =====
  static const String supportEmail = 'support@dulichviet.com';
  static const String supportPhone = '1900-1234';
  static const String supportWhatsapp = '+84-123-456-789';

  // ===== LEGAL =====
  static const String privacyPolicyUrl = 'https://dulichviet.com/privacy';
  static const String termsOfServiceUrl = 'https://dulichviet.com/terms';
  static const String refundPolicyUrl = 'https://dulichviet.com/refund';

  // ===== APP STORE LINKS =====
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.dulichviet.app';
  static const String appStoreUrl =
      'https://apps.apple.com/app/dulichviet/id123456789';

  // ===== FEATURE FLAGS =====
  static const bool enablePushNotifications = true;
  static const bool enableLocationServices = true;
  static const bool enableBiometricAuth = true;
  static const bool enableOfflineMode = false;
  static const bool enableDarkMode = true;

  // ===== DEBUG CONFIGURATION =====
  static const bool enableLogging = true;
  static const bool enableAnalytics = true;
  static const bool enableCrashReporting = true;

  // ===== TESTING =====
  static const String testEmail = 'test@example.com';
  static const String testPassword = 'test123456';
  static const String testPhone = '0123456789';

  // ===== MOCK DATA =====
  static const int mockDelayMs = 1000;
  static const bool useMockData = false;
}
