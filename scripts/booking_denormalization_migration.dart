// File: scripts/booking_denormalization_migration.dart
//
// Migration script để thêm tripStartDate và tripEndDate vào existing bookings
// 
// **MỤC ĐÍCH:**
// - Denormalization: Thêm tripStartDate/tripEndDate vào Booking để tránh N+1 queries
// - Cải thiện performance cho BookingHistoryController
// - Hỗ trợ smart filtering cho auto-complete logic
//
// **CÁC BƯỚC THỰC HIỆN:**
// 1. Đọc tất cả bookings hiện có
// 2. Với mỗi booking, lấy Trip tương ứng
// 3. Copy tripStartDate và tripEndDate từ Trip vào Booking
// 4. Cập nhật Booking document với dữ liệu mới
//
// **CHẠY SCRIPT:**
// dart run scripts/booking_denormalization_migration.dart

import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

// Import constants
const String BOOKING_COLLECTION = 'Booking';
const String TRIP_COLLECTION = 'Trip';

/// Main migration function
Future<void> main() async {
  print('🚀 BẮT ĐẦU BOOKING DENORMALIZATION MIGRATION');
  print('=' * 60);

  try {
    // Initialize Firebase
    await Firebase.initializeApp();
    print('✅ Firebase đã được khởi tạo');

    final firestore = FirebaseFirestore.instance;
    
    // Step 1: Đếm số lượng bookings cần migrate
    await _countBookingsToMigrate(firestore);
    
    // Step 2: Confirm với user trước khi chạy
    await _confirmMigration();
    
    // Step 3: Thực hiện migration
    await _performMigration(firestore);
    
    print('🎉 MIGRATION HOÀN THÀNH THÀNH CÔNG!');
    
  } catch (e) {
    print('💥 LỖI MIGRATION: $e');
    exit(1);
  }
}

/// Đếm số lượng bookings cần migrate
Future<void> _countBookingsToMigrate(FirebaseFirestore firestore) async {
  print('\n📊 PHÂN TÍCH DỮ LIỆU:');
  
  // Đếm total bookings
  final totalBookingsSnapshot = await firestore.collection(BOOKING_COLLECTION).count().get();
  final totalBookings = totalBookingsSnapshot.count ?? 0;
  print('  📋 Tổng số bookings: $totalBookings');
  
  // Đếm bookings đã có denormalized data
  final denormalizedQuery = firestore.collection(BOOKING_COLLECTION)
      .where('trip_start_date', isNotEqualTo: null);
  final denormalizedSnapshot = await denormalizedQuery.count().get();
  final alreadyMigrated = denormalizedSnapshot.count ?? 0;
  print('  ✅ Đã có denormalized data: $alreadyMigrated');
  
  final needMigration = totalBookings - alreadyMigrated;
  print('  🔄 Cần migrate: $needMigration');
  
  if (needMigration == 0) {
    print('  🎯 Tất cả bookings đã được migrate. Không cần làm gì thêm.');
    exit(0);
  }
}

/// Xác nhận với user trước khi migration
Future<void> _confirmMigration() async {
  print('\n⚠️  CẢNH BÁO:');
  print('  - Script này sẽ cập nhật dữ liệu PRODUCTION');
  print('  - Đảm bảo đã backup database trước khi chạy');
  print('  - Migration sẽ chạy trong transaction để đảm bảo data consistency');
  
  print('\n❓ Bạn có muốn tiếp tục? (y/N):');
  final input = stdin.readLineSync();
  
  if (input?.toLowerCase() != 'y') {
    print('❌ Migration đã bị hủy bởi user.');
    exit(0);
  }
}

/// Thực hiện migration chính
Future<void> _performMigration(FirebaseFirestore firestore) async {
  print('\n🔄 BẮT ĐẦU MIGRATION:');
  
  int processedCount = 0;
  int successCount = 0;
  int errorCount = 0;
  
  try {
    // Query bookings cần migrate (chưa có trip_start_date)
    final bookingsQuery = firestore.collection(BOOKING_COLLECTION)
        .where('trip_start_date', isEqualTo: null);
    
    final bookingsSnapshot = await bookingsQuery.get();
    final totalToMigrate = bookingsSnapshot.docs.length;
    
    print('📝 Bắt đầu migrate $totalToMigrate bookings...');
    
    // Process từng booking
    for (final bookingDoc in bookingsSnapshot.docs) {
      processedCount++;
      
      try {
        await _migrateBooking(firestore, bookingDoc, processedCount, totalToMigrate);
        successCount++;
        
        // Progress report mỗi 10 bookings
        if (processedCount % 10 == 0) {
          print('  📊 Tiến độ: $processedCount/$totalToMigrate ($successCount thành công, $errorCount lỗi)');
        }
        
      } catch (e) {
        errorCount++;
        print('  ❌ Lỗi migrate booking ${bookingDoc.id}: $e');
      }
    }
    
    print('\n📊 KẾT QUẢ MIGRATION:');
    print('  ✅ Thành công: $successCount/$totalToMigrate');
    print('  ❌ Lỗi: $errorCount/$totalToMigrate');
    
    if (errorCount > 0) {
      print('  ⚠️  Có $errorCount bookings bị lỗi. Kiểm tra logs để biết chi tiết.');
    }
    
  } catch (e) {
    print('💥 Lỗi trong quá trình migration: $e');
    rethrow;
  }
}

/// Migrate một booking document
Future<void> _migrateBooking(
  FirebaseFirestore firestore, 
  QueryDocumentSnapshot bookingDoc,
  int currentIndex,
  int total
) async {
  final bookingData = bookingDoc.data() as Map<String, dynamic>;
  final bookingId = bookingDoc.id;
  final tripId = bookingData['trip_id'] as String?;
  
  if (tripId == null || tripId.isEmpty) {
    throw Exception('Booking $bookingId không có trip_id');
  }
  
  // Lấy Trip document
  final tripDoc = await firestore.collection(TRIP_COLLECTION).doc(tripId).get();
  
  if (!tripDoc.exists) {
    throw Exception('Trip $tripId không tồn tại cho booking $bookingId');
  }
  
  final tripData = tripDoc.data() as Map<String, dynamic>;
  final tripStartDate = tripData['trip_start_date'] as Timestamp?;
  final tripEndDate = tripData['trip_end_date'] as Timestamp?;
  
  if (tripStartDate == null || tripEndDate == null) {
    throw Exception('Trip $tripId thiếu start_date hoặc end_date');
  }
  
  // Cập nhật Booking với denormalized data trong transaction
  await firestore.runTransaction((transaction) async {
    final bookingRef = firestore.collection(BOOKING_COLLECTION).doc(bookingId);
    
    transaction.update(bookingRef, {
      'trip_start_date': tripStartDate,
      'trip_end_date': tripEndDate,
      'migration_updated_at': FieldValue.serverTimestamp(),
    });
  });
  
  // Log chi tiết cho debugging
  if (currentIndex <= 5 || currentIndex % 50 == 0) {
    print('  ✅ [$currentIndex/$total] Migrated booking $bookingId (trip: $tripId)');
  }
}