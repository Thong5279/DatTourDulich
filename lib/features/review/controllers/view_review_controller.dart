import 'package:get/get.dart';
import 'dart:developer' as developer;
import 'package:intl/intl.dart';

import '../../../data/models/review_model.dart';
import '../../../data/models/review_image_model.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/repositories/review_repository.dart';
import '../../../data/repositories/review_image_repository.dart';
import '../../../data/repositories/customer_repository.dart';
import '../../../core/utils/snackbar_helper.dart';

/// Controller để xem chi tiết đánh giá đã viết
class ViewReviewController extends GetxController {
  final ReviewRepository _reviewRepository;
  final ReviewImageRepository _reviewImageRepository;
  final CustomerRepository _customerRepository;

  ViewReviewController({
    required ReviewRepository reviewRepository,
    required ReviewImageRepository reviewImageRepository,
    required CustomerRepository customerRepository,
  })  : _reviewRepository = reviewRepository,
        _reviewImageRepository = reviewImageRepository,
        _customerRepository = customerRepository;

  // State variables
  final isLoading = true.obs;
  final Rxn<Review> review = Rxn<Review>();
  final RxList<ReviewImage> reviewImages = <ReviewImage>[].obs;
  final Rxn<Customer> reviewer = Rxn<Customer>();

  // Parameters từ navigation
  String? bookingId;

  @override
  void onInit() {
    super.onInit();
    
    // Lấy bookingId từ arguments
    final args = Get.arguments;
    if (args != null && args is Map<String, dynamic>) {
      bookingId = args['bookingId'];
      
      developer.log(
        'Khởi tạo ViewReviewController với bookingId: $bookingId',
        name: 'ViewReviewController',
      );
      
      // Load review data
      _loadReviewData();
    } else {
      developer.log(
        'Lỗi: Không có tham số được truyền vào ViewReviewController',
        name: 'ViewReviewController',
      );
      Get.back();
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể mở xem đánh giá. Vui lòng thử lại.',
      );
    }
  }

  /// Load review data và related information
  Future<void> _loadReviewData() async {
    try {
      isLoading.value = true;

      // Tìm review theo bookingId
      final reviewData = await _reviewRepository.findReviewByBookingId(bookingId!);
      
      if (reviewData == null) {
        throw Exception('Không tìm thấy đánh giá cho booking này');
      }
      
      review.value = reviewData;
      
      developer.log(
        'Đã load review: ${reviewData.reviewId}',
        name: 'ViewReviewController',
      );

      // Load thông tin người đánh giá và ảnh đánh giá song song
      final results = await Future.wait([
        _customerRepository.getCustomerById(reviewData.cusId),
        _loadReviewImages(reviewData.reviewId),
      ]);

      reviewer.value = results[0] as Customer?;

      developer.log(
        'Load xong tất cả thông tin review',
        name: 'ViewReviewController',
      );
    } catch (e) {
      developer.log(
        'Lỗi load review data: $e',
        name: 'ViewReviewController',
      );
      
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin đánh giá',
      );
      
      // Quay lại màn hình trước
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  /// Load danh sách ảnh của review
  Future<void> _loadReviewImages(String reviewId) async {
    try {
      // Sử dụng stream để lấy ảnh realtime
      _reviewImageRepository.getImagesForReview(reviewId).listen(
        (images) {
          reviewImages.value = images;
          developer.log(
            'Đã load ${images.length} ảnh cho review',
            name: 'ViewReviewController',
          );
        },
        onError: (error) {
          developer.log(
            'Lỗi stream review images: $error',
            name: 'ViewReviewController',
          );
        },
      );
    } catch (e) {
      developer.log(
        'Lỗi load review images: $e',
        name: 'ViewReviewController',
      );
    }
  }

  /// Format ngày đánh giá
  String get formattedReviewDate {
    if (review.value == null) return '';
    
    final date = review.value!.reviewCreatedAt;
    final now = DateTime.now();
    final difference = now.difference(date);
    
    // Giữ lại "Hôm nay" và "Hôm qua" cho trải nghiệm tốt
    if (difference.inDays == 0) {
      return 'Hôm nay';
    } else if (difference.inDays == 1) {
      return 'Hôm qua';
    } else {
      // Sử dụng format ngày tháng năm cho các ngày khác
      final formatter = DateFormat('dd/MM/yyyy');
      return formatter.format(date);
    }
  }
}