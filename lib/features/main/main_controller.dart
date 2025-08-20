import 'dart:developer' as developer;
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';
import 'package:dat_tour_du_lich/data/models/base/base_user_model.dart';
import 'package:dat_tour_du_lich/data/models/customer_model.dart';
import 'package:dat_tour_du_lich/data/models/admin_model.dart';
import 'package:dat_tour_du_lich/data/models/tour_guide_model.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';

/// Controller chính quản lý trạng thái đăng nhập toàn ứng dụng
///
/// Chịu trách nhiệm:
/// - Quản lý session người dùng
/// - Theo dõi trạng thái đăng nhập
/// - Lưu trữ thông tin người dùng hiện tại
/// - Thực hiện semi-automatic status updates (Booking + Trip)
class MainController extends GetxController {
  // Dependencies
  final GetStorage _storage;
  final BookingRepository _bookingRepository;
  final TripRepository _tripRepository;

  MainController({
    required GetStorage storage,
    required BookingRepository bookingRepository,
    required TripRepository tripRepository,
  }) : _storage = storage,
       _bookingRepository = bookingRepository,
       _tripRepository = tripRepository;

  // === REACTIVE STATE ===

  /// Trạng thái đăng nhập của người dùng
  final RxBool isLoggedIn = false.obs;

  /// Thông tin người dùng hiện tại (null nếu chưa đăng nhập)
  final Rxn<BaseUserModel> currentUser = Rxn<BaseUserModel>();

  /// Vai trò của người dùng hiện tại
  final Rx<UserRole> currentUserRole = Rx<UserRole>(UserRole.guest);

  // === STORAGE KEYS ===
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyCurrentUser = 'current_user';
  static const String _keyUserRole = 'user_role';
  static const String _keyUserId = 'user_id'; // Thêm key để lưu user ID

  @override
  void onInit() {
    super.onInit();
    _loadUserSession();
    
    // Thực hiện kiểm tra và cập nhật booking statuses dựa trên vai trò
    _checkAndUpdateBookingStatuses();
  }

  /// Kiểm tra và cập nhật status dựa trên vai trò người dùng
  ///
  /// **🎯 ROLE-BASED AUTO-UPDATE SYSTEM:**
  /// - **Guest**: Không thực hiện bất kỳ cập nhật nào (tiết kiệm tài nguyên)
  /// - **Customer**: Chỉ cập nhật booking của chính họ
  /// - **TourGuide**: Không thực hiện cập nhật (chỉ xem tour được phân công)
  /// - **Admin**: Cập nhật toàn hệ thống (Booking + Trip automation)
  ///
  /// **Logic nghiệp vụ:**
  /// - Tránh xử lý automation không cần thiết cho non-admin users
  /// - Tối ưu performance và bảo mật thông tin
  void _checkAndUpdateBookingStatuses() {
    try {
      final role = currentUserRole.value;
      
      developer.log(
        'Kiểm tra auto-update cho vai trò: ${role.displayName}',
        name: 'MainController',
      );

      switch (role) {
        case UserRole.guest:
          // Guest không cần update gì cả
          developer.log(
            'Guest user - bỏ qua auto-update để tiết kiệm tài nguyên',
            name: 'MainController',
          );
          break;

        case UserRole.customer:
          // Customer chỉ update booking của họ
          final customerId = getCurrentUserId();
          if (customerId != null) {
            developer.log(
              'Customer user - thực hiện auto-update cho booking của $customerId',
              name: 'MainController',
            );
            performCustomerSpecificUpdates();
          }
          break;

        case UserRole.guide:
          // TourGuide không cần update booking statuses
          developer.log(
            'TourGuide user - không cần auto-update booking statuses',
            name: 'MainController',
          );
          break;

        case UserRole.admin:
          // Admin update toàn hệ thống (Booking + Trip)
          developer.log(
            'Admin user - thực hiện auto-update toàn hệ thống (Booking + Trip)',
            name: 'MainController',
          );
          performAutoStatusUpdates();
          performTripAutomation();
          // TODO: Trong tương lai, có thể thêm một nút trong AdminDashboard để Admin có thể kích hoạt tác vụ này thủ công
          break;
      }
    } catch (e) {
      developer.log(
        'Lỗi trong _checkAndUpdateBookingStatuses: $e',
        name: 'MainController',
      );
    }
  }

