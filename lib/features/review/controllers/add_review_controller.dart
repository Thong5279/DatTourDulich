// file: lib/features/review/controllers/add_review_controller.dart
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:developer' as developer;
import 'dart:io';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/review_image_repository.dart';
import '../../../data/repositories/trip_repository.dart';
import '../../../data/models/review_model.dart';
import '../../main/main_controller.dart';

/// Controller xử lý logic thêm đánh giá tour
///
/// **Chức năng chính:**
/// - Quản lý form đánh giá (rating, comment)
/// - Xử lý chọn và upload nhiều ảnh
/// - Tạo review với transaction safety
/// - Rollback khi có lỗi
///
/// **Tuân thủ:**
/// - Dependency injection pattern
/// - Transaction safety cho data integrity
/// - Vietnamese error messages
class AddReviewController extends GetxController {
  // === REPOSITORIES ===
  final ReviewRepository _reviewRepository;
  final ReviewImageRepository _reviewImageRepository;
  final TripRepository _tripRepository;

  // === FORM CONTROLLERS ===
  final commentController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // === STATE VARIABLES ===
  final rating = 5.obs; // Rating mặc định là 5
  final selectedImages = <File>[].obs; // Danh sách ảnh đã chọn
  final isLoading = false.obs;
  final isSubmitting = false.obs;

  // === PARAMETERS FROM NAVIGATION ===
  late String bookingId;
  late String tripId;
  String? tourId; // Sẽ được fetch từ Trip

  // === IMAGE PICKER (chỉ dùng cho camera) ===
  final ImagePicker _imagePicker = ImagePicker();

  // === CONSTANTS ===
  static const int maxImages = 5;

  /// Constructor với dependency injection
  AddReviewController({
    required ReviewRepository reviewRepository,
    required ReviewImageRepository reviewImageRepository,
    required TripRepository tripRepository,
  })  : _reviewRepository = reviewRepository,
        _reviewImageRepository = reviewImageRepository,
        _tripRepository = tripRepository;

