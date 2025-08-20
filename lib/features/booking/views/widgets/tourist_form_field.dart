import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/validators.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../controllers/booking_controller.dart';

class TouristFormField extends StatelessWidget {
  final TouristController touristController;
  final DateTime tripStartDate;

  const TouristFormField({
    Key? key,
    required this.touristController,
    required this.tripStartDate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Form(
      key: touristController.formKey,
      child: Container(
        margin: EdgeInsets.only(bottom: AppDimensions.paddingMedium),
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
            // Header với index từ touristController
            Obx(() {
              final bookingController = Get.find<BookingController>();
              final index = bookingController.touristControllers
                  .indexOf(touristController);
              final ageCategory = _getAgeCategory();

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hành khách ${index + 1}',
                    style: AppTextStyles.sectionTitle(context).copyWith(
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getAgeCategoryColor(ageCategory),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _getAgeCategoryDisplayName(ageCategory),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }),
            SizedBox(height: AppDimensions.spacingMedium),

            // Họ và tên
            TextFormField(
              controller: touristController.fullNameController,
              decoration: const InputDecoration(
                labelText: 'Họ và tên *',
                prefixIcon: Icon(Icons.person, color: AppColors.textGrey),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập họ tên.';
                }
                return null;
              },
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Ngày sinh và Giới tính
            Row(
              children: [
                // Ngày sinh
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: () => _selectDate(context),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Ngày sinh *',
                        prefixIcon: Icon(Icons.calendar_today,
                            color: AppColors.textGrey),
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 9.8, horizontal: 12),
                      ),
                      child: Obx(() {
                        final selectedDate =
                            touristController.dateOfBirth.value;
                        return Text(
                          selectedDate != null
                              ? DateFormat('dd/MM/yyyy').format(selectedDate)
                              : 'Chọn ngày sinh',
                          style: selectedDate != null
                              ? null
                              : TextStyle(color: Colors.grey[600]),
                        );
                      }),
                    ),
                  ),
                ),
                SizedBox(width: AppDimensions.spacingSmall),

                // Giới tính
                Expanded(
                  flex: 2,
                  child: Obx(() => DropdownButtonFormField<bool>(
                        value: touristController.gender.value,
                        dropdownColor: AppColors.homeBackground,
                        isDense: true,
                        decoration: const InputDecoration(
                          labelText: 'Giới tính',
                          prefixIcon: Icon(Icons.wc, color: AppColors.textGrey),
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: true,
                            child: Text('Nam'),
                          ),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Nữ'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            touristController.gender.value = value;
                          }
                        },
                      )),
                ),
              ],
            ),
            SizedBox(height: AppDimensions.spacingMedium),

            // Số điện thoại
            Obx(() {
              final bookingController = Get.find<BookingController>();
              final index = bookingController.touristControllers
                  .indexOf(touristController);

              return TextFormField(
                controller: touristController.phoneController,
                decoration: InputDecoration(
                  labelText: index == 0 ? 'Số điện thoại *' : 'Số điện thoại',
                  prefixIcon:
                      const Icon(Icons.phone, color: AppColors.textGrey),
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: (value) {
                  // Nếu là hành khách đầu tiên, số điện thoại bắt buộc
                  if (index == 0) {
                    return Validators.validatePhoneWithDetails(value,
                        isRequired: true);
                  } else {
                    // Với các hành khách khác, không bắt buộc nhưng nếu có nhập thì phải đúng định dạng
                    return Validators.validatePhoneWithDetails(value,
                        isRequired: false);
                  }
                },
              );
            }),
            SizedBox(height: AppDimensions.spacingMedium),

            // CCCD (chỉ bắt buộc cho người >= 14 tuổi)
            Obx(() {
              final age = _getAge();
              if (age >= 14) {
                return Column(
                  children: [
                    TextFormField(
                      controller: touristController.nationalIdController,
                      decoration: const InputDecoration(
                        labelText: 'Số CCCD *',
                        prefixIcon:
                            Icon(Icons.credit_card, color: AppColors.textGrey),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(12),
                      ],
                      validator: (value) {
                        // Sử dụng validator chuẩn từ Validators class
                        final validationResult = Validators.validateCCCD(
                          cccd: value,
                          dateOfBirth: touristController.dateOfBirth.value,
                          isRequiredByDefault: age >= 14,
                        );

                        // Nếu đã có lỗi từ validator chuẩn, return lỗi đó
                        if (validationResult != null) {
                          return validationResult;
                        }

                        // Kiểm tra thêm: nếu có nhập nhưng chưa đủ 12 số
                        if (value != null && value.trim().isNotEmpty) {
                          final trimmedValue = value.trim();
                          if (trimmedValue.length < 12) {
                            return 'Số CCCD phải đủ 12 chữ số (hiện tại: ${trimmedValue.length}/12).';
                          }
                        }

                        return null; // Hợp lệ
                      },
                    ),
                    SizedBox(height: AppDimensions.spacingMedium),
                  ],
                );
              }
              return const SizedBox.shrink();
            }),

            // Validator theo thứ tự ưu tiên: họ tên -> ngày sinh -> CCCD (nếu >= 14 tuổi)
            // Sử dụng StatefulWidget để lắng nghe thay đổi của TextEditingController
            _ValidationWidget(
              touristController: touristController,
              tripStartDate: tripStartDate,
            ),
          ],
        ),
      ),
    );
  }

  /// Chọn ngày sinh
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: touristController.dateOfBirth.value ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      locale: const Locale('vi', 'VN'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  surface: AppColors.homeBackground,
                  onSurface: Colors.black87,
                ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: AppColors.homeBackground,
              surfaceTintColor: AppColors.homeBackground,
            ),
            cardTheme: CardTheme(
              color: AppColors.homeBackground,
            ),
            dialogTheme: DialogTheme(
              backgroundColor: AppColors.homeBackground,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != touristController.dateOfBirth.value) {
      touristController.dateOfBirth.value = picked;
    }
  }

  /// Tính toán age category dựa trên ngày sinh
  String _getAgeCategory() {
    final selectedDate = touristController.dateOfBirth.value;
    if (selectedDate == null) return 'adult';

    final age = tripStartDate.year - selectedDate.year;
    final monthDiff = tripStartDate.month - selectedDate.month;
    final dayDiff = tripStartDate.day - selectedDate.day;

    int finalAge = age;
    if (monthDiff < 0 || (monthDiff == 0 && dayDiff < 0)) {
      finalAge--;
    }

    if (finalAge < 5) {
      return 'baby';
    } else if (finalAge < 12) {
      return 'child';
    } else {
      return 'adult';
    }
  }

  /// Lấy màu cho age category
  Color _getAgeCategoryColor(String ageCategory) {
    switch (ageCategory) {
      case 'adult':
        return AppColors.success;
      case 'child':
        return Colors.blueAccent;
      case 'baby':
        return Colors.pink;
      default:
        return AppColors.primaryOrange;
    }
  }

  /// Lấy tên hiển thị cho age category
  String _getAgeCategoryDisplayName(String ageCategory) {
    switch (ageCategory) {
      case 'adult':
        return 'Người lớn';
      case 'child':
        return 'Trẻ em';
      case 'baby':
        return 'Em bé';
      default:
        return 'Người lớn';
    }
  }

  /// Tính tuổi từ ngày sinh
  int _getAge() {
    final selectedDate = touristController.dateOfBirth.value;
    if (selectedDate == null) return 0;

    final now = tripStartDate;
    int age = now.year - selectedDate.year;
    if (now.month < selectedDate.month ||
        (now.month == selectedDate.month && now.day < selectedDate.day)) {
      age--;
    }
    return age;
  }
}

