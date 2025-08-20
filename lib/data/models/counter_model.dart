//file: lib/data/models/counter_model.dart
import 'package:flutter/foundation.dart';

@immutable
class Counter {
  /// counterName là documentId của Firestore, dùng để phân biệt từng loại bộ đếm.
  /// Ví dụ: 'admin', 'customer', 'tour_guide', 'promotion'.
  /// Khi lấy từ Firestore, counterName sẽ nhận giá trị từ documentId.
  final String counterName; // Lưu documentId của Firestore
  final String prefix; // Ví dụ: 'AD', 'KH', 'HDV', 'PR'
  final int
      paddingLength; // Độ dài của số đếm, ví dụ: paddingLength = 3 thì sẽ có Admin ID là AD001.
  final String formatType; // SIMPLE_INCREMENT hoặc YEARLY_INCREMENT
  final int currentCount; // Ví dụ: 1, 2, 3 (tăng dần)
  final int?
      lastYear; // chỉ dùng cho YEARLY_INCREMENT (năm trước) (ví dụ: 2024)

  const Counter({
    required this.counterName,
    required this.prefix,
    required this.paddingLength,
    required this.formatType,
    required this.currentCount,
    this.lastYear,
  });

  /// Tạo một Counter rỗng (dùng cho khởi tạo mặc định)
  factory Counter.empty() => const Counter(
        counterName: '',
        prefix: '',
        paddingLength: 0,
        formatType: '',
        currentCount: 0,
        lastYear: null,
      );

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Counter.fromMap(Map<String, dynamic> map, String documentId) {
    return Counter(
      counterName: documentId, // Lưu documentId làm counterName
      prefix: map['prefix'] ?? '',
      paddingLength: (map['padding_length'] ?? 0) is int
          ? map['padding_length']
          : int.tryParse(map['padding_length'].toString()) ?? 0,
      formatType: map['format_type'] ?? '',
      currentCount: (map['current_count'] ?? 0) is int
          ? map['current_count']
          : int.tryParse(map['current_count'].toString()) ?? 0,
      lastYear: map['last_year'] != null
          ? ((map['last_year'] is int)
              ? map['last_year']
              : int.tryParse(map['last_year'].toString()))
          : null,
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu counterName)
  Map<String, dynamic> toMap() {
    return {
      'prefix': prefix,
      'padding_length': paddingLength,
      'format_type': formatType,
      'current_count': currentCount,
      if (lastYear != null) 'last_year': lastYear,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Counter copyWith({
    String? counterName,
    String? prefix,
    int? paddingLength,
    String? formatType,
    int? currentCount,
    int? lastYear,
  }) {
    return Counter(
      counterName: counterName ?? this.counterName,
      prefix: prefix ?? this.prefix,
      paddingLength: paddingLength ?? this.paddingLength,
      formatType: formatType ?? this.formatType,
      currentCount: currentCount ?? this.currentCount,
      lastYear: lastYear ?? this.lastYear,
    );
  }

  @override
  String toString() =>
      'Counter(counterName: $counterName, prefix: $prefix, paddingLength: $paddingLength, formatType: $formatType, currentCount: $currentCount, lastYear: $lastYear)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Counter && other.counterName == counterName);

  @override
  int get hashCode => counterName.hashCode;
}
