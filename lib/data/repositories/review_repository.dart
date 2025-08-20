// file: lib/data/repositories/review_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;
import '../models/review_model.dart';
//import '../models/tour_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import 'tour_repository.dart';

/// Repository quản lý dữ liệu Review với Firebase Firestore
///
/// **Bối cảnh nghiệp vụ:**
/// - Review được thực hiện bởi Customer cho một Booking cụ thể đã hoàn thành
/// - ID của Review sử dụng Firebase auto-generated (Quy tắc ID Nhóm 1)
/// - QUAN TRỌNG: Khi tạo review mới, cần cập nhật tourRatingAvg và ratingCount của Tour
///
/// **Tuân thủ:**
/// - Quy tắc Vàng #2: `Review.fromMap(doc.data(), doc.id)`
/// - Error handling và logging đầy đủ
/// - Business Rules validation theo BUSINESS_RULES.md
/// - Dependency injection cho TourRepository
class ReviewRepository {
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final TourRepository _tourRepository;

  /// Collection reference cho Review
  CollectionReference get _reviewRef =>
      _firestore.collection(AppConstants.collectionReview);

  /// Constructor với dependency injection
  ///
  /// **Parameters:**
  /// - [tourRepository]: Repository để truy cập và cập nhật dữ liệu Tour
  ///
  /// **Required for:**
  /// - Cập nhật rating trung bình và số lượng đánh giá của Tour
  /// - Đảm bảo tính toàn vẹn dữ liệu giữa Review và Tour
  ReviewRepository({
    required FirebaseFirestore firestore,
    required TourRepository tourRepository,
  })  : _firestore = firestore,
        _tourRepository = tourRepository;

  // === CORE METHODS ===

