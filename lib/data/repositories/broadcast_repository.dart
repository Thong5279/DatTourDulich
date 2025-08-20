//file: lib/data/repositories/broadcast_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dat_tour_du_lich/data/models/broadcast_model.dart';
import 'package:dat_tour_du_lich/data/repositories/notification_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/customer_repository.dart';
import 'package:dat_tour_du_lich/data/repositories/tour_guide_repository.dart';
import 'package:dat_tour_du_lich/core/constants/app_constants.dart';
import 'package:dat_tour_du_lich/core/utils/enums/recipient_type.dart';
//import 'package:dat_tour_du_lich/core/utils/enums/notification_type.dart';

/// Repository class để quản lý tương tác với Broadcast collection trong Firestore
/// Cung cấp các phương thức CRUD và tính năng phân phát tin nhắn hàng loạt
///
/// **Bối cảnh nghiệp vụ:**
/// - Broadcast là các tin nhắn thông báo hàng loạt do Admin tạo
/// - Sau khi tạo, hệ thống tự động "phân phát" tin nhắn này bằng cách tạo ra các Notification riêng lẻ
///   cho từng người dùng trong nhóm mục tiêu
/// - ID được Firebase tự động tạo (Nhóm 1) - không cần IdGeneratorService
///
/// **Dependencies:** FirebaseFirestore, NotificationRepository, CustomerRepository, TourGuideRepository
/// **Use Cases:** Gửi thông báo hàng loạt cho khách hàng hoặc hướng dẫn viên về khuyến mãi, thông báo hệ thống
class BroadcastRepository {
  final FirebaseFirestore _firestore;
  final NotificationRepository _notificationRepository;
  final CustomerRepository _customerRepository;
  final TourGuideRepository _tourGuideRepository;

  static const String _collectionName = AppConstants.collectionBroadcast;

  /// Collection reference cho Broadcast
  CollectionReference get _collectionRef =>
      _firestore.collection(_collectionName);

  /// Constructor với dependency injection
  ///
  /// [firestore] - FirebaseFirestore instance (bắt buộc)
  /// [notificationRepository] - Repository để gửi thông báo cá nhân (bắt buộc)
  /// [customerRepository] - Repository để lấy danh sách khách hàng (bắt buộc)
  /// [tourGuideRepository] - Repository để lấy danh sách hướng dẫn viên (bắt buộc)
  BroadcastRepository({
    required FirebaseFirestore firestore,
    required NotificationRepository notificationRepository,
    required CustomerRepository customerRepository,
    required TourGuideRepository tourGuideRepository,
  })  : _firestore = firestore,
        _notificationRepository = notificationRepository,
        _customerRepository = customerRepository,
        _tourGuideRepository = tourGuideRepository;

  // === CORE METHODS (ADMIN-ONLY) ===

