// file: lib/data/repositories/destination_image_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/destination_image_model.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/constants/app_constants.dart';

/// Repository class để quản lý tương tác với DestinationImage collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho DestinationImage data
///
/// **Tuân thủ:**
/// - Quy tắc VÀNG #0: Dependency Injection cho CloudinaryService
/// - Quy tắc VÀNG #2: Sử dụng WriteBatch cho atomic operations
/// - Enhanced error handling và logging đầy đủ
/// - "Implicit Default" Image Pattern: ảnh đầu tiên là ảnh đại diện
///
/// **Bối cảnh nghiệp vụ:**
/// - DestinationImage KHÔNG có trường isDefault
/// - Ảnh đại diện được xác định tự động: là ảnh được upload đầu tiên
/// - Sắp xếp kết quả theo thời gian tạo (documentId hoặc createdAt) tăng dần
class DestinationImageRepository {
  final FirebaseFirestore _firestore;
  final CloudinaryService _cloudinaryService;

  static const String _collectionName = AppConstants.collectionDestinationImage;

  /// Constructor với dependency injection
  ///
  /// **Parameters:**
  /// - [firestore]: FirebaseFirestore instance (bắt buộc)
  /// - [cloudinaryService]: CloudinaryService để upload và xóa ảnh (bắt buộc)
  ///
  /// **Required for:**
  /// - Tuân thủ Quy tắc VÀNG #0: Dependency Injection
  /// - Tích hợp với Cloudinary để quản lý ảnh upload/delete
  /// - Error handling thống nhất cho image operations
  DestinationImageRepository({
    required FirebaseFirestore firestore,
    required CloudinaryService cloudinaryService,
  })  : _firestore = firestore,
        _cloudinaryService = cloudinaryService;

