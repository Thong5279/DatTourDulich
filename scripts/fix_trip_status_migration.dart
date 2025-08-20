// Script migration để cập nhật tripStatus theo ngày thực tế
// Chạy một lần để fix dữ liệu CSDL được tạo thủ công

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../lib/firebase_options.dart';
import '../lib/core/utils/enums/trip_status.dart';

Future<void> main() async {
  print('🚀 Bắt đầu migration fix Trip Status...');
  
  // Khởi tạo Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  final firestore = FirebaseFirestore.instance;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  
  print('📅 Ngày hiện tại: ${today.day}/${today.month}/${today.year}');
  
  try {
    // Lấy tất cả trips
    final querySnapshot = await firestore.collection('Trip').get();
    print('📊 Tìm thấy ${querySnapshot.docs.length} trips trong CSDL');
    
    int updatedCount = 0;
    int skippedCount = 0;
    
    // Duyệt qua từng trip
    for (final doc in querySnapshot.docs) {
      final data = doc.data();
      final tripId = doc.id;
      
      // Lấy ngày khởi hành và kết thúc
      final tripStartDate = (data['trip_start_date'] as Timestamp).toDate();
      final tripEndDate = (data['trip_end_date'] as Timestamp).toDate();
      final currentTripStatus = data['trip_status'] as String;
      
      // Chuyển đổi về ngày (bỏ giờ)
      final tripStart = DateTime(tripStartDate.year, tripStartDate.month, tripStartDate.day);
      final tripEnd = DateTime(tripEndDate.year, tripEndDate.month, tripEndDate.day);
      
      // Tính toán status mới theo logic real-time
      String newStatus;
      if (currentTripStatus == TripStatus.cancelled.value || currentTripStatus == TripStatus.completed.value) {
        // Giữ nguyên status đã hoàn thành hoặc bị hủy
        newStatus = currentTripStatus;
      } else {
        // Tính toán lại status theo ngày
        if (today.isBefore(tripStart)) {
          newStatus = TripStatus.upcoming.value;
        } else if (today.isAfter(tripEnd)) {
          newStatus = TripStatus.completed.value;
        } else {
          newStatus = TripStatus.on_going.value;
        }
      }
      
      // In thông tin trip
      print('\n🔍 Trip $tripId:');
      print('   📅 Ngày khởi hành: ${tripStart.day}/${tripStart.month}/${tripStart.year}');
      print('   🏁 Ngày kết thúc: ${tripEnd.day}/${tripEnd.month}/${tripEnd.year}');
      print('   📊 Status hiện tại: $currentTripStatus');
      print('   ✨ Status mới: $newStatus');
      
      // Cập nhật nếu status khác nhau
      if (currentTripStatus != newStatus) {
        await doc.reference.update({
          'trip_status': newStatus,
          'updated_at': FieldValue.serverTimestamp(),
        });
        updatedCount++;
        print('   ✅ ĐÃ CẬP NHẬT: $currentTripStatus → $newStatus');
      } else {
        skippedCount++;
        print('   ⏭️  GIỮ NGUYÊN: $currentTripStatus');
      }
    }
    
    print('\n🎉 HOÀN THÀNH MIGRATION:');
    print('   ✅ Đã cập nhật: $updatedCount trips');
    print('   ⏭️  Giữ nguyên: $skippedCount trips');
    print('   📊 Tổng cộng: ${querySnapshot.docs.length} trips');
    
  } catch (e) {
    print('❌ LỖI trong quá trình migration: $e');
  }
}

/// Helper function để mapping status string
TripStatus? getTripStatusFromString(String statusValue) {
  switch (statusValue) {
    case 'upcoming':
      return TripStatus.upcoming;
    case 'on_going':
      return TripStatus.on_going;
    case 'completed':
      return TripStatus.completed;
    case 'cancelled':
      return TripStatus.cancelled;
    default:
      return null;
  }
}