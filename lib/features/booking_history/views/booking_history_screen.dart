import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dat_tour_du_lich/features/booking_history/controllers/booking_history_controller.dart';
import 'package:dat_tour_du_lich/features/booking_history/views/widgets/booking_card.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/trip_repository.dart';

/// Màn hình danh sách lịch sử đặt tour - Refactored version
class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({Key? key}) : super(key: key);

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late BookingHistoryController controller;

  @override
  void initState() {
    super.initState();
    // Lấy controller từ GetX
    controller = Get.find<BookingHistoryController>();

    // Khởi tạo TabController
    _tabController = TabController(length: 6, vsync: this);

    // Lắng nghe sự thay đổi tab từ người dùng
    _tabController.addListener(() {
      // Chỉ cập nhật khi user thực sự chuyển tab (không phải animation)
      if (!_tabController.indexIsChanging) {
        // Thông báo cho GetX controller biết tab đã thay đổi
        controller.changeTab(_tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Lịch Sử Đặt Tour',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.blue,
        elevation: 2,
        shadowColor: Colors.blue.withOpacity(0.3),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Luôn về Home để đảm bảo consistency
            // Vì BookingHistory có thể được truy cập từ nhiều nguồn khác nhau
            // (bottom nav, notification, payment success, login redirect)
            Get.offAllNamed('/home');
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          indicatorWeight: 3.0,
          indicatorPadding: const EdgeInsets.symmetric(horizontal: 8),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.7),
          labelStyle: const TextStyle(
            fontSize: 16,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 14,
            color: Colors.white.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
          // Không cần onTap nữa vì đã xử lý trong addListener
          tabs: [
            _buildTab('Tất cả', 0),
            _buildTab('Chờ xác nhận', 1),
            _buildTab('Sắp đi', 2),
            _buildTab('Đã hoàn thành', 3),
            _buildTab('Đã hủy', 4),
            _buildTab('Vắng mặt', 5),
          ],
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.grey[50]!,
                  Colors.grey[100]!,
                ],
              ),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.blue,
                strokeWidth: 3,
              ),
            ),
          );
        }

        // TabBarView với controller được gán
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.grey[50]!,
                Colors.grey[100]!,
              ],
            ),
          ),
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildBookingList(0),
              _buildBookingList(1),
              _buildBookingList(2),
              _buildBookingList(3),
              _buildBookingList(4),
              _buildBookingList(5),
            ],
          ),
        );
      }),
    );
  }

  /// Build tab với badge số lượng
  Widget _buildTab(String label, int tabIndex) {
    return Tab(
      child: Obx(() {
        final count = controller.getTabCount(tabIndex);
        final isSelected = controller.currentTabIndex.value == tabIndex;

        // Tạo màu đa dạng cho từng tab
        Color getTabColor(int index) {
          switch (index) {
            case 0:
              return Colors.blue.shade600; // Tất cả - Xanh dương
            case 1:
              return Colors.amber.shade600; // Chờ xác nhận - Vàng
            case 2:
              return Colors.green.shade600; // Sắp đi - Xanh lá
            case 3:
              return Colors.indigo.shade600; // Hoàn thành - Tím
            case 4:
              return Colors.red.shade600; // Đã hủy - Đỏ
            case 5:
              return Colors.orange.shade800; // Vắng mặt - Cam
            default:
              return Colors.grey.shade600;
          }
        }

        final tabColor = getTabColor(tabIndex);

        // Badge color và text color cho tab "Tất cả" nổi bật hơn
        Color badgeBgColor;
        Color badgeTextColor;
        if (tabIndex == 0) {
          badgeBgColor = isSelected ? Colors.white : Colors.blue.shade700;
          badgeTextColor = isSelected ? Colors.blue.shade700 : Colors.white;
        } else {
          badgeBgColor = isSelected ? Colors.white : tabColor;
          badgeTextColor = isSelected ? tabColor : Colors.white;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? Border.all(color: Colors.white.withOpacity(0.4), width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: isSelected ? 16 : 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  borderRadius: BorderRadius.circular(10),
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
                    fontSize: 12,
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

  /// Build danh sách booking cho mỗi tab
  Widget _buildBookingList(int tabIndex) {
    return Obx(() {
      // Lấy danh sách booking dựa trên tab index
      // Không cần cập nhật currentTabIndex ở đây nữa vì đã xử lý trong TabController listener
      final List<dynamic> bookings;
      switch (tabIndex) {
        case 0:
          bookings = controller.allBookings.value;
          break;
        case 1:
          bookings = controller.pendingBookings;
          break;
        case 2:
          bookings = controller.upcomingBookings;
          break;
        case 3:
          bookings = controller.completedBookings;
          break;
        case 4:
          bookings = controller.cancelledBookings;
          break;
        case 5:
          bookings = controller.noShowBookings;
          break;
        default:
          bookings = controller.allBookings.value;
      }

      if (bookings.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.history_rounded,
                  size: 48,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _getEmptyMessage(tabIndex),
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () async {
          // Reload data when pull to refresh
          controller.onInit();
        },
        color: Colors.blue,
        strokeWidth: 3,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final booking = bookings[index];

            // Lấy thông tin tour và trip để hiển thị
            final tourRepo = Get.find<TourRepository>();
            final tripRepo = Get.find<TripRepository>();

            return FutureBuilder(
              future: Future.wait([
                tripRepo.getTripById(booking.tripId),
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Container(
                    height: 120,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.blue,
                        strokeWidth: 3,
                      ),
                    ),
                  );
                }

                final trip = snapshot.data![0];

                if (trip == null) {
                  return const SizedBox.shrink();
                }

                // Lấy tour từ trip
                return FutureBuilder(
                  future: tourRepo.getTourById(trip.tourId),
                  builder: (context, tourSnapshot) {
                    if (!tourSnapshot.hasData) {
                      return Container(
                        height: 120,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Colors.blue,
                            strokeWidth: 3,
                          ),
                        ),
                      );
                    }

                    final tour = tourSnapshot.data;
                    if (tour == null) {
                      return const SizedBox.shrink();
                    }

                    // Lấy tour image URL từ cache (đã được preload)
                    final tourImageUrl =
                        controller.getTourImageUrl(tour.tourId);

                    return BookingCard(
                      booking: booking,
                      tourName: tour.tourName,
                      tourImageUrl:
                          tourImageUrl.isNotEmpty ? tourImageUrl : null,
                      tripStartDate: trip.tripStartDate,
                      onTap: () {
                        // Điều hướng đến chi tiết booking
                        Get.toNamed(
                          AppRoutes.BOOKING_DETAIL,
                          arguments: booking.bookingId,
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      );
    });
  }

  /// Lấy thông báo khi danh sách trống
  String _getEmptyMessage(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'Bạn chưa có đơn đặt tour nào';
      case 1:
        return 'Bạn chưa có \nđơn đặt tour nào đang chờ xác nhận';
      case 2:
        return 'Bạn chưa có \nđơn đặt tour nào sắp khởi hành';
      case 3:
        return 'Bạn chưa hoàn thành tour nào';
      case 4:
        return 'Bạn chưa có \nđơn đặt tour nào bị hủy';
      case 5:
        return 'Bạn chưa có \nđơn đặt tour nào bị vắng mặt';
      default:
        return 'Không có dữ liệu';
    }
  }
}