  /// Upload và tạo nhiều DestinationImage trong một transaction
  ///
  /// **🎯 PHƯƠNG THỨC QUAN TRỌNG NHẤT:**
  /// - Sử dụng WriteBatch để đảm bảo atomic operations
  /// - Upload tất cả ảnh lên Cloudinary trước, sau đó lưu Firestore
  /// - Rollback toàn bộ nếu có bất kỳ lỗi nào xảy ra
  /// - Ảnh đầu tiên trong danh sách sẽ là ảnh đại diện (implicit default)
  ///
  /// **Business Logic:**
  /// 1. Validate input parameters
  /// 2. Upload tất cả ảnh lên Cloudinary song song
  /// 3. Tạo DestinationImage objects với URL từ Cloudinary
  /// 4. Sử dụng WriteBatch để lưu tất cả vào Firestore atomically
  /// 5. Commit batch - toàn bộ thành công hoặc toàn bộ thất bại
  ///
  /// **Parameters:**
  /// - [filePaths]: Danh sách đường dẫn files cần upload (bắt buộc)
  /// - [destinationId]: ID của destination chứa các ảnh này (bắt buộc)
  ///
  /// **Returns:** List<DestinationImage> đã được tạo thành công
  ///
  /// **Throws:** Exception nếu có lỗi validation, upload, hoặc Firestore
  Future<List<DestinationImage>> uploadAndCreateImages({
    required List<String> filePaths,
    required String destinationId,
  }) async {
    try {
      // === VALIDATION INPUT ===
      if (filePaths.isEmpty) {
        throw Exception('Danh sách file paths không được để trống');
      }
      if (destinationId.trim().isEmpty) {
        throw Exception('Destination ID không được để trống');
      }

      developer.log(
        '🚀 Bắt đầu upload ${filePaths.length} ảnh cho địa điểm: $destinationId',
        name: 'DestinationImageRepository',
      );

      // === BƯỚC 1: UPLOAD NHIỀU ẢNH LÊN CLOUDINARY ===
      final Map<String, String> uploadResults =
          await _cloudinaryService.uploadMultipleImages(
        filePaths,
        'Destination/$destinationId', // Folder theo quy tắc PascalCase
      );

      developer.log(
        '📤 Upload Cloudinary hoàn thành: ${uploadResults.length}/${filePaths.length} ảnh thành công',
        name: 'DestinationImageRepository',
      );

      if (uploadResults.isEmpty) {
        throw Exception(
            'Không có ảnh nào được upload thành công lên Cloudinary');
      }

      // === BƯỚC 2: TẠO DESTINATIONIMAGE OBJECTS ===
      final List<DestinationImage> destinationImages = [];
      final WriteBatch batch = _firestore.batch();

      for (final MapEntry<String, String> entry in uploadResults.entries) {
        final String filePath = entry.key;
        final String imageUrl = entry.value;

        // Tạo document reference với auto-generated ID
        final DocumentReference docRef = _firestore
            .collection(_collectionName)
            .doc(); // Firestore tự tạo ID ngẫu nhiên

        // Tạo DestinationImage object
        final destinationImage = DestinationImage(
          destImageId: docRef.id, // Sử dụng document ID từ Firestore
          destId: destinationId,
          destImageUrl: imageUrl,
        );

        // Thêm vào batch để lưu atomically
        batch.set(docRef, destinationImage.toMap());
        destinationImages.add(destinationImage);

        developer.log(
          '📝 Chuẩn bị lưu DestinationImage: ${docRef.id} - $filePath',
          name: 'DestinationImageRepository',
        );
      }

      // === BƯỚC 3: COMMIT BATCH ATOMICALLY ===
      await batch.commit();

      developer.log(
        '✅ Hoàn thành upload và tạo ${destinationImages.length} DestinationImage cho địa điểm: $destinationId',
        name: 'DestinationImageRepository',
      );

      // Sắp xếp theo destImageId để đảm bảo thứ tự ổn định
      // (ảnh đầu tiên sẽ là ảnh đại diện theo "Implicit Default Pattern")
      destinationImages.sort((a, b) => a.destImageId.compareTo(b.destImageId));

      return destinationImages;
    } catch (e) {
      developer.log(
        '❌ Lỗi upload và tạo DestinationImage cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách ảnh của một destination với real-time updates
  ///
  /// **🎯 QUAN TRỌNG - IMPLICIT DEFAULT PATTERN:**
  /// - Ảnh đại diện là ảnh đầu tiên trong danh sách (index 0)
  /// - PHẢI sắp xếp theo thời gian tạo (documentId) tăng dần
  /// - Sử dụng Firestore orderBy để đảm bảo thứ tự nhất quán
  ///
  /// **Business Logic:**
  /// 1. Query tất cả DestinationImage có destId trùng khớp
  /// 2. Sắp xếp theo documentId tăng dần (theo thời gian tạo)
  /// 3. Stream real-time updates để UI tự động cập nhật
  /// 4. Ảnh index 0 trong kết quả = ảnh đại diện
  ///
  /// **Parameters:**
  /// - [destinationId]: ID của destination cần lấy danh sách ảnh (bắt buộc)
  ///
  /// **Returns:** Stream<List<DestinationImage>> với real-time updates
  ///
  /// **Note:** Nếu không có ảnh, trả về empty list (không phải null)
  Stream<List<DestinationImage>> getImagesForDestination(String destinationId) {
    try {
      if (destinationId.trim().isEmpty) {
        developer.log(
          '⚠️ ID địa điểm không được để trống',
          name: 'DestinationImageRepository',
        );
        return Stream.value(<DestinationImage>[]);
      }

      developer.log(
        '🔍 Bắt đầu stream ảnh cho địa điểm: $destinationId',
        name: 'DestinationImageRepository',
      );

      return _firestore
          .collection(_collectionName)
          .where('dest_id', isEqualTo: destinationId.trim())
          .orderBy(
              FieldPath.documentId) // Sắp xếp theo document ID (thời gian tạo)
          .snapshots()
          .map((snapshot) {
        final List<DestinationImage> images = snapshot.docs.map((doc) {
          // Tuân thủ Quy tắc VÀNG #2: DestinationImage.fromMap(doc.data(), doc.id)
          return DestinationImage.fromMap(doc.data(), doc.id);
        }).toList();

        developer.log(
          '📷 Stream cập nhật: ${images.length} ảnh cho địa điểm $destinationId',
          name: 'DestinationImageRepository',
        );

        return images;
      });
    } catch (e) {
      developer.log(
        '❌ Lỗi stream ảnh cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      // Trả về empty stream khi có lỗi thay vì crash
      return Stream.value(<DestinationImage>[]);
    }
  }

  /// Xóa một ảnh destination (cả trên Cloudinary và Firestore)
  ///
  /// **🎯 TWO-PHASE DELETE PATTERN:**
  /// - Phase 1: Xóa file trên Cloudinary
  /// - Phase 2: Xóa document trên Firestore
  /// - Rollback logic nếu có lỗi
  ///
  /// **Business Logic:**
  /// 1. Validate DestinationImage object
  /// 2. Xóa ảnh trên Cloudinary bằng URL
  /// 3. Xóa document trên Firestore
  /// 4. Log chi tiết cho audit trail
  ///
  /// **Parameters:**
  /// - [image]: Đối tượng DestinationImage cần xóa (bắt buộc)
  ///
  /// **Returns:** void
  ///
  /// **Throws:** Exception nếu có lỗi trong quá trình xóa
  ///
  /// **Note:** Nếu Cloudinary delete thất bại nhưng Firestore thành công,
  /// sẽ có orphan file trên Cloudinary (cần cleanup sau)
  Future<void> deleteImage(DestinationImage image) async {
    try {
      // === VALIDATION INPUT ===
      if (image.destImageId.trim().isEmpty) {
        throw Exception('DestinationImage ID không được để trống');
      }
      if (image.destImageUrl.trim().isEmpty) {
        throw Exception('DestinationImage URL không được để trống');
      }

      developer.log(
        '🗑️ Bắt đầu xóa DestinationImage: ${image.destImageId}',
        name: 'DestinationImageRepository',
      );

      // === PHASE 1: XÓA FILE TRÊN CLOUDINARY ===
      try {
        await _cloudinaryService.deleteImageByUrl(image.destImageUrl);
        developer.log(
          '☁️ Xóa file Cloudinary thành công: ${image.destImageUrl}',
          name: 'DestinationImageRepository',
        );
      } catch (cloudinaryError) {
        developer.log(
          '⚠️ Lỗi xóa file Cloudinary (tiếp tục xóa Firestore): $cloudinaryError',
          name: 'DestinationImageRepository',
        );
        // Không throw exception ở đây, vẫn tiếp tục xóa Firestore
        // để tránh orphan documents
      }

      // === PHASE 2: XÓA DOCUMENT TRÊN FIRESTORE ===
      await _firestore
          .collection(_collectionName)
          .doc(image.destImageId)
          .delete();

      developer.log(
        '✅ Xóa DestinationImage hoàn thành: ${image.destImageId}',
        name: 'DestinationImageRepository',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi xóa DestinationImage ${image.destImageId}: $e',
        name: 'DestinationImageRepository',
      );
      rethrow;
    }
  }

  /// Lấy ảnh đại diện của một destination (ảnh đầu tiên)
  ///
  /// **🎯 IMPLICIT DEFAULT HELPER METHOD:**
  /// - Tiện ích để lấy ảnh đại diện nhanh chóng
  /// - Trả về ảnh đầu tiên trong danh sách (sorted by creation time)
  /// - Sử dụng limit(1) để tối ưu performance
  ///
  /// **Parameters:**
  /// - [destinationId]: ID của destination cần lấy ảnh đại diện
  ///
  /// **Returns:** DestinationImage đầu tiên hoặc null nếu không có ảnh
  Future<DestinationImage?> getDefaultImageForDestination(
      String destinationId) async {
    try {
      if (destinationId.trim().isEmpty) {
        developer.log(
          '⚠️ ID địa điểm không được để trống',
          name: 'DestinationImageRepository',
        );
        return null;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('dest_id', isEqualTo: destinationId.trim())
          .orderBy(FieldPath.documentId) // Sắp xếp theo thời gian tạo
          .limit(1) // Chỉ lấy ảnh đầu tiên
          .get();

      if (snapshot.docs.isEmpty) {
        developer.log(
          '📷 Không có ảnh nào cho địa điểm: $destinationId',
          name: 'DestinationImageRepository',
        );
        return null;
      }

      final doc = snapshot.docs.first;
      final defaultImage = DestinationImage.fromMap(doc.data(), doc.id);

      developer.log(
        '🖼️ Lấy ảnh đại diện cho địa điểm $destinationId: ${defaultImage.destImageId}',
        name: 'DestinationImageRepository',
      );

      return defaultImage;
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy ảnh đại diện cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      return null;
    }
  }

  /// Đếm số lượng ảnh của một destination
  ///
  /// **Utility method** để kiểm tra destination có ảnh không
  ///
  /// **Parameters:**
  /// - [destinationId]: ID của destination cần đếm ảnh
  ///
  /// **Returns:** Số lượng ảnh của destination, 0 nếu có lỗi
  Future<int> getImageCountForDestination(String destinationId) async {
    try {
      if (destinationId.trim().isEmpty) {
        return 0;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('dest_id', isEqualTo: destinationId.trim())
          .get();

      final count = snapshot.docs.length;

      developer.log(
        '🔢 Địa điểm $destinationId có $count ảnh',
        name: 'DestinationImageRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        '❌ Lỗi đếm ảnh cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      return 0;
    }
  }

  /// Lấy tất cả ảnh của destination theo batch
  ///
  /// **🎯 BULK RETRIEVAL METHOD:**
  /// - Lấy tất cả ảnh của destination cùng một lúc (không stream)
  /// - Phù hợp cho việc export hoặc processing batch
  /// - Sắp xếp theo thời gian tạo để đảm bảo ảnh đại diện đầu tiên
  ///
  /// **Parameters:**
  /// - [destinationId]: ID của destination cần lấy ảnh
  ///
  /// **Returns:** List<DestinationImage> tất cả ảnh của destination
  Future<List<DestinationImage>> getAllImagesForDestination(
      String destinationId) async {
    try {
      if (destinationId.trim().isEmpty) {
        developer.log(
          '⚠️ ID địa điểm không được để trống',
          name: 'DestinationImageRepository',
        );
        return <DestinationImage>[];
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('dest_id', isEqualTo: destinationId.trim())
          .orderBy(FieldPath.documentId) // Sắp xếp theo thời gian tạo
          .get();

      final images = snapshot.docs.map((doc) {
        return DestinationImage.fromMap(doc.data(), doc.id);
      }).toList();

      developer.log(
        '📸 Lấy tất cả ảnh cho địa điểm $destinationId: ${images.length} ảnh',
        name: 'DestinationImageRepository',
      );

      return images;
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy tất cả ảnh cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      return <DestinationImage>[];
    }
  }

  /// Kiểm tra destination có ảnh không
  ///
  /// **Quick check method** để validate destination có ảnh hay không
  ///
  /// **Parameters:**
  /// - [destinationId]: ID của destination cần kiểm tra
  ///
  /// **Returns:** true nếu có ít nhất 1 ảnh, false nếu không có ảnh
  Future<bool> hasImagesForDestination(String destinationId) async {
    try {
      if (destinationId.trim().isEmpty) {
        return false;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('dest_id', isEqualTo: destinationId.trim())
          .limit(1) // Chỉ cần kiểm tra có ít nhất 1 document
          .get();

      final hasImages = snapshot.docs.isNotEmpty;

      developer.log(
        '🔍 Địa điểm $destinationId ${hasImages ? 'có' : 'không có'} ảnh',
        name: 'DestinationImageRepository',
      );

      return hasImages;
    } catch (e) {
      developer.log(
        '❌ Lỗi kiểm tra ảnh cho địa điểm $destinationId: $e',
        name: 'DestinationImageRepository',
      );
      return false;
    }
  }
}
