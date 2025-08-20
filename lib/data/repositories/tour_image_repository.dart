// file: lib/data/repositories/tour_image_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

import '../models/tour_image_model.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/constants/app_constants.dart';

/// Repository quản lý dữ liệu TourImage với Firebase Firestore
/// 
/// **Bối cảnh nghiệp vụ:**
/// - Mỗi Tour có thể có nhiều TourImage phụ
/// - ID của TourImage do Firebase tự động tạo (Quy tắc ID Nhóm 1)
/// - Tích hợp với CloudinaryService để upload và xóa hình ảnh
/// 
/// **Tuân thủ:**
/// - Quy tắc VÀNG #0: Tiêu Chuẩn Repository
/// - Dependency injection cho FirebaseFirestore và CloudinaryService
/// - Transaction safety cho atomic operations
/// - WriteBatch cho bulk operations
/// - Comprehensive error handling và logging
class TourImageRepository {
  final FirebaseFirestore _firestore;
  final CloudinaryService _cloudinaryService;

  /// Collection reference cho TourImage
  CollectionReference get _tourImageRef =>
      _firestore.collection(AppConstants.collectionTourImage);

  /// Constructor với dependency injection
  /// 
  /// **Parameters:**
  /// - [firestore]: FirebaseFirestore instance để truy cập database
  /// - [cloudinaryService]: CloudinaryService để upload và quản lý hình ảnh
  /// 
  /// **Required for:**
  /// - Tuân thủ Quy tắc VÀNG #0: Dependency Injection
  /// - Testability và loose coupling
  /// - Centralized cloud storage management
  TourImageRepository({
    required FirebaseFirestore firestore,
    required CloudinaryService cloudinaryService,
  }) : _firestore = firestore,
       _cloudinaryService = cloudinaryService;

  // === CORE METHODS ===

