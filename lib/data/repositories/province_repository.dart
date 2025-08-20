// file: lib/data/repositories/province_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

import '../models/province_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/cloudinary_service.dart';

/// Extension để thêm firstWhereOrNull cho List
extension ListExtensions<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

/// Repository quản lý dữ liệu Province với Firebase Firestore
/// 
/// **Bối cảnh nghiệp vụ:**
/// - Province là dữ liệu tham chiếu cơ bản, ít thay đổi
/// - Việc tạo/sửa/xóa được thực hiện thủ công bởi Admin trên Firebase Console
/// - Repository này tập trung vào **ĐỌC (READ)** dữ liệu với caching để tối ưu performance
/// 
/// **Tuân thủ:**
/// - Enhanced Enum Pattern (không áp dụng vì Province không có enum)
/// - Quy tắc Vàng #2: `Province.fromMap(doc.data(), doc.id)`
/// - Error handling và logging đầy đủ
class ProvinceRepository {
  final FirebaseFirestore _firestore;
  final CloudinaryService _cloudinaryService;
  
  /// Constructor với dependency injection
  ProvinceRepository({
    required FirebaseFirestore firestore,
    required CloudinaryService cloudinaryService,
  }) : _firestore = firestore,
       _cloudinaryService = cloudinaryService;

  /// Collection reference cho Province
  CollectionReference get _provinceRef =>
      _firestore.collection(AppConstants.collectionProvince);

  // === CACHE MECHANISM ===
  
  /// Cache tĩnh để lưu trữ danh sách provinces và tránh gọi Firebase liên tục
  /// Vì dữ liệu Province ít thay đổi, cache này giúp tối ưu performance
  static List<Province>? _cachedProvinces;
  static DateTime? _lastCacheTime;
  
  /// Thời gian cache hợp lệ (5 phút)
  static const Duration _cacheValidDuration = Duration(minutes: 5);

  /// Kiểm tra cache có còn hợp lệ không
  bool get _isCacheValid {
    return _cachedProvinces != null &&
           _lastCacheTime != null &&
           DateTime.now().difference(_lastCacheTime!) < _cacheValidDuration;
  }

  /// Xóa cache để force reload từ Firebase
  static void clearCache() {
    _cachedProvinces = null;
    _lastCacheTime = null;
    developer.log(
      'Province cache đã được xóa',
      name: 'ProvinceRepository',
    );
  }

  // === CORE METHODS ===

  /// Lấy toàn bộ danh sách các tỉnh/thành phố từ collection 'Province'
  /// 
  /// **Features:**
  /// - Sắp xếp theo tên tỉnh (province_name)
  /// - Cơ chế cache đơn giản để tối ưu performance
  /// - Nếu cache hợp lệ, trả về cache ngay lập tức
  /// - Nếu không, gọi Firebase, cập nhật cache, rồi trả về
  /// 
  /// **Returns:** Danh sách Province đã được sắp xếp theo tên
  /// 
  /// **Throws:** Exception nếu có lỗi khi truy cập Firebase
  Future<List<Province>> getAllProvinces() async {
    try {
      // Kiểm tra cache trước
      if (_isCacheValid) {
        developer.log(
          'Trả về provinces từ cache (${_cachedProvinces!.length} items)',
          name: 'ProvinceRepository',
        );
        return List.from(_cachedProvinces!); // Trả về copy để tránh mutation
      }

      developer.log(
        'Cache không hợp lệ, đang tải provinces từ Firebase...',
        name: 'ProvinceRepository',
      );

      // Lấy dữ liệu từ Firebase và sắp xếp theo tên
      final querySnapshot = await _provinceRef
          .orderBy('province_name')
          .get();

      // Chuyển đổi dữ liệu từ Firestore sang Province objects
      // Tuân thủ Quy tắc Vàng #2: Province.fromMap(doc.data(), doc.id)
      final provinces = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Province.fromMap(data, doc.id);
      }).toList();

      // Cập nhật cache
      _cachedProvinces = provinces;
      _lastCacheTime = DateTime.now();

      developer.log(
        'Đã tải thành công ${provinces.length} provinces từ Firebase và cập nhật cache',
        name: 'ProvinceRepository',
      );

