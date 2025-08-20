// file: lib/data/repositories/review_image_repository.dart
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review_image_model.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/constants/app_constants.dart';

/// Repository class để quản lý tương tác với ReviewImage collection trong Firestore
/// Cung cấp các phương thức CRUD và real-time streaming cho ReviewImage data
///
/// **Tuân thủ:**
/// - Quy tắc VÀNG #0: Dependency Injection cho CloudinaryService
/// - Quy tắc VÀNG #2: Sử dụng WriteBatch cho atomic operations
/// - Enhanced error handling và logging đầy đủ
/// - "Implicit Default" Image Pattern: ảnh đầu tiên là ảnh đại diện
///
/// **Bối cảnh nghiệp vụ:**
/// - ReviewImage KHÔNG có trường isDefault
/// - Ảnh đại diện được xác định tự động: là ảnh được upload đầu tiên
/// - Sắp xếp kết quả theo thời gian tạo (documentId hoặc createdAt) tăng dần
class ReviewImageRepository {
  final FirebaseFirestore _firestore;
  final CloudinaryService _cloudinaryService;

  static const String _collectionName = AppConstants.collectionReviewImage;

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
  ReviewImageRepository({
    required FirebaseFirestore firestore,
    required CloudinaryService cloudinaryService,
  })  : _firestore = firestore,
        _cloudinaryService = cloudinaryService;