  /// Tạo một đánh giá mới và cập nhật rating của Tour một cách an toàn
  ///
  /// **🎯 PHƯƠNG THỨC QUAN TRỌNG NHẤT:**
  /// - Sử dụng Firestore Transaction để đảm bảo tính toàn vẹn dữ liệu
  /// - Tự động cập nhật tourRatingAvg và ratingCount của Tour
  /// - Validate để tránh duplicate review cho cùng một booking
  ///
  /// **Business Logic thực thi trong Transaction:**
  /// 1. **Validate**: Kiểm tra review đã tồn tại cho booking chưa
  /// 2. **Lấy dữ liệu Tour cũ**: Đọc Tour hiện tại từ Firestore
  /// 3. **Tính toán Rating mới**:
  ///    - newRatingCount = oldRatingCount + 1
  ///    - newRatingAvg = ((oldRatingAvg * oldRatingCount) + newRating) / newRatingCount
  ///    - Làm tròn đến 1 chữ số thập phân
  /// 4. **Cập nhật Tour**: Update rating_count và tour_rating_avg
  /// 5. **Tạo Review mới**: Tạo document mới với Firebase auto-generated ID
  ///
  /// **Parameters:**
  /// - [reviewData]: Đối tượng Review chứa dữ liệu đánh giá
  ///
  /// **Returns:** Review đã được tạo với ID đầy đủ
  ///
  /// **Throws:**
  /// - Exception nếu review đã tồn tại cho booking
  /// - Exception nếu tour không tồn tại
  /// - Exception nếu transaction failed
  Future<Review> createReview(Review reviewData) async {
    try {
      developer.log(
        'Bắt đầu tạo đánh giá cho đặt tour: ${reviewData.bookingId}, tour: ${reviewData.tourId}',
        name: 'ReviewRepository',
      );

      // Bước 1: Kiểm tra review đã tồn tại chưa (ngoài transaction)
      final existingReview = await findReviewByBookingId(reviewData.bookingId);

      if (existingReview != null) {
        throw Exception('Bạn đã đánh giá chuyến đi này rồi.');
      }

      // Sử dụng Firestore Transaction để đảm bảo tính toàn vẹn dữ liệu
      final result =
          await _firestore.runTransaction<Review>((transaction) async {
        // Bước 2: Lấy dữ liệu Tour cũ
        final tourDocRef = _firestore
            .collection(AppConstants.collectionTour)
            .doc(reviewData.tourId);

        final tourSnapshot = await transaction.get(tourDocRef);

        if (!tourSnapshot.exists) {
          throw Exception('Tour không tồn tại với ID: ${reviewData.tourId}');
        }

        final tourData = tourSnapshot.data() as Map<String, dynamic>;
        final oldRatingCount = (tourData['rating_count'] ?? 0) as int;
        // Xử lý cả int và double cho tour_rating_avg
        final ratingAvgValue = tourData['tour_rating_avg'] ?? 0.0;
        final oldRatingAvg = ratingAvgValue is int 
            ? ratingAvgValue.toDouble() 
            : ratingAvgValue as double;

        developer.log(
          'Tour hiện tại - Số đánh giá: $oldRatingCount, Điểm trung bình: $oldRatingAvg',
          name: 'ReviewRepository',
        );

        // Bước 3: Tính toán Rating mới
        final newRatingCount = oldRatingCount + 1;
        final rawNewRatingAvg =
            ((oldRatingAvg * oldRatingCount) + reviewData.rating.toDouble()) /
                newRatingCount;
        // Làm tròn đến 1 chữ số thập phân
        final newRatingAvg = double.parse(rawNewRatingAvg.toStringAsFixed(1));

        developer.log(
          'Điểm mới tính toán - Số lượng: $newRatingCount, Trung bình: $newRatingAvg (từ ${reviewData.rating})',
          name: 'ReviewRepository',
        );

        // Bước 4: Cập nhật Tour với FieldValue.serverTimestamp() để tránh conflict
        transaction.update(tourDocRef, {
          'rating_count': newRatingCount,
          'tour_rating_avg': newRatingAvg,
          'tour_updated_at': FieldValue.serverTimestamp(),
        });

        // Bước 5: Tạo Review mới với Firebase auto-generated ID
        final reviewDocRef = _reviewRef.doc(); // Firebase tự tạo ID
        final reviewWithId = reviewData.copyWith(
          reviewId: reviewDocRef.id,
          reviewCreatedAt: DateTime.now(),
        );

        transaction.set(reviewDocRef, reviewWithId.toMap());

        developer.log(
          'Hoàn thành tạo đánh giá trong transaction: ${reviewDocRef.id}',
          name: 'ReviewRepository',
        );

        return reviewWithId;
      });

      developer.log(
        'Tạo đánh giá thành công: ${result.reviewId}',
        name: 'ReviewRepository',
      );

      return result;
    } catch (e) {
      developer.log(
        'Lỗi tạo đánh giá cho đặt tour ${reviewData.bookingId}: $e',
        name: 'ReviewRepository',
      );
      rethrow;
    }
  }

  /// Cập nhật nội dung của một đánh giá đã có
  ///
  /// **Business Logic:**
  /// - Chỉ cho phép cập nhật comment và reviewUpdatedAt
  /// - Không cho phép thay đổi rating (tránh ảnh hưởng đến Tour rating)
  /// - Validate review tồn tại trước khi cập nhật
  ///
  /// **Parameters:**
  /// - [review]: Đối tượng Review với thông tin đã cập nhật
  ///
  /// **Note:** Logic cập nhật lại rating của Tour sẽ được implement sau
  Future<void> updateReview(Review review) async {
    try {
      if (review.reviewId.trim().isEmpty) {
        throw Exception('Review ID không được để trống');
      }

      developer.log(
        'Bắt đầu cập nhật đánh giá: ${review.reviewId}',
        name: 'ReviewRepository',
      );

      // Kiểm tra review có tồn tại không
      final docSnapshot = await _reviewRef.doc(review.reviewId).get();
      if (!docSnapshot.exists) {
        throw Exception('Không tìm thấy review với ID: ${review.reviewId}');
      }

      // Chỉ cập nhật comment và timestamp (không thay đổi rating)
      await _reviewRef.doc(review.reviewId).update({
        'comment': review.comment,
        'review_updated_at': DateTime.now(),
      });

      developer.log(
        'Cập nhật đánh giá thành công: ${review.reviewId}',
        name: 'ReviewRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật đánh giá ${review.reviewId}: $e',
        name: 'ReviewRepository',
      );
      rethrow;
    }
  }

