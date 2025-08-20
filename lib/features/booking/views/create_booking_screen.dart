import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/business_rules.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/enums/index.dart';
import '../../../core/utils/formatters.dart';
import '../controllers/booking_controller.dart';
import 'widgets/tourist_form_field.dart';

class CreateBookingScreen extends StatefulWidget {
  const CreateBookingScreen({Key? key}) : super(key: key);

  @override
  State<CreateBookingScreen> createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  BookingController get controller => Get.find<BookingController>();

  @override
  void initState() {
    super.initState();
    // Không còn cần listeners ở đây nữa - chuyển sang controller
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'Đặt Tour',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.blue,
        elevation: 2.0,
        shadowColor: Colors.blue.withOpacity(0.3),
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
      body: Column(
        children: [
          // Loading indicator
          Obx(() => controller.isLoading.value
              ? const LinearProgressIndicator(
                  color: AppColors.primaryOrange,
                  backgroundColor: Colors.transparent,
                )
              : const SizedBox.shrink()),

          // Nội dung chính
          Expanded(
            child: Obx(() {
              final trip = controller.currentTrip.value;
              final tour = controller.currentTour.value;

              if (trip == null || tour == null) {
                return const Center(
                  child: Text('Không tìm thấy thông tin tour.'),
                );
              }

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // 1. Cảnh báo yêu cầu thanh toán 100% (nếu cần)
                    _buildPaymentRequirementWarning(context),

                    // 2. Thông tin Tour/Trip
                    _buildTourInfo(context, tour, trip),

                    // 3. Chọn số lượng hành khách
                    _buildPassengerSelection(context),

                    // 4. Chọn khuyến mãi
                    _buildPromotionSelection(context),

                    // 5. Checkbox người đặt tham gia
                    _buildBookerAttendanceCheckbox(context),

                    // 6. Form thông tin hành khách
                    _buildTouristForms(context, trip),

                    // 7. Phương thức thanh toán
                    _buildPaymentMethodSelection(context),

                    // 8. Tóm tắt chi phí
                    _buildCostSummary(context),

                    // Padding bottom cho nút
                    const SizedBox(height: 100),
                  ],
                ),
              );
            }),
          ),