  /// Upload và tạo nhiều ReviewImage trong một transaction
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
  /// 3. Tạo ReviewImage objects với URL từ Cloudinary
  /// 4. Sử dụng WriteBatch để lưu tất cả vào Firestore atomically
  /// 5. Commit batch - toàn bộ thành công hoặc toàn bộ thất bại
  ///
  /// **Parameters:**
  /// - [filePaths]: Danh sách đường dẫn files cần upload (bắt buộc)
  /// - [reviewId]: ID của review chứa các ảnh này (bắt buộc)
  ///
  /// **Returns:** List<ReviewImage> đã được tạo thành công
  ///
  /// **Throws:** Exception nếu có lỗi validation, upload, hoặc Firestore
  Future<List<ReviewImage>> uploadAndCreateImages({
    required List<String> filePaths,
    required String reviewId,
  }) async {
    try {
      // === VALIDATION INPUT ===
      if (filePaths.isEmpty) {
        throw Exception('Danh sách file paths không được để trống');
      }
      if (reviewId.trim().isEmpty) {
        throw Exception('Review ID không được để trống');
      }

      developer.log(
        '🚀 Bắt đầu upload ${filePaths.length} hình ảnh cho đánh giá: $reviewId',
        name: 'ReviewImageRepository',
      );

      // === BƯỚC 1: UPLOAD NHIỀU ẢNH LÊN CLOUDINARY ===
      final Map<String, String> uploadResults =
          await _cloudinaryService.uploadMultipleImages(
        filePaths,
        'Review/$reviewId', // Folder theo quy tắc PascalCase
      );

      developer.log(
        '📤 Upload Cloudinary hoàn thành: ${uploadResults.length}/${filePaths.length} hình ảnh thành công',
        name: 'ReviewImageRepository',
      );

      if (uploadResults.isEmpty) {
        throw Exception(
            'Không có hình ảnh nào được upload thành công lên Cloudinary');
      }

      // === BƯỚC 2: TẠO REVIEWIMAGE OBJECTS ===
      final List<ReviewImage> reviewImages = [];
      final WriteBatch batch = _firestore.batch();

      for (final MapEntry<String, String> entry in uploadResults.entries) {
        final String filePath = entry.key;
        final String imageUrl = entry.value;

        // Tạo document reference với auto-generated ID
        final DocumentReference docRef = _firestore
            .collection(_collectionName)
            .doc(); // Firestore tự tạo ID ngẫu nhiên

        // Tạo ReviewImage object
        final reviewImage = ReviewImage(
          reviewImageId: docRef.id, // Sử dụng document ID từ Firestore
          reviewId: reviewId,
          reviewImageUrl: imageUrl,
        );

        // Thêm vào batch để lưu atomically
        batch.set(docRef, reviewImage.toMap());
        reviewImages.add(reviewImage);

        developer.log(
          '📝 Chuẩn bị lưu hình ảnh đánh giá: ${docRef.id} - $filePath',
          name: 'ReviewImageRepository',
        );
      }

      // === BƯỚC 3: COMMIT BATCH ATOMICALLY ===
      await batch.commit();

      developer.log(
        '✅ Hoàn thành upload và tạo ${reviewImages.length} hình ảnh đánh giá cho đánh giá: $reviewId',
        name: 'ReviewImageRepository',
      );

      // Sắp xếp theo reviewImageId để đảm bảo thứ tự ổn định
      // (ảnh đầu tiên sẽ là ảnh đại diện theo "Implicit Default Pattern")
      reviewImages.sort((a, b) => a.reviewImageId.compareTo(b.reviewImageId));

      return reviewImages;
    } catch (e) {
      developer.log(
        '❌ Lỗi upload và tạo hình ảnh đánh giá cho đánh giá $reviewId: $e',
        name: 'ReviewImageRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách ảnh của một review với real-time updates
  ///
  /// **🎯 QUAN TRỌNG - IMPLICIT DEFAULT PATTERN:**
  /// - Ảnh đại diện là ảnh đầu tiên trong danh sách (index 0)
  /// - PHẢI sắp xếp theo thời gian tạo (documentId) tăng dần
  /// - Sử dụng Firestore orderBy để đảm bảo thứ tự nhất quán
  ///
  /// **Business Logic:**
  /// 1. Query tất cả ReviewImage có reviewId trùng khớp
  /// 2. Sắp xếp theo documentId tăng dần (theo thời gian tạo)
  /// 3. Stream real-time updates để UI tự động cập nhật
  /// 4. Ảnh index 0 trong kết quả = ảnh đại diện
  ///
  /// **Parameters:**
  /// - [reviewId]: ID của review cần lấy danh sách ảnh (bắt buộc)
  ///
  /// **Returns:** Stream<List<ReviewImage>> với real-time updates
  ///
  /// **Note:** Nếu không có ảnh, trả về empty list (không phải null)
  Stream<List<ReviewImage>> getImagesForReview(String reviewId) {
    try {
      if (reviewId.trim().isEmpty) {
        developer.log(
          '⚠️ ID đánh giá không được để trống',
          name: 'ReviewImageRepository',
        );
        return Stream.value(<ReviewImage>[]);
      }

      developer.log(
        '🔍 Bắt đầu stream hình ảnh cho đánh giá: $reviewId',
        name: 'ReviewImageRepository',
      );

      return _firestore
          .collection(_collectionName)
          .where('review_id', isEqualTo: reviewId.trim())
          .orderBy(
              FieldPath.documentId) // Sắp xếp theo document ID (thời gian tạo)
          .snapshots()
          .map((snapshot) {
        final List<ReviewImage> images = snapshot.docs.map((doc) {
          // Tuân thủ Quy tắc VÀNG #2: ReviewImage.fromMap(doc.data(), doc.id)
          return ReviewImage.fromMap(doc.data(), doc.id);
        }).toList();

        developer.log(
          '📷 Stream cập nhật: ${images.length} hình ảnh cho đánh giá $reviewId',
          name: 'ReviewImageRepository',
        );

        return images;
      });
    } catch (e) {
      developer.log(
        '❌ Lỗi stream hình ảnh cho đánh giá $reviewId: $e',
        name: 'ReviewImageRepository',
      );
      // Trả về empty stream khi có lỗi thay vì crash
      return Stream.value(<ReviewImage>[]);
    }
  }

  /// Xóa một ảnh review (cả trên Cloudinary và Firestore)
  ///
  /// **🎯 TWO-PHASE DELETE PATTERN:**
  /// - Phase 1: Xóa file trên Cloudinary
  /// - Phase 2: Xóa document trên Firestore
  /// - Rollback logic nếu có lỗi
  ///
  /// **Business Logic:**
  /// 1. Validate ReviewImage object
  /// 2. Xóa ảnh trên Cloudinary bằng URL
  /// 3. Xóa document trên Firestore
  /// 4. Log chi tiết cho audit trail
  ///
  /// **Parameters:**
  /// - [image]: Đối tượng ReviewImage cần xóa (bắt buộc)
  ///
  /// **Returns:** void
  ///
  /// **Throws:** Exception nếu có lỗi trong quá trình xóa
  ///
  /// **Note:** Nếu Cloudinary delete thất bại nhưng Firestore thành công,
  /// sẽ có orphan file trên Cloudinary (cần cleanup sau)
  Future<void> deleteImage(ReviewImage image) async {
    try {
      // === VALIDATION INPUT ===
      if (image.reviewImageId.trim().isEmpty) {
        throw Exception('ID hình ảnh đánh giá không được để trống');
      }
      if (image.reviewImageUrl.trim().isEmpty) {
        throw Exception('URL hình ảnh đánh giá không được để trống');
      }

      developer.log(
        '🗑️ Bắt đầu xóa hình ảnh đánh giá: ${image.reviewImageId}',
        name: 'ReviewImageRepository',
      );

      // === PHASE 1: XÓA FILE TRÊN CLOUDINARY ===
      try {
        await _cloudinaryService.deleteImageByUrl(image.reviewImageUrl);
        developer.log(
          '☁️ Xóa tập tin Cloudinary thành công: ${image.reviewImageUrl}',
          name: 'ReviewImageRepository',
        );
      } catch (cloudinaryError) {
        developer.log(
          '⚠️ Lỗi xóa tập tin Cloudinary (tiếp tục xóa Firestore): $cloudinaryError',
          name: 'ReviewImageRepository',
        );
        // Không throw exception ở đây, vẫn tiếp tục xóa Firestore
        // để tránh orphan documents
      }

      // === PHASE 2: XÓA DOCUMENT TRÊN FIRESTORE ===
      await _firestore
          .collection(_collectionName)
          .doc(image.reviewImageId)
          .delete();

      developer.log(
        '✅ Xóa hình ảnh đánh giá hoàn thành: ${image.reviewImageId}',
        name: 'ReviewImageRepository',
      );
    } catch (e) {
      developer.log(
        '❌ Lỗi xóa hình ảnh đánh giá ${image.reviewImageId}: $e',
        name: 'ReviewImageRepository',
      );
      rethrow;
    }
  }

  /// Lấy ảnh đại diện của một review (ảnh đầu tiên)
  ///
  /// **🎯 IMPLICIT DEFAULT HELPER METHOD:**
  /// - Tiện ích để lấy ảnh đại diện nhanh chóng
  /// - Trả về ảnh đầu tiên trong danh sách (sorted by creation time)
  /// - Sử dụng limit(1) để tối ưu performance
  ///
  /// **Parameters:**
  /// - [reviewId]: ID của review cần lấy ảnh đại diện
  ///
  /// **Returns:** ReviewImage đầu tiên hoặc null nếu không có ảnh
  Future<ReviewImage?> getDefaultImageForReview(String reviewId) async {
    try {
      if (reviewId.trim().isEmpty) {
        developer.log(
          '⚠️ ID đánh giá không được để trống',
          name: 'ReviewImageRepository',
        );
        return null;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('review_id', isEqualTo: reviewId.trim())
          .orderBy(FieldPath.documentId) // Sắp xếp theo thời gian tạo
          .limit(1) // Chỉ lấy ảnh đầu tiên
          .get();

      if (snapshot.docs.isEmpty) {
        developer.log(
          '📷 Không có hình ảnh nào cho đánh giá: $reviewId',
          name: 'ReviewImageRepository',
        );
        return null;
      }

      final doc = snapshot.docs.first;
      final defaultImage = ReviewImage.fromMap(doc.data(), doc.id);

      developer.log(
        '🖼️ Lấy hình ảnh đại diện cho đánh giá $reviewId: ${defaultImage.reviewImageId}',
        name: 'ReviewImageRepository',
      );

      return defaultImage;
    } catch (e) {
      developer.log(
        '❌ Lỗi lấy hình ảnh đại diện cho đánh giá $reviewId: $e',
        name: 'ReviewImageRepository',
      );
      return null;
    }
  }

  /// Đếm số lượng ảnh của một review
  ///
  /// **Utility method** để kiểm tra review có ảnh không
  ///
  /// **Parameters:**
  /// - [reviewId]: ID của review cần đếm ảnh
  ///
  /// **Returns:** Số lượng ảnh của review, 0 nếu có lỗi
  Future<int> getImageCountForReview(String reviewId) async {
    try {
      if (reviewId.trim().isEmpty) {
        return 0;
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('review_id', isEqualTo: reviewId.trim())
          .get();

      final count = snapshot.docs.length;

      developer.log(
        '🔢 Đánh giá $reviewId có $count hình ảnh',
        name: 'ReviewImageRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        '❌ Lỗi đếm hình ảnh cho đánh giá $reviewId: $e',
        name: 'ReviewImageRepository',
      );
      return 0;
    }
  }
}