/// Widget validation riêng để xử lý thay đổi của TextEditingController
class _ValidationWidget extends StatefulWidget {
  final TouristController touristController;
  final DateTime tripStartDate;

  const _ValidationWidget({
    Key? key,
    required this.touristController,
    required this.tripStartDate,
  }) : super(key: key);

  @override
  State<_ValidationWidget> createState() => _ValidationWidgetState();
}

class _ValidationWidgetState extends State<_ValidationWidget> {
  String _fullName = '';
  String _phone = '';
  String _nationalId = '';

  @override
  void initState() {
    super.initState();
    _fullName = widget.touristController.fullNameController.text.trim();
    _phone = widget.touristController.phoneController.text.trim();
    _nationalId = widget.touristController.nationalIdController.text.trim();

    // Lắng nghe thay đổi của controllers
    widget.touristController.fullNameController.addListener(_onFullNameChanged);
    widget.touristController.phoneController.addListener(_onPhoneChanged);
    widget.touristController.nationalIdController
        .addListener(_onNationalIdChanged);
  }

  @override
  void dispose() {
    widget.touristController.fullNameController
        .removeListener(_onFullNameChanged);
    widget.touristController.phoneController.removeListener(_onPhoneChanged);
    widget.touristController.nationalIdController
        .removeListener(_onNationalIdChanged);
    super.dispose();
  }

