//file: lib/data/models/promotion_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../core/utils/enums/promotion_status.dart';
import '../../core/utils/enums/promotion_type.dart';

/// Enum trạng thái động được tính toán từ thời gian hiện tại và promotionStatus
enum ComputedPromotionState {
  /// Chưa đến thời gian bắt đầu
  upcoming,
  
  /// Đang trong thời gian hiệu lực và Admin cho phép (trạng thái lý tưởng để áp dụng)
  active,
  
  /// Đã hết hạn dựa trên thời gian
  expired,
  
  /// Admin đã tạm dừng khuyến mãi (dù có thể vẫn còn hạn)
  paused,
}

@immutable
class Promotion {
  final String promotionId; // Ví dụ: 25_PR001
  final String promotionTitle;
  final String promotionContent;
  final DateTime promotionStartDate;
  final DateTime promotionEndDate;
  final PromotionType promotionType; // Loại khuyến mãi: percentage hoặc fixed_amount
  final double discountValue; // Giá trị giảm: 0.0-1.0 cho %, số tiền cho fixed
  final double? maxDiscountAmount; // Giới hạn giảm tối đa (chỉ cho percentage)
  final String? promotionImageUrl;
  final PromotionStatus promotionStatus;
  final DateTime promotionCreatedAt;
  final DateTime? promotionUpdatedAt;

  const Promotion({
    required this.promotionId,
    required this.promotionTitle,
    required this.promotionContent,
    required this.promotionStartDate,
    required this.promotionEndDate,
    required this.promotionType,
    required this.discountValue,
    this.maxDiscountAmount,
    this.promotionImageUrl,
    required this.promotionStatus,
    required this.promotionCreatedAt,
    this.promotionUpdatedAt,
  });

  /// Tạo một Promotion rỗng (dùng cho khởi tạo mặc định)
  factory Promotion.empty() => Promotion(
        promotionId: '',
        promotionTitle: '',
        promotionContent: '',
        promotionStartDate: DateTime.now(),
        promotionEndDate: DateTime.now(),
        promotionType: PromotionType.percentage,
        discountValue: 0.0,
        maxDiscountAmount: null,
        promotionImageUrl: null,
        promotionStatus: PromotionStatus.inactive,
        promotionCreatedAt: DateTime.now(),
        promotionUpdatedAt: null,
      );

  /// Tính toán trạng thái thực tế dựa trên thời gian hiện tại và promotionStatus
  /// 
  /// Logic kết hợp:
  /// 1. Nếu Admin tạm dừng (inactive) → paused
  /// 2. Nếu chưa đến thời gian bắt đầu → upcoming  
  /// 3. Nếu đã quá thời gian kết thúc → expired
  /// 4. Nếu trong thời gian hợp lệ và Admin cho phép → active
  ComputedPromotionState get computedState {
    final now = DateTime.now();
    
    // Nếu Admin tạm dừng, trả về paused ngay lập tức
    if (promotionStatus == PromotionStatus.inactive) {
      return ComputedPromotionState.paused;
    }
    
    // Kiểm tra thời gian
    if (now.isBefore(promotionStartDate)) {
      return ComputedPromotionState.upcoming;
    }
    
    if (now.isAfter(promotionEndDate)) {
      return ComputedPromotionState.expired;
    }
    
    // Trong thời gian hợp lệ và Admin cho phép
    return ComputedPromotionState.active;
  }

  /// Kiểm tra xem khuyến mãi có thể được khách hàng áp dụng không
  /// 
  /// Chỉ khi computedState == active thì mới có thể áp dụng
  bool get canBeAppliedByCustomer => computedState == ComputedPromotionState.active;

  /// Tính toán giá trị giảm giá thực tế dựa trên loại khuyến mãi
  /// 
  /// [totalAmount] - Tổng tiền gốc cần áp dụng khuyến mãi
  /// 
  /// Returns: Số tiền được giảm
  double calculateDiscount(double totalAmount) {
    if (!canBeAppliedByCustomer) {
      return 0.0;
    }

    double discountAmount = 0.0;

    switch (promotionType) {
      case PromotionType.percentage:
        // Tính giảm giá theo phần trăm
        discountAmount = totalAmount * discountValue;
        
        // Áp dụng giới hạn tối đa nếu có
        if (maxDiscountAmount != null && discountAmount > maxDiscountAmount!) {
          discountAmount = maxDiscountAmount!;
        }
        break;

      case PromotionType.fixedAmount:
        // Giảm giá cố định
        discountAmount = discountValue;
        
        // Không được giảm vượt quá tổng tiền
        if (discountAmount > totalAmount) {
          discountAmount = totalAmount;
        }
        break;
    }

    return discountAmount;
  }

