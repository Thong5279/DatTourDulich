//file: lib/data/models/destination_model.dart
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/core/utils/validators.dart';
import '../../core/utils/enums/destination_status.dart';

@immutable
class Destination {
  final String
      destId; //DEST_[TÊN VIẾT TẮT ĐỊA DANH Lấy chữ cái đầu tiên]_[SỐ THỨ TỰ]
  final String provinceId;
  final String destName;
  final String destAddress;
  final String? destPhone;
  final bool isFree; //true: miễn phí, false: có phí
  final double? entranceFee;
  final double? gameFee;
  final double? packageFee;
  final String destDescription;
  final DestinationStatus destStatus;
  final DateTime destCreatedAt;
  final DateTime? destUpdatedAt;

  const Destination({
    required this.destId,
    required this.provinceId,
    required this.destName,
    required this.destAddress,
    required this.destPhone,
    required this.isFree,
    this.entranceFee,
    this.gameFee,
    this.packageFee,
    required this.destDescription,
    required this.destStatus,
    required this.destCreatedAt,
    this.destUpdatedAt,
  });

  // Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }



  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Destination.fromMap(Map<String, dynamic> map, String documentId) =>
      Destination(
        destId: documentId,
        provinceId: map['province_id'] ?? '',
        destName: map['dest_name'] ?? '',
        destAddress: map['dest_address'] ?? '',
        destPhone: map['dest_phone'],
        isFree: map['is_free'] == null
            ? false
            : (map['is_free'] == 1 || map['is_free'] == true),
        entranceFee: map['entrance_fee'] != null
            ? ((map['entrance_fee'] is double)
                ? map['entrance_fee']
                : double.tryParse(map['entrance_fee'].toString()))
            : null,
        gameFee: map['game_fee'] != null
            ? ((map['game_fee'] is double)
                ? map['game_fee']
                : double.tryParse(map['game_fee'].toString()))
            : null,
        packageFee: map['package_fee'] != null
            ? ((map['package_fee'] is double)
                ? map['package_fee']
                : double.tryParse(map['package_fee'].toString()))
            : null,
        destDescription: map['dest_description'] ?? '',
        destStatus: DestinationStatus.fromString(map['dest_status'] as String? ?? 'active'),
        destCreatedAt: _toDateTime(map['dest_created_at']) ?? DateTime.now(),
        destUpdatedAt: _toDateTime(map['dest_updated_at']),
      );

  factory Destination.empty() => Destination(
        destId: '',
        provinceId: '',
        destName: '',
        destAddress: '',
        destPhone: null,
        isFree: false, // Mặc định là false
        entranceFee: null,
        gameFee: null,
        packageFee: null,
        destDescription: '',
        destStatus: DestinationStatus.active,
        destCreatedAt: DateTime.now(),
        destUpdatedAt: null,
      );

  Map<String, dynamic> toMap() => {
        'province_id': provinceId,
        'dest_name': destName,
        'dest_address': destAddress,
        'dest_phone': destPhone,
        'is_free': isFree ? 1 : 0,
        'entrance_fee': entranceFee,
        'game_fee': gameFee,
        'package_fee': packageFee,
        'dest_description': destDescription,
        'dest_status': destStatus.value,
        'dest_created_at': destCreatedAt,
        'dest_updated_at': destUpdatedAt,
      };

  bool get isValid {
    if (isFree) return true;
    // Nếu không miễn phí, phải có ít nhất một loại phí khác null và > 0
    return (entranceFee != null && entranceFee! > 0) ||
        (gameFee != null && gameFee! > 0) ||
        (packageFee != null && packageFee! > 0);
  }

  void validate() {
    final feeError = Validators.validateDestinationFee(
      isFree: isFree,
      entranceFee: entranceFee,
      gameFee: gameFee,
      packageFee: packageFee,
    );
    if (feeError != null) {
      throw Exception(feeError);
    }
  }

  /// Tạo bản sao của đối tượng với một số trường được thay đổi
  Destination copyWith({
    String? destId,
    String? provinceId,
    String? destName,
    String? destAddress,
    String? destPhone,
    bool? isFree,
    double? entranceFee,
    double? gameFee,
    double? packageFee,
    String? destDescription,
    DestinationStatus? destStatus,
    DateTime? destCreatedAt,
    DateTime? destUpdatedAt,
  }) {
    return Destination(
      destId: destId ?? this.destId,
      provinceId: provinceId ?? this.provinceId,
      destName: destName ?? this.destName,
      destAddress: destAddress ?? this.destAddress,
      destPhone: destPhone ?? this.destPhone,
      isFree: isFree ?? this.isFree,
      entranceFee: entranceFee ?? this.entranceFee,
      gameFee: gameFee ?? this.gameFee,
      packageFee: packageFee ?? this.packageFee,
      destDescription: destDescription ?? this.destDescription,
      destStatus: destStatus ?? this.destStatus,
      destCreatedAt: destCreatedAt ?? this.destCreatedAt,
      destUpdatedAt: destUpdatedAt ?? this.destUpdatedAt,
    );
  }
}

/*
Giải thích về kiểm tra hợp lệ:
----------------------------
- Getter isValid: Trả về true nếu dữ liệu hợp lệ, false nếu không hợp lệ.
  + Nếu isFree = true thì luôn hợp lệ.
  + Nếu isFree = false thì phải có ít nhất một loại phí (entranceFee, gameFee, packageFee) khác null và > 0.
- Hàm validate(): Nếu dữ liệu không hợp lệ sẽ throw Exception với thông báo chi tiết.

Ví dụ sử dụng:
----------------------------
final destination = Destination(
  destId: 'DEST_ABC_01',
  provinceId: '01',
  destName: 'Địa danh A',
  destAddress: 'Địa chỉ A',
  destPhone: '0123456789',
  isFree: false,
  entranceFee: 0,
  gameFee: 0,
  packageFee: 10000,
  destDescription: 'Mô tả',
  destStatus: 'active',
  destCreatedAt: DateTime.now(),
  destUpdatedAt: DateTime.now(),
);

// Kiểm tra nhanh
if (destination.isValid) {
  print('Dữ liệu hợp lệ!');
} else {
  print('Dữ liệu không hợp lệ!');
}

// Kiểm tra và báo lỗi chi tiết
try {
  destination.validate();
  print('Dữ liệu hợp lệ!');
} catch (e) {
  print('Lỗi: \\${e.toString()}');
}
*/