  /// Tạo tin nhắn broadcast mới và ngay lập tức gửi thông báo đến tất cả người dùng trong nhóm mục tiêu
  /// Đây là hàm chính để Admin tạo và gửi thông báo hàng loạt trong hệ thống
  ///
  /// **🎯 LOGIC THỰC THI PHỨC HỢP:**
  ///
  /// **Bước 1 - Validate & Save:**
  /// - Validate các trường bắt buộc (bcTitle, bcMessage, bcTargetGroup)
  /// - Sử dụng Firebase .add() để lưu broadcast vào collection 'Broadcast'
  /// - Lấy broadcastId tự động được tạo
  ///
  /// **Bước 2 - Get Recipients:**
  /// - Dựa vào broadcast.bcTargetGroup (customer/tour_guide), gọi repository tương ứng
  /// - CustomerRepository.getAllCustomerIds() hoặc TourGuideRepository.getAllTourGuideIds()
  /// - Lấy danh sách ID của tất cả người dùng đang hoạt động (active status)
  ///
  /// **Bước 3 - Send Notifications:**
  /// - Nếu danh sách người nhận không rỗng, gọi NotificationRepository.createBulkNotifications()
  /// - Truyền danh sách ID, title, message, type từ broadcast data
  /// - Tạo notification cá nhân cho từng người trong nhóm target
  ///
  /// **Bước 4 - Update Broadcast Status (Optional):**
  /// - Cập nhật trạng thái broadcast từ 'draft' thành 'sent'
  /// - Ghi lại số lượng người nhận đã gửi thành công
  ///
  /// **Business Rules:**
  /// - Chỉ Admin được phép tạo broadcast
  /// - Tin nhắn chỉ gửi cho người dùng có trạng thái active
  /// - Nếu không có người nhận nào, vẫn lưu broadcast nhưng không gửi notification
  /// - Log chi tiết mọi bước để theo dõi và debug
  ///
  /// **Use Cases:**
  /// - Gửi thông báo khuyến mãi cho tất cả khách hàng
  /// - Thông báo cập nhật hệ thống cho hướng dẫn viên
  /// - Nhắc nhở về chính sách mới cho từng nhóm người dùng
  ///
  /// [broadcast] - Đối tượng Broadcast cần tạo và gửi (bắt buộc)
  ///
  /// Returns: Broadcast đã được tạo với broadcastId và trạng thái cập nhật
  ///
  /// Throws: Exception nếu có lỗi validation, tạo broadcast hoặc gửi notifications
  Future<Broadcast> createAndSendBroadcast(Broadcast broadcast) async {
    try {
      // === BƯỚC 1: VALIDATE & SAVE ===
      // Input validation
      if (broadcast.bcTitle.trim().isEmpty) {
        throw Exception('Tiêu đề broadcast không được để trống');
      }
      if (broadcast.bcMessage.trim().isEmpty) {
        throw Exception('Nội dung broadcast không được để trống');
      }
      if (broadcast.bcCreatedBy.trim().isEmpty) {
        throw Exception('ID Admin tạo broadcast không được để trống');
      }

      developer.log(
        'Bắt đầu tạo và gửi broadcast: ${broadcast.bcTitle} cho nhóm ${broadcast.bcTargetGroup.displayName}',
        name: 'BroadcastRepository',
      );

      // Tạo broadcast mới với Firebase auto-generated ID
      final docRef = await _collectionRef.add(broadcast.toMap());

      developer.log(
        'Tạo broadcast thành công với ID: ${docRef.id}',
        name: 'BroadcastRepository',
      );

      // === BƯỚC 2: GET RECIPIENTS ===
      List<String> recipientIds = [];

      switch (broadcast.bcTargetGroup) {
        case RecipientType.customer:
          recipientIds = await _customerRepository.getAllCustomerIds();
          developer.log(
            'Lấy được ${recipientIds.length} ID khách hàng để gửi broadcast',
            name: 'BroadcastRepository',
          );
          break;

        case RecipientType.tour_guide:
          recipientIds = await _tourGuideRepository.getAllTourGuideIds();
          developer.log(
            'Lấy được ${recipientIds.length} ID hướng dẫn viên để gửi broadcast',
            name: 'BroadcastRepository',
          );
          break;

        case RecipientType.admin:
          // TODO: Có thể thêm logic lấy admin IDs nếu cần trong tương lai
          developer.log(
            'Broadcast cho admin chưa được hỗ trợ, bỏ qua gửi notifications',
            name: 'BroadcastRepository',
          );
          break;
      }

      // === BƯỚC 3: SEND NOTIFICATIONS ===
      int sentCount = 0;
      if (recipientIds.isNotEmpty &&
          broadcast.bcTargetGroup != RecipientType.admin) {
        try {
          sentCount = await _notificationRepository.createBulkNotifications(
            recipientIds: recipientIds,
            recipientType: broadcast.bcTargetGroup,
            title: broadcast.bcTitle,
            message: broadcast.bcMessage,
            notificationType: broadcast.bcAction,
            action: '', // Có thể để trống cho broadcast
            targetEntity: 'Broadcast',
            targetEntityId: docRef.id,
            metadata: broadcast.bcMetadata,
          );

          developer.log(
            'Gửi thành công $sentCount notifications cho broadcast ${docRef.id}',
            name: 'BroadcastRepository',
          );
        } catch (e) {
          developer.log(
            'Lỗi gửi notifications cho broadcast ${docRef.id}: $e',
            name: 'BroadcastRepository',
          );
          // Không throw exception ở đây, để broadcast vẫn được tạo
        }
      }

      // === BƯỚC 4: UPDATE BROADCAST STATUS ===
      String finalStatus = sentCount > 0 ? 'sent' : 'draft';
      Map<String, dynamic> updateData = {
        'bc_status': finalStatus,
      };

      // Thêm metadata về số lượng gửi nếu cần
      if (sentCount > 0) {
        final currentMetadata = broadcast.bcMetadata ?? <String, dynamic>{};
        currentMetadata['sent_count'] = sentCount;
        currentMetadata['sent_at'] = DateTime.now().toIso8601String();
        updateData['bc_metadata'] = currentMetadata;
      }

      await docRef.update(updateData);

      developer.log(
        'Cập nhật trạng thái broadcast ${docRef.id} thành $finalStatus (gửi $sentCount người)',
        name: 'BroadcastRepository',
      );

      // Tạo object hoàn chỉnh để trả về
      final createdBroadcast = broadcast.copyWith(
        broadcastId: docRef.id,
        bcStatus: finalStatus,
        bcMetadata: updateData['bc_metadata'] as Map<String, dynamic>?,
      );

      developer.log(
        'Hoàn thành tạo và gửi broadcast: ${docRef.id} - ${broadcast.bcTitle}',
        name: 'BroadcastRepository',
      );

      return createdBroadcast;
    } catch (e) {
      developer.log(
        'Lỗi tạo và gửi broadcast: $e',
        name: 'BroadcastRepository',
      );
      rethrow;
    }
  }

