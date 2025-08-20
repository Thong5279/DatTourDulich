//file: lib/features/admin_tour_management/views/add_edit_tour_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'dart:io';
import '../controllers/add_edit_tour_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/enums/tour_status.dart';
import '../../../core/utils/thousand_separator_formatter.dart';
import '../../../core/utils/capacity_limit_formatter.dart';
import '../../../core/utils/price_ratio_limit_formatter.dart';
import '../../../core/utils/day_night_limit_formatter.dart';

/// Màn hình thêm/sửa tour cho Admin
///
/// **Áp dụng Design Style từ CreateBookingScreen:**
/// - Container style: màu trắng, bo tròn radiusXXLarge, shadow nhẹ
/// - AppBar: xanh dương với elevation và shadow
/// - Section spacing: margin đồng nhất paddingMedium
/// - Color scheme: primaryBlue cho tiêu đề, primaryOrange cho actions
/// - Form controls: prefix icons, input decorations nhất quán
class AddEditTourScreen extends StatelessWidget {
  const AddEditTourScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AddEditTourController>();

    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _buildAppBar(context, controller),
      body: Column(
        children: [
          // Loading indicator
          Obx(() => controller.isLoading.value || controller.isSaving.value
              ? const LinearProgressIndicator(
                  color: AppColors.primaryOrange,
                  backgroundColor: Colors.transparent,
                )
              : const SizedBox.shrink()),

          // Main content
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return _buildLoadingState();
              }

              return _buildMainContent(context, controller);
            }),
          ),

          // Bottom actions
          _buildBottomActions(context, controller),
        ],
      ),
    );
  }

  /// AppBar theo style CreateBookingScreen
  PreferredSizeWidget _buildAppBar(
      BuildContext context, AddEditTourController controller) {
    return AppBar(
      title: Obx(() => Text(
            controller.isEditMode.value ? 'Sửa Tour' : 'Tạo Tour Mới',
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
    );
  }

  /// Loading state theo style CreateBookingScreen
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          SizedBox(height: AppDimensions.spacingLarge),
          Text(
            'Đang tải thông tin tour...',
            style: AppTextStyles.bodyMedium(Get.context!),
          ),
        ],
      ),
    );
  }

  /// Main content với 7 sections theo style CreateBookingScreen
  Widget _buildMainContent(
      BuildContext context, AddEditTourController controller) {
    return Form(
      key: controller.formKey,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Section 1: Thông tin cơ bản
            _buildBasicInfoSection(context, controller),

            // Section 2: Thời gian & Phương tiện
            _buildTimeAndTransportSection(context, controller),

            // Section 3: Giá vé & Sức chứa
            _buildPricingSection(context, controller),

            // Section 4: Mô tả tour
            _buildDescriptionSection(context, controller),

            // Section 5: Hình ảnh
            _buildImagesSection(context, controller),

            // Section 6: Lịch trình theo ngày với ExpansionTile UI
            _buildItinerarySection(context, controller),

            // Section 7: Tùy chọn nâng cao
            _buildAdvancedOptionsSection(context, controller),

            // Padding bottom để tránh che nút
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  /// Section container template giống CreateBookingScreen
  Widget _buildSectionContainer({
    required BuildContext context,
    required String title,
    required Widget child,
    String? subtitle,
  }) {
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
            title,
            style: AppTextStyles.sectionTitle(context).copyWith(
              color: AppColors.primaryBlue,
            ),
          ),
          if (subtitle != null) ...[
            SizedBox(height: AppDimensions.spacingSmall),
            Text(
              subtitle,
              style: AppTextStyles.bodySmall(context),
            ),
          ],
          SizedBox(height: AppDimensions.spacingMedium),
          child,
        ],
      ),
    );
  }

  /// Section 1: Thông tin cơ bản
  Widget _buildBasicInfoSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Thông tin cơ bản',
      child: Column(
        children: [
          // Tên tour
          TextFormField(
            controller: controller.tourNameController,
            decoration: const InputDecoration(
              labelText: 'Tên tour *',
              prefixIcon: Icon(Icons.tour, color: AppColors.textGrey),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập tên tour.';
              }
              return null;
            },
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Mã khu vực
          TextFormField(
            controller: controller.tourAreaCodeController,
            decoration: const InputDecoration(
              labelText: 'Mã khu vực *',
              prefixIcon: Icon(Icons.location_on, color: AppColors.textGrey),
              hintText: 'VD: DALAT, HANOI',
            ),
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'\s')), // Chặn dấu cách
            ],
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Vui lòng nhập mã khu vực.';
              }
              return null;
            },
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Tỉnh khởi hành và đến
          Row(
            children: [
              // Tỉnh khởi hành
              Expanded(
                child: Obx(() => DropdownButtonFormField(
                      value: controller.selectedDepartureProvince.value,
                      isExpanded: true,
                      menuMaxHeight: 250, // Giới hạn chiều cao hiển thị 5 items
                      decoration: const InputDecoration(
                        labelText: 'Tỉnh khởi hành *',
                        prefixIcon: Icon(Icons.flight_takeoff,
                            color: AppColors.textGrey),
                      ),
                      items: controller.provinceList.map((province) {
                        return DropdownMenuItem(
                          value: province,
                          child: Text(
                            province.provinceName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        controller.selectedDepartureProvince.value = value;
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Vui lòng chọn tỉnh khởi hành.';
                        }
                        return null;
                      },
                    )),
              ),
              SizedBox(width: AppDimensions.spacingMedium),

              // Tỉnh đến
              Expanded(
                child: Obx(() => DropdownButtonFormField(
                      value: controller.selectedArrivalProvince.value,
                      isExpanded: true,
                      menuMaxHeight: 250, // Giới hạn chiều cao hiển thị 5 items
                      decoration: const InputDecoration(
                        labelText: 'Tỉnh đến *',
                        prefixIcon:
                            Icon(Icons.flight_land, color: AppColors.textGrey),
                      ),
                      items: controller.provinceList.map((province) {
                        return DropdownMenuItem(
                          value: province,
                          child: Text(
                            province.provinceName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        controller.selectedArrivalProvince.value = value;
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Vui lòng chọn tỉnh đến.';
                        }
                        return null;
                      },
                    )),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section 2: Thời gian & Phương tiện
  Widget _buildTimeAndTransportSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Thời gian & Phương tiện',
      child: Column(
        children: [
          // Số ngày và đêm
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: controller.numberOfDaysController,
                  decoration: const InputDecoration(
                    labelText: 'Số ngày *',
                    prefixIcon: Icon(Icons.sunny, color: AppColors.textGrey),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) => Validators.validateDayNightField(
                    value,
                    'Số ngày',
                    isNights: false,
                  ),
                ),
              ),
              SizedBox(width: AppDimensions.spacingMedium),
              Expanded(
                child: Obx(() => TextFormField(
                      controller: controller.numberOfNightsController,
                      decoration: const InputDecoration(
                        labelText: 'Số đêm *',
                        prefixIcon: Icon(Icons.nightlight_round,
                            color: AppColors.textGrey),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        DayNightLimitFormatter(
                          maxDays: controller.currentNumberOfDays.value > 0
                              ? controller.currentNumberOfDays.value
                              : null,
                        ),
                      ],
                      validator: (value) => Validators.validateDayNightField(
                        value,
                        'Số đêm',
                        isNights: true,
                      ),
                    )),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Phương tiện vận chuyển
          Obx(() => DropdownButtonFormField<String>(
                value: controller.selectedTransportation.value,
                isExpanded: true,
                menuMaxHeight: 250, // Giới hạn chiều cao hiển thị 5 items
                decoration: const InputDecoration(
                  labelText: 'Phương tiện vận chuyển *',
                  prefixIcon:
                      Icon(Icons.directions_bus, color: AppColors.textGrey),
                ),
                items: AddEditTourController.transportationOptions
                    .map((transport) {
                  return DropdownMenuItem(
                    value: transport,
                    child: Text(
                      transport,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  controller.selectedTransportation.value = value;
                  controller.transportationController.text = value ?? '';
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng chọn phương tiện vận chuyển.';
                  }
                  return null;
                },
              )),
        ],
      ),
    );
  }

  /// Section 3: Giá vé & Sức chứa
  Widget _buildPricingSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Giá vé & Sức chứa',
      child: Column(
        children: [
          // Giá tour cơ bản
          TextFormField(
            controller: controller.tourPriceController,
            decoration: const InputDecoration(
              labelText: 'Giá tour (người lớn) *',
              prefixIcon:
                  Icon(Icons.monetization_on, color: AppColors.textGrey),
              suffixText: 'VNĐ',
            ),
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandSeparatorFormatter()],
            validator: Validators.validatePrice,
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Tỷ lệ giá trẻ em và em bé
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: controller.childPriceRatioController,
                  decoration: const InputDecoration(
                    labelText: 'Tỷ lệ giá trẻ em *',
                    prefixIcon:
                        Icon(Icons.child_care, color: AppColors.textGrey),
                    suffixText: '%',
                    helperText: '5 đến dưới 12 tuổi',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    PriceRatioLimitFormatter(maxLimit: 100),
                  ],
                  validator: (value) => Validators.validatePriceRatioFromString(
                    value,
                    'Tỷ lệ giá trẻ em',
                  ),
                ),
              ),
              SizedBox(width: AppDimensions.spacingMedium),
              Expanded(
                child: Obx(() => TextFormField(
                      controller: controller.babyPriceRatioController,
                      decoration: const InputDecoration(
                        labelText: 'Tỷ lệ giá em bé *',
                        prefixIcon: Icon(Icons.child_friendly,
                            color: AppColors.textGrey),
                        suffixText: '%',
                        helperText: 'Dưới 5 tuổi',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        PriceRatioLimitFormatter(
                          maxLimit: controller.currentChildPriceRatio.value > 0
                              ? controller.currentChildPriceRatio.value
                              : 100,
                        ),
                      ],
                      validator: (value) =>
                          Validators.validatePriceRatioFromString(
                        value,
                        'Tỷ lệ giá em bé',
                      ),
                    )),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Sức chứa
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: controller.maxCapacityController,
                  decoration: const InputDecoration(
                    labelText: 'Sức chứa tối đa *',
                    prefixIcon: Icon(Icons.groups, color: AppColors.textGrey),
                    suffixText: 'người',
                    helperText: ' ', // Để alignment đồng nhất
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    CapacityLimitFormatter(
                      maxLimit: controller.getTransportCapacityLimit(),
                    ),
                  ],
                  validator: (value) => Validators.validateCapacityField(
                    value,
                    'Sức chứa tối đa',
                    isMinCapacity: false,
                    maxAllowed: controller.getTransportCapacityLimit(),
                  ),
                ),
              ),
              SizedBox(width: AppDimensions.spacingMedium),
              Expanded(
                child: Obx(() => TextFormField(
                      controller: controller.minCapacityController,
                      decoration: const InputDecoration(
                        labelText: 'Sức chứa tối thiểu *',
                        prefixIcon:
                            Icon(Icons.group, color: AppColors.textGrey),
                        suffixText: 'người',
                        helperText: 'Gợi ý: 65% tối đa',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        CapacityLimitFormatter(
                          maxLimit: controller.currentMaxCapacity.value > 0
                              ? controller.currentMaxCapacity.value
                              : null,
                        ),
                      ],
                      validator: (value) => Validators.validateCapacityField(
                        value,
                        'Sức chứa tối thiểu',
                        isMinCapacity: true,
                        otherCapacity: controller.currentMaxCapacity.value > 0
                            ? controller.currentMaxCapacity.value
                            : null,
                      ),
                    )),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Section 4: Mô tả tour
  Widget _buildDescriptionSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Mô tả tour',
      child: TextFormField(
        controller: controller.tourDescriptionController,
        decoration: const InputDecoration(
          labelText: 'Mô tả tour *',
          prefixIcon: Icon(Icons.description, color: AppColors.textGrey),
          hintText: 'Mô tả chi tiết về tour...',
        ),
        maxLines: 4,
        validator: Validators.validateTourDescription,
      ),
    );
  }

  /// Section 5: Hình ảnh (placeholder)
  Widget _buildImagesSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Hình ảnh',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Counter hiển thị số lượng ảnh x/12 ở bên trái
              Obx(() => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: controller.totalImageCount >= 12
                          ? AppColors.error.withOpacity(0.1)
                          : AppColors.textGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${controller.totalImageCount}/12',
                      style: AppTextStyles.bodyMedium(context).copyWith(
                        color: controller.totalImageCount >= 12
                            ? AppColors.error
                            : AppColors.textGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )),
              // Nút Thêm ảnh ở bên phải
              ElevatedButton.icon(
                onPressed: controller.pickNewImages,
                icon:
                    const Icon(Icons.add_photo_alternate, color: Colors.white),
                label: const Text('Thêm ảnh',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimensions.spacingSmall),

          // Chú thích về ảnh đại diện
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Lưu ý: Chỉ được chọn tối đa 12 ảnh và ảnh đầu tiên sẽ được đặt làm ảnh đại diện của tour',
              style: AppTextStyles.bodySmall(context).copyWith(
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          SizedBox(height: AppDimensions.spacingMedium),

          // Image preview section
          Obx(() {
            if (controller.totalImageCount == 0) {
              return Container(
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: const Center(
                  child: Text('Chưa có ảnh nào. \nNhấn "Thêm ảnh" để bắt đầu.'),
                ),
              );
            }

            return Column(
              children: [
                // Image preview list
                SizedBox(
                  height: 120,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: controller.existingImages.length +
                        controller.newImagesToUpload.length,
                    separatorBuilder: (_, __) =>
                        SizedBox(width: AppDimensions.spacingSmall),
                    itemBuilder: (context, index) {
                      // Show existing images first, then new images
                      if (index < controller.existingImages.length) {
                        final existingImage = controller.existingImages[index];
                        return _buildExistingImagePreview(
                          context,
                          existingImage,
                          index,
                          () => controller.deleteExistingImage(index),
                        );
                      } else {
                        final newImageIndex =
                            index - controller.existingImages.length;
                        final newImage =
                            controller.newImagesToUpload[newImageIndex];
                        return _buildNewImagePreview(
                          context,
                          newImage,
                          index,
                          () => controller.removeNewImage(newImageIndex),
                        );
                      }
                    },
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Section 6: Lịch trình với ExpansionTile UI
  Widget _buildItinerarySection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Lịch trình theo ngày',
      child: Obx(() {
        final numberOfDays = controller.numberOfDays.value;
        return Column(
          children: [
            // Header with summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Lịch trình $numberOfDays ngày',
                  style: AppTextStyles.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryOrange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${controller.totalActivityCount} hoạt động',
                    style: AppTextStyles.bodySmall(context).copyWith(
                      color: AppColors.primaryOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // ExpansionTile list for each day
            if (controller.itinerariesByDay.isNotEmpty)
              ...controller.itinerariesByDay.asMap().entries.map((entry) {
                final dayIndex = entry.key;
                final activities = entry.value;
                return _buildDayExpansionTile(
                  context,
                  controller,
                  dayIndex,
                  activities,
                );
              }).toList()
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.grey.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Chưa có lịch trình nào. Hãy thêm số ngày để bắt đầu.',
                        style: AppTextStyles.bodyMedium(context).copyWith(
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }

  /// Build ExpansionTile cho mỗi ngày
  Widget _buildDayExpansionTile(
    BuildContext context,
    AddEditTourController controller,
    int dayIndex,
    List<dynamic> activities, // TourItinerary objects
  ) {
    final dayNumber = dayIndex + 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ExpansionTile(
        initiallyExpanded: dayIndex == 0, // Auto-expand ngày đầu tiên
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  '$dayNumber',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ngày $dayNumber',
                    style: AppTextStyles.bodyMedium(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${activities.length} hoạt động',
                    style: AppTextStyles.bodySmall(context).copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => controller.addActivityToDay(dayIndex),
              icon: const Icon(Icons.add_circle_outline),
              color: AppColors.primaryOrange,
              tooltip: 'Thêm hoạt động',
            ),
          ],
        ),
        children: [
          if (activities.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Colors.grey.shade600, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Chưa có hoạt động nào cho ngày này',
                    style: AppTextStyles.bodySmall(context).copyWith(
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: activities.asMap().entries.map((entry) {
                final activityIndex = entry.key;
                final activity = entry.value;
                return _buildActivityItem(
                  context,
                  controller,
                  dayIndex,
                  activityIndex,
                  activity,
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  /// Build item hoạt động trong ngày
  Widget _buildActivityItem(
    BuildContext context,
    AddEditTourController controller,
    int dayIndex,
    int activityIndex,
    dynamic activity, // TourItinerary object
  ) {
    final visitOrder = activityIndex + 1;
    final hasDestination = activity.destId?.isNotEmpty ?? false;
    final hasDescription = activity.activityDescription?.isNotEmpty ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (!hasDestination || !hasDescription)
              ? Colors.orange.withOpacity(0.5)
              : Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with order and actions
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '$visitOrder',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hoạt động $visitOrder',
                  style: AppTextStyles.bodyMedium(context).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // Move up button
              if (activityIndex > 0)
                IconButton(
                  onPressed: () => controller.moveActivity(
                    dayIndex,
                    activityIndex,
                    activityIndex - 1,
                  ),
                  icon: const Icon(Icons.keyboard_arrow_up),
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              // Move down button
              if (activityIndex <
                  controller.itinerariesByDay[dayIndex].length - 1)
                IconButton(
                  onPressed: () => controller.moveActivity(
                    dayIndex,
                    activityIndex,
                    activityIndex + 1,
                  ),
                  icon: const Icon(Icons.keyboard_arrow_down),
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              // Delete button
              IconButton(
                onPressed: () async {
                  await controller.removeActivityFromDay(
                    dayIndex,
                    activityIndex,
                  );
                },
                icon: const Icon(Icons.delete_outline),
                color: AppColors.error,
                iconSize: 20,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Destination dropdown hoặc helper text
          Obx(() {
            if (controller.filteredDestinations.isEmpty) {
              // Hiển thị helper text khi chưa có destinations
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.borderColor),
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.orange.withOpacity(0.1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vui lòng chọn "Tỉnh đến" ở mục Thông tin cơ bản để có danh sách địa điểm',
                        style: AppTextStyles.bodySmall(context).copyWith(
                          color: Colors.orange.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            } else {
              // Hiển thị dropdown bình thường khi có destinations
              return DropdownButtonFormField<String>(
                value: hasDestination ? activity.destId : null,
                decoration: const InputDecoration(
                  labelText: 'Địa điểm *',
                  prefixIcon: Icon(Icons.place, color: AppColors.textGrey),
                ),
                isExpanded: true,
                menuMaxHeight: 250, // Giới hạn chiều cao hiển thị 5 items
                items: controller.filteredDestinations.map((destination) {
                  return DropdownMenuItem(
                    value: destination.destId,
                    child: Text(
                      destination.destName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  );
                }).toList(),
                onChanged: (destId) {
                  if (destId != null) {
                    controller.updateActivity(
                      dayIndex,
                      activityIndex,
                      destId: destId,
                    );
                  }
                },
              );
            }
          }),
          const SizedBox(height: 8),

          // Description field
          TextFormField(
            initialValue: activity.activityDescription ?? '',
            decoration: const InputDecoration(
              labelText: 'Mô tả hoạt động *',
              prefixIcon:
                  Icon(Icons.description, color: AppColors.textGrey, size: 20),
              alignLabelWithHint: true,
            ),
            maxLines: 2,
            textInputAction: TextInputAction.done,
            onChanged: (description) {
              controller.updateActivity(
                dayIndex,
                activityIndex,
                activityDescription: description,
              );
            },
          ),

          // Activity validation widget
          _ActivityValidationWidget(
            activity: activity,
            dayIndex: dayIndex,
            activityIndex: activityIndex,
          ),
        ],
      ),
    );
  }

  /// Section 7: Tùy chọn nâng cao
  Widget _buildAdvancedOptionsSection(
      BuildContext context, AddEditTourController controller) {
    return _buildSectionContainer(
      context: context,
      title: 'Tùy chọn nâng cao',
      child: Column(
        children: [
          // Dropdown trạng thái tour (chỉ hiển thị trong edit mode)
          Obx(() {
            if (controller.isEditMode.value) {
              return Column(
                children: [
                  DropdownButtonFormField<TourStatus>(
                    value: controller.selectedTourStatus.value,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Trạng thái tour *',
                      prefixIcon:
                          Icon(Icons.visibility, color: AppColors.textGrey),
                      helperText: 'Quản lý việc hiển thị tour cho khách hàng',
                    ),
                    items: TourStatus.values.map((status) {
                      return DropdownMenuItem(
                        value: status,
                        child: Row(
                          children: [
                            Icon(
                              status == TourStatus.active
                                  ? Icons.visibility
                                  : status == TourStatus.inactive
                                      ? Icons.visibility_off
                                      : Icons.edit_note,
                              color: status == TourStatus.active
                                  ? AppColors.success
                                  : status == TourStatus.inactive
                                      ? AppColors.error
                                      : AppColors.textGrey,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              status.displayName,
                              style: TextStyle(
                                color: status == TourStatus.active
                                    ? AppColors.success
                                    : status == TourStatus.inactive
                                        ? AppColors.error
                                        : AppColors.textGrey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.selectedTourStatus.value = value;
                      }
                    },
                  ),
                  SizedBox(height: AppDimensions.spacingMedium),
                ],
              );
            }
            return const SizedBox.shrink();
          }),
          SizedBox(height: 8),
          // Toggle Tour nổi bật
          Obx(() => SwitchListTile(
                title: const Text('Tour nổi bật',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle:
                    const Text('Hiển thị ở vị trí ưu tiên trên trang chủ'),
                value: controller.isFeatured.value,
                onChanged: (value) => controller.isFeatured.value = value,
                activeColor: AppColors.primaryOrange,
              )),
        ],
      ),
    );
  }

  /// Build existing image preview với URL từ Cloudinary
  Widget _buildExistingImagePreview(
    BuildContext context,
    dynamic existingImage, // TourImage object
    int index,
    VoidCallback onRemove,
  ) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            border: Border.all(
              color:
                  index == 0 ? AppColors.primaryOrange : AppColors.borderColor,
              width: index == 0 ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            child: Image.network(
              existingImage.tourImageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[200],
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            ),
          ),
        ),

        // Badge "Mặc định" cho ảnh đầu tiên
        if (index == 0)
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Mặc định',
                style: AppTextStyles.bodySmall(context).copyWith(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

        // Remove button
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Build new image preview từ file được chọn
  Widget _buildNewImagePreview(
    BuildContext context,
    dynamic newImage, // XFile object
    int totalIndex,
    VoidCallback onRemove,
  ) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            border: Border.all(
              color: totalIndex == 0
                  ? AppColors.primaryOrange
                  : AppColors.borderColor,
              width: totalIndex == 0 ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius:
                BorderRadius.circular(AppDimensions.borderRadiusMedium),
            child: Image.file(
              File(newImage.path),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[200],
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                );
              },
            ),
          ),
        ),

        // Badge "Mặc định" cho ảnh đầu tiên nếu không có existing images
        if (totalIndex == 0)
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Mặc định',
                style: AppTextStyles.bodySmall(context).copyWith(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

        // Remove button
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Bottom actions theo workflow mới
  ///
  /// **Create mode:** 2 nút - "Lưu nháp" và "Đăng tour"
  /// **Edit mode:** 1 nút - "Lưu thay đổi" (status được quản lý qua dropdown)
  Widget _buildBottomActions(
      BuildContext context, AddEditTourController controller) {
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
        child: Obx(() {
          if (controller.isEditMode.value) {
            // Edit mode: Chỉ 1 nút "Lưu thay đổi"
            return SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: controller.isSaving.value
                    ? null
                    : () => controller.onSaveButtonPressed(),
                icon: controller.isSaving.value
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.save, color: Colors.white),
                label: const Text(
                  'Lưu thay đổi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusXXLarge),
                  ),
                ),
              ),
            );
          } else {
            // Create mode: 2 nút - "Lưu nháp" và "Đăng tour"
            return Row(
              children: [
                // Nút trái: Lưu nháp
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.isSaving.value
                        ? null
                        : () =>
                            controller.onSaveButtonPressed(isPublishing: false),
                    icon: const Icon(Icons.save_outlined,
                        color: AppColors.primaryBlue),
                    label: const Text(
                      'Lưu nháp',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppColors.primaryBlue),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusXXLarge),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Nút phải: Đăng tour
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: controller.isSaving.value
                        ? null
                        : () =>
                            controller.onSaveButtonPressed(isPublishing: true),
                    icon: controller.isSaving.value
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.publish, color: Colors.white),
                    label: const Text(
                      'Đăng tour',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryOrange,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusXXLarge),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        }),
      ),
    );
  }
}

/// Widget validation riêng cho activity item
class _ActivityValidationWidget extends StatelessWidget {
  final dynamic activity; // TourItinerary object
  final int dayIndex;
  final int activityIndex;

  const _ActivityValidationWidget({
    Key? key,
    required this.activity,
    required this.dayIndex,
    required this.activityIndex,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hasDestination = activity.destId?.isNotEmpty ?? false;
    final hasDescription =
        activity.activityDescription?.trim().isNotEmpty ?? false;

    // Kiểm tra destination trước
    if (!hasDestination) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Vui lòng chọn địa điểm.',
          style: TextStyle(
            color: AppColors.iconRed,
            fontSize: 12,
          ),
        ),
      );
    }

    // Kiểm tra duplicate destination trong toàn tour
    final controller = Get.find<AddEditTourController>();
    final duplicate = controller.findDuplicateDestination(
      activity.destId!,
      dayIndex,
      activityIndex,
    );

    if (duplicate != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Địa điểm này đã được chọn ở Ngày ${duplicate['day']}, Hoạt động ${duplicate['activity']}.',
          style: TextStyle(
            color: AppColors.iconRed,
            fontSize: 12,
          ),
        ),
      );
    }

    // Cuối cùng kiểm tra description
    if (!hasDescription) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          'Vui lòng nhập mô tả hoạt động.',
          style: TextStyle(
            color: AppColors.iconRed,
            fontSize: 12,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