  /// Tải thông tin session người dùng từ GetStorage
  ///
  /// Kiểm tra xem có thông tin đăng nhập được lưu trữ không
  /// và cập nhật state tương ứng
  void _loadUserSession() {
    try {
      print('🔄 MainController: Bắt đầu load session...');

      final savedIsLoggedIn = _storage.read(_keyIsLoggedIn) ?? false;
      final savedUserData = _storage.read(_keyCurrentUser);
      final savedRoleString = _storage.read(_keyUserRole);
      final savedUserId = _storage.read(_keyUserId);

      print(
          '🔍 Session data: isLoggedIn=$savedIsLoggedIn, hasUserData=${savedUserData != null}, role=$savedRoleString, userId=$savedUserId');

      if (savedIsLoggedIn &&
          savedUserData != null &&
          savedRoleString != null &&
          savedUserId != null) {
        final role = UserRole.fromString(savedRoleString);

        // Deserialize user object dựa trên role
        BaseUserModel? user =
            _deserializeUser(savedUserData, role, savedUserId);

        if (user != null) {
          isLoggedIn.value = true;
          currentUser.value = user;
          currentUserRole.value = role;

          print(
              '✅ MainController: Session loaded thành công - ${role.displayName} (${user.id})');
          developer.log(
              'Đã tải session người dùng: ${role.displayName} (${user.id})',
              name: 'MainController');
        } else {
          print('❌ MainController: Không thể deserialize user object');
          _resetToGuestState();
        }
      } else {
        // Nếu thiếu thông tin, reset về trạng thái guest
        print('🚫 MainController: Không có session hợp lệ');
        _resetToGuestState();
        developer.log('Không có session hợp lệ, đặt về chế độ khách',
            name: 'MainController');
      }
    } catch (e) {
      print('💥 MainController: Lỗi load session: $e');
      developer.log('Lỗi tải session: $e', name: 'MainController');
      _resetToGuestState();
    }
  }

  /// Deserialize user object từ storage data
  BaseUserModel? _deserializeUser(
      dynamic userData, UserRole role, String userId) {
    try {
      // Nếu userData là Map (đã được deserialized bởi GetStorage)
      if (userData is Map<String, dynamic>) {
        switch (role) {
          case UserRole.customer:
            return Customer.fromMap(userData, userId);
          case UserRole.admin:
            return Admin.fromMap(userData, userId);
          case UserRole.guide:
            return TourGuide.fromMap(userData, userId);
          case UserRole.guest:
            return null;
        }
      }

      print('❌ UserData không phải Map: ${userData.runtimeType}');
      return null;
    } catch (e) {
      print('💥 Lỗi deserialize user: $e');
      return null;
    }
  }

  /// Xử lý khi đăng nhập thành công
  ///
  /// @param loginResult Kết quả từ AuthRepository.login()
  /// Format: {
  ///   'userObject': Customer/TourGuide/Admin object,
  ///   'userRole': UserRole enum
  /// }
  void loginSuccess(Map<String, dynamic> loginResult) {
    try {
      final user = loginResult['userObject'];
      final roleData = loginResult['userRole'];

      if (user == null || roleData == null) {
        throw Exception('Dữ liệu đăng nhập không hợp lệ');
      }

      final role = roleData as UserRole;
      final baseUser = user as BaseUserModel;

      print(
          '💾 MainController: Lưu session cho ${role.displayName} (${baseUser.id})');

      // Cập nhật reactive state với error handling
      try {
        isLoggedIn.value = true;
        currentUser.value = baseUser;
        currentUserRole.value = role;
      } catch (streamError) {
        developer.log(
          'Warning: Reactive state update error: $streamError',
          name: 'MainController'
        );
        // Continue với storage operations ngay cả khi reactive state failed
      }

      // Lưu vào storage - Convert user object thành Map để serialize đúng
      Map<String, dynamic> userMap;

      if (user is Customer) {
        userMap = (user as Customer).toMap();
      } else if (user is Admin) {
        userMap = (user as Admin).toMap();
      } else if (user is TourGuide) {
        userMap = (user as TourGuide).toMap();
      } else {
        throw Exception('Unknown user type: ${user.runtimeType}');
      }

      _storage.write(_keyIsLoggedIn, true);
      _storage.write(_keyCurrentUser, userMap);
      _storage.write(_keyUserRole, role.value);
      _storage.write(_keyUserId, baseUser.id);

      print('✅ MainController: Session đã lưu thành công');
      developer.log(
          'Đăng nhập thành công: ${role.displayName} (${baseUser.id})',
          name: 'MainController');
    } catch (e) {
      print('💥 MainController: Lỗi lưu session: $e');
      developer.log('Lỗi xử lý đăng nhập thành công: $e',
          name: 'MainController');
      throw Exception('Không thể xử lý thông tin đăng nhập: $e');
    }
  }

