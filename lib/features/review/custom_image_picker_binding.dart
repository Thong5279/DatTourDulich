// file: lib/features/review/custom_image_picker_binding.dart
import 'package:get/get.dart';
import 'controllers/custom_image_picker_controller.dart';

/// Binding cho Custom Image Picker
class CustomImagePickerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomImagePickerController>(
      () => CustomImagePickerController(),
    );
  }
}