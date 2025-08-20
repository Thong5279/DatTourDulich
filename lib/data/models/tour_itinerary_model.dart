//file: lib/data/models/tour_itinerary_model.dart
import 'package:flutter/foundation.dart';

@immutable
class TourItinerary {
  /// ID theo quy tắc: [TOUR_ID]_[DAY_NUMBER]_[VISIT_ORDER]
  /// VD: 24_TOUR_DALAT_3N2D_001_DAY2_1
  final String tourItineraryId;
  final String destId;
  final String tourId;
  final int dateNumber;
  final int visitOrder;
  final String activityDescription;

  const TourItinerary({
    required this.tourItineraryId,
    required this.destId,
    required this.tourId,
    required this.dateNumber,
    required this.visitOrder,
    required this.activityDescription,
  });

  factory TourItinerary.empty() => const TourItinerary(
        tourItineraryId: '',
        destId: '',
        tourId: '',
        dateNumber: 1,
        visitOrder: 1,
        activityDescription: '',
      );

  /// Tạo đối tượng từ Map (Firebase) + documentId
  factory TourItinerary.fromMap(Map<String, dynamic> map, String documentId) {
    return TourItinerary(
      tourItineraryId: documentId,
      destId: map['dest_id'] ?? '',
      tourId: map['tour_id'] ?? '',
      dateNumber: (map['date_number'] ?? 1) is int
          ? map['date_number']
          : int.tryParse(map['date_number'].toString()) ?? 1,
      visitOrder: (map['visit_order'] ?? 1) is int
          ? map['visit_order']
          : int.tryParse(map['visit_order'].toString()) ?? 1,
      activityDescription: map['activity_description'] ?? '',
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase, không lưu tourItineraryId)
  Map<String, dynamic> toMap() {
    return {
      'dest_id': destId,
      'tour_id': tourId,
      'date_number': dateNumber,
      'visit_order': visitOrder,
      'activity_description': activityDescription,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  TourItinerary copyWith({
    String? tourItineraryId,
    String? destId,
    String? tourId,
    int? dateNumber,
    int? visitOrder,
    String? activityDescription,
  }) {
    return TourItinerary(
      tourItineraryId: tourItineraryId ?? this.tourItineraryId,
      destId: destId ?? this.destId,
      tourId: tourId ?? this.tourId,
      dateNumber: dateNumber ?? this.dateNumber,
      visitOrder: visitOrder ?? this.visitOrder,
      activityDescription: activityDescription ?? this.activityDescription,
    );
  }

  @override
  String toString() =>
      'TourItinerary(tourItineraryId: $tourItineraryId, destId: $destId, tourId: $tourId, dateNumber: $dateNumber, visitOrder: $visitOrder)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TourItinerary && other.tourItineraryId == tourItineraryId);

  @override
  int get hashCode => tourItineraryId.hashCode;
}
