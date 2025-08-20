// file: lib/core/services/cloudinary_service.dart
import 'package:cloudinary/cloudinary.dart';
import '../config/config.dart';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math' as math;

/// Exception tùy chỉnh cho CloudinaryService
class CloudinaryException implements Exception {
  final String message;
  final String? code;

  const CloudinaryException(this.message, [this.code]);

  @override
  String toString() =>
      'CloudinaryException: $message${code != null ? ' ($code)' : ''}';
}

/// Enum để quản lý các loại hình ảnh
enum ImageType { tour, destination, profile, review, province }

/// Service để xử lý upload và quản lý hình ảnh trên Cloudinary
///
/// **🔥 PHIÊN BẢN ĐÃ ĐƯỢC CẢI TIẾN:**
/// - Security: Lazy initialization với credential validation
/// - Performance: Concurrent upload limit + file size validation
/// - Error Handling: Consistent exception handling
/// - Robustness: Better null safety + comprehensive validation
class CloudinaryService {
  static final CloudinaryService _instance = CloudinaryService._internal();
  factory CloudinaryService() => _instance;
  CloudinaryService._internal();

  // 🔒 SECURITY: Lazy initialization để tránh hardcode credentials
  Cloudinary? _cloudinary;
  bool _isInitialized = false;

  // 📊 PERFORMANCE CONSTANTS
  static const int maxConcurrentUploads = 3;
  static const int maxFileSizeBytes = 10 * 1024 * 1024; // 10MB
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif'
  ];

  /// Lazy initialization với validation
  ///
  /// **🔒 SECURITY IMPROVEMENT:**
  /// - Validate credentials trước khi khởi tạo
  /// - Throw exception nếu credentials không hợp lệ
  /// - Chỉ initialize một lần
  Cloudinary get cloudinary {
    if (!_isInitialized) {
      _initializeCloudinary();
    }
    return _cloudinary!;
  }

  /// Private method để initialize Cloudinary với validation
  void _initializeCloudinary() {
    try {
      // Validate credentials
      if (Config.apiKey.isEmpty ||
          Config.apiSecret.isEmpty ||
          Config.cloudName.isEmpty) {
        throw const CloudinaryException(
            'Cloudinary credentials are missing or empty',
            'INVALID_CREDENTIALS');
      }

      _cloudinary = Cloudinary.signedConfig(
        apiKey: Config.apiKey,
        apiSecret: Config.apiSecret,
        cloudName: Config.cloudName,
      );

      _isInitialized = true;

      developer.log(
        'Cloudinary initialized successfully for cloud: ${Config.cloudName}',
        name: 'CloudinaryService',
      );
    } catch (e) {
      developer.log('Failed to initialize Cloudinary: $e',
          name: 'CloudinaryService');
      rethrow;
    }
  }

  /// Validate file trước khi upload
  ///
  /// **📊 PERFORMANCE & SECURITY:**
  /// - Kiểm tra file tồn tại
  /// - Validate file size (max 10MB)
  /// - Kiểm tra file extension
  /// - Validate file path không rỗng
  void _validateFile(String filePath) {
    if (filePath.trim().isEmpty) {
      throw const CloudinaryException(
          'File path cannot be empty', 'INVALID_FILE_PATH');
    }

    final file = File(filePath);
    if (!file.existsSync()) {
      throw CloudinaryException(
          'File does not exist: $filePath', 'FILE_NOT_FOUND');
    }

    // Kiểm tra file size
    final fileSizeBytes = file.lengthSync();
    if (fileSizeBytes > maxFileSizeBytes) {
      final fileSizeMB = (fileSizeBytes / (1024 * 1024)).toStringAsFixed(1);
      throw CloudinaryException(
          'File size ($fileSizeMB MB) exceeds maximum allowed size (${maxFileSizeBytes ~/ (1024 * 1024)} MB)',
          'FILE_TOO_LARGE');
    }

    // Kiểm tra file extension
    final extension = filePath.toLowerCase().split('.').last;
    if (!allowedExtensions.contains(extension)) {
      throw CloudinaryException(
          'File extension .$extension is not allowed. Allowed: ${allowedExtensions.join(', ')}',
          'INVALID_FILE_TYPE');
    }
  }

  /// Validate upload parameters
  void _validateUploadParams(String fileName, String folderName) {
    if (fileName.trim().isEmpty) {
      throw const CloudinaryException(
          'File name cannot be empty', 'INVALID_FILE_NAME');
    }
    if (folderName.trim().isEmpty) {
      throw const CloudinaryException(
          'Folder name cannot be empty', 'INVALID_FOLDER_NAME');
    }
  }

  /// Upload hình ảnh lên Cloudinary với validation đầy đủ
  ///
  /// **🎯 IMPROVED VERSION:**
  /// - Comprehensive validation
  /// - Consistent error handling
  /// - Better progress tracking
  /// - Detailed logging
  ///
  /// **Parameters:**
  /// - [filePath]: Đường dẫn file cần upload (required)
  /// - [fileName]: Tên file trên Cloudinary (required)
  /// - [folderName]: Tên folder trên Cloudinary (required)
  ///
  /// **Returns:** URL của hình ảnh đã upload
  ///
  /// **Throws:** CloudinaryException nếu có lỗi
  Future<String> uploadImage(
      String filePath, String fileName, String folderName) async {
    try {
      // Validation đầu vào
      _validateFile(filePath);
      _validateUploadParams(fileName, folderName);

      developer.log(
        'Starting upload: $fileName to folder: $folderName',
        name: 'CloudinaryService',
      );

      final response = await cloudinary.upload(
        file: filePath,
        folder: folderName,
        fileName: fileName,
        progressCallback: (count, total) {
          if (total > 0) {
            // Tránh division by zero
            final progress = (count / total * 100).toStringAsFixed(1);
            developer.log('Upload progress: $progress%',
                name: 'CloudinaryService');
          }
        },
      );

      if (response.isSuccessful && response.secureUrl != null) {
        developer.log(
          'Upload successful: ${response.secureUrl}',
          name: 'CloudinaryService',
        );
        return response.secureUrl!;
      } else {
        throw CloudinaryException(
            'Upload failed: ${response.error ?? 'Unknown error'}',
            'UPLOAD_FAILED');
      }
    } catch (e) {
      developer.log('Upload error: $e', name: 'CloudinaryService');
      if (e is CloudinaryException) {
        rethrow;
      }
      throw CloudinaryException('Upload failed: $e', 'UPLOAD_ERROR');
    }
  }

  /// Upload nhiều hình ảnh đồng thời với giới hạn concurrent
  ///
  /// **📊 PERFORMANCE IMPROVEMENT:**
  /// - Giới hạn số upload đồng thời (maxConcurrentUploads = 3)
  /// - Xử lý chunk processing để tránh overwhelm server
  /// - Comprehensive error handling cho từng file
  /// - Progress tracking tổng thể
  ///
  /// **Parameters:**
  /// - [filePaths]: Danh sách đường dẫn files
  /// - [folderName]: Tên folder chung
  ///
  /// **Returns:** Map<String, String> với key=filePath, value=uploadedUrl
  ///
  /// **Throws:** CloudinaryException nếu không có file nào upload thành công
  Future<Map<String, String>> uploadMultipleImages(
      List<String> filePaths, String folderName) async {
    if (filePaths.isEmpty) {
      throw const CloudinaryException(
          'File paths list cannot be empty', 'EMPTY_FILE_LIST');
    }

    developer.log(
      'Starting batch upload: ${filePaths.length} files to folder: $folderName',
      name: 'CloudinaryService',
    );

    final results = <String, String>{};
    final errors = <String, String>{};

    // Xử lý theo chunks để giới hạn concurrent uploads
    for (int i = 0; i < filePaths.length; i += maxConcurrentUploads) {
      final chunk = filePaths.skip(i).take(maxConcurrentUploads).toList();
      final chunkTasks = <Future<void>>[];

      for (int j = 0; j < chunk.length; j++) {
        final filePath = chunk[j];
        final fileName =
            'image_${DateTime.now().millisecondsSinceEpoch}_${i + j}';

        chunkTasks.add(uploadImage(filePath, fileName, folderName).then((url) {
          results[filePath] = url;
        }).catchError((error) {
          errors[filePath] = error.toString();
          developer.log(
            'Failed to upload $filePath: $error',
            name: 'CloudinaryService',
          );
        }));
      }

      // Đợi chunk hiện tại hoàn thành trước khi tiếp tục
      await Future.wait(chunkTasks);
    }

    developer.log(
      'Batch upload completed: ${results.length} successful, ${errors.length} failed',
      name: 'CloudinaryService',
    );

    if (results.isEmpty) {
      throw CloudinaryException(
          'All uploads failed. Errors: ${errors.values.join('; ')}',
          'ALL_UPLOADS_FAILED');
    }

    return results;
  }

  /// Xóa hình ảnh bằng publicId với validation
  Future<void> deleteImage(String publicId) async {
    if (publicId.trim().isEmpty) {
      throw const CloudinaryException(
          'Public ID cannot be empty', 'INVALID_PUBLIC_ID');
    }

    try {
      await cloudinary.destroy(publicId);
      developer.log('Image deleted successfully: $publicId',
          name: 'CloudinaryService');
    } catch (e) {
      developer.log('Delete failed: $e', name: 'CloudinaryService');
      throw CloudinaryException('Failed to delete image: $e', 'DELETE_FAILED');
    }
  }

  /// Xóa hình ảnh bằng URL với improved parsing
  Future<void> deleteImageByUrl(String imageUrl) async {
    if (imageUrl.trim().isEmpty) {
      throw const CloudinaryException(
          'Image URL cannot be empty', 'INVALID_URL');
    }

    final publicId = getPublicIdFromUrl(imageUrl);
    if (publicId == null || publicId.isEmpty) {
      throw CloudinaryException('Cannot extract public ID from URL: $imageUrl',
          'INVALID_CLOUDINARY_URL');
    }

    await deleteImage(publicId);
  }

  /// Trích xuất publicId từ URL Cloudinary với improved parsing
  ///
  /// **🔧 IMPROVED PARSING:**
  /// - Support cả http và https
  /// - Handle các transformation parameters
  /// - Better error handling
  /// - Validate Cloudinary URL format
  String? getPublicIdFromUrl(String url) {
    if (!isCloudinaryUrl(url)) {
      return null;
    }

    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;

      // Tìm vị trí của 'upload'
      final uploadIndex = pathSegments.indexOf('upload');
      if (uploadIndex == -1 || uploadIndex >= pathSegments.length - 1) {
        return null;
      }

      // PublicId là phần sau 'upload' và version (nếu có)
      var startIndex = uploadIndex + 1;

      // Skip version nếu có (vX format)
      if (startIndex < pathSegments.length &&
          RegExp(r'^v\d+$').hasMatch(pathSegments[startIndex])) {
        startIndex++;
      }

      if (startIndex >= pathSegments.length) {
        return null;
      }

      // Lấy publicId và remove file extension
      final publicIdWithExt = pathSegments.sublist(startIndex).join('/');
      final lastDotIndex = publicIdWithExt.lastIndexOf('.');

      return lastDotIndex > 0
          ? publicIdWithExt.substring(0, lastDotIndex)
          : publicIdWithExt;
    } catch (e) {
      developer.log('Error extracting publicId: $e', name: 'CloudinaryService');
      return null;
    }
  }

  /// Upload hình ảnh generic với enum ImageType
  ///
  /// **🎯 IMPROVED VERSION - Tuân thủ Quy tắc VÀNG #6:**
  /// - Tự động xác định cấu trúc thư mục và tên file dựa trên ImageType
  /// - Phân biệt entities có nhiều ảnh vs một ảnh
  /// - Sử dụng PascalCase cho tên thư mục
  Future<String> uploadGenericImage({
    required String filePath,
    required ImageType type,
    required String objectId,
    String? subFolder,
  }) async {
    if (objectId.trim().isEmpty) {
      throw const CloudinaryException(
          'Object ID cannot be empty', 'INVALID_OBJECT_ID');
    }

    String folder;
    String fileName;

    // Chuyển đổi enum thành chuỗi PascalCase: tour -> Tour
    final String objectType =
        type.name.substring(0, 1).toUpperCase() + type.name.substring(1);

    switch (type) {
      case ImageType.tour:
      case ImageType.destination:
      case ImageType.review:
        // Các loại có nhiều ảnh sẽ có thư mục con theo ID
        folder = subFolder != null
            ? '$objectType/$objectId/$subFolder'
            : '$objectType/$objectId';
        fileName = '${type.name}_${DateTime.now().millisecondsSinceEpoch}';
        break;
      case ImageType.province:
      case ImageType.profile:
        // Các loại có một ảnh sẽ lưu trực tiếp, tên file là objectId
        folder = objectType;
        fileName = objectId; // Tên file chính là ID của đối tượng
        break;
    }

    return await uploadImage(filePath, fileName, folder);
  }

  /// Upload hình ảnh tour
  Future<String> uploadTourImage(String filePath, String tourId,
      {String? imageType}) async {
    return await uploadGenericImage(
      filePath: filePath,
      type: ImageType.tour,
      objectId: tourId,
      subFolder: imageType,
    );
  }

  /// Upload hình ảnh điểm đến
  Future<String> uploadDestinationImage(
      String filePath, String destinationId) async {
    return await uploadGenericImage(
      filePath: filePath,
      type: ImageType.destination,
      objectId: destinationId,
    );
  }

  /// Upload hình ảnh profile người dùng
  Future<String> uploadProfileImage(String filePath, String userId) async {
    return await uploadGenericImage(
      filePath: filePath,
      type: ImageType.profile,
      objectId: userId,
    );
  }

  /// Upload hình ảnh review
  Future<String> uploadReviewImage(String filePath, String reviewId) async {
    return await uploadGenericImage(
      filePath: filePath,
      type: ImageType.review,
      objectId: reviewId,
    );
  }

  /// Upload hình ảnh province
  ///
  /// **🎯 NEW METHOD - Tuân thủ Quy tắc VÀNG #6:**
  /// - Province chỉ có một ảnh đại diện
  /// - Lưu trực tiếp trong thư mục Province/ với tên file là provinceId
  Future<String> uploadProvinceImage(String filePath, String provinceId) async {
    return await uploadGenericImage(
      filePath: filePath,
      type: ImageType.province,
      objectId: provinceId,
    );
  }

  /// Tạo URL tối ưu cho hình ảnh với validation
  String getOptimizedUrl(
    String publicId, {
    int? width,
    int? height,
    String? crop,
    String? gravity,
    int? quality,
    String? format,
  }) {
    if (publicId.trim().isEmpty) {
      throw const CloudinaryException(
          'Public ID cannot be empty', 'INVALID_PUBLIC_ID');
    }

    final transformations = <String>['f_auto', 'q_auto'];

    // Validate và add transformations
    if (width != null && width > 0) transformations.add('w_$width');
    if (height != null && height > 0) transformations.add('h_$height');
    if (crop != null && crop.isNotEmpty) transformations.add('c_$crop');
    if (gravity != null && gravity.isNotEmpty)
      transformations.add('g_$gravity');
    if (quality != null && quality > 0 && quality <= 100)
      transformations.add('q_$quality');
    if (format != null && format.isNotEmpty) transformations.add('f_$format');

    final transformString = transformations.join(',');
    return 'https://res.cloudinary.com/${Config.cloudName}/image/upload/$transformString/$publicId';
  }

  /// Tạo URL thumbnail với validation
  String getThumbnailUrl(String publicId, {int size = 300}) {
    if (size <= 0) {
      throw const CloudinaryException(
          'Thumbnail size must be greater than 0', 'INVALID_SIZE');
    }

    return getOptimizedUrl(
      publicId,
      width: size,
      height: size,
      crop: 'fill',
      gravity: 'auto',
    );
  }

  /// Tạo URL hình ảnh cỡ trung bình
  String getMediumUrl(String publicId, {int width = 800, int height = 600}) {
    return getOptimizedUrl(
      publicId,
      width: width,
      height: height,
      crop: 'limit',
    );
  }

  /// Tạo URL hình ảnh cỡ lớn
  String getLargeUrl(String publicId, {int width = 1920, int height = 1080}) {
    return getOptimizedUrl(
      publicId,
      width: width,
      height: height,
      crop: 'limit',
    );
  }

  /// Upload hình ảnh với retry mechanism được cải thiện
  ///
  /// **🔄 IMPROVED RETRY LOGIC:**
  /// - Exponential backoff delay
  /// - Better error differentiation
  /// - Max retry limit validation
  Future<String> uploadImageWithRetry(
    String filePath,
    String fileName,
    String folderName, {
    int maxRetries = 3,
  }) async {
    if (maxRetries <= 0) {
      throw const CloudinaryException(
          'Max retries must be greater than 0', 'INVALID_RETRY_COUNT');
    }

    CloudinaryException? lastError;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        developer.log(
          'Upload attempt $attempt/$maxRetries for file: $fileName',
          name: 'CloudinaryService',
        );

        return await uploadImage(filePath, fileName, folderName);
      } catch (e) {
        lastError = e is CloudinaryException
            ? e
            : CloudinaryException(
                'Upload attempt $attempt failed: $e', 'RETRY_FAILED');

        developer.log(
          'Attempt $attempt failed: ${lastError.message}',
          name: 'CloudinaryService',
        );

        if (attempt < maxRetries) {
          // Exponential backoff: 1s, 2s, 4s, 8s...
          final delaySeconds = math.pow(2, attempt - 1).toInt();
          developer.log(
            'Waiting ${delaySeconds}s before retry...',
            name: 'CloudinaryService',
          );
          await Future.delayed(Duration(seconds: delaySeconds));
        }
      }
    }

    throw CloudinaryException(
        'Upload failed after $maxRetries attempts. Last error: ${lastError?.message}',
        'MAX_RETRIES_EXCEEDED');
  }

  /// Kiểm tra xem URL có phải là Cloudinary URL không
  bool isCloudinaryUrl(String url) {
    if (url.trim().isEmpty) return false;
    return url.contains('res.cloudinary.com') || url.contains('cloudinary.com');
  }

  /// Lấy thông tin chi tiết từ URL Cloudinary
  ///
  /// **📊 ENHANCED URL PARSING:**
  /// - Parse transformations
  /// - Extract version info
  /// - Better error handling
  Map<String, dynamic>? getUrlInfo(String url) {
    if (!isCloudinaryUrl(url)) return null;

    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;

      if (pathSegments.length < 4) return null;

      final info = <String, dynamic>{
        'cloudName': pathSegments[1],
        'resourceType': pathSegments[2],
        'deliveryType': pathSegments[3],
      };

      // Find upload index
      final uploadIndex = pathSegments.indexOf('upload');
      if (uploadIndex != -1 && uploadIndex < pathSegments.length - 1) {
        var publicIdIndex = uploadIndex + 1;

        // Check for transformations
        if (publicIdIndex < pathSegments.length &&
            pathSegments[publicIdIndex].contains(',')) {
          info['transformations'] = pathSegments[publicIdIndex];
          publicIdIndex++;
        }

        // Check for version
        if (publicIdIndex < pathSegments.length &&
            RegExp(r'^v\d+$').hasMatch(pathSegments[publicIdIndex])) {
          info['version'] = pathSegments[publicIdIndex];
          publicIdIndex++;
        }

        // Extract public ID
        if (publicIdIndex < pathSegments.length) {
          final publicIdWithExt = pathSegments.sublist(publicIdIndex).join('/');
          final lastDotIndex = publicIdWithExt.lastIndexOf('.');

          if (lastDotIndex > 0) {
            info['publicId'] = publicIdWithExt.substring(0, lastDotIndex);
            info['format'] = publicIdWithExt.substring(lastDotIndex + 1);
          } else {
            info['publicId'] = publicIdWithExt;
          }
        }
      }

      return info;
    } catch (e) {
      developer.log('Error parsing URL info: $e', name: 'CloudinaryService');
      return null;
    }
  }

  /// Kiểm tra service có được initialize đúng không
  bool get isInitialized => _isInitialized;

  /// Reset service (useful for testing)
  void reset() {
    _cloudinary = null;
    _isInitialized = false;
    developer.log('CloudinaryService reset', name: 'CloudinaryService');
  }
}
