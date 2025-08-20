// file: lib/features/review/controllers/custom_image_picker_controller.dart
import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../../../core/utils/snackbar_helper.dart';

/// Controller cho Custom Image Picker Screen
/// 
/// Quản lý việc load ảnh từ gallery và cho phép chọn nhiều ảnh
/// với UI/UX giống app thực tế (Zalo, Facebook)
class CustomImagePickerController extends GetxController {
  // === CONSTANTS ===
  static const int defaultMaxImages = 5;
  
  // === STATE ===
  final RxBool isLoading = true.obs;
  final RxBool hasPermission = false.obs;
  final RxList<AssetEntity> allAssets = <AssetEntity>[].obs;
  final RxList<AssetEntity> selectedAssets = <AssetEntity>[].obs;
  final RxMap<String, int> selectedOrder = <String, int>{}.obs; // Track order của ảnh được chọn
  
  // === PARAMETERS ===
  int maxImages = defaultMaxImages;
  List<File> existingImages = [];
  
  @override
  void onInit() {
    super.onInit();
    _initializeParameters();
    _requestPermissionAndLoadAssets();
  }
  
  /// Khởi tạo parameters từ arguments
  void _initializeParameters() {
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic>) {
      maxImages = args['maxImages'] ?? defaultMaxImages;
      existingImages = args['currentImages'] ?? [];
      
      developer.log(
        'Khởi tạo CustomImagePicker: maxImages=$maxImages, existingImages=${existingImages.length}',
        name: 'CustomImagePickerController',
      );
    }
  }
  
  /// Xin quyền và load ảnh từ gallery
  Future<void> _requestPermissionAndLoadAssets() async {
    try {
      PermissionStatus status;
      
      if (Platform.isAndroid) {
        // Check Android SDK version để dùng đúng permission
        final deviceInfo = DeviceInfoPlugin();
        final androidInfo = await deviceInfo.androidInfo;
        final sdkInt = androidInfo.version.sdkInt;
        
        developer.log(
          'Android SDK version: $sdkInt',
          name: 'CustomImagePickerController',
        );
        
        if (sdkInt >= 33) {
          // Android 13+ (API 33+) - Sử dụng READ_MEDIA_IMAGES
          status = await Permission.photos.status;
          if (status.isDenied) {
            status = await Permission.photos.request();
          }
        } else {
          // Android 12 và thấp hơn - Sử dụng READ_EXTERNAL_STORAGE
          status = await Permission.storage.status;
          if (status.isDenied) {
            status = await Permission.storage.request();
          }
        }
      } else {
        // iOS - Sử dụng photos permission
        status = await Permission.photos.status;
        if (status.isDenied) {
          status = await Permission.photos.request();
        }
      }
      
      // Xử lý kết quả permission
      if (status.isGranted || status.isLimited) {
        hasPermission.value = true;
        await _loadAssets();
      } else if (status.isPermanentlyDenied) {
        // Người dùng đã từ chối vĩnh viễn
        hasPermission.value = false;
        isLoading.value = false; // QUAN TRỌNG: Dừng loading
        showPermissionDialog();
      } else {
        // Permission bị denied
        hasPermission.value = false;
        isLoading.value = false; // QUAN TRỌNG: Dừng loading
        SnackbarHelper.showWarning(
          title: 'Cần quyền truy cập',
          message: 'Vui lòng cấp quyền truy cập thư viện ảnh để chọn ảnh',
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi xin quyền: $e',
        name: 'CustomImagePickerController',
      );
      isLoading.value = false; // QUAN TRỌNG: Luôn dừng loading khi lỗi
      hasPermission.value = false;
      
      // Hiển thị thông báo lỗi
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xin quyền truy cập thư viện ảnh',
      );
    }
  }
  
  /// Load ảnh từ gallery
  Future<void> _loadAssets() async {
    try {
      isLoading.value = true;
      
      // Lấy album ảnh mặc định (Recent/All photos)
      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: true,
      );
      
      if (albums.isEmpty) {
        developer.log(
          'Không tìm thấy album ảnh nào',
          name: 'CustomImagePickerController',
        );
        return; // finally block sẽ xử lý isLoading
      }
      
      // Lấy ảnh từ album đầu tiên (thường là "Recent" hoặc "All")
      final AssetPathEntity recentAlbum = albums.first;
      
      // Load ảnh (giới hạn 500 ảnh gần nhất)
      final List<AssetEntity> assets = await recentAlbum.getAssetListPaged(
        page: 0,
        size: 500,
      );
      
      allAssets.value = assets;
      
      developer.log(
        'Đã load ${assets.length} ảnh từ gallery',
        name: 'CustomImagePickerController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load ảnh: $e',
        name: 'CustomImagePickerController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải ảnh từ thư viện',
      );
    } finally {
      // QUAN TRỌNG: Luôn dừng loading bất kể thành công hay thất bại
      isLoading.value = false;
    }
  }
  
  /// Toggle chọn/bỏ chọn ảnh
  void toggleAssetSelection(AssetEntity asset) {
    final assetId = asset.id;
    
    if (selectedAssets.contains(asset)) {
      // Bỏ chọn ảnh
      selectedAssets.remove(asset);
      
      // Xóa order và cập nhật lại order cho các ảnh còn lại
      selectedOrder.remove(assetId);
      _updateSelectedOrder();
      
      developer.log(
        'Bỏ chọn ảnh: $assetId. Còn ${selectedAssets.length} ảnh',
        name: 'CustomImagePickerController',
      );
    } else {
      // Kiểm tra giới hạn
      if (selectedAssets.length >= maxImages) {
        SnackbarHelper.showWarning(
          title: 'Đạt giới hạn',
          message: 'Bạn chỉ có thể chọn tối đa $maxImages ảnh',
          duration: const Duration(seconds: 2),
        );
        return;
      }
      
      // Thêm ảnh vào danh sách chọn
      selectedAssets.add(asset);
      selectedOrder[assetId] = selectedAssets.length; // Gán số thứ tự
      
      developer.log(
        'Chọn ảnh: $assetId. Tổng ${selectedAssets.length}/$maxImages',
        name: 'CustomImagePickerController',
      );
    }
  }
  
  /// Cập nhật lại order sau khi bỏ chọn ảnh
  void _updateSelectedOrder() {
    selectedOrder.clear();
    for (int i = 0; i < selectedAssets.length; i++) {
      selectedOrder[selectedAssets[i].id] = i + 1;
    }
  }
  
  /// Kiểm tra xem ảnh có được chọn không
  bool isAssetSelected(AssetEntity asset) {
    return selectedAssets.contains(asset);
  }
  
  /// Lấy số thứ tự của ảnh được chọn
  int? getAssetOrder(AssetEntity asset) {
    return selectedOrder[asset.id];
  }
  
  /// Xác nhận chọn ảnh và trả về
  Future<void> confirmSelection() async {
    if (selectedAssets.isEmpty) {
      SnackbarHelper.showWarning(
        title: 'Chưa chọn ảnh',
        message: 'Vui lòng chọn ít nhất một ảnh',
      );
      return;
    }
    
    try {
      // Convert AssetEntity to File
      final List<File> selectedFiles = [];
      
      for (final asset in selectedAssets) {
        final file = await asset.file;
        if (file != null) {
          selectedFiles.add(file);
        }
      }
      
      developer.log(
        'Đã chọn ${selectedFiles.length} ảnh',
        name: 'CustomImagePickerController',
      );
      
      // Trả về danh sách file đã chọn
      Get.back(result: selectedFiles);
    } catch (e) {
      developer.log(
        'Lỗi convert ảnh: $e',
        name: 'CustomImagePickerController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xử lý ảnh đã chọn',
      );
    }
  }
  
  /// Hiển thị dialog hướng dẫn mở settings
  void showPermissionDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Cần quyền truy cập'),
        content: const Text(
          'Ứng dụng cần quyền truy cập thư viện ảnh để bạn có thể chọn ảnh.\n\n'
          'Vui lòng vào Cài đặt > Quyền > Ảnh và cho phép truy cập.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              openAppSettings(); // Mở settings của app
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text(
              'Mở cài đặt',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
  
  /// Hủy chọn và quay lại
  void cancelSelection() {
    Get.back();
  }
  
  /// Getter để gọi permission dialog từ view
  VoidCallback get requestPermission => showPermissionDialog;
}