  /// Lấy mô tả hiển thị cho khuyến mãi
  String get displayDescription {
    switch (promotionType) {
      case PromotionType.percentage:
        final percentageStr = (discountValue * 100).toStringAsFixed(0);
        if (maxDiscountAmount != null) {
          return 'Giảm $percentageStr% (tối đa ${_formatCurrency(maxDiscountAmount!)})';
        }
        return 'Giảm $percentageStr%';
        
      case PromotionType.fixedAmount:
        return 'Giảm ${_formatCurrency(discountValue)}';
    }
  }

  /// Helper method để format tiền tệ
  String _formatCurrency(double amount) {
    final formatted = amount.toStringAsFixed(0);
    final result = StringBuffer();
    var count = 0;
    
    for (int i = formatted.length - 1; i >= 0; i--) {
      if (count == 3) {
        result.write('.');
        count = 0;
      }
      result.write(formatted[i]);
      count++;
    }
    
    return result.toString().split('').reversed.join() + 'đ';
  }

  /// Hàm tiện ích chuyển Timestamp Firestore sang DateTime
  static DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    return (timestamp as Timestamp).toDate();
  }



  /// Tạo đối tượng từ Map (Firebase)
  factory Promotion.fromMap(Map<String, dynamic> map, String documentId) {
    // Migration support: nếu không có promotion_type, mặc định là percentage
    final promotionType = map['promotion_type'] != null
        ? PromotionType.fromString(map['promotion_type'] as String)
        : PromotionType.percentage;

    // Migration support: nếu còn dùng discount_rate cũ, chuyển sang discount_value
    final discountValue = map['discount_value'] ?? map['discount_rate'] ?? 0.0;

    return Promotion(
      promotionId: documentId, // Lưu documentId vào promotionId
      promotionTitle: map['promotion_title'] ?? '',
      promotionContent: map['promotion_content'] ?? '',
      promotionStartDate:
          _toDateTime(map['promotion_start_date']) ?? DateTime.now(),
      promotionEndDate:
          _toDateTime(map['promotion_end_date']) ?? DateTime.now(),
      promotionType: promotionType,
      discountValue: (discountValue is int)
          ? discountValue.toDouble()
          : (discountValue as num).toDouble(),
      maxDiscountAmount: map['max_discount_amount'] != null
          ? (map['max_discount_amount'] is int
              ? (map['max_discount_amount'] as int).toDouble()
              : (map['max_discount_amount'] as num).toDouble())
          : null,
      promotionImageUrl: map['promotion_image_url'],
      promotionStatus:
          PromotionStatus.fromString(map['promotion_status'] as String? ?? 'inactive'),
      promotionCreatedAt:
          _toDateTime(map['promotion_created_at']) ?? DateTime.now(),
      promotionUpdatedAt: _toDateTime(map['promotion_updated_at']),
    );
  }

  /// Chuyển đối tượng thành Map (để lưu lên Firebase)
  Map<String, dynamic> toMap() {
    return {
      'promotion_title': promotionTitle,
      'promotion_content': promotionContent,
      'promotion_start_date': promotionStartDate,
      'promotion_end_date': promotionEndDate,
      'promotion_type': promotionType.value,
      'discount_value': discountValue,
      'max_discount_amount': maxDiscountAmount,
      'promotion_image_url': promotionImageUrl,
      'promotion_status': promotionStatus.value,
      'promotion_created_at': promotionCreatedAt,
      'promotion_updated_at': promotionUpdatedAt,
    };
  }

  /// Tạo bản sao với các trường thay đổi
  Promotion copyWith({
    String? promotionId,
    String? promotionTitle,
    String? promotionContent,
    DateTime? promotionStartDate,
    DateTime? promotionEndDate,
    PromotionType? promotionType,
    double? discountValue,
    double? maxDiscountAmount,
    String? promotionImageUrl,
    PromotionStatus? promotionStatus,
    DateTime? promotionCreatedAt,
    DateTime? promotionUpdatedAt,
  }) {
    return Promotion(
      promotionId: promotionId ?? this.promotionId,
      promotionTitle: promotionTitle ?? this.promotionTitle,
      promotionContent: promotionContent ?? this.promotionContent,
      promotionStartDate: promotionStartDate ?? this.promotionStartDate,
      promotionEndDate: promotionEndDate ?? this.promotionEndDate,
      promotionType: promotionType ?? this.promotionType,
      discountValue: discountValue ?? this.discountValue,
      maxDiscountAmount: maxDiscountAmount ?? this.maxDiscountAmount,
      promotionImageUrl: promotionImageUrl ?? this.promotionImageUrl,
      promotionStatus: promotionStatus ?? this.promotionStatus,
      promotionCreatedAt: promotionCreatedAt ?? this.promotionCreatedAt,
      promotionUpdatedAt: promotionUpdatedAt ?? this.promotionUpdatedAt,
    );
  }

  @override
  String toString() =>
      'Promotion(promotionId: $promotionId, type: $promotionType, discountValue: $discountValue, status: $promotionStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Promotion && other.promotionId == promotionId);

  @override
  int get hashCode => promotionId.hashCode;
}