  @override
  void onInit() {
    super.onInit();

    // Lấy parameters từ navigation
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic>) {
      bookingId = args['bookingId'] ?? '';
      tripId = args['tripId'] ?? '';

      developer.log(
        'Khởi tạo AddReviewController với bookingId: $bookingId, tripId: $tripId',
        name: 'AddReviewController',
      );

      // Fetch tourId từ Trip
      _fetchTourId();
    } else {
      developer.log(
        'Lỗi: Không có tham số được truyền vào AddReviewController',
        name: 'AddReviewController',
      );
      Get.back();
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể mở form đánh giá. Vui lòng thử lại.',
      );
    }
  }

  @override
  void onClose() {
    commentController.dispose();
    super.onClose();
  }

  /// Fetch tourId từ Trip
  Future<void> _fetchTourId() async {
    try {
      isLoading.value = true;

      final trip = await _tripRepository.getTripById(tripId);
      if (trip != null) {
        tourId = trip.tourId;
        developer.log(
          'Lấy tourId thành công: $tourId',
          name: 'AddReviewController',
        );
      } else {
        throw Exception('Không tìm thấy chuyến đi');
      }
    } catch (e) {
      developer.log(
        'Lỗi lấy tourId: $e',
        name: 'AddReviewController',
      );
      Get.back();
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin chuyến đi',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Cập nhật rating khi user thay đổi
  void updateRating(double value) {
    rating.value = value.toInt();
    developer.log(
      'Cập nhật rating: ${rating.value}',
      name: 'AddReviewController',
    );
  }

  /// Chọn ảnh từ gallery
  /// Sử dụng custom image picker với UI/UX giống app thực tế
  Future<void> pickImages() async {
    try {
      if (selectedImages.length >= maxImages) {
        SnackbarHelper.showWarning(
          title: 'Giới hạn ảnh',
          message: 'Bạn chỉ có thể chọn tối đa $maxImages ảnh',
        );
        return;
      }

      final int remainingSlots = maxImages - selectedImages.length;

      developer.log(
        'Mở custom image picker. Có thể chọn: $remainingSlots ảnh',
        name: 'AddReviewController',
      );

      // Điều hướng đến custom image picker
      final result = await Get.toNamed(
        '/custom-image-picker',
        arguments: {
          'maxImages': remainingSlots,
          'currentImages': selectedImages,
        },
      );

      // Xử lý kết quả trả về
      if (result != null && result is List<File>) {
        if (result.isNotEmpty) {
          // Lọc bỏ các ảnh đã được chọn trước đó
          final List<File> newImages = [];
          final List<String> duplicates = [];

          for (final file in result) {
            final alreadySelected = selectedImages.any(
              (existingFile) => existingFile.path == file.path,
            );

            if (alreadySelected) {
              duplicates.add(file.path.split('/').last);
            } else if (selectedImages.length + newImages.length < maxImages) {
              newImages.add(file);
            }
          }

          // Thêm ảnh mới vào danh sách
          if (newImages.isNotEmpty) {
            selectedImages.addAll(newImages);

            developer.log(
              'Đã chọn ${newImages.length} ảnh mới. Tổng: ${selectedImages.length}',
              name: 'AddReviewController',
            );

            // Không hiển thị thông báo nữa vì đã có indicator trên mỗi ảnh
          } else if (duplicates.isNotEmpty) {
            SnackbarHelper.showWarning(
              title: 'Thông báo',
              message: 'Các ảnh này đã được chọn trước đó',
            );
          }
        }
      }
    } catch (e) {
      developer.log(
        'Lỗi chọn ảnh: $e',
        name: 'AddReviewController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể chọn ảnh. Vui lòng thử lại.',
      );
    }
  }

  /// Chụp ảnh từ camera
  Future<void> takePhoto() async {
    try {
      if (selectedImages.length >= maxImages) {
        SnackbarHelper.showWarning(
          title: 'Giới hạn ảnh',
          message: 'Bạn chỉ có thể chọn tối đa $maxImages ảnh',
        );
        return;
      }

      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (photo != null) {
        selectedImages.add(File(photo.path));
        developer.log(
          'Đã chụp ảnh. Tổng: ${selectedImages.length}',
          name: 'AddReviewController',
        );
      }
    } catch (e) {
      developer.log(
        'Lỗi chụp ảnh: $e',
        name: 'AddReviewController',
      );
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể chụp ảnh. Vui lòng thử lại.',
      );
    }
  }

  /// Xóa ảnh đã chọn
  void removeImage(int index) {
    if (index >= 0 && index < selectedImages.length) {
      selectedImages.removeAt(index);
      developer.log(
        'Đã xóa ảnh tại vị trí $index. Còn lại: ${selectedImages.length}',
        name: 'AddReviewController',
      );
    }
  }

  /// Validate comment
  String? validateComment(String? value) {
    // Comment không bắt buộc, nhưng nếu có thì kiểm tra độ dài
    if (value != null && value.isNotEmpty) {
      if (value.length > 1000) {
        return 'Bình luận không được quá 1000 ký tự';
      }
    }
    return null;
  }

  /// Submit đánh giá
  ///
  /// **Business Logic:**
  /// 1. Validate form
  /// 2. Kiểm tra duplicate review
  /// 3. Tạo Review để lấy reviewId
  /// 4. Upload ảnh với reviewId (nếu có)
  /// 5. Rollback nếu upload ảnh thất bại
  Future<void> submitReview() async {
    try {
      // Validate form
      if (!formKey.currentState!.validate()) {
        return;
      }

      // Kiểm tra tourId đã được load chưa
      if (tourId == null || tourId!.isEmpty) {
        SnackbarHelper.showError(
          title: 'Lỗi',
          message: 'Không thể xác định tour. Vui lòng thử lại.',
        );
        return;
      }

      isSubmitting.value = true;

      // Lấy thông tin user hiện tại
      final mainController = Get.find<MainController>();
      final currentUser = mainController.currentUser.value;

      if (currentUser == null) {
        throw Exception('Vui lòng đăng nhập để đánh giá');
      }

      developer.log(
        'Bắt đầu submit đánh giá cho booking: $bookingId',
        name: 'AddReviewController',
      );

      // === BƯỚC 1: KIỂM TRA DUPLICATE ===
      final existingReview =
          await _reviewRepository.findReviewByBookingId(bookingId);
      if (existingReview != null) {
        SnackbarHelper.showWarning(
          title: 'Thông báo',
          message: 'Bạn đã đánh giá chuyến đi này rồi',
        );
        return;
      }

      // === BƯỚC 2: TẠO REVIEW OBJECT ===
      final review = Review(
        reviewId: '', // Sẽ được tạo bởi Firebase
        bookingId: bookingId,
        cusId: currentUser.id,
        tripId: tripId,
        tourId: tourId!,
        rating: rating.value,
        comment: commentController.text.trim().isNotEmpty
            ? commentController.text.trim()
            : null,
        reviewCreatedAt: DateTime.now(),
      );

      // === BƯỚC 3: TẠO REVIEW (với Transaction) ===
      final createdReview = await _reviewRepository.createReview(review);

      developer.log(
        'Tạo review thành công với ID: ${createdReview.reviewId}',
        name: 'AddReviewController',
      );

      // === BƯỚC 4: UPLOAD ẢNH (nếu có) ===
      if (selectedImages.isNotEmpty) {
        try {
          final imagePaths = selectedImages.map((file) => file.path).toList();

          await _reviewImageRepository.uploadAndCreateImages(
            filePaths: imagePaths,
            reviewId: createdReview.reviewId,
          );

          developer.log(
            'Upload ${selectedImages.length} ảnh thành công',
            name: 'AddReviewController',
          );
        } catch (imageError) {
          // === ROLLBACK: XÓA REVIEW NẾU UPLOAD ẢNH THẤT BẠI ===
          developer.log(
            'Lỗi upload ảnh, rollback review: $imageError',
            name: 'AddReviewController',
          );

          try {
            await _reviewRepository.deleteReview(createdReview.reviewId);
            developer.log(
              'Đã rollback review ${createdReview.reviewId}',
              name: 'AddReviewController',
            );
          } catch (rollbackError) {
            developer.log(
              'Lỗi rollback review: $rollbackError',
              name: 'AddReviewController',
            );
          }

          throw Exception('Không thể upload ảnh. Vui lòng thử lại.');
        }
      }

      // === THÀNH CÔNG ===
      Get.back(
          result: true); // Trả về true để BookingDetailController biết reload
      SnackbarHelper.showSuccess(
        title: 'Thành công',
        message: 'Cảm ơn bạn đã đánh giá chuyến đi!',
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      developer.log(
        'Lỗi submit đánh giá: $e',
        name: 'AddReviewController',
      );

      SnackbarHelper.showError(
        title: 'Lỗi',
        message: e.toString().contains('Exception:')
            ? e.toString().replaceAll('Exception:', '').trim()
            : 'Không thể gửi đánh giá. Vui lòng thử lại.',
        duration: const Duration(seconds: 4),
      );
    } finally {
      isSubmitting.value = false;
    }
  }
}