  /// Xóa một đánh giá và cập nhật rating của Tour
  ///
  /// **🎯 PHƯƠNG THỨC QUAN TRỌNG:**
  /// - Sử dụng Firestore Transaction để đảm bảo tính toàn vẹn dữ liệu
  /// - Tự động cập nhật lại tourRatingAvg và ratingCount của Tour
  ///
  /// **Business Logic thực thi trong Transaction:**
  /// 1. **Đọc Review**: Lấy thông tin review cần xóa
  /// 2. **Đọc Tour**: Lấy thông tin tour hiện tại
  /// 3. **Tính toán Rating mới**:
  ///    - Nếu chỉ còn 1 review (sắp xóa): Reset về 0.0 và count = 0
  ///    - Nếu còn nhiều review: Tính lại trung bình
  /// 4. **Xóa Review**: Xóa document review
  /// 5. **Cập nhật Tour**: Update rating_count và tour_rating_avg
  ///
  /// **Parameters:**
  /// - [reviewId]: ID của review cần xóa
  ///
  /// **Throws:** Exception nếu review không tồn tại hoặc transaction failed
  Future<void> deleteReview(String reviewId) async {
    try {
      if (reviewId.trim().isEmpty) {
        throw Exception('Review ID không được để trống');
      }

      developer.log(
        'Bắt đầu xóa đánh giá: $reviewId',
        name: 'ReviewRepository',
      );

      // Sử dụng Transaction để đảm bảo tính toàn vẹn dữ liệu
      await _firestore.runTransaction((transaction) async {
        // Bước 1: Đọc Review cần xóa
        final reviewRef = _reviewRef.doc(reviewId);
        final reviewSnapshot = await transaction.get(reviewRef);

        if (!reviewSnapshot.exists) {
          throw Exception('Không tìm thấy review với ID: $reviewId');
        }

        final reviewData = reviewSnapshot.data() as Map<String, dynamic>;
        final review = Review.fromMap(reviewData, reviewId);

        developer.log(
          'Đang xóa review: $reviewId cho tour: ${review.tourId} với rating: ${review.rating}',
          name: 'ReviewRepository',
        );

        // Bước 2: Đọc dữ liệu Tour cũ
        final tourDocRef = _firestore
            .collection(AppConstants.collectionTour)
            .doc(review.tourId);

        final tourSnapshot = await transaction.get(tourDocRef);

        if (!tourSnapshot.exists) {
          throw Exception('Tour không tồn tại với ID: ${review.tourId}');
        }

        final tourData = tourSnapshot.data() as Map<String, dynamic>;
        final oldRatingCount = (tourData['rating_count'] ?? 0) as int;
        // Xử lý cả int và double cho tour_rating_avg
        final ratingAvgValue = tourData['tour_rating_avg'] ?? 0.0;
        final oldRatingAvg = ratingAvgValue is int 
            ? ratingAvgValue.toDouble() 
            : ratingAvgValue as double;

        developer.log(
          'Tour hiện tại - Số đánh giá: $oldRatingCount, Điểm trung bình: $oldRatingAvg',
          name: 'ReviewRepository',
        );

        // Bước 3: Tính toán Rating mới sau khi xóa
        double newRatingAvg;
        int newRatingCount;

        if (oldRatingCount <= 1) {
          // Nếu chỉ còn 1 review (hoặc ít hơn), reset về 0
          newRatingAvg = 0.0;
          newRatingCount = 0;
        } else {
          // Tính lại rating trung bình
          newRatingCount = oldRatingCount - 1;
          final totalRatingBefore = oldRatingAvg * oldRatingCount;
          final totalRatingAfter = totalRatingBefore - review.rating;
          final rawNewRatingAvg = totalRatingAfter / newRatingCount;
          // Làm tròn đến 1 chữ số thập phân
          newRatingAvg = double.parse(rawNewRatingAvg.toStringAsFixed(1));
        }

        developer.log(
          'Điểm mới sau khi xóa - Số lượng: $newRatingCount, Trung bình: $newRatingAvg',
          name: 'ReviewRepository',
        );

        // Bước 4: Xóa Review
        transaction.delete(reviewRef);

        // Bước 5: Cập nhật Tour với FieldValue.serverTimestamp() để tránh conflict
        transaction.update(tourDocRef, {
          'rating_count': newRatingCount,
          'tour_rating_avg': newRatingAvg,
          'tour_updated_at': FieldValue.serverTimestamp(),
        });

        developer.log(
          'Hoàn thành xóa đánh giá và cập nhật tour trong transaction',
          name: 'ReviewRepository',
        );
      });

      developer.log(
        'Xóa đánh giá thành công: $reviewId',
        name: 'ReviewRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi xóa đánh giá $reviewId: $e',
        name: 'ReviewRepository',
      );
      rethrow;
    }
  }

