// file: lib/core/utils/price_ratio_limit_formatter.dart
import 'package:flutter/services.dart';

/// TextInputFormatter để giới hạn input tỷ lệ giá (percentage)
/// 
/// Chặn việc nhập tỷ lệ vượt quá 100% hoặc giới hạn được chỉ định
class PriceRatioLimitFormatter extends TextInputFormatter {
  final int? maxLimit;

  PriceRatioLimitFormatter({
    this.maxLimit = 100,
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

    // Kiểm tra giới hạn tối đa
    if (maxLimit != null && newNumber > maxLimit!) {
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