// file: lib/core/constants/repository_constants.dart

/// Constants cho Repository operations
/// Chứa các hằng số liên quan đến data layer, caching, pagination, error handling
class RepositoryConstants {
  // ===== PAGINATION =====
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  static const int minPageSize = 5;
  static const String defaultOrderBy = 'created_at';
  static const String defaultOrderDirection = 'desc';

  // ===== CACHE CONFIGURATION =====
  static const Duration cacheTimeout = Duration(minutes: 5);
  static const Duration longCacheTimeout = Duration(hours: 1);
  static const int maxCacheSize = 1000;
  static const int maxCacheEntries = 100;

  // ===== RETRY CONFIGURATION =====
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);
  static const Duration maxRetryDelay = Duration(seconds: 30);

  // ===== SEARCH CONFIGURATION =====
  static const int maxSearchResults = 50;
  static const int minSearchLength = 2;
  static const int searchDebounceMs = 300;
  static const int maxSearchHistory = 10;

  // ===== ERROR MESSAGES =====
  static const String emptyIdError = 'ID không được để trống';
  static const String emailExistsError = 'Email đã tồn tại trong hệ thống';
  static const String usernameExistsError =
      'Tên đăng nhập đã tồn tại trong hệ thống';
  static const String documentNotFoundError = 'Không tìm thấy dữ liệu';
  static const String networkError = 'Lỗi kết nối mạng';
  static const String validationError = 'Dữ liệu không hợp lệ';
  static const String permissionDeniedError = 'Không có quyền truy cập';
  static const String quotaExceededError = 'Vượt quá giới hạn truy vấn';
  static const String timeoutError = 'Yêu cầu hết thời gian chờ';

  // ===== FIELD VALIDATION =====
  static const int minFullnameLength = 2;
  static const int maxFullnameLength = 50;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 20;
  static const int minAddressLength = 10;
  static const int maxAddressLength = 200;
  static const int minAgeForTourGuide = 18;
  static const int maxAgeForTourGuide = 65;

  // ===== FILE UPLOAD =====
  static const int maxFileSize = 5 * 1024 * 1024; // 5MB
  static const int maxImageSize = 2 * 1024 * 1024; // 2MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> allowedDocumentTypes = ['pdf', 'doc', 'docx'];

  // ===== BATCH OPERATIONS =====
  static const int maxBatchSize = 500;
  static const int maxBatchWriteSize = 500;
  static const Duration batchTimeout = Duration(seconds: 30);

  // ===== QUERY LIMITS =====
  static const int maxQueryResults = 1000;
  static const int maxArrayContains = 10;
  static const int maxInClause = 10;

  // ===== TRANSACTION =====
  static const Duration transactionTimeout = Duration(seconds: 60);
  static const int maxTransactionRetries = 3;

  // ===== REAL-TIME LISTENERS =====
  static const Duration listenerTimeout = Duration(seconds: 30);
  static const int maxActiveListeners = 10;

  // ===== INDEX CONFIGURATION =====
  static const int maxIndexFields = 6;
  static const int maxCompositeIndexes = 200;

  // ===== SECURITY =====
  static const int maxLoginAttempts = 5;
  static const Duration lockoutDuration = Duration(minutes: 15);
  static const int maxPasswordHistory = 5;

  // ===== MONITORING =====
  static const Duration slowQueryThreshold = Duration(seconds: 5);
  static const int maxLogEntries = 1000;
  static const Duration logRetentionPeriod = Duration(days: 30);
}
