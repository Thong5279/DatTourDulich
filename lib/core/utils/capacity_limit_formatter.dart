// file: lib/core/utils/capacity_limit_formatter.dart
import 'package:flutter/services.dart';

/// TextInputFormatter để giới hạn input số capacity
/// 
/// Chặn việc nhập số vượt quá giới hạn cho phép
class CapacityLimitFormatter extends TextInputFormatter {
  final int? maxLimit;
  final int? minLimit;

  CapacityLimitFormatter({
    this.maxLimit,
    this.minLimit,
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

    // Kiểm tra giới hạn tối đa
    if (maxLimit != null && newNumber > maxLimit!) {
      // Không cho phép nhập, giữ nguyên giá trị cũ
      return oldValue;
    }

    // Kiểm tra giới hạn tối thiểu (nếu có)
    if (minLimit != null && newNumber < minLimit!) {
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