# Enums Directory

Thư mục này chứa tất cả các enum được sử dụng trong hệ thống quản lý tour du lịch. Các enum được thiết kế để đảm bảo tính nhất quán và dễ bảo trì trong toàn bộ ứng dụng.

## 📁 Cấu trúc thư mục

```
lib/core/utils/enums/
├── index.dart                    # Export tất cả enum
├── README.md                     # Tài liệu này
├── user_role.dart               # Vai trò người dùng
├── user_status.dart             # Trạng thái tài khoản
├── booking_status.dart          # Trạng thái đặt tour
├── tour_status.dart             # Trạng thái tour
├── payment_method.dart          # Phương thức thanh toán
├── payment_status.dart          # Trạng thái thanh toán
├── promotion_status.dart        # Trạng thái khuyến mãi
├── destination_status.dart      # Trạng thái địa điểm
├── trip_status.dart             # Trạng thái chuyến đi
├── recipient_type.dart          # Loại người nhận thông báo
└── notification_type.dart       # Loại thông báo
```

## 🎯 Mục đích

Các enum trong thư mục này được thiết kế để:

- **Đảm bảo tính nhất quán**: Sử dụng các giá trị chuẩn hóa trong toàn bộ hệ thống
- **Dễ bảo trì**: Tập trung logic nghiệp vụ tại một nơi
- **Tăng tính rõ ràng**: Cung cấp tên hiển thị và mô tả tiếng Việt
- **Hỗ trợ UI**: Cung cấp màu sắc và icon tương ứng

## 📋 Danh sách Enum

### 👥 **Quản lý người dùng**

- **`UserRole`**: Vai trò người dùng (customer, admin, tour_guide)
- **`UserStatus`**: Trạng thái tài khoản (active, inactive, locked)

### 🎫 **Quản lý tour**

- **`TourStatus`**: Trạng thái tour (active, inactive, draft)
- **`TripStatus`**: Trạng thái chuyến đi (upcoming, full, on_going, completed, cancelled)
- **`DestinationStatus`**: Trạng thái địa điểm (active, inactive, archived)

### 💰 **Quản lý thanh toán**

- **`PaymentMethod`**: Phương thức thanh toán (cash, bank_transfer, credit_card, e_wallet)
- **`PaymentStatus`**: Trạng thái thanh toán (unpaid, paid_deposit, refunded)

### 📅 **Quản lý đặt tour**

- **`BookingStatus`**: Trạng thái đặt tour (pending_payment, confirmed, completed, canceled)

### 🎁 **Quản lý khuyến mãi**

- **`PromotionStatus`**: Trạng thái khuyến mãi (active, expired, inactive)

### 🔔 **Hệ thống thông báo**

- **`RecipientType`**: Loại người nhận (customer, admin, tour_guide)
- **`NotificationType`**: Loại thông báo (booking_success, payment_reminder, etc.)

## 🛠️ Tính năng chung

Mỗi enum đều có các tính năng sau:

### **Cấu trúc chuẩn**

```dart
enum ExampleEnum {
  value1('value1'),
  value2('value2');

  const ExampleEnum(this.value);
  final String value;
}
```

### **Chuyển đổi dữ liệu**

- `fromString(String value)`: Chuyển từ string sang enum
- `toString()`: Chuyển từ enum sang string

### **Tính năng UI**

- `displayName`: Tên hiển thị tiếng Việt
- `colorHex`: Mã màu hex
- `iconName`: Tên icon Material Design

### **Logic nghiệp vụ**

- Các getter kiểm tra trạng thái (ví dụ: `isActive`, `canBook`)
- Các getter mô tả (ví dụ: `description`)

## 📖 Cách sử dụng

### **Import**

```dart
import 'package:your_app/core/utils/enums/index.dart';
```

### **Sử dụng cơ bản**

```dart
// Chuyển đổi từ string
final status = BookingStatus.fromString('confirmed');

// Kiểm tra trạng thái
if (status.isConfirmed) {
  // Xử lý logic
}

// Hiển thị UI
Text(status.displayName);
```

### **Sử dụng trong UI**

```dart
Container(
  color: Color(int.parse(status.colorHex.replaceAll('#', '0xFF'))),
  child: Icon(Icons.getIconData(status.iconName)),
)
```

## 🔄 Quy tắc cập nhật

1. **Thêm enum mới**: Tạo file mới và export trong `index.dart`
2. **Cập nhật enum**: Đảm bảo cập nhật cả logic và UI
3. **Xóa enum**: Kiểm tra dependencies trước khi xóa
4. **Đặt tên**: Sử dụng `snake_case` cho giá trị enum

## 📝 Ghi chú

- Tất cả enum đều hỗ trợ chuyển đổi từ string để tương thích với database
- Các giá trị mặc định được định nghĩa trong `fromString()` method
- Màu sắc và icon được thiết kế theo Material Design
- Tên hiển thị được viết bằng tiếng Việt để phù hợp với người dùng

---

_Cập nhật lần cuối: Tháng 07, 2025_
