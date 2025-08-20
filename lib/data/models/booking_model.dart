//file: lib/data/models/booking_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/payment_method.dart';
import '../../core/utils/enums/booking_status.dart';
import '../../core/utils/enums/payment_status.dart';

@immutable
class Booking {
  final String
      bookingId; //[YYMMDD]-[HHMMSS]-[SUFFIX NGẪU NHIÊN] VD: 240722-153045-X4B9
  final String tripId;
  final String cusId;
  final String? usedPromotionId; // ID của promotion đã sử dụng (có thể null)
  final DateTime tripStartDate; // DENORMALIZATION: Ngày khởi hành chuyến đi 
  final DateTime tripEndDate; // DENORMALIZATION: Ngày kết thúc chuyến đi
  final int numberOfAdults;
  final int numberOfChildren;
  final int numberOfBabies;
  final double adultPrice;
  final double childPrice;
  final double babyPrice;
  final double totalAmount;
  final double discountAmount;
  final double finalTotalAmount;
  final BookingStatus bookingStatus; // Xem chú thích trạng thái bên dưới
  final PaymentStatus paymentStatus; // Xem chú thích trạng thái bên dưới
  final PaymentMethod paymentMethod;
  final bool isConfirmedByCus; // Mặc định là false
  final DateTime bookingCreatedAt; // Bắt buộc, không nullable
  final DateTime? bookingUpdatedAt;
  final double? refundAmount; // Số tiền hoàn lại (nếu có)

  const Booking({
    required this.bookingId,
    required this.tripId,
    required this.cusId,
    this.usedPromotionId,
    required this.tripStartDate,
    required this.tripEndDate,
    required this.numberOfAdults,
    required this.numberOfChildren,
    required this.numberOfBabies,
    required this.adultPrice,
    required this.childPrice,
    required this.babyPrice,
    required this.totalAmount,
    required this.discountAmount,
    required this.finalTotalAmount,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.isConfirmedByCus,
    required this.bookingCreatedAt,
    this.bookingUpdatedAt,
    this.refundAmount,
  });

