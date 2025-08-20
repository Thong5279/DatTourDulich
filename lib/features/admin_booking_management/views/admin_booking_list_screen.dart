import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:dat_tour_du_lich/features/admin_booking_management/controllers/admin_booking_management_controller.dart';
import 'package:dat_tour_du_lich/features/admin_booking_management/views/widgets/admin_booking_card.dart';
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'package:dat_tour_du_lich/core/widgets/dialog_templates.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import 'package:dat_tour_du_lich/core/utils/enums/index.dart';

/// Màn hình quản lý tất cả đơn đặt tour cho Admin
///
/// **🎯 TÍNH NĂNG CHÍNH:**
/// - 7 tabs với business logic và màu sắc ưu tiên khác nhau
/// - Real-time updates với stream data
/// - Search và filter functionality
/// - Batch operations (hủy hàng loạt)
/// - Performance optimized với smart caching
///
/// **📋 7 TABS HIERARCHY (Theo độ ưu tiên):**
/// 1. 🔴 "Cần Xác Nhận Ngay" - Khách đã chuyển tiền, cần Admin xử lý
/// 2. 🟠 "Sắp Hết Hạn" - 36-48h, sắp tự động hủy
/// 3. 🟡 "Chờ Thanh toán" - < 24h, booking mới
/// 4. 🟢 "Đã Xác Nhận" - Confirmed bookings
/// 5. 🔵 "Đã Hoàn Thành" - Completed bookings
/// 6. 🟣 "Đã Hủy" - Canceled bookings
/// 7. ⚫ "Quá Hạn" - > 48h, để review
class AdminBookingListScreen extends StatefulWidget {
  const AdminBookingListScreen({Key? key}) : super(key: key);

  @override
  State<AdminBookingListScreen> createState() => _AdminBookingListScreenState();
}