      return List.from(provinces); // Trả về copy để tránh mutation
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách provinces: $e',
        name: 'ProvinceRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin của một tỉnh duy nhất dựa vào provinceId
  /// 
  /// **Parameters:**
  /// - [provinceId]: ID của tỉnh cần tìm (ví dụ: 'PROV_HCM', '01')
  /// 
  /// **Returns:** 
  /// - `Province` nếu tìm thấy
  /// - `null` nếu không tìm thấy hoặc provinceId rỗng
  /// 
  /// **Strategy:** 
  /// - Ưu tiên tìm trong cache trước (nếu có)
  /// - Nếu không có trong cache, gọi Firebase trực tiếp
  Future<Province?> getProvinceById(String provinceId) async {
    try {
      if (provinceId.trim().isEmpty) {
        developer.log(
          'Province ID không được để trống',
          name: 'ProvinceRepository',
        );
        return null;
      }

      final trimmedId = provinceId.trim();

      // Thử tìm trong cache trước
      if (_isCacheValid) {
        final cachedProvince = _cachedProvinces!
            .where((p) => p.provinceId == trimmedId)
            .firstOrNull;
        
        if (cachedProvince != null) {
          developer.log(
            'Tìm thấy province $trimmedId trong cache',
            name: 'ProvinceRepository',
          );
          return cachedProvince;
        }
      }

      // Không có trong cache, gọi Firebase trực tiếp
      developer.log(
        'Đang tìm province $trimmedId trên Firebase...',
        name: 'ProvinceRepository',
      );

      final docSnapshot = await _provinceRef.doc(trimmedId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy province với ID: $trimmedId',
          name: 'ProvinceRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      final province = Province.fromMap(data, docSnapshot.id);

      developer.log(
        'Tìm thấy province: ${province.provinceName}',
        name: 'ProvinceRepository',
      );

      return province;
    } catch (e) {
      developer.log(
        'Lỗi lấy province theo ID $provinceId: $e',
        name: 'ProvinceRepository',
      );
      return null;
    }
  }

  /// Cung cấp một stream real-time của toàn bộ danh sách tỉnh/thành phố
  /// 
  /// **Use cases:**
  /// - Khi Admin thay đổi dữ liệu trên Firebase Console
  /// - UI cần cập nhật ngay lập tức khi có thay đổi
  /// - Dropdown/Selection lists cần real-time updates
  /// 
  /// **Note:** Stream này sẽ **bypass cache** để đảm bảo dữ liệu real-time
  /// 
  /// **Returns:** Stream<List<Province>> được sắp xếp theo tên
  Stream<List<Province>> watchAllProvinces() {
    try {
      developer.log(
        'Bắt đầu watch provinces real-time stream',
        name: 'ProvinceRepository',
      );

      return _provinceRef
          .orderBy('province_name')
          .snapshots()
          .map((snapshot) {
        
        // Chuyển đổi documents sang Province objects
        // Tuân thủ Quy tắc Vàng #2: Province.fromMap(doc.data(), doc.id)
        final provinces = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Province.fromMap(data, doc.id);
        }).toList();

        // Cập nhật cache mỗi khi có thay đổi từ stream
        _cachedProvinces = provinces;
        _lastCacheTime = DateTime.now();

        developer.log(
          'Stream provinces cập nhật: ${provinces.length} items',
          name: 'ProvinceRepository',
        );

        return provinces;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo provinces stream: $e',
        name: 'ProvinceRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Province>[]);
    }
  }

  /// Lấy nhiều provinces cùng lúc dựa trên danh sách IDs (giải quyết N+1 query)
  ///
  /// **Parameters:**
  /// - [provinceIds]: Danh sách các province IDs cần lấy
  ///
  /// **Returns:** Danh sách Province tương ứng với các IDs (chỉ trả về những provinces tồn tại)
  ///
  /// **Performance:**
  /// - Sử dụng whereIn query để lấy nhiều provinces trong 1 lần gọi Firebase
  /// - Firestore hỗ trợ tối đa 10 items trong whereIn
  /// - Nếu > 10 items, sẽ chia thành nhiều batch queries
  /// - ƪu tiên tìm trong cache trước khi gọi Firebase
  ///
  /// **Use cases:**
  /// - _loadPopularProvinces() trong HomeController
  /// - Bất kỳ nơi nào cần lấy nhiều provinces cùng lúc
  Future<List<Province>> getProvincesByIds(List<String> provinceIds) async {
    try {
      if (provinceIds.isEmpty) {
        developer.log(
          'Danh sách province IDs trống, trả về danh sách rỗng',
          name: 'ProvinceRepository',
        );
        return [];
      }

      // Lọc bỏ các IDs trống và duplicate
      final cleanIds = provinceIds
          .where((id) => id.trim().isNotEmpty)
          .map((id) => id.trim())
          .toSet()
          .toList();

      if (cleanIds.isEmpty) {
        developer.log(
          'Không có province IDs hợp lệ sau khi lọc',
          name: 'ProvinceRepository',
        );
        return [];
      }

      developer.log(
        'Bắt đầu lấy ${cleanIds.length} provinces: ${cleanIds.join(", ")}',
        name: 'ProvinceRepository',
      );

      // Nếu cache hợp lệ, tìm trong cache trước
      if (_isCacheValid) {
        final cachedResults = <Province>[];
        final missingIds = <String>[];

        for (final id in cleanIds) {
          final cachedProvince = _cachedProvinces!.firstWhereOrNull(
            (p) => p.provinceId == id,
          );
          if (cachedProvince != null) {
            cachedResults.add(cachedProvince);
          } else {
            missingIds.add(id);
          }
        }

        if (missingIds.isEmpty) {
          developer.log(
            'Tất cả ${cleanIds.length} provinces đều có trong cache',
            name: 'ProvinceRepository',
          );
          return cachedResults;
        }

        // Nếu chỉ thiếu 1 vài, lấy những cái thiếu từ Firebase
        if (missingIds.length < cleanIds.length) {
          developer.log(
            'Tìm thấy ${cachedResults.length} trong cache, cần lấy thêm ${missingIds.length} từ Firebase',
            name: 'ProvinceRepository',
          );
          final firebaseResults = await _fetchProvincesByIdsFromFirebase(missingIds);
          return [...cachedResults, ...firebaseResults];
        }
      }

      // Cache không hợp lệ hoặc không đủ, lấy tất cả từ Firebase
      developer.log(
        'Cache không hợp lệ, lấy tất cả từ Firebase',
        name: 'ProvinceRepository',
      );
      return await _fetchProvincesByIdsFromFirebase(cleanIds);
    } catch (e) {
      developer.log(
        'Lỗi lấy provinces theo IDs: $e',
        name: 'ProvinceRepository',
      );
      return [];
    }
  }

  /// Helper method để lấy provinces từ Firebase sử dụng whereIn queries
  ///
  /// **Lưu ý:** Firestore chỉ hỗ trợ tối đa 10 items trong whereIn
  /// Nếu có > 10 items, phương thức này sẽ chia thành các batch queries
  Future<List<Province>> _fetchProvincesByIdsFromFirebase(List<String> ids) async {
    try {
      if (ids.isEmpty) return [];

      final results = <Province>[];
      const batchSize = 10; // Firestore giới hạn whereIn

      // Chia thành các batch 10 items
      for (int i = 0; i < ids.length; i += batchSize) {
        final batchIds = ids.skip(i).take(batchSize).toList();
        
        developer.log(
          'Lấy batch ${(i ~/ batchSize) + 1}: ${batchIds.length} items',
          name: 'ProvinceRepository',
        );

        final querySnapshot = await _provinceRef
            .where(FieldPath.documentId, whereIn: batchIds)
            .get();

        final batchResults = querySnapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Province.fromMap(data, doc.id);
        }).toList();

        results.addAll(batchResults);

        developer.log(
          'Batch hoàn thành: ${batchResults.length}/${batchIds.length} provinces',
          name: 'ProvinceRepository',
        );
      }

      developer.log(
        'Hoàn thành lấy ${results.length}/${ids.length} provinces từ Firebase',
        name: 'ProvinceRepository',
      );

      return results;
    } catch (e) {
      developer.log(
        'Lỗi fetch provinces từ Firebase: $e',
        name: 'ProvinceRepository',
      );
      return [];
    }
  }

  // === UTILITY METHODS ===

  /// Kiểm tra một province có tồn tại không dựa vào ID
  /// 
  /// **Parameters:**
  /// - [provinceId]: ID của tỉnh cần kiểm tra
  /// 
  /// **Returns:** `true` nếu tồn tại, `false` nếu không
  /// 
  /// **Performance:** Sử dụng cache nếu có để tối ưu tốc độ
  Future<bool> isProvinceExists(String provinceId) async {
    try {
      final province = await getProvinceById(provinceId);
      return province != null;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra tồn tại province $provinceId: $e',
        name: 'ProvinceRepository',
      );
      return false;
    }
  }

  /// Tìm kiếm provinces theo tên (case-insensitive)
  /// 
  /// **Parameters:**
  /// - [searchTerm]: Từ khóa tìm kiếm (có thể là một phần của tên)
  /// 
  /// **Returns:** Danh sách Province có tên chứa từ khóa
  /// 
  /// **Note:** Sử dụng cache nếu có để tối ưu performance
  Future<List<Province>> searchProvincesByName(String searchTerm) async {
    try {
      if (searchTerm.trim().isEmpty) {
        return await getAllProvinces();
      }

      final allProvinces = await getAllProvinces();
      final lowercaseSearchTerm = searchTerm.toLowerCase();

      final filteredProvinces = allProvinces
          .where((province) => 
              province.provinceName.toLowerCase().contains(lowercaseSearchTerm))
          .toList();

      developer.log(
        'Tìm kiếm "$searchTerm": ${filteredProvinces.length}/${allProvinces.length} kết quả',
        name: 'ProvinceRepository',
      );

      return filteredProvinces;
    } catch (e) {
      developer.log(
        'Lỗi tìm kiếm provinces với từ khóa "$searchTerm": $e',
        name: 'ProvinceRepository',
      );
      return <Province>[];
    }
  }

  /// Cập nhật ảnh đại diện cho tỉnh thành
  ///
  /// **Chức năng:**
  /// - Upload ảnh mới lên Cloudinary vào thư mục `Province`
  /// - Cập nhật trường `province_image_url` trong Firestore
  /// - Xóa ảnh cũ trên Cloudinary (nếu có) sau khi cập nhật thành công
  /// - Xóa cache để force reload dữ liệu mới
  ///
  /// **Parameters:**
  /// - [provinceId]: ID của tỉnh cần cập nhật ảnh (bắt buộc)
  /// - [filePath]: Đường dẫn file ảnh local cần upload (bắt buộc)
  ///
  /// **Returns:** URL của ảnh mới sau khi upload thành công
  ///
  /// **Throws:** Exception nếu có lỗi trong quá trình upload hoặc cập nhật
  ///
  /// **Business Logic:**
  /// 1. Validate input parameters
  /// 2. Lấy thông tin tỉnh hiện tại để kiểm tra URL ảnh cũ
  /// 3. Upload ảnh mới lên Cloudinary (thư mục `Province`)
  /// 4. Cập nhật Firestore với URL mới
  /// 5. Xóa ảnh cũ trên Cloudinary (nếu có)
  /// 6. Clear cache để đảm bảo dữ liệu được refresh
  Future<String> updateProvinceImageUrl({
    required String provinceId,
    required String filePath,
  }) async {
    try {
      // Validation
      if (provinceId.trim().isEmpty) {
        throw Exception('Province ID không được để trống');
      }
      if (filePath.trim().isEmpty) {
        throw Exception('Đường dẫn file không được để trống');
      }

      final trimmedProvinceId = provinceId.trim();

      developer.log(
        'Bắt đầu cập nhật ảnh cho province: $trimmedProvinceId',
        name: 'ProvinceRepository',
      );

      // Lấy thông tin province hiện tại để kiểm tra ảnh cũ
      final currentProvince = await getProvinceById(trimmedProvinceId);
      if (currentProvince == null) {
        throw Exception('Không tìm thấy tỉnh với ID: $trimmedProvinceId');
      }

      final oldImageUrl = currentProvince.provinceImageUrl;
      developer.log(
        'URL ảnh cũ: ${oldImageUrl ?? "null"}',
        name: 'ProvinceRepository',
      );

      // Upload ảnh mới lên Cloudinary vào thư mục Province
      developer.log(
        'Đang upload ảnh mới lên Cloudinary...',
        name: 'ProvinceRepository',
      );

      // Sử dụng uploadProvinceImage - tự động xử lý folder và fileName
      final newImageUrl = await _cloudinaryService.uploadProvinceImage(
        filePath,
        trimmedProvinceId,
      );

      developer.log(
        'Upload thành công: $newImageUrl',
        name: 'ProvinceRepository',
      );

      // Cập nhật Firestore với URL mới
      await _provinceRef.doc(trimmedProvinceId).update({
        'province_image_url': newImageUrl,
      });

      developer.log(
        'Đã cập nhật Firestore thành công cho province: $trimmedProvinceId',
        name: 'ProvinceRepository',
      );

      // Xóa ảnh cũ trên Cloudinary (nếu có)
      if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
        try {
          await _cloudinaryService.deleteImage(oldImageUrl);
          developer.log(
            'Đã xóa ảnh cũ trên Cloudinary: $oldImageUrl',
            name: 'ProvinceRepository',
          );
        } catch (e) {
          // Log lỗi nhưng không fail toàn bộ operation
          developer.log(
            'Cảnh báo: Không thể xóa ảnh cũ trên Cloudinary: $e',
            name: 'ProvinceRepository',
          );
        }
      }

      // Clear cache để force reload dữ liệu mới
      clearCache();

      developer.log(
        'Hoàn thành cập nhật ảnh cho province: $trimmedProvinceId',
        name: 'ProvinceRepository',
      );

      return newImageUrl;
    } catch (e) {
      developer.log(
        'Lỗi cập nhật ảnh cho province $provinceId: $e',
        name: 'ProvinceRepository',
      );
      rethrow;
    }
  }

  /// Lấy thông tin cache hiện tại (dành cho debugging)
  /// 
  /// **Returns:** Map chứa thông tin về cache
  Map<String, dynamic> getCacheInfo() {
    return {
      'hasCachedData': _cachedProvinces != null,
      'cacheSize': _cachedProvinces?.length ?? 0,
      'lastCacheTime': _lastCacheTime?.toIso8601String(),
      'isCacheValid': _isCacheValid,
      'cacheValidDuration': _cacheValidDuration.inMinutes,
    };
  }
}