  /// Tạo một Booking rỗng (dùng cho khởi tạo mặc định)
  factory Booking.empty() => Booking(
        bookingId: '',
        tripId: '',
        cusId: '',
        usedPromotionId: null,
        tripStartDate: DateTime.now(),
        tripEndDate: DateTime.now(),
        numberOfAdults: 0,
        numberOfChildren: 0,
        numberOfBabies: 0,
        adultPrice: 0.0,
        childPrice: 0.0,
        babyPrice: 0.0,
        totalAmount: 0.0,
        discountAmount: 0.0,
        finalTotalAmount: 0.0,
        bookingStatus: BookingStatus.pending_payment,
        paymentStatus: PaymentStatus.pending_deposit,
        paymentMethod: PaymentMethod.bankTransfer,
        isConfirmedByCus: false,
        bookingCreatedAt: DateTime.now(),
        bookingUpdatedAt: null,
        refundAmount: null,
      );

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory Booking.fromMap(Map<String, dynamic> map, String documentId) {
    return Booking(
      bookingId: documentId,
      tripId: map['trip_id'] ?? '',
      cusId: map['cus_id'] ?? '',
      usedPromotionId: map['used_promotion_id'],
      tripStartDate: _toDateTime(map['trip_start_date']) ?? DateTime.now(),
      tripEndDate: _toDateTime(map['trip_end_date']) ?? DateTime.now(),
      numberOfAdults: (map['number_of_adults'] ?? 0) is int
          ? map['number_of_adults']
          : int.tryParse(map['number_of_adults'].toString()) ?? 0,
      numberOfChildren: (map['number_of_children'] ?? 0) is int
          ? map['number_of_children']
          : int.tryParse(map['number_of_children'].toString()) ?? 0,
      numberOfBabies: (map['number_of_babies'] ?? 0) is int
          ? map['number_of_babies']
          : int.tryParse(map['number_of_babies'].toString()) ?? 0,
      adultPrice: (map['adult_price'] is int)
          ? (map['adult_price'] as int).toDouble()
          : (map['adult_price'] ?? 0.0).toDouble(),
      childPrice: (map['child_price'] is int)
          ? (map['child_price'] as int).toDouble()
          : (map['child_price'] ?? 0.0).toDouble(),
      babyPrice: (map['baby_price'] is int)
          ? (map['baby_price'] as int).toDouble()
          : (map['baby_price'] ?? 0.0).toDouble(),
      totalAmount: (map['total_amount'] is int)
          ? (map['total_amount'] as int).toDouble()
          : (map['total_amount'] ?? 0.0).toDouble(),
      discountAmount: (map['discount_amount'] is int)
          ? (map['discount_amount'] as int).toDouble()
          : (map['discount_amount'] ?? 0.0).toDouble(),
      finalTotalAmount: (map['final_total_amount'] is int)
          ? (map['final_total_amount'] as int).toDouble()
          : (map['final_total_amount'] ?? 0.0).toDouble(),
      bookingStatus: BookingStatus.fromString(map['booking_status'] as String? ?? 'pending_payment'),
      paymentStatus: PaymentStatus.fromString(map['payment_status'] as String? ?? 'pending_deposit'),
      paymentMethod: PaymentMethod.fromString(map['payment_method'] as String? ?? 'bank_transfer'),
      isConfirmedByCus: map['is_confirmed_by_cus'] ?? false,
      bookingCreatedAt:
          _toDateTime(map['booking_created_at']) ?? DateTime.now(),
      bookingUpdatedAt: _toDateTime(map['booking_updated_at']),
      refundAmount: (map['refund_amount'] is int)
          ? (map['refund_amount'] as int).toDouble()
          : map['refund_amount']?.toDouble(),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu bookingId)
  Map<String, dynamic> toMap() {
    return {
      'trip_id': tripId,
      'cus_id': cusId,
      'used_promotion_id': usedPromotionId,
      'trip_start_date': tripStartDate,
      'trip_end_date': tripEndDate,
      'number_of_adults': numberOfAdults,
      'number_of_children': numberOfChildren,
      'number_of_babies': numberOfBabies,
      'adult_price': adultPrice,
      'child_price': childPrice,
      'baby_price': babyPrice,
      'total_amount': totalAmount,
      'discount_amount': discountAmount,
      'final_total_amount': finalTotalAmount,
      'booking_status': bookingStatus.value,
      'payment_status': paymentStatus.value,
      'payment_method': paymentMethod.value,
      'is_confirmed_by_cus': isConfirmedByCus,
      'booking_created_at': bookingCreatedAt,
      'booking_updated_at': bookingUpdatedAt,
      'refund_amount': refundAmount,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Booking copyWith({
    String? bookingId,
    String? tripId,
    String? cusId,
    String? usedPromotionId,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
    int? numberOfAdults,
    int? numberOfChildren,
    int? numberOfBabies,
    double? adultPrice,
    double? childPrice,
    double? babyPrice,
    double? totalAmount,
    double? discountAmount,
    double? finalTotalAmount,
    BookingStatus? bookingStatus,
    PaymentStatus? paymentStatus,
    PaymentMethod? paymentMethod,
    bool? isConfirmedByCus,
    DateTime? bookingCreatedAt,
    DateTime? bookingUpdatedAt,
    double? refundAmount,
  }) {
    return Booking(
      bookingId: bookingId ?? this.bookingId,
      tripId: tripId ?? this.tripId,
      cusId: cusId ?? this.cusId,
      usedPromotionId: usedPromotionId ?? this.usedPromotionId,
      tripStartDate: tripStartDate ?? this.tripStartDate,
      tripEndDate: tripEndDate ?? this.tripEndDate,
      numberOfAdults: numberOfAdults ?? this.numberOfAdults,
      numberOfChildren: numberOfChildren ?? this.numberOfChildren,
      numberOfBabies: numberOfBabies ?? this.numberOfBabies,
      adultPrice: adultPrice ?? this.adultPrice,
      childPrice: childPrice ?? this.childPrice,
      babyPrice: babyPrice ?? this.babyPrice,
      totalAmount: totalAmount ?? this.totalAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      finalTotalAmount: finalTotalAmount ?? this.finalTotalAmount,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isConfirmedByCus: isConfirmedByCus ?? this.isConfirmedByCus,
      bookingCreatedAt: bookingCreatedAt ?? this.bookingCreatedAt,
      bookingUpdatedAt: bookingUpdatedAt ?? this.bookingUpdatedAt,
      refundAmount: refundAmount ?? this.refundAmount,
    );
  }

  @override
  String toString() =>
      'Booking(bookingId: $bookingId, tripId: $tripId, cusId: $cusId, bookingStatus: $bookingStatus, paymentStatus: $paymentStatus, paymentMethod: $paymentMethod)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Booking && other.bookingId == bookingId);

  @override
  int get hashCode => bookingId.hashCode;
}

/*
Chú thích bookingStatus (BookingStatus enum):
- pending_payment: Chờ thanh toán (màu cam)
- confirmed: Xác nhận đã đặt cọc (màu xanh lá)
- completed: Đã hoàn thành (màu xanh dương)
- canceled: Đã hủy (màu đỏ)

Chú thích paymentStatus (PaymentStatus enum):
- pending_deposit: Chờ đặt cọc (màu cam)
- deposit_paid: Đã đặt cọc (màu xanh lá)
*/