  /// Xóa một tin broadcast
  /// Chỉ xóa tin nhắn gốc, không xóa các Notification đã được gửi đi
  ///
  /// **Use Cases:**
  /// - Admin xóa broadcast draft chưa gửi
  /// - Dọn dẹp các broadcast cũ không cần thiết
  ///
  /// **Lưu ý quan trọng:**
  /// - Thao tác này chỉ xóa document trong collection Broadcast
  /// - Các Notification đã gửi cho người dùng sẽ không bị ảnh hưởng
  /// - Người dùng vẫn có thể thấy thông báo cá nhân đã nhận trước đó
  ///
  /// [broadcastId] - ID của broadcast cần xóa (bắt buộc)
  ///
  /// Throws: Exception nếu có lỗi trong quá trình xóa
  Future<void> deleteBroadcast(String broadcastId) async {
    try {
      // Input validation
      if (broadcastId.trim().isEmpty) {
        throw Exception('ID broadcast không được để trống');
      }

      developer.log(
        'Bắt đầu xóa broadcast: $broadcastId',
        name: 'BroadcastRepository',
      );

      // Kiểm tra broadcast có tồn tại không
      final doc = await _collectionRef.doc(broadcastId).get();
      if (!doc.exists) {
        throw Exception('Không tìm thấy broadcast với ID: $broadcastId');
      }

      // Xóa document
      await _collectionRef.doc(broadcastId).delete();

      developer.log(
        'Xóa broadcast thành công: $broadcastId',
        name: 'BroadcastRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa broadcast $broadcastId: $e',
        name: 'BroadcastRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách tất cả các tin broadcast đã tạo để Admin quản lý
  /// Stream cập nhật real-time khi có broadcast mới hoặc thay đổi
  ///
  /// **Business Logic:**
  /// - Sắp xếp theo thời gian mới nhất (bc_created_at descending)
  /// - Giới hạn số lượng để tối ưu hiệu năng
  /// - Real-time updates khi có thay đổi
  ///
  /// **Use Cases:**
  /// - Admin xem lịch sử các broadcast đã gửi
  /// - Theo dõi trạng thái và hiệu quả của từng broadcast
  /// - Quản lý và tổ chức các chiến dịch thông báo
  ///
  /// [limit] - Số lượng broadcast tối đa (mặc định 50)
  ///
  /// Returns: Stream<List<Broadcast>> - Real-time stream danh sách broadcast
  Stream<List<Broadcast>> getAllBroadcasts({int limit = 50}) {
    try {
      developer.log(
        'Bắt đầu stream tất cả broadcast (limit: $limit)',
        name: 'BroadcastRepository',
      );

      return _collectionRef
          .orderBy('bc_created_at', descending: true) // Mới nhất lên đầu
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        final broadcasts = snapshot.docs
            .map((doc) => Broadcast.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();

        developer.log(
          'Stream cập nhật: ${broadcasts.length} broadcast',
          name: 'BroadcastRepository',
        );

        return broadcasts;
      }).handleError((error) {
        developer.log(
          'Lỗi stream tất cả broadcast: $error',
          name: 'BroadcastRepository',
        );
        // Trả về empty list thay vì crash
        return <Broadcast>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream tất cả broadcast: $e',
        name: 'BroadcastRepository',
      );
      return Stream.value([]);
    }
  }

  /// Lấy một tin broadcast cụ thể theo ID
  /// Helper method để xem chi tiết một broadcast
  ///
  /// **Use Cases:**
  /// - Admin xem chi tiết một broadcast cụ thể
  /// - Kiểm tra thông tin và trạng thái của broadcast
  /// - Lấy metadata để phân tích hiệu quả
  ///
  /// [broadcastId] - ID của broadcast cần lấy (bắt buộc)
  ///
  /// Returns: Broadcast? - Broadcast tìm thấy hoặc null
  Future<Broadcast?> getBroadcastById(String broadcastId) async {
    try {
      if (broadcastId.trim().isEmpty) {
        developer.log(
          'ID broadcast không được để trống',
          name: 'BroadcastRepository',
        );
        return null;
      }

      developer.log(
        'Lấy broadcast theo ID: $broadcastId',
        name: 'BroadcastRepository',
      );

      final doc = await _collectionRef.doc(broadcastId).get();

      if (!doc.exists || doc.data() == null) {
        developer.log(
          'Không tìm thấy broadcast với ID: $broadcastId',
          name: 'BroadcastRepository',
        );
        return null;
      }

      final broadcast = Broadcast.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );

      developer.log(
        'Lấy thành công broadcast: $broadcastId',
        name: 'BroadcastRepository',
      );

      return broadcast;
    } catch (e) {
      developer.log(
        'Lỗi lấy broadcast theo ID $broadcastId: $e',
        name: 'BroadcastRepository',
      );
      return null;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy danh sách broadcast theo nhóm mục tiêu
  /// Hữu ích để lọc broadcast theo đối tượng nhận
  ///
  /// [targetGroup] - Nhóm mục tiêu cần lọc (bắt buộc)
  /// [limit] - Số lượng tối đa (mặc định 20)
  ///
  /// Returns: Stream<List<Broadcast>> - Danh sách broadcast theo nhóm
  Stream<List<Broadcast>> getBroadcastsByTargetGroup(
    RecipientType targetGroup, {
    int limit = 20,
  }) {
    try {
      developer.log(
        'Bắt đầu stream broadcast cho nhóm ${targetGroup.displayName}',
        name: 'BroadcastRepository',
      );

      return _collectionRef
          .where('bc_target_group', isEqualTo: targetGroup.value)
          .orderBy('bc_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        final broadcasts = snapshot.docs
            .map((doc) => Broadcast.fromMap(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();

        developer.log(
          'Stream cập nhật: ${broadcasts.length} broadcast cho nhóm ${targetGroup.displayName}',
          name: 'BroadcastRepository',
        );

        return broadcasts;
      }).handleError((error) {
        developer.log(
          'Lỗi stream broadcast theo nhóm: $error',
          name: 'BroadcastRepository',
        );
        return <Broadcast>[];
      });
    } catch (e) {
      developer.log(
        'Lỗi khởi tạo stream broadcast theo nhóm: $e',
        name: 'BroadcastRepository',
      );
      return Stream.value([]);
    }
  }

  /// Lấy số lượng broadcast theo trạng thái
  /// Hữu ích cho dashboard và báo cáo
  ///
  /// [status] - Trạng thái cần đếm (draft, sent, failed)
  ///
  /// Returns: Future<int> - Số lượng broadcast theo trạng thái
  Future<int> getBroadcastCountByStatus(String status) async {
    try {
      if (status.trim().isEmpty) {
        developer.log(
          'Trạng thái không được để trống',
          name: 'BroadcastRepository',
        );
        return 0;
      }

      developer.log(
        'Đếm broadcast theo trạng thái: $status',
        name: 'BroadcastRepository',
      );

      final querySnapshot =
          await _collectionRef.where('bc_status', isEqualTo: status).get();

      final count = querySnapshot.docs.length;

      developer.log(
        'Đếm được $count broadcast có trạng thái $status',
        name: 'BroadcastRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm broadcast theo trạng thái $status: $e',
        name: 'BroadcastRepository',
      );
      return 0;
    }
  }

  /// Cập nhật trạng thái của một broadcast
  /// Hữu ích khi cần thay đổi trạng thái thủ công
  ///
  /// [broadcastId] - ID của broadcast cần cập nhật (bắt buộc)
  /// [newStatus] - Trạng thái mới (bắt buộc)
  ///
  /// Throws: Exception nếu có lỗi trong quá trình cập nhật
  Future<void> updateBroadcastStatus(
      String broadcastId, String newStatus) async {
    try {
      if (broadcastId.trim().isEmpty) {
        throw Exception('ID broadcast không được để trống');
      }
      if (newStatus.trim().isEmpty) {
        throw Exception('Trạng thái mới không được để trống');
      }

      developer.log(
        'Cập nhật trạng thái broadcast $broadcastId thành $newStatus',
        name: 'BroadcastRepository',
      );

      // Kiểm tra broadcast có tồn tại không
      final doc = await _collectionRef.doc(broadcastId).get();
      if (!doc.exists) {
        throw Exception('Không tìm thấy broadcast với ID: $broadcastId');
      }

      // Cập nhật trạng thái
      await _collectionRef.doc(broadcastId).update({
        'bc_status': newStatus,
      });

      developer.log(
        'Cập nhật trạng thái thành công cho broadcast: $broadcastId',
        name: 'BroadcastRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái broadcast $broadcastId: $e',
        name: 'BroadcastRepository',
      );
      rethrow;
    }
  }
}
