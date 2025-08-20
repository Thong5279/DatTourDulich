//file: lib/data/models/province_model.dart
import 'package:flutter/foundation.dart';

@immutable
class Province {
  final String provinceId; // VD: PROV_HCM
  final String provinceName;

  /// URL ảnh đại diện của tỉnh thành (có thể null)
  final String? provinceImageUrl;

  const Province({
    required this.provinceId,
    required this.provinceName,
    this.provinceImageUrl,
  });

  /// Tạo một Province rỗng (dùng cho khởi tạo mặc định)
  factory Province.empty() => const Province(
        provinceId: '',
        provinceName: '',
        provinceImageUrl: null,
      );

  /// Tạo đối tượng từ Map (Firebase)
  factory Province.fromMap(Map<String, dynamic> map, String documentId) {
    return Province(
      provinceId: documentId, // Lưu documentId vào provinceId
      provinceName: map['province_name'] ?? '',
      provinceImageUrl: map['province_image_url'],
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase)
  Map<String, dynamic> toMap() {
    return {
      'province_name': provinceName,
      'province_image_url': provinceImageUrl,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Province copyWith({
    String? provinceId,
    String? provinceName,
    String? provinceImageUrl,
  }) {
    return Province(
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      provinceImageUrl: provinceImageUrl ?? this.provinceImageUrl,
    );
  }

  @override
  String toString() =>
      'Province(provinceId: $provinceId, provinceName: $provinceName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Province && other.provinceId == provinceId);

  @override
  int get hashCode => provinceId.hashCode;
}

/*
Giải thích về hashCode:
----------------------
- Dòng code: int get hashCode => provinceId.hashCode;
- Đây là override thuộc tính hashCode của class Province.
- hashCode là một số nguyên đại diện duy nhất cho một object, dùng để so sánh nhanh hoặc lưu trữ object trong Set, Map.
- provinceId.hashCode là mã số nguyên được tính toán từ chuỗi provinceId (Dart tự động sinh ra).
- Khi ghi như vậy, bạn nói với Dart rằng: “Mỗi object Province sẽ có hashCode giống nhau nếu cùng provinceId.”
- Điều này giúp hai object Province có cùng provinceId thì được coi là giống nhau khi lưu trong Set hoặc làm key của Map.
- Đảm bảo tính nhất quán với hàm so sánh == (cũng override theo provinceId).

Ví dụ:
final p1 = Province(provinceId: '01', provinceName: 'Hà Nội');
final p2 = Province(provinceId: '01', provinceName: 'Hà Nội');
print(p1 == p2); // true
print(p1.hashCode == p2.hashCode); // true
final set = {p1, p2};
print(set.length); // 1 (vì hashCode giống nhau, coi là 1 object)
*/
