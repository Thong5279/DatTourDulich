# Modern Dialog System

Hệ thống dialog hiện đại và tái sử dụng được cho ứng dụng Flutter.

## 📁 Cấu trúc Files

```
lib/core/widgets/
├── modern_dialog.dart      # Core dialog system
└── dialog_templates.dart   # Predefined templates
```

## 🚀 Tính năng

### Modern Dialog

- ✅ **Gradient Headers** với icon và title đẹp mắt
- ✅ **Responsive Design** với maxWidth constraints
- ✅ **Flexible Content** hỗ trợ nhiều widget types
- ✅ **Custom Buttons** với gradient và outline styles
- ✅ **Animation Support** sẵn sàng cho animations
- ✅ **Theme Consistency** với predefined color schemes

### Dialog Templates

- ✅ **Full Payment Requirement** - Dialog 2 bước cho thanh toán 100%
- ✅ **Cancel Booking Confirmation** - Dialog 2 bước cho hủy tour
- ✅ **Success Dialog** - Thông báo thành công
- ✅ **Error Dialog** - Thông báo lỗi
- ✅ **Confirmation Dialog** - Xác nhận đơn giản
- ✅ **Input Dialog** - Dialog với input field

## 📋 Cách sử dụng

### 1. Dialog 2 bước cho thanh toán 100%

```dart
final result = await DialogTemplates.showFullPaymentRequirement(
  requirementMessage: "Do đặt tour trong vòng 7 ngày trước ngày khởi hành...",
  totalAmount: 3136500.0,
);

if (result) {
  // Người dùng đồng ý
}
```

### 2. Dialog hủy booking

```dart
final result = await DialogTemplates.showCancelBookingConfirmation(
  refundMessage: "Bạn sẽ được hoàn 70% số tiền đã thanh toán...",
  refundAmount: 1097775.0,
);
```

### 3. Dialog thành công đơn giản

```dart
await DialogTemplates.showSuccess(
  title: "Thành công",
  message: "Đặt tour thành công!",
);
```

### 4. Dialog xác nhận đơn giản

```dart
final result = await DialogTemplates.showConfirmation(
  title: "Xác nhận",
  message: "Bạn có chắc chắn muốn thực hiện hành động này?",
  confirmText: "Đồng ý",
  cancelText: "Hủy bỏ",
);
```

### 5. Dialog với input

```dart
final result = await DialogTemplates.showInputDialog(
  title: "Nhập thông tin",
  message: "Vui lòng nhập ghi chú:",
  hintText: "Ghi chú...",
  confirmText: "Lưu",
);

if (result != null && result.isNotEmpty) {
  // Xử lý input
}
```

## 🎨 Custom Dialog

### Tạo dialog tùy chỉnh

```dart
final result = await ModernDialog.showSingleDialog(
  config: ModernDialogConfig(
    title: "Custom Title",
    headerIcon: Icons.star,
    headerGradientColors: DialogColorSchemes.purple,
    contentWidgets: [
      Text("Custom content"),
      SizedBox(height: 16),
      ModernDialog.createInfoBox(
        title: "Info",
        message: "Custom info message",
        icon: Icons.info,
        color: Colors.blue,
      ),
    ],
    buttons: [
      ModernDialog.createGradientButton(
        text: "Custom Action",
        onPressed: () => Get.back(result: true),
        gradientColors: DialogColorSchemes.success,
      ),
    ],
  ),
);
```

## 🎨 Helper Widgets

### Info Box

```dart
ModernDialog.createInfoBox(
  title: "Thông tin quan trọng",
  message: "Nội dung thông tin...",
  icon: Icons.info_outline,
  color: Colors.blue.shade600,
  backgroundColor: Colors.blue.shade50,
)
```

### Highlight Box

```dart
ModernDialog.createHighlightBox(
  title: "Tổng tiền",
  value: "3.136.500 đ",
  icon: Icons.attach_money,
  iconColor: Colors.green.shade700,
  gradientColors: [Colors.green.shade50, Colors.green.shade100],
)
```

### Warning Box

```dart
ModernDialog.createWarningBox(
  title: "Cảnh báo",
  message: "Hành động này không thể hoàn tác",
  iconColor: Colors.red.shade700,
)
```

## 🌈 Color Schemes

Hệ thống cung cấp các bộ màu predefined:

```dart
DialogColorSchemes.warning   // Orange gradient
DialogColorSchemes.success   // Green gradient
DialogColorSchemes.info      // Blue gradient
DialogColorSchemes.error     // Red gradient
DialogColorSchemes.purple    // Purple gradient
```

## 💡 Best Practices

1. **Consistency**: Sử dụng các templates có sẵn thay vì tạo dialog từ đầu
2. **Color Coding**: Sử dụng màu sắc phù hợp với ngữ cảnh (warning = orange, error = red, etc.)
3. **Content Structure**: Sử dụng helper widgets để tạo content structure nhất quán
4. **Button Styling**: Ưu tiên gradient buttons cho primary actions, outline buttons cho secondary actions
5. **Responsive**: Luôn set maxWidth phù hợp cho nhiều kích thước màn hình

## 🔄 Migration Guide

### Từ AlertDialog cũ sang Modern Dialog

**Trước:**

```dart
showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text("Title"),
    content: Text("Message"),
    actions: [
      TextButton(child: Text("Cancel"), onPressed: () => Navigator.pop(context, false)),
      ElevatedButton(child: Text("OK"), onPressed: () => Navigator.pop(context, true)),
    ],
  ),
);
```

**Sau:**

```dart
DialogTemplates.showConfirmation(
  title: "Title",
  message: "Message",
  cancelText: "Cancel",
  confirmText: "OK",
);
```

## 📱 Demo Usage

Xem ví dụ trong:

- `booking_controller.dart` - Dialog thanh toán 100%
- `booking_detail_controller.dart` - Dialog hủy tour (có thể update để sử dụng template)

## 🎯 Kế hoạch mở rộng

- [ ] Animation support cho enter/exit
- [ ] Dark mode support
- [ ] Custom theme configuration
- [ ] Loading dialog template
- [ ] Multi-select dialog template
- [ ] DateTime picker dialog template
