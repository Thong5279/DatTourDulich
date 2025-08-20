import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/tour_model.dart';
import '../../../data/models/tour_guide_model.dart';
import '../controllers/add_edit_trip_controller.dart';

/// Màn hình thêm/sửa Trip với Progressive Disclosure
///
/// **UI Structure (Progressive Disclosure Pattern):**
/// - Always visible: Province & Tour selection
/// - Progressive reveal: Tour info, Date, Guide assignment
/// - Smooth animations và auto-scroll
/// - Smart validation và dynamic button states
class AddEditTripScreen extends StatefulWidget {
  const AddEditTripScreen({super.key});

  @override
  State<AddEditTripScreen> createState() => _AddEditTripScreenState();
}

class _AddEditTripScreenState extends State<AddEditTripScreen> {
  // ScrollController cho auto-scroll
  late final ScrollController _scrollController;
  late final AddEditTripController controller;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    controller = Get.find<AddEditTripController>();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: Obx(() => Text(
              controller.isEditMode.value ? 'Sửa Chuyến Đi' : 'Thêm Chuyến Đi',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            )),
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
              final tour = controller.currentTour.value;

              return SingleChildScrollView(
                controller: _scrollController,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  children: [
                    // === ALWAYS VISIBLE SECTION ===
                    // 1. Tour Selection (luôn hiển thị để có thể đổi tour)
                    if (!controller.isEditMode.value)
                      _buildTourSelectionCard(context),

                    // === PROGRESSIVE DISCLOSURE SECTION ===
                    // 2. Advanced fields - Hiện thị sau khi chọn tour
                    Obx(() {
                      final showFields = controller.showAdvancedFields.value ||
                          controller.isEditMode.value;

                      // Auto-scroll khi fields xuất hiện
                      if (showFields && !controller.isEditMode.value) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          Future.delayed(const Duration(milliseconds: 500), () {
                            _scrollToAdvancedFields();
                          });
                        });
                      }

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        height: showFields ? null : 0,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: showFields ? 1.0 : 0.0,
                          child: Column(
                            children: [
                              // Tour Info Card
                              if (tour != null)
                                _buildTourInfoCard(context, tour),

                              // Date Selection Card
                              _buildDateSelectionCard(context),

                              // Tour Guide Assignment Card
                              _buildGuideAssignmentCard(context),
                            ],
                          ),
                        ),
                      );
                    }),

                    // 3. Validation Messages
                    _buildValidationMessages(context),

                    // Padding bottom cho nút
                    const SizedBox(height: 100),
                  ],
                ),
              );
            }),
          ),

          // Nút xác nhận cố định
          _buildSaveButton(context),
        ],
      ),
    );
  }

  /// Tour Selection Card (khi không có tour được cung cấp)
  Widget _buildTourSelectionCard(BuildContext context) {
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
          Row(
            children: [
              Icon(Icons.tour_outlined, color: AppColors.primaryBlue, size: 24),
              SizedBox(width: 8),
              Text(
                'Chọn Tour',
                style: AppTextStyles.sectionTitle(context).copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Dropdown chọn tỉnh thành - Đã filter chỉ provinces có tour
          Obx(() => DropdownButtonFormField<String>(
                value: controller.selectedProvinceId.value,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: InputDecoration(
                  labelText: 'Chọn tỉnh thành (tùy chọn)',
                  prefixIcon:
                      Icon(Icons.location_on, color: AppColors.primaryBlue),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  helperText: controller.availableProvinces.isEmpty
                      ? 'Đang tải danh sách tỉnh thành có tour...'
                      : 'Chọn tỉnh để lọc tours có điểm đến tại đó',
                ),
                items: [
                  // Option "Tất cả" ở đầu
                  DropdownMenuItem<String>(
                    value: null,
                    child: Text(
                      'Tất cả tỉnh thành',
                      style: TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                  // Danh sách provinces đã được sắp xếp
                  ...controller.availableProvinces.map((province) {
                    return DropdownMenuItem<String>(
                      value: province.provinceId,
                      child: Text(
                        province.provinceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                ],
                onChanged: controller.selectProvince,
              )),

          SizedBox(height: AppDimensions.spacingMedium),

          // Dropdown chọn tour
          Obx(() => DropdownButtonFormField<String>(
                value: controller.selectedTourId.value,
                isExpanded: true, // Fix overflow error
                menuMaxHeight: 320, // Giới hạn 8 items (8 * 40px)
                decoration: InputDecoration(
                  labelText: controller.selectedProvinceId.value != null
                      ? 'Tours đến ${controller.getProvinceName(controller.selectedProvinceId.value!)}'
                      : 'Chọn tour cần tạo chuyến đi',
                  helperText: controller.allTours.isEmpty
                      ? 'Đang tải danh sách tours...'
                      : controller.availableTours.isEmpty &&
                              controller.selectedProvinceId.value != null
                          ? 'Không có tour nào có điểm đến tại tỉnh này'
                          : 'Danh sách tours đã được sắp xếp theo bảng chữ cái',
                  prefixIcon: Icon(Icons.tour, color: AppColors.primaryBlue),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: controller.availableTours.map((Tour tour) {
                  return DropdownMenuItem<String>(
                    value: tour.tourId,
                    child: Text(
                      tour.tourName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: controller.selectTour,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng chọn tour.';
                  }
                  return null;
                },
                // Hiển thị thông báo khi không có tour
                hint: controller.allTours.isEmpty
                    ? Text('Đang tải tours...')
                    : controller.availableTours.isEmpty
                        ? Text('Không có tour phù hợp')
                        : Text('Chọn tour...'),
              )),

          // Tour error message
          SizedBox(height: AppDimensions.spacingSmall),
          Obx(() {
            if (controller.tourError.value.isNotEmpty) {
              return Container(
                padding: EdgeInsets.all(AppDimensions.paddingSmall),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline,
                        color: Colors.red.shade700, size: 20),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        controller.tourError.value,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),
          
          // Tour selected indicator
          SizedBox(height: AppDimensions.spacingSmall),
          Obx(() {
            final selectedTour = controller.currentTour.value;
            if (selectedTour != null) {
              return Container(
                padding: EdgeInsets.all(AppDimensions.paddingSmall),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        'Tour đã chọn: ${selectedTour.tourName}',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  /// Tour Info Card (readonly)
  Widget _buildTourInfoCard(BuildContext context, tour) {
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
          Row(
            children: [
              Icon(Icons.tour_outlined, color: AppColors.primaryBlue, size: 24),
              SizedBox(width: 8),
              Text(
                'Thông tin Tour',
                style: AppTextStyles.sectionTitle(context).copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingMedium),
          Text(
            tour.tourName,
            style: AppTextStyles.tourCardTitle(context),
          ),
          SizedBox(height: AppDimensions.spacingSmall),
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
                  'Sức chứa: ${tour.minCapacity}-${tour.maxCapacity} người',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Date Selection Card
  Widget _buildDateSelectionCard(BuildContext context) {
    return Obx(() {
      final hasTour = controller.currentTour.value != null;
      final isEnabled = hasTour || controller.isEditMode.value;

      return Container(
        margin: EdgeInsets.symmetric(horizontal: AppDimensions.paddingMedium),
        padding: EdgeInsets.all(AppDimensions.paddingMedium),
        decoration: BoxDecoration(
          color: isEnabled ? Colors.white : Colors.grey.shade50,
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
            Row(
              children: [
                Icon(Icons.calendar_today,
                    color: isEnabled ? AppColors.primaryBlue : Colors.grey,
                    size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ngày khởi hành',
                    style: AppTextStyles.sectionTitle(context).copyWith(
                      color: isEnabled ? AppColors.primaryBlue : Colors.grey,
                    ),
                  ),
                ),
                if (!isEnabled) ...[
                  SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Chọn tour trước',
                      style: TextStyle(
                        color: Colors.orange.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Date picker
            InkWell(
              onTap:
                  isEnabled ? () => controller.selectStartDate(context) : null,
              child: Container(
                padding: EdgeInsets.all(AppDimensions.paddingMedium),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: isEnabled ? Colors.grey[300]! : Colors.grey[200]!),
                  borderRadius: BorderRadius.circular(8),
                  color: isEnabled ? Colors.white : Colors.grey.shade100,
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today,
                        color: isEnabled ? AppColors.primaryBlue : Colors.grey),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Obx(() {
                        final selectedDate = controller.selectedStartDate.value;
                        return Text(
                          selectedDate != null
                              ? DateFormat('dd/MM/yyyy').format(selectedDate)
                              : isEnabled
                                  ? 'Chọn ngày khởi hành'
                                  : 'Chọn tour trước để chọn ngày',
                          style: selectedDate != null
                              ? AppTextStyles.bodyMedium(context)
                              : TextStyle(
                                  color: isEnabled
                                      ? Colors.grey[600]
                                      : Colors.grey[400]),
                        );
                      }),
                    ),
                    Icon(Icons.arrow_drop_down,
                        color: isEnabled ? Colors.grey[600] : Colors.grey[400]),
                  ],
                ),
              ),
            ),

            // End date (auto calculated)
            SizedBox(height: AppDimensions.spacingMedium),
            Obx(() {
              final endDate = controller.selectedEndDate.value;
              if (endDate != null && isEnabled) {
                return Container(
                  padding: EdgeInsets.all(AppDimensions.paddingSmall),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Colors.blue.shade700, size: 20),
                      SizedBox(width: AppDimensions.spacingSmall),
                      Expanded(
                        child: Text(
                          'Ngày kết thúc: ${DateFormat('dd/MM/yyyy').format(endDate)}',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        ),
      );
    });
  }

  /// Guide Assignment Card
  Widget _buildGuideAssignmentCard(BuildContext context) {
    return Obx(() {
      final hasTour = controller.currentTour.value != null;
      final isEnabled = hasTour || controller.isEditMode.value;

      return Container(
        margin: EdgeInsets.all(AppDimensions.paddingMedium),
        padding: EdgeInsets.all(AppDimensions.paddingMedium),
        decoration: BoxDecoration(
          color: isEnabled ? Colors.white : Colors.grey.shade50,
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
            Row(
              children: [
                Icon(Icons.person_outlined,
                    color: isEnabled ? AppColors.primaryBlue : Colors.grey,
                    size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Phân công Hướng dẫn viên',
                    style: AppTextStyles.sectionTitle(context).copyWith(
                      color: isEnabled ? AppColors.primaryBlue : Colors.grey,
                    ),
                  ),
                ),
                if (!isEnabled) ...[
                  SizedBox(width: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Chọn tour trước',
                      style: TextStyle(
                        color: Colors.orange.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Dropdown để chọn guide
            Obx(() => DropdownButtonFormField<String>(
                  value: controller.selectedGuideId.value,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  decoration: InputDecoration(
                    labelText: 'Chọn hướng dẫn viên',
                    prefixIcon: Icon(Icons.person,
                        color: isEnabled ? AppColors.primaryBlue : Colors.grey),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: !isEnabled,
                    fillColor: isEnabled ? Colors.white : Colors.grey.shade100,
                  ),
                  items: isEnabled
                      ? controller.availableGuides.map((TourGuide guide) {
                          return DropdownMenuItem<String>(
                            value: guide.tgId,
                            child: Text(
                              guide.tgFullname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList()
                      : [],
                  onChanged: isEnabled ? controller.selectTourGuide : null,
                  validator: (value) {
                    if (isEnabled && (value == null || value.isEmpty)) {
                      return 'Vui lòng chọn hướng dẫn viên.';
                    }
                    return null;
                  },
                  hint: Text(
                    !isEnabled
                        ? 'Chọn tour trước để chọn HDV'
                        : controller.availableGuides.isEmpty
                            ? 'Đang tải danh sách HDV...'
                            : 'Chọn hướng dẫn viên...',
                    style: TextStyle(
                        color: isEnabled ? Colors.grey[600] : Colors.grey[400]),
                  ),
                )),

            // Guide availability warning
            SizedBox(height: AppDimensions.spacingSmall),
            Obx(() {
              if (controller.guideError.value.isNotEmpty && isEnabled) {
                return Container(
                  padding: EdgeInsets.all(AppDimensions.paddingSmall),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_outlined,
                          color: Colors.orange.shade700, size: 20),
                      SizedBox(width: AppDimensions.spacingSmall),
                      Expanded(
                        child: Text(
                          controller.guideError.value,
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        ),
      );
    });
  }

  /// Validation Messages
  Widget _buildValidationMessages(BuildContext context) {
    return Obx(() {
      final hasTourError = controller.tourError.value.isNotEmpty;
      final hasDateError = controller.dateError.value.isNotEmpty;
      final hasGuideError = controller.guideError.value.isNotEmpty;

      if (!hasTourError && !hasDateError && !hasGuideError) {
        return const SizedBox.shrink();
      }

      return Container(
        margin: EdgeInsets.symmetric(horizontal: AppDimensions.paddingMedium),
        child: Column(
          children: [
            // Date validation error
            if (hasDateError)
              Container(
                margin: EdgeInsets.only(bottom: AppDimensions.spacingSmall),
                padding: EdgeInsets.all(AppDimensions.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline,
                        color: Colors.red.shade700, size: 20),
                    SizedBox(width: AppDimensions.spacingSmall),
                    Expanded(
                      child: Text(
                        controller.dateError.value,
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
          ],
        ),
      );
    });
  }

  /// Save Button (fixed bottom)
  Widget _buildSaveButton(BuildContext context) {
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
        child: SizedBox(
          width: double.infinity,
          child: Obx(() {
            final hasTour = controller.currentTour.value != null;
            final canSave = hasTour &&
                (controller.showAdvancedFields.value ||
                    controller.isEditMode.value);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular(AppDimensions.radiusXXLarge),
                boxShadow: canSave
                    ? [
                        BoxShadow(
                          color: AppColors.primaryOrange.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: ElevatedButton(
                onPressed: (controller.isLoading.value || !canSave)
                    ? null
                    : controller.saveTrip,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      canSave ? AppColors.primaryOrange : Colors.grey,
                  padding: EdgeInsets.symmetric(vertical: 16),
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
                    : Text(
                        !canSave
                            ? 'Chọn tour để tiếp tục'
                            : controller.isEditMode.value
                                ? 'Cập nhật chuyến đi'
                                : 'Tạo chuyến đi',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            );
          }),
        ),
      ),
    );
  }

  /// Auto-scroll đến phần advanced fields khi xuất hiện
  void _scrollToAdvancedFields() {
    if (_scrollController.hasClients) {
      // Tính toán vị trí scroll (khoảng 60% chiều cao màn hình)
      final targetOffset = _scrollController.position.maxScrollExtent * 0.6;

      _scrollController.animateTo(
        targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }
}