  void _onFullNameChanged() {
    setState(() {
      _fullName = widget.touristController.fullNameController.text.trim();
    });
  }

  void _onPhoneChanged() {
    setState(() {
      _phone = widget.touristController.phoneController.text.trim();
    });
  }

  void _onNationalIdChanged() {
    setState(() {
      _nationalId = widget.touristController.nationalIdController.text.trim();
    });
  }

  int _getAge() {
    final selectedDate = widget.touristController.dateOfBirth.value;
    if (selectedDate == null) return 0;

    final now = widget.tripStartDate;
    int age = now.year - selectedDate.year;
    if (now.month < selectedDate.month ||
        (now.month == selectedDate.month && now.day < selectedDate.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final dateOfBirth = widget.touristController.dateOfBirth.value;
      final age = _getAge();

      // Xác định xem đây có phải hành khách đầu tiên không
      final bookingController = Get.find<BookingController>();
      final isFirstPassenger =
          bookingController.touristControllers.isNotEmpty &&
              bookingController.touristControllers.first ==
                  widget.touristController;

      // Kiểm tra họ tên trước
      if (_fullName.isEmpty) {
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Vui lòng nhập họ tên.',
            style: TextStyle(
              color: AppColors.iconRed,
              fontSize: 12,
            ),
          ),
        );
      }

      // Sau đó kiểm tra ngày sinh
      if (dateOfBirth == null) {
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Vui lòng chọn ngày sinh.',
            style: TextStyle(
              color: AppColors.iconRed,
              fontSize: 12,
            ),
          ),
        );
      }

      // Kiểm tra số điện thoại cho Hành khách 1
      if (isFirstPassenger && _phone.isEmpty) {
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Vui lòng nhập số điện thoại.',
            style: TextStyle(
              color: AppColors.iconRed,
              fontSize: 12,
            ),
          ),
        );
      }

      // Kiểm tra định dạng số điện thoại nếu có nhập (cho tất cả hành khách)
      if (_phone.isNotEmpty) {
        final phoneValidationResult =
            Validators.validatePhoneWithDetails(_phone, isRequired: false);
        if (phoneValidationResult != null) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              phoneValidationResult,
              style: TextStyle(
                color: AppColors.iconRed,
                fontSize: 12,
              ),
            ),
          );
        }
      }

      // Cuối cùng kiểm tra CCCD cho người >= 14 tuổi
      if (age >= 14 && _nationalId.isEmpty) {
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Vui lòng nhập số CCCD.',
            style: TextStyle(
              color: AppColors.iconRed,
              fontSize: 12,
            ),
          ),
        );
      }

      // Kiểm tra định dạng CCCD nếu có nhập
      if (_nationalId.isNotEmpty) {
        final cccdValidationResult = Validators.validateCCCD(
          cccd: _nationalId,
          dateOfBirth: dateOfBirth,
          isRequiredByDefault:
              false, // Không bắt buộc vì chỉ kiểm tra định dạng
        );
        if (cccdValidationResult != null) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _nationalId.length < 12
                  ? 'Số CCCD phải đủ 12 chữ số (hiện tại: ${_nationalId.length}/12).'
                  : cccdValidationResult,
              style: TextStyle(
                color: AppColors.iconRed,
                fontSize: 12,
              ),
            ),
          );
        }
      }

      return const SizedBox.shrink();
    });
  }
}
