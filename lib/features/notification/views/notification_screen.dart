//file: lib/features/notification/views/notification_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;

import '../controllers/notification_controller.dart';
import '../../../data/models/notification_model.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/time_format_helper.dart';
import '../../../core/widgets/modern_dialog.dart';

/// Màn hình hiển thị danh sách thông báo
///
/// Chức năng:
/// - Hiển thị danh sách thông báo realtime
/// - Đánh dấu đã đọc/chưa đọc
/// - Kéo để làm mới (pull-to-refresh)
/// - Xóa thông báo
/// - Điều hướng khi nhấn vào thông báo
///
/// Thành phần UI:
/// - AppBar hiển thị số lượng thông báo chưa đọc
/// - ListView chứa các NotificationCard
/// - FloatingActionButton để đánh dấu tất cả đã đọc
/// - Hiển thị trạng thái rỗng khi không có thông báo
class NotificationScreen extends GetView<NotificationController> {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvoked: (didPop) {
        // Cleanup Get.snackbars khi rời màn hình
        Get.closeAllSnackbars();

        // NOTE: Không tự động commit pending deletes khi rời màn hình
        // Để user có cơ hội hoàn tác. Chỉ commit khi timeout snackbar.
      },
      child: Scaffold(
        backgroundColor: AppColors.notificationScreenBackground,
        appBar: _buildAppBar(),
        body: Obx(() => Column(
              children: [
                // Nút đánh dấu đã đọc tất cả ở phía trên
                _buildMarkAllReadHeader(),
                // Nội dung chính
                Expanded(child: _buildBody(context)),
              ],
            )),
      ),
    );
  }

  /// Tạo AppBar với tiêu đề và số lượng thông báo chưa đọc
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Obx(() => Row(
            children: [
              const Text(
                'Thông báo',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (controller.unreadCount.value > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${controller.unreadCount.value}',
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          )),
      backgroundColor: AppColors.notificationAppBarBackground,
      elevation: 2,
      shadowColor: Colors.blue.withOpacity(0.3),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  /// Tạo body chính của màn hình thông báo
  Widget _buildBody(BuildContext context) {
    if (controller.isLoading.value) {
      return _buildLoadingState();
    }

    if (controller.notifications.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: controller.refreshNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: controller.notifications.length,
        itemBuilder: (context, index) {
          final notification = controller.notifications[index];
          return _buildNotificationCard(notification, index);
        },
      ),
    );
  }

  /// Hiển thị trạng thái loading khi đang tải thông báo
  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Đang tải thông báo...',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Hiển thị trạng thái rỗng khi không có thông báo
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 80,
            color: AppColors.grey400,
          ),
          const SizedBox(height: 16),
          Text(
            'Chưa có thông báo nào',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Các thông báo về đơn đặt tour, thanh toán \nsẽ hiển thị ở đây',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.grey500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Tạo card hiển thị một thông báo
  Widget _buildNotificationCard(NotificationModel notification, int index) {
    // Nếu là card "Thông báo đã bị xoá"
    if (notification.notifTitle == '') {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.grey200,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: AppColors.notificationDeletedBackground,
          borderRadius: BorderRadius.circular(12),
          elevation: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            alignment: Alignment.center,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline,
                    color: AppColors.notificationDeletedText, size: 20),
                SizedBox(width: 8),
                Text(
                  'Thông báo đã bị xoá',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.notificationDeletedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final isUnread = !notification.notifIsRead;
    final color = _getNotificationColor(notification);

    // Bọc trong Dismissible widget cho swipe to delete
    return Dismissible(
      key: Key(notification.notificationId),
      direction: DismissDirection.horizontal, // Cho phép vuốt cả 2 chiều
      background: const _AnimatedDeleteBackground(
        alignment: Alignment.centerLeft,
      ), // Hiển thị khi vuốt sang phải
      secondaryBackground: const _AnimatedDeleteBackground(
        alignment: Alignment.centerRight,
      ), // Hiển thị khi vuốt sang trái
      confirmDismiss: (direction) async {
        // Chỉ thực hiện delete khi user vuốt hoàn toàn
        // (không cần check threshold vì confirmDismiss chỉ được gọi khi dismiss hoàn toàn)
        controller.deleteNotificationWithUndo(notification);
        return false; // Không để Dismissible tự xóa, controller sẽ xử lý
      },
      onDismissed: (direction) {
        // Callback này không được gọi vì confirmDismiss trả về false
      },
      child: Semantics(
        label:
            'Thông báo ${isUnread ? "chưa đọc" : "đã đọc"}: ${notification.notifTitle}. ${notification.notifMessage}',
        button: true,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border.all(
              color: AppColors.grey200,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Material(
            color: isUnread
                ? AppColors.notificationUnreadBackground
                : AppColors.notificationCardBackground,
            borderRadius: BorderRadius.circular(12),
            elevation: 10,
            shadowColor: AppColors.notificationShadow,
            child: InkWell(
              onTap: () {
                // Debug print trước khi navigate
                print('🔥 TAPPING NOTIFICATION:');
                print('  - Type: ${notification.notifType.value}');
                print('  - TargetEntity: ${notification.notifTargetEntity}');
                print('  - TargetEntityId: ${notification.notifTargetEntityId}');
                print('  - Title: ${notification.notifTitle}');
                
                controller.onNotificationTap(notification);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon indicator
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        notification.notifType.icon,
                        color: color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title và unread indicator
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  notification.notifTitle,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isUnread
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (isUnread)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.notificationIconRed,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Message
                          Text(
                            notification.notifMessage,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.grey700,
                              height: 1.3,
                            ),
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          // Time - Đã xóa delete button
                          Text(
                            _formatTime(notification.notifCreatedAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Tạo header với nút đánh dấu đã đọc tất cả
  Widget _buildMarkAllReadHeader() {
    return Obx(() {
      if (controller.unreadCount.value == 0) {
        return const SizedBox.shrink();
      }

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryBlue.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryBlue.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: controller.isMarkingAllAsRead.value
                ? null
                : _showMarkAllReadDialog,
            borderRadius: BorderRadius.circular(12),
            splashColor: AppColors.primaryOrange.withOpacity(0.2),
            highlightColor: AppColors.primaryOrange.withOpacity(0.15),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  controller.isMarkingAllAsRead.value
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primaryBlue),
                          ),
                        )
                      : const Icon(
                          Icons.done_all,
                          size: 18,
                          color: AppColors.primaryBlue,
                        ),
                  const SizedBox(width: 8),
                  // Text
                  Text(
                    controller.isMarkingAllAsRead.value
                        ? 'Đang xử lý...'
                        : 'Đánh dấu đã đọc tất cả (${controller.unreadCount.value})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  /// Lấy màu sắc cho thông báo dựa trên loại thông báo
  Color _getNotificationColor(NotificationModel notification) {
    final colorHex = notification.notifType.colorHex;
    return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
  }

  /// Hiển thị dialog xác nhận đánh dấu tất cả đã đọc
  Future<void> _showMarkAllReadDialog() async {
    final result = await ModernDialog.showSingleDialog(
      config: ModernDialogConfig(
        title: 'Xác nhận thao tác',
        headerIcon: Icons.warning_amber_rounded,
        headerGradientColors: DialogColorSchemes.warning,
        contentWidgets: [
          ModernDialog.createWarningBox(
            title: 'Không thể hoàn tác',
            message:
                'Thao tác này sẽ đánh dấu \ntất cả thông báo là đã đọc \nvà không thể hoàn tác.',
            icon: Icons.error_outline,
            iconColor: Colors.red,
          ),
          const SizedBox(height: 16),
          ModernDialog.createHighlightBox(
            title: 'Số thông báo chưa đọc',
            value: '${controller.unreadCount.value}',
            icon: Icons.notifications_active,
            iconColor: AppColors.primaryOrange,
            gradientColors: [
              AppColors.primaryOrange.withOpacity(0.1),
              AppColors.primaryOrange.withOpacity(0.05),
            ],
          ),
        ],
        buttons: [
          ModernDialog.createOutlineButton(
            text: 'Hủy bỏ',
            onPressed: () => Get.back(result: false),
            borderColor: AppColors.grey400,
            textColor: AppColors.grey600,
          ),
          ModernDialog.createGradientButton(
            text: 'Xác nhận',
            onPressed: () => Get.back(result: true),
            gradientColors: DialogColorSchemes.warning,
          ),
        ],
      ),
    );

    if (result) {
      await controller.markAllAsRead();
    }
  }

  /// Định dạng thời gian hiển thị cho thông báo
  /// Sử dụng TimeFormatHelper với cache để tối ưu performance
  String _formatTime(DateTime dateTime) {
    return TimeFormatHelper.formatNotificationTime(dateTime);
  }
}

/// Widget animated cho background khi swipe delete
class _AnimatedDeleteBackground extends StatefulWidget {
  final AlignmentGeometry alignment;

  const _AnimatedDeleteBackground({
    Key? key,
    this.alignment = Alignment.centerRight,
  }) : super(key: key);

  @override
  State<_AnimatedDeleteBackground> createState() =>
      _AnimatedDeleteBackgroundState();
}

class _AnimatedDeleteBackgroundState extends State<_AnimatedDeleteBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  bool _showDeleteForever = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true); // Lặp lại liên tục với reverse

    // Scale animation: 0.9 -> 1.2 -> 0.9
    _scaleAnimation = Tween<double>(
      begin: 0.9,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    // Rotate animation: lắc qua lại
    _rotateAnimation = Tween<double>(
      begin: -0.08,
      end: 0.08,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    // Đổi icon sau 400ms
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _showDeleteForever = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.red.shade400,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: widget.alignment,
      padding: widget.alignment == Alignment.centerLeft
          ? const EdgeInsets.only(left: 20)
          : const EdgeInsets.only(right: 20),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotateAnimation.value,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  _showDeleteForever
                      ? Icons.delete_forever
                      : Icons.delete_outline,
                  key: ValueKey(_showDeleteForever),
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
