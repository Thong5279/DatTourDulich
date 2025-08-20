//file: lib/data/models/tour_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/tour_status.dart';

@immutable
class Tour {
  /// ID theo quy tắc: [YY]_TOUR_[tour_area_code]_[SỐ NGÀY]N[SỐ ĐÊM]D_[STT]
  /// VD: 24_TOUR_DALAT_3N2D_001
  final String tourId;
  final String departureProvinceId;
  final String arrivalProvinceId;
  final String tourName;
  final String tourAreaCode;
  final int numberOfDays;
  final int numberOfNights;
  final double tourRatingAvg;
  final int ratingCount;
  final int bookingCount;
  final double tourPrice;
  final double childPriceRatio;
  final double babyPriceRatio;

  /// Sức chứa tối đa của tour (số lượng khách tối đa có thể nhận)
  final int maxCapacity;

  /// Sức chứa tối thiểu của tour (số lượng khách tối thiểu cần có để tour khởi hành)
  /// Logic: Admin nhập maxCapacity, hệ thống gợi ý minCapacity dựa trên tỷ lệ 65%,
  /// nhưng Admin có thể điều chỉnh. Cần đảm bảo minCapacity <= maxCapacity
  final int minCapacity;
  final String tourDescription;
  final String transportation;
  final TourStatus tourStatus;
  final bool isFeatured;
  final DateTime tourCreatedAt; // Bắt buộc, không nullable
  final DateTime? tourUpdatedAt;
  
  /// URL ảnh đại diện của tour (chỉ dùng trong ứng dụng, không lưu vào Firestore)
  final String? defaultImageUrl;

  const Tour({
    required this.tourId,
    required this.departureProvinceId,
    required this.arrivalProvinceId,
    required this.tourName,
    required this.tourAreaCode,
    required this.numberOfDays,
    required this.numberOfNights,
    required this.tourRatingAvg,
    required this.ratingCount,
    required this.bookingCount,
    required this.tourPrice,
    required this.childPriceRatio,
    required this.babyPriceRatio,
    required this.maxCapacity,
    required this.minCapacity,
    required this.tourDescription,
    required this.transportation,
    required this.tourStatus,
    required this.isFeatured,
    required this.tourCreatedAt,
    this.tourUpdatedAt,
    this.defaultImageUrl,
  });