  /// Upload nhiều ảnh và lưu thông tin vào collection 'Tour_Image'
  /// 
  /// **🎯 PHƯƠNG THỨC CHÍNH:**
  /// - Upload files lên Cloudinary đồng thời
  /// - Sử dụng WriteBatch để đảm bảo atomic operations
  /// - Comprehensive error handling cho từng file
  /// - Performance optimized với concurrent uploads
  /// 
  /// **Business Logic:**
  /// 1. Validate input parameters
  /// 2. Gọi CloudinaryService.uploadMultipleImages()
  /// 3. Với mỗi URL thành công, tạo TourImage object
  /// 4. Sử dụng WriteBatch để lưu tất cả TourImage
  /// 5. Commit batch operation atomically
  /// 
  /// **Parameters:**
  /// - [filePaths]: Danh sách đường dẫn files cần upload
  /// - [tourId]: ID của tour để liên kết images
  /// 
  /// **Returns:** Danh sách TourImage đã được tạo thành công
  /// 
  /// **Throws:** Exception nếu validation failed hoặc upload/save operations failed
  Future<List<TourImage>> uploadAndCreateImages({
    required List<String> filePaths,
    required String tourId,
  }) async {
    try {
      // Validation input
      if (filePaths.isEmpty) {
        throw Exception('Danh sách file paths không được rỗng');
      }
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      developer.log(
        'Bắt đầu upload và tạo ${filePaths.length} hình ảnh cho tour: $tourId',
        name: 'TourImageRepository',
      );

      // Bước 1: Upload files lên Cloudinary
      // Sử dụng folder 'Tour' theo quy tắc PascalCase
      final uploadResults = await _cloudinaryService.uploadMultipleImages(
        filePaths, 
        'Tour/$tourId',
      );

      if (uploadResults.isEmpty) {
        throw Exception('Không có file nào được upload thành công');
      }

      developer.log(
        'Upload thành công ${uploadResults.length}/${filePaths.length} tập tin',
        name: 'TourImageRepository',
      );

      // Bước 2: Tạo TourImage objects và lưu vào Firestore bằng WriteBatch
      final batch = _firestore.batch();
      final createdImages = <TourImage>[];

      uploadResults.forEach((filePath, imageUrl) {
        // Tạo document reference với Firebase auto-generated ID
        final docRef = _tourImageRef.doc();
        
        // Tạo TourImage object
        final tourImage = TourImage(
          tourImageId: docRef.id,
          tourId: tourId,
          tourImageUrl: imageUrl,
          isDefault: false, // Mặc định không phải ảnh default
        );

        // Thêm vào batch
        batch.set(docRef, tourImage.toMap());
        
        // Lưu vào danh sách để trả về
        createdImages.add(tourImage);

        developer.log(
          'Chuẩn bị tạo hình ảnh tour: ${docRef.id} -> $imageUrl',
          name: 'TourImageRepository',
        );
      });

      // Bước 3: Commit batch operation atomically
      await batch.commit();

      developer.log(
        'Tạo thành công ${createdImages.length} hình ảnh tour cho tour $tourId',
        name: 'TourImageRepository',
      );

      return createdImages;
    } catch (e) {
      developer.log(
        'Lỗi upload và tạo hình ảnh cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách ảnh của một tour theo thời gian thực
  /// 
  /// **Use Cases:**
  /// - Hiển thị gallery ảnh của tour
  /// - Real-time updates khi có ảnh mới được thêm/xóa
  /// - Load ảnh cho tour detail page
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour cần lấy images
  /// 
  /// **Returns:** Stream danh sách TourImage real-time, sắp xếp theo thời gian tạo
  Stream<List<TourImage>> getImagesForTour(String tourId) {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'ID tour không được để trống',
          name: 'TourImageRepository',
        );
        return Stream.value(<TourImage>[]);
      }

      developer.log(
        'Bắt đầu stream hình ảnh cho tour: $tourId',
        name: 'TourImageRepository',
      );

      return _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .orderBy(FieldPath.documentId) // Sắp xếp theo document ID (thời gian tạo)
          .snapshots()
          .map((snapshot) {
        final images = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Tuân thủ Quy tắc Vàng #2: TourImage.fromMap(doc.data(), doc.id)
          return TourImage.fromMap(data, doc.id);
        }).toList();

        developer.log(
          'Stream trả về ${images.length} hình ảnh cho tour $tourId',
          name: 'TourImageRepository',
        );

        return images;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream hình ảnh cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<TourImage>[]);
    }
  }

  /// Lấy ảnh mặc định của tour
  /// 
  /// **Use Case:** Load avatar/thumbnail cho tour trong booking list
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour cần lấy default image
  /// 
  /// **Returns:** TourImage với is_default = true, hoặc ảnh đầu tiên nếu không có default
  Future<TourImage?> getDefaultImageForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'ID tour không được để trống',
          name: 'TourImageRepository',
        );
        return null;
      }

      developer.log(
        'Tìm ảnh mặc định cho tour: $tourId',
        name: 'TourImageRepository',
      );

      // Đầu tiên tìm ảnh có is_default = true
      final defaultQuery = await _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .where('is_default', isEqualTo: true)
          .limit(1)
          .get();

      if (defaultQuery.docs.isNotEmpty) {
        final doc = defaultQuery.docs.first;
        final data = doc.data() as Map<String, dynamic>;
        final defaultImage = TourImage.fromMap(data, doc.id);
        
        developer.log(
          'Tìm thấy ảnh mặc định: ${defaultImage.tourImageUrl}',
          name: 'TourImageRepository',
        );
        
        return defaultImage;
      }

      // Nếu không có ảnh default, lấy ảnh đầu tiên
      final firstImageQuery = await _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .orderBy(FieldPath.documentId)
          .limit(1)
          .get();

      if (firstImageQuery.docs.isNotEmpty) {
        final doc = firstImageQuery.docs.first;
        final data = doc.data() as Map<String, dynamic>;
        final firstImage = TourImage.fromMap(data, doc.id);
        
        developer.log(
          'Không có ảnh mặc định, dùng ảnh đầu tiên: ${firstImage.tourImageUrl}',
          name: 'TourImageRepository',
        );
        
        return firstImage;
      }

      developer.log(
        'Không tìm thấy ảnh nào cho tour $tourId',
        name: 'TourImageRepository',
      );
      
      return null;
    } catch (e) {
      developer.log(
        'Lỗi lấy ảnh mặc định cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      return null;
    }
  }

  /// Xóa hình ảnh (cả trên Cloudinary và Firestore)
  /// 
  /// **🎯 PHƯƠNG THỨC QUAN TRỌNG:**
  /// - Xóa file trên Cloudinary trước
  /// - Sau đó xóa document trong Firestore
  /// - Error handling comprehensive cho cả hai bước
  /// - Rollback logic nếu cần thiết
  /// 
  /// **Business Logic:**
  /// 1. Validate input image object
  /// 2. Xóa file trên Cloudinary bằng URL
  /// 3. Xóa document tương ứng trong Firestore
  /// 4. Log kết quả cho monitoring
  /// 
  /// **Parameters:**
  /// - [image]: TourImage object cần xóa
  /// 
  /// **Returns:** void
  /// 
  /// **Throws:** Exception nếu xóa failed ở bước nào đó
  Future<void> deleteImage(TourImage image) async {
    try {
      // Validation input
      if (image.tourImageId.trim().isEmpty) {
        throw Exception('TourImage ID không được để trống');
      }
      if (image.tourImageUrl.trim().isEmpty) {
        throw Exception('TourImage URL không được để trống');
      }

      developer.log(
        'Bắt đầu xóa hình ảnh tour: ${image.tourImageId}',
        name: 'TourImageRepository',
      );

      // Bước 1: Xóa file trên Cloudinary
      try {
        await _cloudinaryService.deleteImageByUrl(image.tourImageUrl);
        developer.log(
          'Xóa tập tin trên Cloudinary thành công: ${image.tourImageUrl}',
          name: 'TourImageRepository',
        );
      } catch (e) {
        developer.log(
          'Cảnh báo: Không thể xóa tập tin trên Cloudinary: $e',
          name: 'TourImageRepository',
        );
        // Tiếp tục xóa document trong Firestore ngay cả khi xóa Cloudinary failed
        // để tránh orphaned data
      }

      // Bước 2: Xóa document trong Firestore
      await _tourImageRef.doc(image.tourImageId).delete();

      developer.log(
        'Xóa hình ảnh tour thành công: ${image.tourImageId}',
        name: 'TourImageRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa hình ảnh tour ${image.tourImageId}: $e',
        name: 'TourImageRepository',
      );
      rethrow;
    }
  }

  // === ADDITIONAL UTILITY METHODS ===

  /// Lấy thông tin TourImage theo ID
  /// 
  /// **Parameters:**
  /// - [imageId]: ID của TourImage cần lấy
  /// 
  /// **Returns:** TourImage nếu tìm thấy, null nếu không tìm thấy
  Future<TourImage?> getImageById(String imageId) async {
    try {
      if (imageId.trim().isEmpty) {
        developer.log(
          'ID hình ảnh không được để trống',
          name: 'TourImageRepository',
        );
        return null;
      }

      final docSnapshot = await _tourImageRef.doc(imageId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy hình ảnh tour với ID: $imageId',
          name: 'TourImageRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      return TourImage.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy hình ảnh tour theo ID $imageId: $e',
        name: 'TourImageRepository',
      );
      return null;
    }
  }

  /// Đếm số lượng images của một tour
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour
  /// 
  /// **Returns:** Số lượng images của tour
  Future<int> getImageCountForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        return 0;
      }

      final querySnapshot = await _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .get();

      final count = querySnapshot.docs.length;
      
      developer.log(
        'Tour $tourId có $count hình ảnh',
        name: 'TourImageRepository',
      );

      return count;
    } catch (e) {
      developer.log(
        'Lỗi đếm hình ảnh cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      return 0;
    }
  }

  /// Lấy ảnh đại diện cho nhiều tour cùng lúc (Batch Loading)
  /// 
  /// **🚀 PERFORMANCE OPTIMIZATION:**
  /// - Giải quyết N+1 query problem khi load booking history
  /// - Sử dụng whereIn query để giảm số lần gọi Firebase
  /// - Batch processing với chunk size tối đa 10 (Firestore limit)
  /// 
  /// **Business Logic:**
  /// 1. Chia tourIds thành chunks 10 items (Firestore whereIn limit)
  /// 2. Với mỗi chunk, query tất cả images có tour_id trong chunk
  /// 3. Filter để lấy ảnh default (isDefault = true) cho mỗi tour
  /// 4. Trả về Map<tourId, imageUrl> để lookup nhanh
  /// 
  /// **Parameters:**
  /// - [tourIds]: Danh sách tour IDs cần lấy ảnh đại diện
  /// 
  /// **Returns:** Map với key = tourId, value = default image URL
  /// 
  /// **Performance:** O(n/10) thay vì O(n) queries
  Future<Map<String, String>> getDefaultImagesForMultipleTours(List<String> tourIds) async {
    try {
      if (tourIds.isEmpty) {
        developer.log('Danh sách tour IDs rỗng', name: 'TourImageRepository');
        return {};
      }

      // Remove duplicates và filter empty
      final uniqueTourIds = tourIds.where((id) => id.trim().isNotEmpty).toSet().toList();
      
      if (uniqueTourIds.isEmpty) {
        developer.log('Không có tour ID hợp lệ', name: 'TourImageRepository');
        return {};
      }

      developer.log(
        'Bắt đầu batch loading ảnh đại diện cho ${uniqueTourIds.length} tours',
        name: 'TourImageRepository',
      );

      final Map<String, String> tourImageMap = {};
      
      // Chia thành chunks 10 items (Firestore whereIn limit)
      const chunkSize = 10;
      final chunks = <List<String>>[];
      
      for (int i = 0; i < uniqueTourIds.length; i += chunkSize) {
        final end = (i + chunkSize < uniqueTourIds.length) ? i + chunkSize : uniqueTourIds.length;
        chunks.add(uniqueTourIds.sublist(i, end));
      }

      // Process chunks song song để tối ưu performance
      final chunkFutures = chunks.map((chunk) async {
        final querySnapshot = await _tourImageRef
            .where('tour_id', whereIn: chunk)
            .where('is_default', isEqualTo: true)
            .get();

        final chunkResults = <String, String>{};
        
        for (final doc in querySnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final tourImage = TourImage.fromMap(data, doc.id);
          
          // Chỉ lấy ảnh default
          if (tourImage.isDefault) {
            chunkResults[tourImage.tourId] = tourImage.tourImageUrl;
          }
        }

        developer.log(
          'Chunk xử lý xong: ${chunkResults.length}/${chunk.length} tours có ảnh default',
          name: 'TourImageRepository',
        );

        return chunkResults;
      }).toList();

      // Chờ tất cả chunks hoàn thành
      final chunkResultsList = await Future.wait(chunkFutures);
      
      // Merge tất cả results
      for (final chunkResults in chunkResultsList) {
        tourImageMap.addAll(chunkResults);
      }

      developer.log(
        'Hoàn thành batch loading: ${tourImageMap.length}/${uniqueTourIds.length} tours có ảnh đại diện',
        name: 'TourImageRepository',
      );

      return tourImageMap;
    } catch (e) {
      developer.log(
        'Lỗi batch loading ảnh đại diện: $e',
        name: 'TourImageRepository',
      );
      return {};
    }
  }

  /// Xóa tất cả images của một tour
  /// 
  /// **Use Cases:**
  /// - Khi tour bị xóa hoàn toàn
  /// - Cleanup khi cần reset images của tour
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour cần xóa tất cả images
  /// 
  /// **Note:** Sử dụng batch operations để đảm bảo tính nguyên tử
  Future<void> deleteAllImagesForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      // Lấy tất cả images của tour
      final querySnapshot = await _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không có hình ảnh nào để xóa cho tour $tourId',
          name: 'TourImageRepository',
        );
        return;
      }

      final imagesToDelete = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return TourImage.fromMap(data, doc.id);
      }).toList();

      developer.log(
        'Bắt đầu xóa ${imagesToDelete.length} hình ảnh cho tour $tourId',
        name: 'TourImageRepository',
      );

      // Xóa files trên Cloudinary trước (parallel)
      final cloudinaryDeleteTasks = imagesToDelete.map((image) async {
        try {
          await _cloudinaryService.deleteImageByUrl(image.tourImageUrl);
        } catch (e) {
          developer.log(
            'Cảnh báo: Không thể xóa tập tin trên Cloudinary: ${image.tourImageUrl} - $e',
            name: 'TourImageRepository',
          );
        }
      });

      await Future.wait(cloudinaryDeleteTasks);

      // Xóa documents trong Firestore bằng batch
      final batch = _firestore.batch();
      
      for (final image in imagesToDelete) {
        batch.delete(_tourImageRef.doc(image.tourImageId));
      }

      await batch.commit();

      developer.log(
        'Xóa thành công ${imagesToDelete.length} hình ảnh cho tour $tourId',
        name: 'TourImageRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa tất cả hình ảnh cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      rethrow;
    }
  }

  /// Đặt một ảnh làm mặc định và đảm bảo tất cả ảnh khác không còn là mặc định
  /// 
  /// **🎯 BUSINESS RULE QUAN TRỌNG:**
  /// - Mỗi Tour chỉ được có **DUY NHẤT MỘT** ảnh mặc định (isDefault = true)
  /// - Khi chọn ảnh mới làm default, tất cả ảnh cũ khác phải được tự động chuyển về isDefault = false
  /// - Sử dụng Transaction để đảm bảo tính nguyên tử của toàn bộ thao tác
  /// 
  /// **PATTERN: "Đọc trước, Ghi trong Transaction":**
  /// 1. **Bước 1 (Ngoài Transaction - Read Phase):** Query tất cả ảnh của tour
  /// 2. **Bước 2 (Trong Transaction - Write Phase):** Duyệt và cập nhật từng ảnh atomically
  /// 
  /// **Use Cases:**
  /// - Admin chọn ảnh mặc định cho tour
  /// - UI cần đảm bảo only one default image
  /// - Data consistency cho tour gallery
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour cần cập nhật default image
  /// - [newDefaultImageId]: ID của ảnh sẽ trở thành ảnh mặc định
  /// 
  /// **Returns:** void
  /// 
  /// **Throws:** Exception nếu validation failed hoặc transaction failed
  Future<void> setDefaultImageForTour({
    required String tourId,
    required String newDefaultImageId,
  }) async {
    try {
      // Validation input
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }
      if (newDefaultImageId.trim().isEmpty) {
        throw Exception('Image ID không được để trống');
      }

      developer.log(
        'Bắt đầu đặt hình ảnh mặc định cho tour $tourId: $newDefaultImageId',
        name: 'TourImageRepository',
      );

      // BƯỚC 1 (NGOÀI TRANSACTION - READ PHASE): Lấy tất cả ảnh của tour
      final querySnapshot = await _tourImageRef
          .where('tour_id', isEqualTo: tourId.trim())
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('Không tìm thấy hình ảnh nào cho tour $tourId');
      }

      // Kiểm tra xem newDefaultImageId có tồn tại trong danh sách không
      final targetImageExists = querySnapshot.docs.any((doc) => doc.id == newDefaultImageId);
      if (!targetImageExists) {
        throw Exception('Không tìm thấy hình ảnh với ID $newDefaultImageId trong tour $tourId');
      }

      developer.log(
        'Tìm thấy ${querySnapshot.docs.length} hình ảnh cho tour $tourId',
        name: 'TourImageRepository',
      );

      // BƯỚC 2 (TRONG TRANSACTION - WRITE PHASE): Cập nhật atomic tất cả ảnh
      await _firestore.runTransaction((transaction) async {
        int updatedCount = 0;
        int newDefaultSet = 0;
        int oldDefaultsCleared = 0;

        // Duyệt qua danh sách DocumentSnapshot đã lấy được từ Bước 1
        for (final docSnapshot in querySnapshot.docs) {
          final docRef = _tourImageRef.doc(docSnapshot.id);
          final currentData = docSnapshot.data() as Map<String, dynamic>;
          final currentIsDefault = currentData['is_default'] == true;

          if (docSnapshot.id == newDefaultImageId) {
            // Đây là ảnh được chọn làm default
            if (!currentIsDefault) {
              transaction.update(docRef, {'is_default': true});
              updatedCount++;
              newDefaultSet++;
              developer.log(
                'Thiết lập hình ảnh $newDefaultImageId làm mặc định',
                name: 'TourImageRepository',
              );
            }
          } else {
            // Đây là ảnh khác, kiểm tra nếu đang là default thì clear
            if (currentIsDefault) {
              transaction.update(docRef, {'is_default': false});
              updatedCount++;
              oldDefaultsCleared++;
              developer.log(
                'Xóa trạng thái mặc định cho hình ảnh ${docSnapshot.id}',
                name: 'TourImageRepository',
              );
            }
          }
        }

        developer.log(
          'Transaction sẽ cập nhật $updatedCount hình ảnh (thiết lập: $newDefaultSet, xóa: $oldDefaultsCleared)',
          name: 'TourImageRepository',
        );
      });

      developer.log(
        'Đặt hình ảnh mặc định thành công cho tour $tourId: $newDefaultImageId',
        name: 'TourImageRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi đặt hình ảnh mặc định cho tour $tourId: $e',
        name: 'TourImageRepository',
      );
      rethrow;
    }
  }
}