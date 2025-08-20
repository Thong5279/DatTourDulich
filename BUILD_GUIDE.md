# 📱 Hướng dẫn Build APK - Flutter Tour Booking App

## 🚀 Các lệnh build cơ bản

### 1. Build APK Debug (Nhanh)
```bash
flutter build apk --debug
```
- **Thời gian**: ~2-3 phút
- **Kích thước**: ~50-70MB  
- **Mục đích**: Test nhanh, có debugging info
- **Vị trí file**: `build/app/outputs/flutter-apk/app-debug.apk`

### 2. Build APK Release (Khuyến nghị)
```bash
flutter build apk --release
```
- **Thời gian**: ~3-5 phút
- **Kích thước**: ~20-30MB
- **Mục đích**: Production, optimized
- **Vị trí file**: `build/app/outputs/flutter-apk/app-release.apk`

### 3. Build APK Split per ABI (Tối ưu)
```bash
flutter build apk --split-per-abi --release
```
- **Tạo ra**: 3 APK files riêng biệt cho arm64-v8a, armeabi-v7a, x86_64
- **Kích thước**: ~15-20MB mỗi file
- **Lợi ích**: Tối ưu kích thước cho từng loại device

## 🛠️ Quy trình build chi tiết

### Bước 1: Chuẩn bị
```bash
# Làm sạch build cache
flutter clean

# Cài đặt dependencies
flutter pub get

# Kiểm tra môi trường
flutter doctor
```

### Bước 2: Build APK
```bash
# Option 1: APK Release thông thường
flutter build apk --release

# Option 2: APK Split (khuyến nghị)
flutter build apk --split-per-abi --release

# Option 3: APK với obfuscation (bảo mật cao)
flutter build apk --release --obfuscate --split-debug-info=./debug-info
```

### Bước 3: Tìm file APK
```bash
# Các file APK sẽ được tạo tại:
build/app/outputs/flutter-apk/

# Các loại file:
- app-release.apk                    # Universal APK
- app-arm64-v8a-release.apk         # ARM 64-bit (phones hiện đại)
- app-armeabi-v7a-release.apk       # ARM 32-bit (phones cũ)
- app-x86_64-release.apk            # Intel 64-bit (emulators)
```

## 🎯 Build options nâng cao

### Build với tên và phiên bản custom
```bash
flutter build apk --release --build-name=1.0.0 --build-number=1
```

### Build với shrinking và obfuscation
```bash
flutter build apk --release --shrink --obfuscate --split-debug-info=./debug-info
```

### Build App Bundle (cho Google Play Store)
```bash
flutter build appbundle --release
```

## 📊 Kích thước file dự kiến

| Build Type | Kích thước | Mô tả |
|------------|------------|--------|
| Debug APK | ~50-70MB | Có debug info, không tối ưu |
| Release APK | ~25-35MB | Tối ưu cơ bản |
| Split APK (arm64) | ~15-20MB | Tối ưu cho điện thoại hiện đại |
| Split APK (arm32) | ~15-20MB | Tối ưu cho điện thoại cũ |

## ⚡ Tối ưu kích thước APK

### 1. Trong pubspec.yaml:
```yaml
flutter:
  uses-material-design: true
  # Không include assets không cần thiết
```

### 2. Build với tham số tối ưu:
```bash
flutter build apk --release --shrink --split-per-abi
```

### 3. Kiểm tra kích thước:
```bash
flutter build apk --release --analyze-size
```

## 🔧 Troubleshooting

### Lỗi Gradle build failed:
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter build apk --release
```

### Lỗi Firebase/Google Services:
- Kiểm tra `android/app/google-services.json` có đúng package name
- Đảm bảo Google Services plugin được thêm trong build.gradle

### Lỗi signing:
```bash
# Kiểm tra signing config trong android/app/build.gradle
# Đảm bảo debug keystore có sẵn
```

### Lỗi memory:
```bash
export GRADLE_OPTS="-Xmx4g -XX:MaxMetaspaceSize=512m"
flutter build apk --release
```

## 📋 Checklist trước khi build

- [ ] `flutter doctor` không có lỗi
- [ ] `flutter pub get` chạy thành công  
- [ ] Test app với `flutter run` trước
- [ ] Kiểm tra `android/app/google-services.json`
- [ ] Đảm bảo có đủ dung lượng disk (~2GB)
- [ ] Kiểm tra package name trong build.gradle

## 🎉 Sau khi build thành công

### File APK sẽ có tại:
```
build/app/outputs/flutter-apk/app-release.apk
```

### Test APK:
1. Copy file APK vào điện thoại Android
2. Bật "Unknown sources" trong Settings
3. Install APK
4. Test tất cả tính năng

### Upload lên Store:
- **Google Play**: Sử dụng App Bundle (`.aab`)
- **Direct distribution**: Sử dụng APK Release

---

## 🚀 Quick Commands

```bash
# Build nhanh cho test
flutter build apk --debug

# Build production
flutter build apk --release --split-per-abi

# Build cho Play Store  
flutter build appbundle --release
```

**Happy building! 📱✨**