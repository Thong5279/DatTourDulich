//file: lib/data/models/trip_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/trip_status.dart';

/// Model cho chuyến đi cụ thể (Trip)
/// Sử dụng TripStatus enum để quản lý trạng thái an toàn
@immutable
class Trip {
  final String
      tripId; // TRIP_[MÃ TOUR RÚT GỌN]_[NGÀY KHỞI HÀNH YYYYMMDD] VD: TRIP_DALAT3N2D001_20240815
  final String tourGuideId;
  final String tourId;
  final DateTime tripStartDate;
  final DateTime tripEndDate;
  final int currentCapacity;
  final TripStatus tripStatus; // Sử dụng TripStatus enum

  const Trip({
    required this.tripId,
    required this.tourGuideId,
    required this.tourId,
    required this.tripStartDate,
    required this.tripEndDate,
    required this.currentCapacity,
    required this.tripStatus,
  });

  factory Trip.empty() => Trip(
        tripId: '',
        tourGuideId: '',
        tourId: '',
        tripStartDate: DateTime.now(),
        tripEndDate: DateTime.now(),
        currentCapacity: 0,
        tripStatus: TripStatus.upcoming,
      );

  // Chuyển đổi Timestamp của Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }



  factory Trip.fromMap(Map<String, dynamic> map, String documentId) {
    final start = _toDateTime(map['trip_start_date']);
    final end = _toDateTime(map['trip_end_date']);
    if (start == null || end == null) {
      throw ArgumentError(
          'trip_start_date và trip_end_date là bắt buộc, không được để rỗng!');
    }
    return Trip(
      tripId: documentId, // Lưu documentId vào tripId
      tourGuideId: map['tour_guide_id'] ?? '',
      tourId: map['tour_id'] ?? '',
      tripStartDate: start,
      tripEndDate: end,
      currentCapacity: (map['current_capacity'] ?? 0) is int
          ? map['current_capacity']
          : int.tryParse(map['current_capacity'].toString()) ?? 0,
      tripStatus: TripStatus.fromString(map['trip_status'] as String? ?? 'upcoming'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tour_guide_id': tourGuideId,
      'tour_id': tourId,
      'trip_start_date': tripStartDate,
      'trip_end_date': tripEndDate,
      'current_capacity': currentCapacity,
      'trip_status': tripStatus.value,
    };
  }

  Trip copyWith({
    String? tripId,
    String? tourGuideId,
    String? tourId,
    DateTime? tripStartDate,
    DateTime? tripEndDate,
    int? currentCapacity,
    TripStatus? tripStatus,
  }) {
    return Trip(
      tripId: tripId ?? this.tripId,
      tourGuideId: tourGuideId ?? this.tourGuideId,
      tourId: tourId ?? this.tourId,
      tripStartDate: tripStartDate ?? this.tripStartDate,
      tripEndDate: tripEndDate ?? this.tripEndDate,
      currentCapacity: currentCapacity ?? this.currentCapacity,
      tripStatus: tripStatus ?? this.tripStatus,
    );
  }

  @override
  String toString() =>
      'Trip(tripId: $tripId, tourId: $tourId, tripStatus: $tripStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Trip && other.tripId == tripId);

  @override
  int get hashCode => tripId.hashCode;
}
