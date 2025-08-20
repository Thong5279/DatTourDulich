# UI Design Guide - Hướng dẫn thiết kế giao diện

## 📝 Giới thiệu
File này lưu giữ tất cả các quyết định thiết kế UI/UX đã được tối ưu qua 6 giờ chỉnh sửa HomeScreen. 
Sử dụng hướng dẫn này để đảm bảo tính nhất quán trên toàn bộ ứng dụng.

## 🎨 Design System Overview

### 1. Typography - Hệ thống chữ

#### Tour Card Typography
```dart
// Tiêu đề tour
titleMedium + FontWeight.bold + height: 1.5 + letterSpacing: 0.2

// Thông tin phụ (ngày, rating, tỉnh)
bodySmall + color: Colors.grey

// Giá tour
titleMedium + FontWeight.bold + color: Colors.orange

// Badge "Đã bán"
bodySmall + fontSize: 11 + fontWeight.w600 + color: Colors.green.shade600
```

#### Section Headers
```dart
// Section title (Tour Nổi Bật, Tour Mới Nhất...)
titleMedium + FontWeight.bold

// Button "Xem tất cả >>"
TextStyle(color: Colors.blue)
```

### 2. Colors - Bảng màu

| Mục đích | Màu sắc | Ghi chú |
|----------|---------|---------|
| Primary | `Colors.orangeAccent` | Màu chủ đạo |
| Background | `Colors.grey[100]` | Nền app |
| Card Background | `Colors.white` | Nền các card |
| Text Primary | `Colors.black` | Text chính |
| Text Secondary | `Colors.grey[600]` | Text phụ |
| Price | `Colors.orange` | Giá tour |
| Badge Background | `Colors.green.shade50` | Nền "Đã bán" |
| Badge Text | `Colors.green.shade600` | Chữ "Đã bán" |
| Star Rating | `Colors.amber` | Icon sao |

### 3. Spacing & Dimensions - Khoảng cách & Kích thước

#### Padding Values
- **Header**: `EdgeInsets.all(12.0)`
- **Search Bar**: `EdgeInsets.symmetric(horizontal: 12.0)`
- **Section Title**: `EdgeInsets.fromLTRB(16, 8, 8, 4)` *(đã tối ưu)*
- **Tour Card Content**: `EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0)`
- **Badge "Đã bán"**: `EdgeInsets.symmetric(horizontal: 8, vertical: 4)`

#### Tour Card Dimensions
- **Width**: 190px
- **Image Height**: 120px
- **Border Radius**: 15px
- **Margin Right**: 16px
- **Shadow**: `opacity: 0.08, blur: 12, offset: (0, 4)`

#### Section Heights
- **Tour Mới Nhất**: 250px
- **Tour Bán Chạy**: 250px
- **Nơi Đến Phổ Biến**: 120px
- **Featured Tours Carousel**: 200px

#### Icon Sizes
- **Small**: 12px (schedule icon)
- **Medium**: 14px (location, star icons)
- **Large**: 16px (star icon trong rating)

### 4. Components - Các thành phần

#### Tour Card Layout
```
Container (width: 190)
├── Image (height: 120)
└── Content (Expanded với spaceBetween)
    ├── Title (maxLines: 2)
    ├── Info Section
    │   ├── Days & Rating Row (spaceBetween)
    │   └── Province Row
    └── Price & Badge Row (spaceBetween)
```

#### Shadow Configuration
```dart
// Tour Card Shadow
BoxShadow(
  color: Colors.black.withOpacity(0.08),
  blurRadius: 12,
  offset: Offset(0, 4),
)

// Search Bar Shadow
BoxShadow(
  color: Colors.black.withOpacity(0.05),
  blurRadius: 10,
  offset: Offset(0, 2),
)
```

## 📐 Design Principles - Nguyên tắc thiết kế

### 1. Spacing Rules
- **Giữa các sections**: Sử dụng padding của section title (top: 8px)
- **Trong tour card**: Sử dụng `mainAxisAlignment.spaceBetween` cho phân bố đều
- **Icon spacing**: 2-4px giữa icon và text

### 2. Text Hierarchy
1. **Tiêu đề section**: `titleMedium` + bold
2. **Tiêu đề tour**: `titleMedium` + bold + height 1.5
3. **Giá tour**: `titleMedium` + bold + orange
4. **Text phụ**: `bodySmall` + grey
5. **Badge**: `bodySmall` + size 11

### 3. Color Usage
- **Primary actions**: Blue (Xem tất cả)
- **Price highlight**: Orange
- **Success state**: Green shades (Đã bán)
- **Neutral info**: Grey shades

## 🔧 Cách sử dụng cho Views khác

### 1. Import các file theme
```dart
import 'package:dat_tour_du_lich/core/theme/app_colors.dart';
import 'package:dat_tour_du_lich/core/theme/app_dimensions.dart';
import 'package:dat_tour_du_lich/core/theme/app_text_styles.dart';
```

### 2. Ví dụ sử dụng

#### Tạo một Tour Card mới
```dart
Container(
  width: AppDimensions.tourCardWidth,
  margin: AppDimensions.tourCardMargin,
  decoration: BoxDecoration(
    color: AppColors.cardBackground,
    borderRadius: AppDimensions.tourCardRadius,
    boxShadow: AppDimensions.cardShadow,
  ),
  child: Column(
    children: [
      // Image
      SizedBox(height: AppDimensions.tourCardImageHeight),
      // Content
      Expanded(
        child: Padding(
          padding: AppDimensions.tourCardContentPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tour Name',
                style: AppTextStyles.tourCardTitle(context),
              ),
              // ... rest of content
            ],
          ),
        ),
      ),
    ],
  ),
)
```

#### Tạo Section Title
```dart
Padding(
  padding: AppDimensions.sectionTitlePadding,
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        'Section Title',
        style: AppTextStyles.sectionTitle(context),
      ),
      TextButton(
        onPressed: () {},
        child: Text(
          'Xem tất cả >>',
          style: AppTextStyles.viewAllButton,
        ),
      ),
    ],
  ),
)
```

## 📋 Checklist cho Views mới

Khi tạo view mới, hãy kiểm tra:

- [ ] Sử dụng `Colors.grey[100]` cho background
- [ ] Padding header: 12px
- [ ] Section title padding: `fromLTRB(16, 8, 8, 4)`
- [ ] Tour card width: 190px
- [ ] Tour card image height: 120px
- [ ] Border radius tour card: 15px
- [ ] Shadow opacity: 0.08
- [ ] Text hierarchy theo hướng dẫn
- [ ] Icon sizes: 12-14-16px
- [ ] Spacing giữa elements: 2-4-6-8px
- [ ] Sử dụng `mainAxisAlignment.spaceBetween` cho layout

## 🚀 Best Practices

1. **Consistency**: Luôn sử dụng các giá trị từ theme files
2. **Hierarchy**: Đảm bảo text hierarchy rõ ràng
3. **Spacing**: Sử dụng spacing values nhất quán
4. **Colors**: Không hardcode màu, dùng từ AppColors
5. **Responsive**: Test trên nhiều kích thước màn hình

## 📝 Notes

- HomeScreen đã được tối ưu hoàn chỉnh sau 6 giờ
- Các giá trị trong guide này là **final** và đã test kỹ
- Khi có thay đổi, cập nhật vào theme files và guide này