  /// Đăng xuất người dùng
  ///
  /// Xóa tất cả thông tin session và reset về trạng thái khách vãng lai
  /// Sau đó điều hướng về HomeScreen
  void logout() {
    try {
      print('🚪 MainController: Đăng xuất...');

      // Xóa khỏi storage
      _storage.remove(_keyIsLoggedIn);
      _storage.remove(_keyCurrentUser);
      _storage.remove(_keyUserRole);
      _storage.remove(_keyUserId);

      // Reset reactive state
      _resetToGuestState();

      // Điều hướng về HomeScreen
      Get.offAllNamed('/home');

      print('✅ MainController: Đăng xuất thành công');
      developer.log('Đăng xuất thành công và điều hướng về HomeScreen', name: 'MainController');
    } catch (e) {
      print('💥 MainController: Lỗi đăng xuất: $e');
      developer.log('Lỗi đăng xuất: $e', name: 'MainController');
      // Vẫn reset state và điều hướng ngay cả khi có lỗi storage
      _resetToGuestState();
      Get.offAllNamed('/home');
    }
  }

  /// Reset về trạng thái khách vãng lai
  void _resetToGuestState() {
    isLoggedIn.value = false;
    currentUser.value = null;
    currentUserRole.value = UserRole.guest;
  }

  /// Kiểm tra xem người dùng có vai trò cụ thể không
  ///
  /// @param role Vai trò cần kiểm tra
  /// @returns true nếu người dùng có vai trò đó
  bool hasRole(UserRole role) {
    return isLoggedIn.value && currentUserRole.value == role;
  }

  /// Lấy ID của người dùng hiện tại
  ///
  /// @returns ID người dùng hoặc null nếu chưa đăng nhập
  String? getCurrentUserId() {
    if (!isLoggedIn.value || currentUser.value == null) return null;

    return currentUser.value!.id;
  }

  /// Cập nhật thông tin người dùng hiện tại
  ///
  /// Sử dụng khi thông tin người dùng được cập nhật (ví dụ: sau khi edit profile)
  /// @param updatedUser Thông tin người dùng mới
  void updateCurrentUser(BaseUserModel updatedUser) {
    try {
      if (!isLoggedIn.value) {
        developer.log('Không thể cập nhật khi chưa đăng nhập',
            name: 'MainController');
        return;
      }

      // Cập nhật reactive state
      currentUser.value = updatedUser;

      // Cập nhật storage - Convert user object thành Map để serialize đúng
      Map<String, dynamic> userMap;
      
      if (updatedUser is Customer) {
        userMap = (updatedUser as Customer).toMap();
      } else if (updatedUser is Admin) {
        userMap = (updatedUser as Admin).toMap();
      } else if (updatedUser is TourGuide) {
        userMap = (updatedUser as TourGuide).toMap();
      } else {
        throw Exception('Unknown user type: ${updatedUser.runtimeType}');
      }
      
      _storage.write(_keyCurrentUser, userMap);

      developer.log('Đã cập nhật thông tin người dùng', name: 'MainController');
    } catch (e) {
      developer.log('Lỗi cập nhật thông tin người dùng: $e',
          name: 'MainController');
    }
  }

  /// Thực hiện cập nhật trạng thái tự động toàn diện cho booking
  ///
  /// **🎯 CHỨC NĂNG NÂNG CẤP (Version 2.0):**
  /// - Gọi BookingRepository.performSemiAutomaticStatusUpdates() với hệ thống mới
  /// - Thực hiện 5 logic flows: Auto Complete, Tour Reminder, Payment Reminder, Admin Warning, Auto Cancel
  /// - Hỗ trợ cả Customer-specific và System-wide processing
  /// - Hiển thị báo cáo chi tiết cho Admin/Staff
  ///
  /// **Parameters:**
  /// - [customerId]: ID khách hàng (optional) - nếu có thì chỉ xử lý booking của customer đó
  /// 
  /// **Use Cases:**
  /// - App startup: performAutoStatusUpdates() - xử lý toàn hệ thống
  /// - Customer login: performAutoStatusUpdates(customerId: userId) - chỉ xử lý booking của customer
  /// - Admin manual trigger: performAutoStatusUpdates() - toàn bộ hệ thống với report chi tiết
  ///
  /// **Returns:** Map<String, int> statistics để hiển thị cho Admin
  Future<Map<String, int>> performAutoStatusUpdates({String? customerId}) async {
    final emptyStats = {
      'processed': 0,
      'completed': 0,
      'tourReminders': 0,
      'paymentReminders': 0,
      'adminWarnings': 0,
      'autoCanceled': 0,
      'errors': 0,
    };

    try {
      final scope = customerId != null 
        ? 'cho khách hàng: $customerId' 
        : 'toàn hệ thống';

      developer.log(
        'Bắt đầu hệ thống bán tự động nâng cấp $scope',
        name: 'MainController',
      );
      
      final statistics = await _bookingRepository.performSemiAutomaticStatusUpdates(
        customerId: customerId,
      );
      
      final totalActions = statistics['completed']! + 
                          statistics['tourReminders']! + 
                          statistics['paymentReminders']! + 
                          statistics['adminWarnings']! + 
                          statistics['autoCanceled']!;
      
      developer.log(
        '''Hoàn thành hệ thống bán tự động $scope:
        📊 TỔNG QUAN:
        - Processed: ${statistics['processed']} booking
        - Total actions: $totalActions
        
        📈 CHI TIẾT:
        - Completed: ${statistics['completed']} booking
        - Tour reminders: ${statistics['tourReminders']} thông báo
        - Payment reminders: ${statistics['paymentReminders']} thông báo  
        - Admin warnings: ${statistics['adminWarnings']} thông báo
        - Auto canceled: ${statistics['autoCanceled']} booking
        - Errors: ${statistics['errors']} lỗi''',
        name: 'MainController',
      );

      // Log đặc biệt cho Admin khi có nhiều action
      if (hasRole(UserRole.admin) && totalActions > 0) {
        developer.log(
          '🚨 Admin Alert: Hệ thống đã thực hiện $totalActions hành động tự động. Kiểm tra thông báo để xem chi tiết.',
          name: 'MainController',
        );
      }

      return statistics;
    } catch (e) {
      developer.log(
        'Lỗi hệ thống bán tự động: $e',
        name: 'MainController',
      );
      
      emptyStats['errors'] = 1;
      return emptyStats;
    }
  }

