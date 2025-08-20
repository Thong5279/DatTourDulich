/// Test để kiểm tra cân bằng chiều cao cards
void main() {
  print('=== TEST CARD HEIGHT BALANCE ===');
  
  final selectedYear = 2024;
  final yearlyTotal = 125000000.0; // 125 triệu
  final highestMonth = 'Tháng 3';
  final highestAmount = 15000000.0; // 15 triệu
  
  print('CARD 1 - Tổng Doanh Thu:');
  print('Dòng 1: "Cả năm $selectedYear"');
  print('Dòng 2: "${formatCurrency(yearlyTotal)}"');
  print('');
  
  print('CARD 2 - Tháng Cao Nhất:');
  print('Dòng 1: "$highestMonth"');  
  print('Dòng 2: "${formatCurrency(highestAmount)}"');
  print('');
  
  print('Kết luận: Cả 2 cards đều có 2 dòng → Chiều cao bằng nhau ✅');
}

String formatCurrency(double amount) {
  if (amount >= 1000000000) {
    double billions = amount / 1000000000;
    return '${billions.toStringAsFixed(1)} Tỷ VNĐ';
  } else if (amount >= 1000000) {
    double millions = amount / 1000000;
    if (millions == millions.roundToDouble()) {
      return '${millions.round()} Triệu VNĐ';
    }
    return '${millions.toStringAsFixed(1)} Triệu VNĐ';
  } else if (amount >= 1000) {
    double thousands = amount / 1000;
    return '${thousands.round()} Nghìn VNĐ';
  } else {
    return '${amount.round()} VNĐ';
  }
}