          // Nút xác nhận cố định
          _buildConfirmButton(context),
        ],
      ),
    );
  }

  /// Widget thông tin tour
  Widget _buildTourInfo(BuildContext context, tour, trip) {
    return Container(
      margin: EdgeInsets.all(AppDimensions.paddingMedium),
      padding: EdgeInsets.all(AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tour.tourName,
            style: AppTextStyles.tourCardTitle(context),
          ),
          SizedBox(height: AppDimensions.spacingSmall),
          Row(
            children: [
              Icon(
                Icons.calendar_today,
                size: 16,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Khởi hành: ${DateFormat('dd/MM/yyyy').format(trip.tripStartDate)}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 16,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${tour.numberOfDays} ngày ${tour.numberOfNights} đêm',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.group,
                size: 16,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Còn ${tour.maxCapacity - trip.currentCapacity} chỗ',
                  style: TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Widget chọn số lượng hành khách
  Widget _buildPassengerSelection(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDimensions.paddingMedium),
      padding: EdgeInsets.all(AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Số lượng hành khách',
            style: AppTextStyles.sectionTitle(context).copyWith(
              color: AppColors.primaryBlue,
            ),
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Info box về quy tắc tỷ lệ hành khách
          Container(
            padding: EdgeInsets.all(AppDimensions.paddingSmall),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue.shade700,
                      size: 20,
                    ),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Text(
                      'Lưu ý về tỷ lệ hành khách',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppDimensions.spacingSmall),
                Text(
                  '• Tối đa 1 em bé cho mỗi 1 người lớn\n• Tối đa 2 trẻ em cho mỗi 1 người lớn\n• Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade700,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppDimensions.spacingLarge),

          // Người lớn
          _buildPassengerRow(
            context,
            'Người lớn',
            'Từ 12 tuổi trở lên',
            controller.numberOfAdults,
            controller.adultPrice,
            controller.decrementAdults,
            controller.incrementAdults,
            () => controller.canDecrementAdults, // Validation cho nút giảm
            () => controller.canIncrementAdults, // Validation cho nút tăng
          ),

          const Divider(height: 24),

          // Trẻ em
          _buildPassengerRow(
            context,
            'Trẻ em',
            'Từ 5 đến dưới 12 tuổi',
            controller.numberOfChildren,
            controller.childPrice,
            controller.decrementChildren,
            controller.incrementChildren,
            () => controller.canDecrementChildren, // Validation cho nút giảm
            () => controller.canIncrementChildren, // Validation cho nút tăng
          ),

          const Divider(height: 24),

          // Em bé
          _buildPassengerRow(
            context,
            'Em bé',
            'Dưới 5 tuổi',
            controller.numberOfBabies,
            controller.babyPrice,
            controller.decrementBabies,
            controller.incrementBabies,
            () => controller.canDecrementBabies, // Validation cho nút giảm
            () => controller.canIncrementBabies, // Validation cho nút tăng
          ),

          // Hiển thị thông báo lỗi validation nếu có
          _buildValidationErrors(context),
        ],
      ),
    );
  }

  /// Widget hàng chọn số lượng hành khách đã được tái cấu trúc
  Widget _buildPassengerRow(
    BuildContext context,
    String title,
    String subtitle,
    RxInt count,
    RxDouble price,
    VoidCallback onDecrement,
    VoidCallback onIncrement,
    bool Function() canDecrementThis, // Validation cho nút giảm
    bool Function() canIncrementThis, // Validation cho nút tăng
  ) {
    return Row(
      children: [
        // Phần thông tin bên trái
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 4),
              Obx(() => Text(
                    Formatters.formatPrice(price.value),
                    style: TextStyle(
                      color: AppColors.primaryOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  )),
            ],
          ),
        ),

        // Phần nút tăng giảm bên phải
        Row(
          children: [
            // Nút Giảm
            Obx(() {
              final canDecrement =
                  canDecrementThis(); // Gọi function để lấy giá trị reactive
              return IconButton(
                onPressed: canDecrement ? onDecrement : null,
                icon: const Icon(Icons.remove_circle_outline),
                color: canDecrement ? AppColors.primaryOrange : Colors.grey,
              );
            }),

            // Số lượng
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Obx(() => Text(
                    count.value.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  )),
            ),

            // Nút Tăng
            Obx(() {
              final canIncrement =
                  canIncrementThis(); // Gọi function để lấy giá trị reactive
              return IconButton(
                onPressed: canIncrement ? onIncrement : null,
                icon: const Icon(Icons.add_circle_outline),
                color: canIncrement ? AppColors.primaryOrange : Colors.grey,
              );
            }),
          ],
        ),
      ],
    );
  }

  /// Widget hiển thị khuyến mãi tự động (read-only)
  Widget _buildPromotionSelection(BuildContext context) {
    return Obx(() {
      final bestPromotion = controller.bestPromotion.value;
      final hasPromotion = bestPromotion != null;

      return Container(
        margin: EdgeInsets.all(AppDimensions.paddingMedium),
        padding: EdgeInsets.all(AppDimensions.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header với icon
            Row(
              children: [
                Icon(
                  Icons.local_offer_rounded,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
                SizedBox(width: 8),
                Text(
                  'Khuyến mãi',
                  style: AppTextStyles.sectionTitle(context).copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Info box hiển thị khuyến mãi được áp dụng tự động
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: hasPromotion
                    ? LinearGradient(
                        colors: [
                          AppColors.textGreen.withOpacity(0.05),
                          AppColors.textGreen.withOpacity(0.1),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: hasPromotion ? null : Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasPromotion
                      ? AppColors.textGreen.withOpacity(0.5)
                      : Colors.grey[300]!,
                  width: hasPromotion ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Icon container
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: hasPromotion
                          ? AppColors.textGreen.withOpacity(0.15)
                          : Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      hasPromotion
                          ? Icons.celebration_rounded
                          : Icons.local_offer_outlined,
                      color:
                          hasPromotion ? AppColors.textGreen : Colors.grey[500],
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),

                  // Text content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasPromotion) ...[
                          Text(
                            'Đã tự động áp dụng khuyến mãi tốt nhất',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '${bestPromotion.promotionTitle}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textGreen,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            bestPromotion.displayDescription,
                            style: TextStyle(
                              color: AppColors.textGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else
                          Text(
                            'Không có khuyến mãi khả dụng cho tour này',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Check mark for applied promotion
                  if (hasPromotion)
                    Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.textGreen,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Widget checkbox người đặt tham gia
  Widget _buildBookerAttendanceCheckbox(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Obx(() => CheckboxListTile(
            title: const Text(
              'Tôi cũng tham gia chuyến đi này',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryBlue,
              ),
            ),
            subtitle: const Text(
              'Thông tin của bạn sẽ được điền tự động cho hành khách đầu tiên',
              style: TextStyle(fontSize: 12),
            ),
            value: controller.isBookerAttending.value,
            onChanged: (value) {
              if (value != null) {
                controller.toggleBookerAttendance(value);
              }
            },
            activeColor: AppColors.primaryOrange,
          )),
    );
  }

  /// Widget forms thông tin hành khách
  Widget _buildTouristForms(BuildContext context, trip) {
    return Obx(() {
      final totalPassengers = controller.numberOfAdults.value +
          controller.numberOfChildren.value +
          controller.numberOfBabies.value;

      if (totalPassengers == 0) {
        return const SizedBox.shrink();
      }

      return Container(
        margin: EdgeInsets.all(AppDimensions.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thông tin hành khách',
              style: AppTextStyles.sectionTitle(context).copyWith(
                color: AppColors.primaryBlue,
              ),
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Danh sách forms
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.touristControllers.length,
              itemBuilder: (context, index) {
                final touristController = controller.touristControllers[index];
                return TouristFormField(
                  key: ValueKey('tourist_$index'),
                  touristController: touristController,
                  tripStartDate: trip.tripStartDate,
                );
              },
            ),
          ],
        ),
      );
    });
  }

  /// Widget chọn phương thức thanh toán
  Widget _buildPaymentMethodSelection(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppDimensions.paddingMedium),
      padding: EdgeInsets.all(AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phương thức thanh toán',
            style: AppTextStyles.sectionTitle(context).copyWith(
              color: AppColors.primaryBlue,
            ),
          ),
          SizedBox(height: AppDimensions.spacingMedium),
          Obx(() => Column(
                children: PaymentMethod.values.map((method) {
                  return RadioListTile<PaymentMethod>(
                    title: Text(method.displayName),
                    value: method,
                    groupValue: controller.selectedPaymentMethod.value,
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedPaymentMethod.value = value;
                      }
                    },
                    activeColor: AppColors.primaryOrange,
                  );
                }).toList(),
              )),
        ],
      ),
    );
  }

  /// Widget tóm tắt chi phí
  Widget _buildCostSummary(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(AppDimensions.paddingMedium),
      padding: EdgeInsets.all(AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXXLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tóm tắt chi phí',
            style: AppTextStyles.sectionTitle(context).copyWith(
              color: AppColors.primaryBlue,
            ),
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          Obx(() => Column(
                children: [
                  // Chi tiết từng loại vé
                  if (controller.numberOfAdults.value > 0)
                    _buildCostRow(
                      'Người lớn (x${controller.numberOfAdults.value})',
                      controller.numberOfAdults.value *
                          controller.adultPrice.value,
                    ),

                  if (controller.numberOfChildren.value > 0)
                    _buildCostRow(
                      'Trẻ em (x${controller.numberOfChildren.value})',
                      controller.numberOfChildren.value *
                          controller.childPrice.value,
                    ),

                  if (controller.numberOfBabies.value > 0)
                    _buildCostRow(
                      'Em bé (x${controller.numberOfBabies.value})',
                      controller.numberOfBabies.value *
                          controller.babyPrice.value,
                    ),

                  const Divider(height: 24),

                  // Tổng tiền gốc
                  _buildCostRow(
                    'Tổng tiền',
                    controller.totalAmount.value,
                    isBold: true,
                  ),

                  // Giảm giá
                  if (controller.discountAmount.value > 0) ...[
                    _buildCostRow(
                      'Giảm giá',
                      controller.discountAmount.value,
                      color: AppColors.iconRed,
                      isDiscount: true,
                    ),
                    const Divider(height: 24),
                  ],

                  // Tổng thanh toán
                  _buildCostRow(
                    'Thành tiền',
                    controller.finalTotalAmount.value,
                    isBold: true,
                    fontSize: 18,
                    color: AppColors.primaryBlue,
                  ),
                ],
              )),

          SizedBox(height: AppDimensions.spacingMedium),

          // Thông tin cọc - luôn hiển thị vì hệ thống chỉ có đặt cọc 50%
          Obx(() => Container(
            padding: EdgeInsets.all(AppDimensions.spacingSmall),
            decoration: BoxDecoration(
              color: AppColors.textGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: AppColors.textGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cọc ${(BusinessRules.depositRatio * 100).toInt()}%: ${Formatters.formatPrice(controller.finalTotalAmount.value * BusinessRules.depositRatio)}',
                    style: TextStyle(
                      color: AppColors.textGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  /// Widget dòng chi phí
  Widget _buildCostRow(
    String label,
    double amount, {
    bool isBold = false,
    double fontSize = 14,
    Color? color,
    bool isDiscount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: fontSize,
            ),
          ),
          Text(
            isDiscount
                ? '-${Formatters.formatPrice(amount.abs())}'
                : Formatters.formatPrice(amount.abs()),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: fontSize,
              color: color ?? (amount < 0 ? Colors.green : null),
            ),
          ),
        ],
      ),
    );
  }

  /// Widget nút xác nhận với thành tiền
  Widget _buildConfirmButton(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDimensions.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Khối giá bên trái
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Số tiền lớn
                    Obx(() => Text(
                          Formatters.formatPrice(
                              controller.finalTotalAmount.value),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.iconRed,
                          ),
                        )),
                    // Số tiền tiết kiệm
                    Obx(() {
                      if (controller.discountAmount.value > 0) {
                        final discountAmount = controller.discountAmount.value;
                        final discountInK = discountAmount / 1000;
                        final formattedDiscount =
                            NumberFormat('#,##0.0', 'vi_VN')
                                .format(discountInK);
                        return Text(
                          'Tiết kiệm ${formattedDiscount}k',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                  ],
                ),
              ),
            ),
            // Nút đặt tour bên phải
            Obx(() => ElevatedButton(
                  onPressed: controller.isLoading.value
                      ? null
                      : controller.createBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusXXLarge),
                    ),
                  ),
                  child: controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Đặt tour',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                )),
          ],
        ),
      ),
    );
  }

  /// Widget cảnh báo yêu cầu thanh toán cọc (hệ thống đơn giản hóa)
  Widget _buildPaymentRequirementWarning(BuildContext context) {
    // Trong hệ thống đơn giản hóa, không cần cảnh báo thanh toán 100%
    return const SizedBox.shrink();
  }

  /// Widget hiển thị các thông báo lỗi validation
  Widget _buildValidationErrors(BuildContext context) {
    return Obx(() {
      final hasCapacityError = controller.capacityError.value.isNotEmpty;
      final hasRatioError = controller.ratioError.value.isNotEmpty;
      final warningMessage =
          controller.incrementWarningMessage; // Warning khi nút bị disable
      final hasWarning =
          warningMessage.isNotEmpty && !hasCapacityError && !hasRatioError;

      if (!hasCapacityError && !hasRatioError && !hasWarning) {
        return const SizedBox
            .shrink(); // Không hiển thị gì nếu không có lỗi/warning
      }

      return Container(
        margin: EdgeInsets.only(top: AppDimensions.spacingMedium),
        child: Column(
          children: [
            // Lỗi về capacity (ưu tiên cao nhất)
            if (hasCapacityError)
              Container(
                padding: EdgeInsets.all(AppDimensions.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Colors.red.shade700,
                      size: 20,
                    ),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        controller.capacityError.value,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Spacing giữa các lỗi
            if (hasCapacityError && hasRatioError)
              SizedBox(height: AppDimensions.spacingSmall),

            // Lỗi về tỷ lệ (ưu tiên trung bình)
            if (hasRatioError)
              Container(
                padding: EdgeInsets.all(AppDimensions.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_outlined,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        controller.ratioError.value,
                        style: TextStyle(
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Spacing giữa error và warning
            if ((hasCapacityError || hasRatioError) && hasWarning)
              SizedBox(height: AppDimensions.spacingSmall),

            // Warning khi nút bị disable (ưu tiên thấp nhất)
            if (hasWarning)
              Container(
                padding: EdgeInsets.all(AppDimensions.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue.shade700,
                      size: 20,
                    ),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        warningMessage,
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    });
  }
}
