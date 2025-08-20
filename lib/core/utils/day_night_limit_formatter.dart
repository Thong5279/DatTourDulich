// file: lib/core/utils/day_night_limit_formatter.dart
import 'package:flutter/services.dart';

/// TextInputFormatter để giới hạn số đêm không vượt quá số ngày
/// 
/// Chặn việc nhập số đêm lớn hơn số ngày
class DayNightLimitFormatter extends TextInputFormatter {
  final int? maxDays;

  DayNightLimitFormatter({
    this.maxDays,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Nếu đang xóa hoặc input rỗng, cho phép
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Chỉ cho phép số
    final newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (newText.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final newNumber = int.tryParse(newText);
    if (newNumber == null) {
      return oldValue;
    }

    // Không cho phép âm
    if (newNumber < 0) {
      return oldValue;
    }

    // Kiểm tra giới hạn theo số ngày
    if (maxDays != null && newNumber > maxDays!) {
      // Không cho phép nhập, giữ nguyên giá trị cũ
      return oldValue;
    }

    // Cho phép nhập
    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}