  // === QUERY METHODS ===

  /// Lấy danh sách các đánh giá cho một Tour cụ thể
  ///
  /// **Use Cases:**
  /// - Hiển thị đánh giá trên trang chi tiết Tour
  /// - Load reviews với pagination
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour cần lấy reviews
  /// - [limit]: Số lượng reviews tối đa (mặc định RepositoryConstants.defaultPageSize)
  ///
  /// **Returns:** Stream danh sách Review real-time, sắp xếp theo thời gian mới nhất
  Stream<List<Review>> getReviewsForTour(String tourId,
      {int limit = RepositoryConstants.defaultPageSize}) {
    try {
      if (tourId.trim().isEmpty) {
        developer.log(
          'ID tour không được để trống',
          name: 'ReviewRepository',
        );
        return Stream.value(<Review>[]);
      }

      developer.log(
        'Bắt đầu stream đánh giá cho tour: $tourId (giới hạn: $limit)',
        name: 'ReviewRepository',
      );

      return _reviewRef
          .where('tour_id', isEqualTo: tourId.trim())
          .orderBy('review_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        final reviews = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Tuân thủ Quy tắc Vàng #2: Review.fromMap(doc.data(), doc.id)
          return Review.fromMap(data, doc.id);
        }).toList();

        developer.log(
          'Stream trả về ${reviews.length} đánh giá cho tour $tourId',
          name: 'ReviewRepository',
        );

        return reviews;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream đánh giá cho tour $tourId: $e',
        name: 'ReviewRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Review>[]);
    }
  }

  /// Tìm xem một Booking cụ thể đã được review hay chưa
  ///
  /// **🎯 HÀM QUAN TRỌNG CHO VALIDATION:**
  /// - Được sử dụng trong createReview() để tránh duplicate
  /// - Sử dụng limit(1) để tối ưu performance
  ///
  /// **Parameters:**
  /// - [bookingId]: ID của booking cần kiểm tra
  ///
  /// **Returns:** Review nếu đã tồn tại, null nếu chưa có review
  Future<Review?> findReviewByBookingId(String bookingId) async {
    try {
      if (bookingId.trim().isEmpty) {
        developer.log(
          'ID đặt tour không được để trống',
          name: 'ReviewRepository',
        );
        return null;
      }

      final querySnapshot = await _reviewRef
          .where('booking_id', isEqualTo: bookingId.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        developer.log(
          'Không tìm thấy đánh giá cho đặt tour: $bookingId',
          name: 'ReviewRepository',
        );
        return null;
      }

      final doc = querySnapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Review.fromMap(doc.data(), doc.id)
      final review = Review.fromMap(data, doc.id);

      developer.log(
        'Tìm thấy đánh giá cho đặt tour $bookingId: ${review.reviewId}',
        name: 'ReviewRepository',
      );

      return review;
    } catch (e) {
      developer.log(
        'Lỗi tìm đánh giá theo đặt tour $bookingId: $e',
        name: 'ReviewRepository',
      );
      return null;
    }
  }

  // === UTILITY METHODS ===

  /// Lấy thông tin review theo ID
  ///
  /// **Parameters:**
  /// - [reviewId]: ID của review cần lấy
  ///
  /// **Returns:** Review nếu tìm thấy, null nếu không tìm thấy
  Future<Review?> getReviewById(String reviewId) async {
    try {
      if (reviewId.trim().isEmpty) {
        developer.log(
          'ID đánh giá không được để trống',
          name: 'ReviewRepository',
        );
        return null;
      }

      final docSnapshot = await _reviewRef.doc(reviewId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy đánh giá với ID: $reviewId',
          name: 'ReviewRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      // Tuân thủ Quy tắc Vàng #2: Review.fromMap(doc.data(), doc.id)
      return Review.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy đánh giá theo ID $reviewId: $e',
        name: 'ReviewRepository',
      );
      return null;
    }
  }

  /// Lấy danh sách reviews của một Customer
  ///
  /// **Use Cases:**
  /// - Hiển thị lịch sử đánh giá của customer
  /// - Customer management
  ///
  /// **Parameters:**
  /// - [cusId]: ID của customer
  /// - [limit]: Số lượng reviews tối đa
  ///
  /// **Returns:** Stream danh sách Review của customer
  Stream<List<Review>> getReviewsByCustomer(String cusId,
      {int limit = RepositoryConstants.defaultPageSize}) {
    try {
      if (cusId.trim().isEmpty) {
        developer.log(
          'ID khách hàng không được để trống',
          name: 'ReviewRepository',
        );
        return Stream.value(<Review>[]);
      }

      return _reviewRef
          .where('cus_id', isEqualTo: cusId.trim())
          .orderBy('review_created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Review.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream đánh giá cho khách hàng $cusId: $e',
        name: 'ReviewRepository',
      );
      return Stream.value(<Review>[]);
    }
  }

  /// Lấy thống kê review cho một Tour
  ///
  /// **Use Cases:**
  /// - Hiển thị thống kê đánh giá trên trang Tour
  /// - Analytics và báo cáo
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour
  ///
  /// **Returns:** Map chứa thống kê {totalReviews, averageRating, ratingDistribution}
  Future<Map<String, dynamic>> getReviewStatsForTour(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        return {
          'totalReviews': 0,
          'averageRating': 0.0,
          'ratingDistribution': <int, int>{},
        };
      }

      final querySnapshot =
          await _reviewRef.where('tour_id', isEqualTo: tourId.trim()).get();

      if (querySnapshot.docs.isEmpty) {
        return {
          'totalReviews': 0,
          'averageRating': 0.0,
          'ratingDistribution': <int, int>{},
        };
      }

      final reviews = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Review.fromMap(data, doc.id);
      }).toList();

      final totalReviews = reviews.length;
      final totalRating =
          reviews.fold<int>(0, (total, review) => total + review.rating);
      final averageRating =
          double.parse((totalRating / totalReviews).toStringAsFixed(1));

      // Tính phân bố rating (1-5 sao)
      final ratingDistribution = <int, int>{};
      for (int i = 1; i <= 5; i++) {
        ratingDistribution[i] = reviews.where((r) => r.rating == i).length;
      }

      developer.log(
        'Thống kê đánh giá cho tour $tourId: $totalReviews đánh giá, trung bình: $averageRating',
        name: 'ReviewRepository',
      );

      return {
        'totalReviews': totalReviews,
        'averageRating': averageRating,
        'ratingDistribution': ratingDistribution,
      };
    } catch (e) {
      developer.log(
        'Lỗi lấy thống kê đánh giá cho tour $tourId: $e',
        name: 'ReviewRepository',
      );
      return {
        'totalReviews': 0,
        'averageRating': 0.0,
        'ratingDistribution': <int, int>{},
      };
    }
  }

  /// Tính toán lại rating cho một Tour từ tất cả reviews
  ///
  /// **🎯 UTILITY METHOD CHO DATA INTEGRITY:**
  /// - Sử dụng khi cần đồng bộ lại dữ liệu rating
  /// - Hữu ích cho việc fix data không nhất quán
  /// - Có thể dùng trong admin tools hoặc migration scripts
  ///
  /// **Business Logic:**
  /// 1. Lấy tất cả reviews của tour
  /// 2. Tính toán lại rating trung bình và count
  /// 3. Cập nhật vào Tour document
  ///
  /// **Parameters:**
  /// - [tourId]: ID của tour cần tính toán lại rating
  ///
  /// **Returns:** Map chứa {ratingCount, ratingAvg} đã được cập nhật
  ///
  /// **Throws:** Exception nếu tour không tồn tại
  Future<Map<String, dynamic>> recalculateTourRating(String tourId) async {
    try {
      if (tourId.trim().isEmpty) {
        throw Exception('Tour ID không được để trống');
      }

      developer.log(
        'Bắt đầu tính toán lại rating cho tour: $tourId',
        name: 'ReviewRepository',
      );

      // Sử dụng Transaction để đảm bảo tính toàn vẹn
      return await _firestore
          .runTransaction<Map<String, dynamic>>((transaction) async {
        // Kiểm tra tour tồn tại
        final tourDocRef =
            _firestore.collection(AppConstants.collectionTour).doc(tourId);

        final tourSnapshot = await transaction.get(tourDocRef);

        if (!tourSnapshot.exists) {
          throw Exception('Tour không tồn tại với ID: $tourId');
        }

        // Lấy tất cả reviews của tour
        final reviewQuery = _reviewRef.where('tour_id', isEqualTo: tourId);
        final reviewSnapshot = await reviewQuery.get();

        int newRatingCount;
        double newRatingAvg;

        if (reviewSnapshot.docs.isEmpty) {
          // Không có review nào
          newRatingCount = 0;
          newRatingAvg = 0.0;
        } else {
          // Tính toán từ tất cả reviews
          final reviews = reviewSnapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return Review.fromMap(data, doc.id);
          }).toList();

          newRatingCount = reviews.length;
          final totalRating =
              reviews.fold<int>(0, (total, review) => total + review.rating);
          final rawAvg = totalRating / newRatingCount;
          newRatingAvg = double.parse(rawAvg.toStringAsFixed(1));
        }

        developer.log(
          'Kết quả tính toán: Count = $newRatingCount, Average = $newRatingAvg',
          name: 'ReviewRepository',
        );

        // Cập nhật Tour với FieldValue.serverTimestamp() để tránh conflict
        transaction.update(tourDocRef, {
          'rating_count': newRatingCount,
          'tour_rating_avg': newRatingAvg,
          'tour_updated_at': FieldValue.serverTimestamp(),
        });

        developer.log(
          'Hoàn thành tính toán lại rating cho tour $tourId',
          name: 'ReviewRepository',
        );

        return {
          'ratingCount': newRatingCount,
          'ratingAvg': newRatingAvg,
        };
      });
    } catch (e) {
      developer.log(
        'Lỗi tính toán lại rating cho tour $tourId: $e',
        name: 'ReviewRepository',
      );
      rethrow;
    }
  }
}
