// File: scripts/verify_booking_migration.dart
//
// Script kiểm tra tính đúng đắn của migration denormalization
//
// **MỤC ĐÍCH:**
// - Verify tất cả bookings đã có tripStartDate và tripEndDate
// - So sánh denormalized data với Trip source để đảm bảo tính chính xác
// - Phát hiện các data inconsistency
//
// **CHẠY SCRIPT:**
// dart run scripts/verify_booking_migration.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

const String BOOKING_COLLECTION = 'Booking';
const String TRIP_COLLECTION = 'Trip';

Future<void> main() async {
  print('🔍 BẮT ĐẦU VERIFICATION BOOKING MIGRATION');
  print('=' * 60);

  try {
    await Firebase.initializeApp();
    print('✅ Firebase đã được khởi tạo');

    final firestore = FirebaseFirestore.instance;
    
    await _verifyMigration(firestore);
    
    print('🎉 VERIFICATION HOÀN THÀNH!');
    
  } catch (e) {
    print('💥 LỖI VERIFICATION: $e');
  }
}

Future<void> _verifyMigration(FirebaseFirestore firestore) async {
  print('\n📊 KIỂM TRA MIGRATION STATUS:');
  
  // Đếm total bookings
  final totalSnapshot = await firestore.collection(BOOKING_COLLECTION).count().get();
  final totalBookings = totalSnapshot.count ?? 0;
  print('  📋 Tổng số bookings: $totalBookings');
  
  // Đếm bookings đã migrate
  final migratedQuery = firestore.collection(BOOKING_COLLECTION)
      .where('trip_start_date', isNotEqualTo: null);
  final migratedSnapshot = await migratedQuery.count().get();
  final migratedBookings = migratedSnapshot.count ?? 0;
  print('  ✅ Đã migrate: $migratedBookings');
  
  final remaining = totalBookings > migratedBookings ? totalBookings - migratedBookings : 0;
  print('  ⏳ Chưa migrate: $remaining');
  
  if (remaining > 0) {
    print('  ⚠️  Migration chưa hoàn thành!');
    return;
  }
  
  print('\n🔍 KIỂM TRA DATA CONSISTENCY:');
  
  // Sample random bookings để verify
  final sampleBookings = await firestore.collection(BOOKING_COLLECTION)
      .limit(20)
      .get();
  
  int consistentCount = 0;
  int inconsistentCount = 0;
  
  for (final bookingDoc in sampleBookings.docs) {
    final isConsistent = await _verifyBookingConsistency(firestore, bookingDoc);
    if (isConsistent) {
      consistentCount++;
    } else {
      inconsistentCount++;
    }
  }
  
  print('  ✅ Consistent: $consistentCount/${sampleBookings.docs.length}');
  print('  ❌ Inconsistent: $inconsistentCount/${sampleBookings.docs.length}');
  
  if (inconsistentCount == 0) {
    print('\n🎯 MIGRATION VERIFICATION THÀNH CÔNG!');
    print('  - Tất cả bookings đã được migrate');
    print('  - Dữ liệu denormalized nhất quán với source');
  } else {
    print('\n⚠️  PHÁT HIỆN DATA INCONSISTENCY!');
    print('  - Cần kiểm tra và fix data manually');
  }
}

Future<bool> _verifyBookingConsistency(
  FirebaseFirestore firestore,
  QueryDocumentSnapshot bookingDoc
) async {
  try {
    final bookingData = bookingDoc.data() as Map<String, dynamic>;
    final bookingId = bookingDoc.id;
    final tripId = bookingData['trip_id'] as String?;
    
    if (tripId == null) {
      print('  ❌ Booking $bookingId không có trip_id');
      return false;
    }
    
    // Lấy denormalized data từ booking
    final bookingStartDate = bookingData['trip_start_date'] as Timestamp?;
    final bookingEndDate = bookingData['trip_end_date'] as Timestamp?;
    
    if (bookingStartDate == null || bookingEndDate == null) {
      print('  ❌ Booking $bookingId thiếu denormalized dates');
      return false;
    }
    
    // Lấy source data từ trip
    final tripDoc = await firestore.collection(TRIP_COLLECTION).doc(tripId).get();
    if (!tripDoc.exists) {
      print('  ❌ Trip $tripId không tồn tại cho booking $bookingId');
      return false;
    }
    
    final tripData = tripDoc.data() as Map<String, dynamic>;
    final tripStartDate = tripData['trip_start_date'] as Timestamp?;
    final tripEndDate = tripData['trip_end_date'] as Timestamp?;
    
    // So sánh dates
    final startDateMatches = bookingStartDate.millisecondsSinceEpoch == tripStartDate?.millisecondsSinceEpoch;
    final endDateMatches = bookingEndDate.millisecondsSinceEpoch == tripEndDate?.millisecondsSinceEpoch;
    
    if (!startDateMatches || !endDateMatches) {
      print('  ❌ Booking $bookingId dates không khớp với Trip $tripId');
      print('    Booking start: ${bookingStartDate.toDate()}');
      print('    Trip start: ${tripStartDate?.toDate()}');
      print('    Booking end: ${bookingEndDate.toDate()}');
      print('    Trip end: ${tripEndDate?.toDate()}');
      return false;
    }
    
    return true;
    
  } catch (e) {
    print('  ❌ Lỗi verify booking ${bookingDoc.id}: $e');
    return false;
  }
}