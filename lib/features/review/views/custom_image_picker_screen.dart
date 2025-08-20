// file: lib/features/review/views/custom_image_picker_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import '../controllers/custom_image_picker_controller.dart';

/// Custom Image Picker Screen với UI/UX giống app thực tế
///
/// Features:
/// - Grid view hiển thị ảnh từ gallery
/// - Checkbox với số thứ tự trên mỗi ảnh
/// - Giới hạn số lượng ảnh có thể chọn
/// - Preview ảnh đã chọn ở bottom bar
class CustomImagePickerScreen extends GetView<CustomImagePickerController> {
  const CustomImagePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _buildAppBar(context),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          );
        }

        if (!controller.hasPermission.value) {
          return _buildNoPermissionView(context);
        }

        if (controller.allAssets.isEmpty) {
          return _buildEmptyView(context);
        }

        return _buildImageGrid(context);
      }),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  /// Build AppBar với counter và nút Xong
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.black,
      leading: IconButton(
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: controller.cancelSelection,
      ),
      title: Obx(() => Text(
            controller.selectedAssets.isEmpty
                ? 'Chọn ảnh'
                : 'Đã chọn ${controller.selectedAssets.length}/${controller.maxImages}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
            ),
          )),
      actions: [
        Obx(() => TextButton(
              onPressed: controller.selectedAssets.isEmpty
                  ? null
                  : controller.confirmSelection,
              child: Text(
                'Xong',
                style: TextStyle(
                  color: controller.selectedAssets.isEmpty
                      ? Colors.grey
                      : Colors.blue,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )),
      ],
    );
  }

  /// Build grid view hiển thị ảnh
  Widget _buildImageGrid(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: controller.allAssets.length,
      itemBuilder: (context, index) {
        final asset = controller.allAssets[index];
        return _buildImageTile(context, asset);
      },
    );
  }

  /// Build mỗi ô ảnh trong grid
  Widget _buildImageTile(BuildContext context, AssetEntity asset) {
    return Obx(() {
      final isSelected = controller.isAssetSelected(asset);
      final order = controller.getAssetOrder(asset);

      return GestureDetector(
        onTap: () => controller.toggleAssetSelection(asset),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Hiển thị ảnh
            Image(
              image: AssetEntityImageProvider(
                asset,
                isOriginal: false,
                thumbnailSize: const ThumbnailSize.square(200),
              ),
              fit: BoxFit.cover,
            ),

            // Overlay khi được chọn
            if (isSelected)
              Container(
                color: Colors.white.withOpacity(0.3),
              ),

            // Checkbox với số thứ tự
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      isSelected ? Colors.blue : Colors.white.withOpacity(0.8),
                  border: Border.all(
                    color: isSelected ? Colors.blue : Colors.grey,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Text(
                          '$order',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : null,
              ),
            ),

            // Video duration nếu có
            if (asset.type == AssetType.video)
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        _formatDuration(asset.duration),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  /// Build bottom bar với preview ảnh đã chọn
  Widget _buildBottomBar(BuildContext context) {
    return Obx(() {
      if (controller.selectedAssets.isEmpty) {
        return const SizedBox.shrink();
      }

      return Container(
        height: 100,
        color: Colors.grey[900],
        child: Column(
          children: [
            // Divider
            Container(
              height: 1,
              color: Colors.grey[800],
            ),

            // Preview ảnh đã chọn
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                itemCount: controller.selectedAssets.length,
                itemBuilder: (context, index) {
                  final asset = controller.selectedAssets[index];
                  return _buildPreviewItem(context, asset, index + 1);
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Build mỗi ảnh preview ở bottom bar
  Widget _buildPreviewItem(BuildContext context, AssetEntity asset, int order) {
    return Container(
      width: 70,
      height: 70,
      margin: const EdgeInsets.only(right: 8),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ảnh preview
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image(
              image: AssetEntityImageProvider(
                asset,
                isOriginal: false,
                thumbnailSize: const ThumbnailSize.square(100),
              ),
              fit: BoxFit.cover,
            ),
          ),

          // Số thứ tự
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.blue,
              ),
              child: Center(
                child: Text(
                  '$order',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          // Nút xóa
          Positioned(
            top: 0,
            left: 0,
            child: GestureDetector(
              onTap: () => controller.toggleAssetSelection(asset),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.6),
                ),
                child: const Icon(
                  Icons.close,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build view khi không có quyền
  Widget _buildNoPermissionView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'Không có quyền truy cập thư viện ảnh',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: controller.requestPermission,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text(
              'Cấp quyền',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Build view khi không có ảnh
  Widget _buildEmptyView(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_outlined,
            size: 80,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text(
            'Không có ảnh nào trong thư viện',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Format duration cho video
  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final minutes = duration.inMinutes;
    final remainingSeconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
