// file: lib/core/utils/thousand_separator_formatter.dart
import 'package:flutter/services.dart';

/// TextInputFormatter tùy chỉnh để tự động thêm dấu phân cách nghìn (dấu chấm)
/// 
/// Ví dụ: 1000000 -> 1.000.000
class ThousandSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Chỉ cho phép số
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Loại bỏ tất cả ký tự không phải số
    String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    // Nếu không có số nào, trả về giá trị rỗng
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Định dạng số với dấu phân cách nghìn
    String formatted = _addThousandSeparators(digits);

    // Tính toán vị trí cursor mới
    int newCursorPosition = _calculateCursorPosition(
      oldValue.text,
      newValue.text,
      formatted,
      newValue.selection.baseOffset,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursorPosition),
    );
  }

  /// Thêm dấu phân cách nghìn vào chuỗi số
  String _addThousandSeparators(String digits) {
    if (digits.length <= 3) {
      return digits;
    }

    // Tách từ phải sang trái, mỗi 3 số một nhóm
    List<String> groups = [];
    for (int i = digits.length; i > 0; i -= 3) {
      int start = i - 3 < 0 ? 0 : i - 3;
      groups.insert(0, digits.substring(start, i));
    }

    return groups.join('.');
  }

  /// Tính toán vị trí cursor sau khi format
  int _calculateCursorPosition(
    String oldText,
    String newText,
    String formattedText,
    int currentCursor,
  ) {
    // Nếu người dùng đang nhập ở cuối, đặt cursor ở cuối
    if (currentCursor >= newText.length) {
      return formattedText.length;
    }

    // Đếm số ký tự số trước vị trí cursor
    String textBeforeCursor = newText.substring(0, currentCursor);
    int digitCount = textBeforeCursor.replaceAll(RegExp(r'[^0-9]'), '').length;

    // Tìm vị trí trong formatted text tương ứng với số ký tự số đó
    int position = 0;
    int digitsFound = 0;

    for (int i = 0; i < formattedText.length; i++) {
      if (RegExp(r'[0-9]').hasMatch(formattedText[i])) {
        digitsFound++;
        if (digitsFound >= digitCount) {
          position = i + 1;
          break;
        }
      }
    }

    // Đảm bảo cursor không vượt quá độ dài text
    return position > formattedText.length ? formattedText.length : position;
  }
}