  /// Thực hiện auto status updates chỉ cho customer hiện tại (nếu đã đăng nhập)
  ///
  /// **🎯 CHỨC NĂNG:**
  /// - Được gọi khi customer login để cập nhật booking của họ
  /// - Không log chi tiết để tránh spam log
  /// - Tối ưu performance bằng cách chỉ xử lý booking của customer
  ///
  /// **Use Case:** Customer đăng nhập → trigger auto update để check booking status
  void performCustomerSpecificUpdates() async {
    if (hasRole(UserRole.customer)) {
      final customerId = getCurrentUserId();
      if (customerId != null) {
        try {
          await performAutoStatusUpdates(customerId: customerId);
        } catch (e) {
          // Silent fail để không ảnh hưởng UX
          developer.log(
            'Warning: Lỗi auto update booking cho customer $customerId: $e',
            name: 'MainController',
          );
        }
      }
    }
  }

  /// **🤖 TRIP STATUS AUTOMATION**
  /// Thực hiện trip status automation khi Admin đăng nhập
  ///
  /// **🎯 CHỨC NĂNG:**
  /// - Chỉ được trigger khi Admin đăng nhập (Admin-only execution)
  /// - Cập nhật trip status theo ngày thực tế và capacity
  /// - Silent execution để không ảnh hưởng UX
  ///
  /// **Logic Flows:**
  /// - Date-based: upcoming → on_going → completed
  /// - Capacity-based: upcoming ↔ full
  ///
  /// **Returns:** Map<String, int> statistics để có thể hiển thị nếu cần
  Future<Map<String, int>> performTripAutomation() async {
    final emptyStats = {
      'processed': 0,
      'dateUpdated': 0,
      'capacityUpdated': 0,
      'errors': 0,
      'skipped': 0,
    };

    try {
      // Chỉ thực hiện nếu user là Admin
      if (!hasRole(UserRole.admin)) {
        developer.log(
          'Trip automation bỏ qua - không phải Admin user',
          name: 'MainController',
        );
        return emptyStats;
      }

      developer.log(
        'Bắt đầu Trip automation cho Admin user',
        name: 'MainController',
      );

      // Gọi TripRepository automation với limit nhỏ để không ảnh hưởng performance
      final statistics = await _tripRepository.processTripAutomation(limit: 30);

      final totalUpdates = statistics['dateUpdated']! + statistics['capacityUpdated']!;

      developer.log(
        '''Trip automation hoàn thành:
        - Đã xử lý: ${statistics['processed']} trips
        - Cập nhật ngày: ${statistics['dateUpdated']} trips  
        - Cập nhật capacity: ${statistics['capacityUpdated']} trips
        - Bỏ qua: ${statistics['skipped']} trips
        - Lỗi: ${statistics['errors']} trips''',
        name: 'MainController',
      );

      // Log đặc biệt cho Admin khi có updates
      if (totalUpdates > 0) {
        developer.log(
          '🚨 Admin Alert: Hệ thống đã cập nhật $totalUpdates trip status. Kiểm tra Trip Management để xem chi tiết.',
          name: 'MainController',
        );
      }

      return statistics;
    } catch (e) {
      developer.log(
        'Lỗi Trip automation: $e',
        name: 'MainController',
      );
      
      emptyStats['errors'] = 1;
      return emptyStats;
    }
  }
}