class _AdminBookingListScreenState extends State<AdminBookingListScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AdminBookingManagementController controller;

  // Search functionality
  final TextEditingController _searchController = TextEditingController();
  final RxString searchQuery = ''.obs;
  Timer? _searchDebouncer;

  @override
  void initState() {
    super.initState();
    controller = Get.find<AdminBookingManagementController>();

    // Initialize TabController với 7 tabs
    _tabController = TabController(length: 7, vsync: this);

    // Lắng nghe thay đổi tab
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        controller.changeTab(_tabController.index);
      }
    });

    // Lắng nghe search query
    _searchController.addListener(() {
      searchQuery.value = _searchController.text;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchDebouncer?.cancel();
    super.dispose();
  }

  /// Debounced search để tối ưu performance
  void _debouncedSearch(String query) {
    _searchDebouncer?.cancel();
    _searchDebouncer = Timer(const Duration(milliseconds: 300), () {
      searchQuery.value = query;
      developer.log(
        'Thực hiện tìm kiếm với từ khóa: "$query"',
        name: 'AdminBookingListScreen',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: Text(
          'Quản Lý Đơn Đặt Tour',
          style: AppTextStyles.sectionTitle(context).copyWith(
            color: AppColors.textWhite,
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        elevation: 2,
        shadowColor: AppColors.primaryBlue.withOpacity(0.3),
        iconTheme: IconThemeData(color: AppColors.textWhite),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textWhite),
          onPressed: () => Get.back(),
        ),
        actions: [
          // Search button
          IconButton(
            icon: Icon(Icons.search, color: AppColors.textWhite),
            onPressed: _showSearchDialog,
          ),
          // Batch operations menu
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: AppColors.textWhite),
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'batch_mark_completed',
                child: Row(
                  children: [
                    Icon(Icons.task_alt, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Đánh dấu hoàn thành (Vắng mặt)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.download_outlined),
                    SizedBox(width: 8),
                    Text('Xuất báo cáo'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.textWhite,
          indicatorWeight: 3.0,
          indicatorPadding:
              EdgeInsets.symmetric(horizontal: AppDimensions.spacingSmall),
          labelColor: AppColors.textWhite,
          unselectedLabelColor: AppColors.textWhite.withOpacity(0.7),
          labelStyle: AppTextStyles.bodyMedium(context).copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.textWhite,
          ),
          unselectedLabelStyle: AppTextStyles.bodySmall(context).copyWith(
            color: AppColors.textWhite.withOpacity(0.7),
          ),
          tabs: [
            _buildPriorityTab('Báo đã chuyển tiền', 0, Colors.red.shade600),
            _buildPriorityTab('Sắp Hết Hạn', 1, Colors.orange.shade600),
            _buildPriorityTab('Chờ Đặt Cọc', 2, Colors.amber.shade600),
            _buildPriorityTab('Đã Đặt Cọc', 3, Colors.green.shade600),
            _buildPriorityTab('Hoàn Thành', 4, Colors.indigo.shade600),
            _buildPriorityTab('Đã Hủy', 5, Colors.red.shade400),
            _buildPriorityTab('Vắng Mặt', 6, Colors.orange.shade800),
          ],
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState();
        }

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.homeBackground!,
                AppColors.cardBackground,
              ],
            ),
          ),
          child: Column(
            children: [
              // Floating action button cho tab Vắng mặt
              Obx(() {
                if (controller.currentTabIndex.value == 6 &&
                    controller.noShowBookings.isNotEmpty) {
                  return Container(
                    margin: EdgeInsets.all(AppDimensions.spacingMedium),
                    child: ElevatedButton.icon(
                      onPressed: _showMarkCompletedDialog,
                      icon: const Icon(Icons.task_alt, size: 18),
                      label: Text(
                        'Đánh dấu hoàn thành (${controller.noShowBookings.length})',
                        style: AppTextStyles.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textWhite,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: AppColors.textWhite,
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDimensions.spacingLarge,
                          vertical: AppDimensions.spacingMedium,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimensions.borderRadiusLarge,
                          ),
                        ),
                        elevation: 2,
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),

              // Tab content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildBookingList(0), // Cần Xác Nhận Ngay
                    _buildBookingList(1), // Sắp Hết Hạn
                    _buildBookingList(2), // Chờ Thanh toán
                    _buildBookingList(3), // Đã Xác Nhận
                    _buildBookingList(4), // Đã Hoàn Thành
                    _buildBookingList(5), // Đã Hủy
                    _buildBookingList(6), // Vắng Mặt
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Build tab với badge số lượng và màu sắc ưu tiên
  Widget _buildPriorityTab(String label, int tabIndex, Color priorityColor) {
    return Tab(
      child: Obx(() {
        final count = controller.getTabCount(tabIndex);
        final isSelected = controller.currentTabIndex.value == tabIndex;

        // Xác định màu badge dựa trên priority
        Color badgeBgColor;
        Color badgeTextColor;

        if (isSelected) {
          badgeBgColor = AppColors.textWhite;
          badgeTextColor = priorityColor;
        } else {
          badgeBgColor = priorityColor;
          badgeTextColor = AppColors.textWhite;
        }

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.spacingSmall,
            vertical: AppDimensions.spacingXSmall,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.textWhite.withOpacity(0.15)
                : Colors.transparent,
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusLarge),
            border: isSelected
                ? Border.all(
                    color: AppColors.textWhite.withOpacity(0.4),
                    width: 1.5,
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tab title
              Text(
                label,
                style: TextStyle(
                  fontSize: isSelected ? 14 : 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: AppColors.textWhite,
                ),
              ),
              SizedBox(width: AppDimensions.spacingXSmall),

              // Priority badge với màu sắc đặc biệt
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingXSmall,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  /// Build loading state
  Widget _buildLoadingState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.homeBackground!,
            AppColors.cardBackground,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primaryBlue,
              strokeWidth: 3,
            ),
            SizedBox(height: AppDimensions.spacingMedium),
            Text(
              'Đang tải danh sách đơn đặt tour...',
              style: AppTextStyles.bodyMedium(context).copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build danh sách booking cho từng tab
  Widget _buildBookingList(int tabIndex) {
    return Obx(() {
      // Lấy danh sách booking theo tab
      List<dynamic> bookings;
      switch (tabIndex) {
        case 0:
          bookings = controller.priorityBookings;
          break;
        case 1:
          bookings = controller.expiringSoonBookings;
          break;
        case 2:
          bookings = controller.newPendingBookings;
          break;
        case 3:
          bookings = controller.confirmedBookings;
          break;
        case 4:
          bookings = controller.completedBookings;
          break;
        case 5:
          bookings = controller.cancelledBookings;
          break;
        case 6:
          bookings = controller.noShowBookings;
          break;
        default:
          bookings = controller.allBookings.value;
      }

      // Apply search filter nếu có
      if (searchQuery.value.isNotEmpty) {
        bookings = bookings.where((booking) {
          final searchLower = searchQuery.value.toLowerCase();

          // Lấy thông tin từ cache
          final customer = controller.getCustomerFromCache(booking.cusId);
          final trip = controller.getTripFromCache(booking.tripId);
          final tour =
              trip != null ? controller.getTourFromCache(trip.tourId) : null;

          return
              // 1. Tìm theo mã booking
              booking.bookingId.toLowerCase().contains(searchLower) ||

                  // 2. Tìm theo tên khách hàng
                  (customer?.fullName.toLowerCase().contains(searchLower) ??
                      false) ||

                  // 3. Tìm theo số điện thoại khách hàng
                  (customer?.phone.toLowerCase().contains(searchLower) ??
                      false) ||

                  // 4. Tìm theo tên tour
                  (tour?.tourName.toLowerCase().contains(searchLower) ?? false);
        }).toList();
      }

      if (bookings.isEmpty) {
        return _buildEmptyState(tabIndex);
      }

      return RefreshIndicator(
        onRefresh: () => controller.refreshData(),
        color: AppColors.primaryBlue,
        child: ListView.builder(
          padding: EdgeInsets.all(AppDimensions.spacingMedium),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];

            final trip = controller.getTripFromCache(booking.tripId);
            final tour = controller.getTourFromCache(trip?.tourId ?? '');

            return Obx(() => AdminBookingCard(
                  booking: booking,
                  trip: trip,
                  tour: tour,
                  customer: controller.getCustomerFromCache(booking.cusId),
                  tourImageUrl: tour != null
                      ? controller.getTourImageUrl(tour.tourId)
                      : null,
                  onTap: () => _handleBookingTap(booking),
                  onConfirmPayment: () =>
                      _handleConfirmPayment(booking.bookingId),
                  onCancel: () => _handleCancelBooking(booking.bookingId),
                  onViewReview: () => _handleViewReview(booking.bookingId),
                  showActions: _shouldShowActions(tabIndex),
                  hasReviewChecker: controller.hasReview,
                ));
          },
        ),
      );
    });
  }

  /// Build empty state cho từng tab
  Widget _buildEmptyState(int tabIndex) {
    // Simple icon for empty state
    IconData emptyIcon;
    switch (tabIndex) {
      case 0:
        emptyIcon = Icons.priority_high;
        break;
      case 1:
        emptyIcon = Icons.warning_amber;
        break;
      case 2:
        emptyIcon = Icons.pending_actions;
        break;
      case 3:
        emptyIcon = Icons.check_circle;
        break;
      case 4:
        emptyIcon = Icons.task_alt;
        break;
      case 5:
        emptyIcon = Icons.cancel;
        break;
      case 6:
        emptyIcon = Icons.person_off;
        break;
      default:
        emptyIcon = Icons.list;
        break;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(AppDimensions.spacingLarge),
            decoration: BoxDecoration(
              color: AppColors.grey200,
              shape: BoxShape.circle,
            ),
            child: Icon(
              emptyIcon,
              size: 48,
              color: AppColors.textGrey,
            ),
          ),
          SizedBox(height: AppDimensions.spacingLarge),
          Text(
            _getEmptyMessage(tabIndex),
            style: AppTextStyles.bodyLarge(context).copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppDimensions.spacingMedium),
          Text(
            _getEmptySubMessage(tabIndex),
            style: AppTextStyles.bodySmall(context).copyWith(
              color: AppColors.textGrey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Get empty message cho từng tab
  String _getEmptyMessage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'Không có đơn cần xác nhận';
      case 1:
        return 'Không có đơn sắp hết hạn';
      case 2:
        return 'Không có đơn chờ thanh toán';
      case 3:
        return 'Không có đơn đã xác nhận';
      case 4:
        return 'Không có đơn hoàn thành';
      case 5:
        return 'Không có đơn đã hủy';
      case 6:
        return 'Không có đơn vắng mặt';
      default:
        return 'Không có dữ liệu';
    }
  }

  /// Get empty sub message
  String _getEmptySubMessage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'Các đơn có khách hàng xác nhận đã chuyển tiền \nsẽ hiển thị ở đây';
      case 1:
        return 'Các đơn đặt tour từ 36h trở lên \nsắp bị hủy tự động sau 48h sẽ hiển thị ở đây';
      case 2:
        return 'Các đơn mới tạo chưa thanh toán sẽ hiển thị ở đây';
      case 3:
        return 'Các đơn đã được Admin xác nhận thanh toán \nsẽ hiển thị ở đây';
      case 4:
        return 'Các đơn đã hoàn thành tour sẽ hiển thị ở đây';
      case 5:
        return 'Các đơn đã bị hủy sẽ hiển thị ở đây';
      case 6:
        return 'Các đơn đã được xác nhận nhưng khách hàng \nvắng mặt trong chuyến đi sẽ hiển thị ở đây';
      default:
        return '';
    }
  }

  /// Kiểm tra xem có nên hiển thị action buttons không
  bool _shouldShowActions(int tabIndex) {
    // Chỉ hiển thị actions cho tabs cần xử lý
    return tabIndex == 0 || tabIndex == 1 || tabIndex == 2;
  }

  // === EVENT HANDLERS ===

  /// Handle booking tap - navigate to detail
  void _handleBookingTap(dynamic booking) {
    developer.log('Navigate to admin booking detail: ${booking.bookingId}');

    Get.toNamed(AppRoutes.ADMIN_BOOKING_DETAIL, arguments: booking.bookingId);
  }

  /// Handle confirm payment với Modern Dialog
  Future<void> _handleConfirmPayment(String bookingId) async {
    final confirmed = await DialogTemplates.showConfirmation(
      title: 'Xác nhận đặt cọc',
      message:
          'Bạn có chắc chắn đã nhận được tiền cọc cho đơn đặt tour $bookingId?\n\nThao tác này sẽ xác nhận đơn đặt tour đã được cọc và sẽ được hoàn tiền nếu bị huỷ tour bởi Công ty.',
      confirmText: 'Xác nhận',
      cancelText: 'Hủy bỏ',
      headerColors: [
        Colors.green.shade500,
        Colors.green.shade700,
      ],
      headerIcon: Icons.monetization_on_rounded,
    );

    if (confirmed) {
      controller.confirmPayment(bookingId);
    }
  }

  /// Handle cancel booking với Modern Dialog 2-step và logic refund chính xác
  Future<void> _handleCancelBooking(String bookingId) async {
    // Lấy booking để kiểm tra PaymentStatus
    final booking = controller.allBookings.value
        .firstWhere((b) => b.bookingId == bookingId);

    // LOGIC ĐÚNG: Tính refund dựa trên PaymentStatus thực tế (copy từ AdminBookingDetailScreen)
    double refundAmount = 0.0;
    String refundMessage = '';

    switch (booking.paymentStatus) {
      case PaymentStatus.pending_deposit:
        refundAmount = 0.0;
        refundMessage =
            'Do đơn hàng này chưa được đặt cọc nên không có khoản tiền nào cần hoàn trả. Tuy nhiên hãy kiểm tra kỹ tài khoản trước khi huỷ để tránh sai sót.';
        break;
      case PaymentStatus.deposit_paid:
        refundAmount = booking.finalTotalAmount * BusinessRules.depositRatio;
        refundMessage =
            'Khách hàng sẽ được hoàn lại số tiền đặt cọc đã thanh toán vì đây là hủy do công ty.\n\n'
            'Mã đơn hàng: ${booking.bookingId}';
        break;
      case PaymentStatus.fully_paid:
        refundAmount = booking.finalTotalAmount;
        refundMessage =
            'Khách hàng sẽ được hoàn lại 100% số tiền đã thanh toán vì đây là hủy do công ty.\n\n'
            'Mã đơn hàng: ${booking.bookingId}';
        break;
      default:
        refundAmount = 0.0;
        refundMessage =
            'Không có khoản tiền nào cần hoàn trả cho đơn hàng này.\n\n'
            'Mã đơn hàng: ${booking.bookingId}';
    }

    final confirmed = await DialogTemplates.showCancelBookingConfirmation(
      refundMessage: refundMessage,
      refundAmount: refundAmount,
    );

    if (confirmed) {
      controller.cancelBooking(bookingId);
    }
  }

  /// Handle view review
  void _handleViewReview(String bookingId) {
    developer.log('Navigate to view review for booking: $bookingId');

    // Navigate to ViewReviewScreen với bookingId
    Get.toNamed(
      AppRoutes.VIEW_REVIEW,
      arguments: bookingId,
    );
  }

  /// Handle menu actions
  void _handleMenuAction(String action) {
    switch (action) {
      case 'batch_mark_completed':
        _showMarkCompletedDialog();
        break;
      case 'export':
        _handleExport();
        break;
    }
  }

  /// Show mark completed confirmation dialog với Modern Dialog
  Future<void> _showMarkCompletedDialog() async {
    final noShowCount = controller.noShowBookings.length;

    if (noShowCount == 0) {
      await DialogTemplates.showError(
        title: 'Không có dữ liệu',
        message: 'Không có đơn vắng mặt để đánh dấu hoàn thành.',
        buttonText: 'Đóng',
      );
      return;
    }

    final confirmed = await DialogTemplates.showConfirmation(
      title: 'Đánh dấu hoàn thành hàng loạt',
      message:
          'Bạn có chắc chắn muốn đánh dấu hoàn thành tất cả $noShowCount đơn vắng mặt?\n\nThao tác này sẽ chuyển các đơn sang trạng thái "Đã hoàn thành" và không thể hoàn tác.',
      confirmText: 'Đánh dấu $noShowCount đơn',
      cancelText: 'Hủy bỏ',
      headerColors: [
        Colors.green.shade500,
        Colors.green.shade700,
      ],
      headerIcon: Icons.task_alt_rounded,
    );

    if (confirmed) {
      _batchMarkAsCompleted();
    }
  }

  /// Batch mark no-show bookings as completed
  Future<void> _batchMarkAsCompleted() async {
    try {
      final noShowBookings = controller.noShowBookings;

      if (noShowBookings.isEmpty) {
        Get.snackbar(
          'Thông báo',
          'Không có đơn vắng mặt để đánh dấu hoàn thành',
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      // Show progress
      Get.snackbar(
        'Đang xử lý',
        'Đang đánh dấu hoàn thành ${noShowBookings.length} đơn vắng mặt...',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );

      int successCount = 0;
      int failedCount = 0;

      for (final booking in noShowBookings) {
        try {
          await controller.markBookingAsCompleted(booking.bookingId);
          successCount++;
        } catch (e) {
          developer.log(
            'Lỗi đánh dấu hoàn thành booking ${booking.bookingId}: $e',
            name: 'AdminBookingListScreen',
          );
          failedCount++;
        }
      }

      // Show result
      if (successCount > 0) {
        Get.snackbar(
          'Hoàn thành',
          'Đã đánh dấu hoàn thành $successCount/${noShowBookings.length} đơn',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      }

      if (failedCount > 0) {
        Get.snackbar(
          'Có lỗi xảy ra',
          '$failedCount đơn không thể đánh dấu hoàn thành',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi batch mark completed: $e',
        name: 'AdminBookingListScreen',
      );

      Get.snackbar(
        'Lỗi',
        'Không thể thực hiện đánh dấu hoàn thành hàng loạt',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Handle export functionality
  void _handleExport() {
    // TODO: Implement export functionality
    Get.snackbar(
      'Tính năng',
      'Xuất báo cáo đang được phát triển',
      snackPosition: SnackPosition.TOP,
    );
  }

  /// Show modern search dialog với enhanced UX
  void _showSearchDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), // Voice search style
        ),
        title: Row(
          children: [
            Icon(
              Icons.search,
              color: Colors.blue, // Voice search color scheme
              size: 24,
            ),
            SizedBox(width: AppDimensions.spacingSmall),
            Expanded(
              child: Text(
                'Tìm kiếm đơn đặt tour',
                style: AppTextStyles.sectionTitle(Get.context!).copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color: AppColors.textSecondary,
                size: 24,
              ),
              onPressed: () => Get.back(),
              tooltip: 'Đóng',
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search field với real-time search
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Nhập từ khóa tìm kiếm...',
                hintStyle: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  color: Colors.blue, // Voice search accent color
                  size: 20,
                ),
                suffixIcon: Obx(() => searchQuery.value.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: AppColors.textGrey,
                          size: 20,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _searchDebouncer?.cancel();
                          searchQuery.value = '';
                        },
                        tooltip: 'Xóa tìm kiếm',
                      )
                    : const SizedBox.shrink()),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.grey200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.blue, width: 2), // Focus accent
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.spacingMedium,
                  vertical: AppDimensions.spacingSmall,
                ),
              ),
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                // Debounced search - tối ưu performance
                _debouncedSearch(value);
              },
              onSubmitted: (value) {
                // Immediate search khi user nhấn Enter
                _searchDebouncer?.cancel();
                searchQuery.value = value;
                // Auto-close dialog after search
                if (value.trim().isNotEmpty) {
                  Get.back();
                }
              },
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Search criteria info
            Text(
              'Tìm kiếm theo:',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppDimensions.spacingSmall),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _buildSearchCriteriaChip('Mã đơn'),
                _buildSearchCriteriaChip('Tên KH'),
                _buildSearchCriteriaChip('SĐT'),
                _buildSearchCriteriaChip('Tên tour'),
              ],
            ),

            // Search results info
            Obx(() {
              if (searchQuery.value.isNotEmpty) {
                return Padding(
                  padding: EdgeInsets.only(top: AppDimensions.spacingSmall),
                  child: Container(
                    padding: EdgeInsets.all(AppDimensions.spacingSmall),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.blue,
                          size: 16,
                        ),
                        SizedBox(width: AppDimensions.spacingXSmall),
                        Expanded(
                          child: Text(
                            'Đang tìm kiếm: "${searchQuery.value}"',
                            style: TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        ),
        actions: [
          // Cancel button với voice search styling
          TextButton(
            onPressed: () {
              _searchController.clear();
              _searchDebouncer?.cancel();
              searchQuery.value = '';
              Get.back();
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.orange, // Voice search cancel color
              overlayColor: Colors.orange.withOpacity(0.1),
              padding: EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingLarge,
                vertical: AppDimensions.spacingSmall,
              ),
            ),
            child: Text(
              'Hủy',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),

          // Apply button
          ElevatedButton(
            onPressed: () {
              // Close dialog và keep search query
              Get.back();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue, // Voice search primary color
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                horizontal: AppDimensions.spacingLarge,
                vertical: AppDimensions.spacingSmall,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Áp dụng',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      barrierDismissible: true, // Allow tap outside to close
    );
  }

  /// Build search criteria chip với voice search styling
  Widget _buildSearchCriteriaChip(String label) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppDimensions.spacingSmall,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1), // Voice search color
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: Colors.blue,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