  factory Tour.empty() => Tour(
        tourId: '',
        departureProvinceId: '',
        arrivalProvinceId: '',
        tourName: '',
        tourAreaCode: '',
        numberOfDays: 1,
        numberOfNights: 0,
        tourRatingAvg: 0.0,
        ratingCount: 0,
        bookingCount: 0,
        tourPrice: 0.0,
        childPriceRatio: 0.0,
        babyPriceRatio: 0.0,
        maxCapacity: 0,
        minCapacity: 0,
        tourDescription: '',
        transportation: '',
        tourStatus: TourStatus.draft,
        isFeatured: false,
        tourCreatedAt: DateTime.now(),
        tourUpdatedAt: null,
        defaultImageUrl: null,
      );

  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }



  factory Tour.fromMap(Map<String, dynamic> map, String documentId) {
    final createdAt = _toDateTime(map['tour_created_at']);
    if (createdAt == null) {
      throw ArgumentError('tour_created_at là bắt buộc, không được để rỗng!');
    }
    return Tour(
      tourId: documentId, // Lưu documentId vào tourId
      departureProvinceId: map['departure_province_id'] ?? '',
      arrivalProvinceId: map['arrival_province_id'] ?? '',
      tourName: map['tour_name'] ?? '',
      tourAreaCode: map['tour_area_code'] ?? '',
      numberOfDays: (map['number_of_days'] ?? 1) is int
          ? map['number_of_days']
          : int.tryParse(map['number_of_days'].toString()) ?? 1,
      numberOfNights: (map['number_of_nights'] ?? 0) is int
          ? map['number_of_nights']
          : int.tryParse(map['number_of_nights'].toString()) ?? 0,
      tourRatingAvg: (map['tour_rating_avg'] ?? 0.0) is double
          ? map['tour_rating_avg']
          : double.tryParse(map['tour_rating_avg'].toString()) ?? 0.0,
      ratingCount: (map['rating_count'] ?? 0) is int
          ? map['rating_count']
          : int.tryParse(map['rating_count'].toString()) ?? 0,
      bookingCount: (map['booking_count'] ?? 0) is int
          ? map['booking_count']
          : int.tryParse(map['booking_count'].toString()) ?? 0,
      tourPrice: (map['tour_price'] ?? 0.0) is double
          ? map['tour_price']
          : double.tryParse(map['tour_price'].toString()) ?? 0.0,
      childPriceRatio: (map['child_price_ratio'] ?? 0.0) is double
          ? map['child_price_ratio']
          : double.tryParse(map['child_price_ratio'].toString()) ?? 0.0,
      babyPriceRatio: (map['baby_price_ratio'] ?? 0.0) is double
          ? map['baby_price_ratio']
          : double.tryParse(map['baby_price_ratio'].toString()) ?? 0.0,
      maxCapacity: (map['max_capacity'] ?? 0) is int
          ? map['max_capacity']
          : int.tryParse(map['max_capacity'].toString()) ?? 0,
      minCapacity: (map['min_capacity'] ?? 0) is int
          ? map['min_capacity']
          : int.tryParse(map['min_capacity'].toString()) ?? 0,
      tourDescription: map['tour_description'] ?? '',
      transportation: map['transportation'] ?? '',
      tourStatus: TourStatus.fromString(map['tour_status'] as String? ?? 'draft'),
      isFeatured: map['is_featured'] == 1 || map['is_featured'] == true,
      tourCreatedAt: createdAt,
      tourUpdatedAt: _toDateTime(map['tour_updated_at']),
      defaultImageUrl: null, // Không lưu trong Firestore
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'departure_province_id': departureProvinceId,
      'arrival_province_id': arrivalProvinceId,
      'tour_name': tourName,
      'tour_area_code': tourAreaCode,
      'number_of_days': numberOfDays,
      'number_of_nights': numberOfNights,
      'tour_rating_avg': tourRatingAvg,
      'rating_count': ratingCount,
      'booking_count': bookingCount,
      'tour_price': tourPrice,
      'child_price_ratio': childPriceRatio,
      'baby_price_ratio': babyPriceRatio,
      'max_capacity': maxCapacity,
      'min_capacity': minCapacity,
      'tour_description': tourDescription,
      'transportation': transportation,
      'tour_status': tourStatus.value,
      'is_featured': isFeatured,
      'tour_created_at': tourCreatedAt,
      'tour_updated_at': tourUpdatedAt,
    };
  }

  Tour copyWith({
    String? tourId,
    String? departureProvinceId,
    String? arrivalProvinceId,
    String? tourName,
    String? tourAreaCode,
    int? numberOfDays,
    int? numberOfNights,
    double? tourRatingAvg,
    int? ratingCount,
    int? bookingCount,
    double? tourPrice,
    double? childPriceRatio,
    double? babyPriceRatio,
    int? maxCapacity,
    int? minCapacity,
    String? tourDescription,
    String? transportation,
    TourStatus? tourStatus,
    bool? isFeatured,
    DateTime? tourCreatedAt,
    DateTime? tourUpdatedAt,
    String? defaultImageUrl,
  }) {
    return Tour(
      tourId: tourId ?? this.tourId,
      departureProvinceId: departureProvinceId ?? this.departureProvinceId,
      arrivalProvinceId: arrivalProvinceId ?? this.arrivalProvinceId,
      tourName: tourName ?? this.tourName,
      tourAreaCode: tourAreaCode ?? this.tourAreaCode,
      numberOfDays: numberOfDays ?? this.numberOfDays,
      numberOfNights: numberOfNights ?? this.numberOfNights,
      tourRatingAvg: tourRatingAvg ?? this.tourRatingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
      bookingCount: bookingCount ?? this.bookingCount,
      tourPrice: tourPrice ?? this.tourPrice,
      childPriceRatio: childPriceRatio ?? this.childPriceRatio,
      babyPriceRatio: babyPriceRatio ?? this.babyPriceRatio,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      minCapacity: minCapacity ?? this.minCapacity,
      tourDescription: tourDescription ?? this.tourDescription,
      transportation: transportation ?? this.transportation,
      tourStatus: tourStatus ?? this.tourStatus,
      isFeatured: isFeatured ?? this.isFeatured,
      tourCreatedAt: tourCreatedAt ?? this.tourCreatedAt,
      tourUpdatedAt: tourUpdatedAt ?? this.tourUpdatedAt,
      defaultImageUrl: defaultImageUrl ?? this.defaultImageUrl,
    );
  }

  @override
  String toString() => 'Tour(tourId: $tourId, tourName: $tourName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Tour && other.tourId == tourId);

  @override
  int get hashCode => tourId.hashCode;
}
