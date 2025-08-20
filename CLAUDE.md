# CLAUDE.md

File này cung cấp hướng dẫn cho Claude Code (claude.ai/code) trong quá trình làm việc với code trong kho lưu trữ này.

## Các lệnh phát triển (Development Commands)

**Lệnh Flutter:**

- `flutter pub get` - Cài đặt dependencies
- `flutter pub upgrade` - Nâng cấp dependencies
- `flutter clean` - Xóa cache build
- `flutter build apk` - Build APK Android
- `flutter build appbundle` - Build App Bundle Android
- `flutter run` - Chạy app ở chế độ debug
- `flutter run --release` - Chạy app ở chế độ release
- `flutter test` - Chạy unit tests
- `flutter analyze` - Chạy phân tích code tĩnh
- `flutter pub run flutter_launcher_icons:main` - Tạo app icons

**Phát triển Android:**

- `cd android && ./gradlew clean` - Xóa cache build Android
- `cd android && ./gradlew assembleDebug` - Build debug APK
- `cd android && ./gradlew assembleRelease` - Build release APK

## Kiến trúc tổng quan (Architecture Overview)

Đây là ứng dụng Flutter đặt tour du lịch trong nước sử dụng **kiến trúc GetX** với các pattern chính:

### Kiến trúc cốt lõi (Core Architecture)

- **GetX State Management**: Controllers xử lý logic nghiệp vụ và trạng thái
- **Repository Pattern**: Tầng trừu tượng hóa dữ liệu, mỗi thực thể chính có một Repository
- **Feature-First Structure**: Code được tổ chức theo từng tính năng trong thư mục `features/`
- **Model-View-Controller**: Tách biệt rõ ràng các concerns
- **Dependency Injection**: GetX bindings cho automatic dependency management
- **Interface-Based Architecture**: Sử dụng `BaseUserModel` interface để đảm bảo type safety
- **Role-Based Navigation**: Phân luồng điều hướng dựa trên vai trò người dùng sau đăng nhập
- **Centralized Session Management**: `MainController` quản lý trạng thái đăng nhập toàn ứng dụng

### Cấu trúc dự án (Project Structure)

```
lib/
├── core/                 # Cac thanh phan cot loi, dung chung toan ung dung
│   ├── config/           # Cau hinh, API keys (doc tu .env)
│   ├── constants/        # Hang so an toan (ten collection, roles, status...)
│   ├── services/         # Cac lop dich vu ky thuat (IdGenerator, ImageUpload...)
│   ├── utils/            # Cac ham tien ich thuan tuy (Validators, Formatters, Enums)
│   │   └── enums/
│   └── widgets/          # Cac widget UI co the tai su dung o bat ky dau
│
├── data/                 # Tang du lieu (Data Layer)
│   ├── models/           # Cac lop Model anh xa du lieu tu PDM
│   └── repositories/     # Cac lop Repository truy cap du lieu Firebase
│
├── features/             # Tang trinh bay (Presentation), to chuc theo tinh nang
│   ├── authentication/   # Tinh nang Dang nhap, Dang ky
│   │   ├── controllers/
│   │   │   └── auth_controller.dart
│   │   ├── views/
│   │   │   ├── login_screen.dart
│   │   │   └── register_screen.dart
│   │   └── auth_binding.dart
│   │
│   ├── main/             # Controller chinh quan ly session toan ung dung
│   │   └── main_controller.dart
│   │
│   ├── home/             # Tinh nang Trang chu (danh cho Customer)
│   │   ├── controllers/
│   │   │   └── home_controller.dart
│   │   ├── views/
│   │   │   └── home_screen.dart
│   │   └── home_binding.dart
│   │
│   ├── admin_dashboard/  # Bang dieu khien danh cho Admin
│   │   ├── controllers/
│   │   │   └── admin_dashboard_controller.dart
│   │   ├── views/
│   │   │   └── admin_dashboard_screen.dart
│   │   └── admin_dashboard_binding.dart
│   │
│   ├── tour_guide_dashboard/ # Bang dieu khien danh cho Tour Guide
│   │   ├── controllers/
│   │   │   └── tour_guide_dashboard_controller.dart
│   │   ├── views/
│   │   │   └── tour_guide_dashboard_screen.dart
│   │   └── tour_guide_dashboard_binding.dart
│   │
│   ├── splash/           # Tinh nang Man hinh cho
│   │   ├── controllers/
│   │   ├── views/
│   │   └── splash_binding.dart
│   │
│   └── ...               # Cac tinh nang khac se duoc them vao day (profile, booking...)
│
├── routes/               # Quan ly dieu huong (GetX)
│   ├── app_pages.dart    # Dinh nghia GetPage, lien ket route-view-binding
│   └── app_routes.dart     # Dinh nghia hang so ten route
│
└── main.dart             # Diem khoi dau cua ung dung
```

### Các thành phần chính (Key Components)

**Vai trò người dùng & Views:**

- **Guest (Khách vãng lai):** Trải nghiệm không cần đăng nhập. Có thể xem/tìm kiếm tour. Bị yêu cầu đăng nhập khi thực hiện hành động đặt tour.
- **Customer**: Xem chi tiết tour, đặt tour, đặt cọc, đánh giá tour đã tham gia, quản lý đơn hàng đã đặt
- **Tour Guide**: Xem danh sách tour được phân công hướng dẫn, xem danh sách khách hàng của tour mình hướng dẫn, điểm danh khách hàng
- **Admin**: Quản lý user, quản lý tour, quản lý destination, quản lý booking,analytics

**Data Models:**

- **Core User Entities**: Admin, Customer, TourGuide (tất cả implement `BaseUserModel` interface)
- **Business Entities**: Tour, Booking (với denormalized `tripStartDate`/`tripEndDate`), Destination, Trip, Tourist
- **Support Entities**: Review, Promotion (yearly reset ID với type classification), Notification, Broadcast
- **Helper Models**: 
  - `Province`: Quản lý địa danh tỉnh/thành
  - `Counter`: Hỗ trợ ID generation với yearly reset capability
  - `AppliedPromotion`: Bảng quan hệ nhiều-nhiều giữa Tour và Promotion (cấu hình khuyến mãi)
- **Image Models**: 
  - `TourImage` (explicit default với `isDefault` field)
  - `DestinationImage` (implicit default - ảnh đầu tiên) 
  - `ReviewImage` (implicit default - ảnh đầu tiên)
- **Itinerary**: `TourItinerary` (lịch trình tour chi tiết với format `[TOUR_ID]_DAY[X]_[STT]`)
- **Enhanced Enums**: Đầy đủ trong `core/utils/enums/` với `.value`, `.fromString()`, `.displayName` properties
- **LockReason System**: `Customer` model có advanced lock reason handling với predefined + custom reasons

**Repository Pattern:**

- `AuthRepository` - Quản lý logic xác thực người dùng thủ công. Không dùng Firebase Auth.
- `TourRepository` - Quản lý dữ liệu tour với denormalization updates
- `BookingRepository` - Các thao tác booking với comprehensive dependency injection và auto-complete logic
- `CustomerRepository` - Dữ liệu khách hàng với `getAllCustomerIds()` cho broadcast và LockReason handling
- `TourGuideRepository` - Dữ liệu hướng dẫn viên với `getAllTourGuideIds()` cho broadcast
- `AdminRepository` - Các thao tác admin với comprehensive user management
- `PromotionRepository` - Quản lý khuyến mãi với yearly reset ID và type classification (percentage/fixed)
- `AppliedPromotionRepository` - Quan hệ nhiều-nhiều giữa Promotion và Tour (cấu hình khuyến mãi)
- `NotificationRepository` - Thông báo cá nhân cho từng người dùng
- `BroadcastRepository` - Tin nhắn hàng loạt do Admin tạo và phân phát
- `TripRepository` - Quản lý chuyến đi với capacity management và status updates
- `TouristRepository` - Quản lý hành khách với check-in functionality và validation
- `TourItineraryRepository` - Quản lý lịch trình tour chi tiết
- **Image Repositories**:
  - `TourImageRepository` - Explicit default image management với Transaction safety
  - `DestinationImageRepository` - Implicit default (first image) management
  - `ReviewImageRepository` - Implicit default (first image) management với review integration
- `ProvinceRepository` - Quản lý danh sách tỉnh/thành với image management
- `DestinationRepository` - Quản lý điểm đến với comprehensive image handling
- `ReviewRepository` - Quản lý đánh giá với Tour rating denormalization updates

**BaseUserModel Interface:**

- **Kiến trúc Type-Safe**: Tất cả user models (Customer, TourGuide, Admin) implement interface `BaseUserModel`
- **Unified Property Access**: Cung cấp các thuộc tính chung: `id`, `username`, `fullName`, `email`, `phone`, `gender`, `avatarUrl`
- **NoSuchMethodError Prevention**: Đảm bảo type safety khi truy cập thuộc tính user trong controllers và views
- **MainController Integration**: `MainController.currentUser` sử dụng type `BaseUserModel?` thay vì `dynamic`

**Services:**

- `CloudinaryService` - Upload và quản lý hình ảnh
- `IdGeneratorService` - Tạo ID duy nhất cho entities

### Tích hợp Firebase (Firebase Integration)

- **Lưu ý quan trọng:** Dự án này **KHÔNG SỬ DỤNG Firebase Authentication**. Việc xác thực người dùng được thực hiện thủ công bằng cách so sánh password plaintext lưu trong Firestore
- **Database**: Cloud Firestore cho lưu trữ dữ liệu
- **Configuration**: `google-services.json` cho cấu hình Firebase Android

### Navigation

- **GetX Routing**: Quản lý route declarative với `Get.offAllNamed()` cho navigation dựa trên vai trò
- **Role-based Navigation**: Kiến trúc điều hướng phân quyền sau đăng nhập thành công:
  - **Customer**: `Get.offAllNamed('/home')` - Điều hướng đến HomeScreen với các tính năng dành cho khách hàng
  - **TourGuide**: `Get.offAllNamed('/tour-guide-dashboard')` - Điều hướng đến TourGuideDashboard với danh sách tour được phân công
  - **Admin**: `Get.offAllNamed('/admin-dashboard')` - Điều hướng đến AdminDashboard với các chức năng quản trị toàn hệ thống
- **Guest Flow Navigation:** Ứng dụng khởi động sẽ vào thẳng trang chủ (`/home`). Các nút hành động (Đặt tour) sẽ điều hướng đến trang đăng nhập (`/login`) nếu người dùng chưa xác thực.
- **MainController Integration**: Sử dụng `MainController` để theo dõi trạng thái đăng nhập và vai trò người dùng thông qua `BaseUserModel` interface
- **Bindings**: Automatic dependency injection per route với GetX bindings

### Ghi chú phát triển (Development Notes)

- **API Keys**: Thông tin Cloudinary trong `lib/core/config/config.dart`
- **Android Config**: Kotlin 1.8.22 được force trong build.gradle để tương thích
- **Asset Management**: Hình ảnh và icons trong thư mục `assets/`
- **Localization**: Hỗ trợ tiếng Việt
- **Voice Search**: Tích hợp chức năng speech-to-text

### Testing

- Unit tests nên được thêm vào thư mục `test/`
- Widget tests có thể chạy với `flutter test`
- Integration tests nên tập trung vào user flows theo role

## Quy tắc phát triển (Development Rules)

### Quy tắc VÀNG #0: Tiêu Chuẩn Repository

Tất cả các file Repository trong dự án **BẮT BUỘC** phải tuân thủ các tiêu chuẩn sau để đảm bảo chất lượng và sự nhất quán.

1.  **Dependency Injection:**

    - Tất cả các dependency (ví dụ: `FirebaseFirestore`, các repository khác, các service) phải được inject thông qua **constructor**.

2.  **Xử lý Lỗi & Logging:**

    - Tất cả các phương thức public phải được bọc trong khối `try-catch`.
    - Sử dụng `developer.log('...', name: 'TênRepository')` để ghi log chi tiết cho cả trường hợp thành công và thất bại.
    - Các hàm `get...ById` phải trả về `nullable` (ví dụ: `Future<Model?>`) nếu không tìm thấy, **không được** ném Exception.

3.  **An Toàn Giao Dịch (Transaction Safety):**

    - Bất kỳ thao tác nào cần thay đổi dữ liệu trên **nhiều document hoặc nhiều collection khác nhau** (ví dụ: tạo `Review` và cập nhật `Tour`) **BẮT BUỘC** phải được thực hiện bên trong một `FirebaseFirestore.instance.runTransaction`.
    - Logic kiểm tra trùng lặp dữ liệu trong các hàm `create...` cũng nên được đặt bên trong transaction để tránh "race condition".

4.  **Sử dụng Batch Operations:**

    - Khi cần thực hiện cùng một thao tác (tạo, sửa, xóa) trên nhiều document, hãy sử dụng `WriteBatch` để tối ưu hiệu năng và đảm bảo tính "nguyên tử".

5.  **Tài liệu (Documentation):**
    - Tất cả các phương thức public phải có bình luận DartDoc (`///`) chi tiết, giải thích rõ: mục đích, `@param`, `@returns`, và `@throws`.

### **Quy tắc VÀNG #0.1: BaseUserModel Interface Architecture**

Để đảm bảo type safety và tránh NoSuchMethodError, tất cả các user models phải tuân thủ kiến trúc interface sau:

1. **BẮT BUỘC implement BaseUserModel:**

   - Tất cả user models (Customer, TourGuide, Admin) phải implement `BaseUserModel` interface
   - Interface cung cấp các getter mapping đến thuộc tính cụ thể của từng model

2. **Property Mapping Standards:**

   ```dart
   // Customer model
   @override String get id => cusId;
   @override String get fullName => cusFullname;
   @override String? get avatarUrl => cusAvatar;

   // TourGuide model
   @override String get id => tgId;
   @override String get fullName => tgFullname;
   @override String? get avatarUrl => tgAvatar;

   // Admin model
   @override String get id => adId;
   @override String get fullName => adFullname;
   @override String? get avatarUrl => adAvatar;
   ```

3. **Controller Integration:**

   - `MainController.currentUser` phải sử dụng type `Rxn<BaseUserModel>`
   - Tất cả controller khác truy cập user qua interface properties
   - **KHÔNG ĐƯỢC** truy cập trực tiếp vào `cusAvatar`, `tgAvatar`, `adAvatar` - phải dùng `user.avatarUrl`

4. **Type Safety Benefits:**
   - Compile-time error checking thay vì runtime NoSuchMethodError
   - Consistent API across tất cả user types
   - Dễ dàng refactor và maintain code

### Quy tắc tạo ID

- **BẮT BUỘC**: Tất cả entities phải tuân thủ quy tắc tạo ID trong `lib/core/services/id_generator_service.dart`
- **10 nhóm quy tắc** được định nghĩa rõ ràng:
  1. **Tự động Firebase**: Destination_Image, Tour_Image, Applied_Promotion, Review, Review_Image, Notification, Broadcast
  2. **Bộ đếm đơn giản**: Admin, Customer (sử dụng transaction với counter)
  3. **Bộ đếm theo năm & Loại (Promotion)**: `[YY]_PR_[TYPE_CODE][STT]` (ví dụ: `25_PR_P001` cho percentage, `25_PR_F002` cho fixed amount). Sử dụng các counter riêng biệt (`promotion_percentage`, `promotion_fixed`)
  4. **Thủ công**: Province (Admin nhập trực tiếp)
  5. **Thời gian**: Booking (format: YYMMDD-HHMMSS-XXXX)
  6. **Dựa trên Booking**: Tourist (format: BOOKING_ID_INDEX)
  7. **Destination**: DEST*[TÊN VIẾT TẮT]*[STT] (ví dụ: DEST_VHL_01)
  8. **Tour**: [YY]_TOUR_[AREA]_[XNX]D_[STT] (ví dụ: 24_TOUR_DALAT_3N2D_001)
  9. **Trip**: TRIP*[TOUR_RÚT_GỌN]*[YYYYMMDD]
  10. **Tour Itinerary**: [TOUR_ID]_DAY[X]_[STT]
- **Validation**: Sử dụng `isValidId()` và `parseId()` để kiểm tra tính hợp lệ

### Quy tắc Validation

- **BẮT BUỘC**: Tất cả input phải được validate theo `lib/core/utils/validators.dart`
- **Validators có sẵn**:
  - `validateEmail()`: Kiểm tra email hợp lệ
  - `validatePassword()`: Mật khẩu ít nhất 6 ký tự, có chữ hoa, thường, số và ký tự đặc biệt
  - `validatePhone()`: Số điện thoại Việt Nam (10 số, bắt đầu bằng 0)
  - `validateCCCD()`: CCCD 12 số, tự động kiểm tra theo tuổi
  - `validateDateOfBirth()`: Ngày sinh hợp lệ, có thể set tuổi tối thiểu
  - `validateHireDate()`: Ngày vào làm hợp lệ cho nhân viên
  - `validateDestinationFee()`: Kiểm tra phí địa điểm du lịch
- **Sử dụng**: Validators trả về `null` nếu hợp lệ, `String` lỗi nếu không hợp lệ

### Quy tắc VÀNG #1: Xử lý Enhanced Enums

Đây là quy tắc quan trọng nhất để đảm bảo tính nhất quán và an toàn kiểu dữ liệu trong toàn bộ dự án. Tất cả các file `enum` trong `core/utils/enums/` đều được viết theo chuẩn "enhanced enum".

**KHI LÀM VIỆC VỚI MODEL VÀ REPOSITORY, BẮT BUỘC TUÂN THỦ:**

1.  **Trong Model (ví dụ: `customer_model.dart`):**

    - **Khai báo thuộc tính:** Phải sử dụng kiểu `enum` (ví dụ: `final UserStatus cusStatus;`).
    - **Hàm `fromMap` (Đọc từ Firebase):**
      - Phải gọi hàm static `.fromString(map['key'])` đã được định nghĩa sẵn trong file `enum`.
      - **KHÔNG ĐƯỢC** tự viết lại logic `_...FromString` hay `firstWhere`.
      - _Ví dụ ĐÚNG:_ `cusStatus: UserStatus.fromString(map['cus_status'])`
    - **Hàm `toMap` (Ghi lên Firebase):**
      - Phải sử dụng thuộc tính `.value` của `enum` để lấy giá trị chuỗi.
      - **KHÔNG ĐƯỢC** dùng `.name` hay `.toString()`.
      - _Ví dụ ĐÚNG:_ `'cus_status': cusStatus.value`

2.  **Trong Repository (ví dụ: `customer_repository.dart`):**
    - **Tham số hàm:** Các hàm nhận vào một trạng thái phải sử dụng kiểu `enum`.
      - _Ví dụ ĐÚNG:_ `updateStatus(BookingStatus newStatus)`
    - **Câu lệnh `update()`:** Khi cập nhật, phải dùng `.value`.
      - _Ví dụ ĐÚNG:_ `update({'cus_status': UserStatus.locked.value})`
    - **Câu lệnh `where()`:** Khi truy vấn, phải dùng `.value`.
      - _Ví dụ ĐÚNG:_ `.where('cus_status', isEqualTo: UserStatus.active.value)`

**Luôn luôn tham chiếu đến file enum tương ứng để xem các hàm và thuộc tính có sẵn (`.value`, `.fromString`, `.displayName`...) trước khi viết code.**

### **Quy tắc VÀNG #2: Sử dụng Giao dịch (Transaction) cho các Thao tác Phức hợp**

Đây là quy tắc **BẮT BUỘC** để đảm bảo tính toàn vẹn dữ liệu (Data Integrity).

**1. Khi nào cần dùng `Transaction`:**

- Khi một hành động nghiệp vụ đòi hỏi phải **CẬP NHẬT nhiều document** khác nhau (ví dụ: xác nhận booking và cập nhật `Trip` capacity).
- Khi một hành động nghiệp vụ có logic **ĐỌC-RỒI-GHI** trên cùng một document (ví dụ: đọc giá trị `counter` rồi tăng lên và ghi lại).

**2. Pattern "Đọc Trước, Ghi Trong Transaction" cho việc Tạo Mới (Ví dụ: `createCustomer`):**

- Do giới hạn kỹ thuật của Firestore không cho phép `Query` bên trong `Transaction`, chúng ta **BẮT BUỘC** phải tuân thủ pattern sau để kiểm tra trùng lặp:

  - **Bước A (Ngoài Transaction - Read Phase):** Thực hiện TẤT CẢ các câu `Query` (`.where(...)`) để kiểm tra trùng lặp dữ liệu (email, username...) **TRƯỚC KHI** bắt đầu transaction. Nếu phát hiện trùng lặp, `throw Exception` ngay lập tức.
  - **Bước B (Bên trong Transaction - Write Phase):** Nếu không có trùng lặp, **BÂY GIỜ** mới bắt đầu `_firestore.runTransaction`. Bên trong transaction, chỉ thực hiện các thao tác ghi an toàn như `_idGenerator.generateIdFromCounter(...)` và `transaction.set(...)`.

  ```dart
  // VÍ DỤ PATTERN ĐÚNG
  Future<Customer> createCustomer(...) async {
    // BƯỚC A: KIỂM TRA TRÙNG LẶP (NGOÀI TRANSACTION)
    final emailExists = await isEmailExists(email);
    if (emailExists) throw Exception('Email đã tồn tại.');

    // BƯỚC B: TẠO MỚI (TRONG TRANSACTION)
    return await _firestore.runTransaction((transaction) async {
      final newId = await _idGenerator.generateIdFromCounter(..., transaction: transaction);
      final newCustomer = Customer(cusId: newId, ...);
      transaction.set(customerDocRef, newCustomer.toMap());
      return newCustomer;
    });
  }
  ```

**3. Pattern "Đọc và Ghi" cho việc Cập nhật (Ví dụ: `setDefaultImageForTour`):**

- Đối với các nghiệp vụ cần đọc một loạt document để quyết định việc cập nhật, pattern đúng là:
  - **Bước A (Ngoài Transaction - Read Phase):** Thực hiện `Query` để lấy về danh sách `DocumentSnapshot` cần xử lý.
  - **Bước B (Bên trong Transaction - Write Phase):** Bắt đầu `runTransaction`. Bên trong, duyệt qua danh sách `DocumentSnapshot` đã lấy và thực hiện các lệnh `transaction.update()` trên từng `DocumentReference`.

### Quy tắc Enum trạng thái

- **BẮT BUỘC**: Tất cả trạng thái phải sử dụng enum trong `lib/core/utils/enums/`
- **Enums có sẵn**:
  - `BookingStatus`: Trạng thái đơn đặt tour
  - `TourStatus`: Trạng thái tour
  - `TripStatus`: Trạng thái chuyến đi
  - `UserRole`: Vai trò người dùng (admin, customer, guide)
  - `UserStatus`: Trạng thái người dùng (active, inactive, locked)
  - `PaymentMethod`: Phương thức thanh toán
  - `PaymentStatus`: Trạng thái thanh toán
  - `DestinationStatus`: Trạng thái destination
  - `PromotionStatus`: Trạng thái khuyến mãi
  - `NotificationType`: Loại thông báo
  - `RecipientType`: Loại người nhận thông báo
- **Import**: Sử dụng `import 'package:your_app/core/utils/enums/index.dart';` để import tất cả enums
- **Validation**: Tất cả enum values phải được validate trước khi lưu database

### **Quy tắc VÀNG #4: Ngôn Ngữ Thống Nhất (Thuần Việt 100%)**

Để đảm bảo code dễ đọc và trải nghiệm người dùng tốt nhất, toàn bộ dự án phải tuân thủ nghiêm ngặt các quy tắc về ngôn ngữ sau:

**1. Thông báo lỗi cho Người dùng (`throw Exception`):**

- **BẮT BUỘC:** Phải viết bằng **Tiếng Việt có dấu, đầy đủ, lịch sự và thân thiện**.
- _Ví dụ ĐÚNG:_ `throw Exception('Mã tour không được để trống.');`

**2. Thông báo Gỡ lỗi (`developer.log`):**

- **BẮT BUỘC:** Phải viết bằng **Tiếng Việt có dấu**.
- **QUAN TRỌNG:** Các tên class, tên biến, hoặc các thuật ngữ kỹ thuật trong nội dung log phải được **"Việt hóa"** thành các từ ngữ dễ hiểu.
- _SAI:_ `log('Error getting tour guide with ID $guideId');`
- _ĐÚNG:_ `log('Lỗi lấy hướng dẫn viên với ID $guideId');`

**3. Bình luận Code (Comments):**

- **BẮT BUỘC:** Phải viết bằng **Tiếng Việt có dấu** để tài liệu hóa code.

**4. Bảng Thuật Ngữ Việt Hóa (Để tham khảo):**

- `TourGuide` -> "hướng dẫn viên" (hoặc "HDV")
- `Customer` -> "khách hàng" (hoặc "KH")
- `Tour` -> "tour"
- `Trip` -> "chuyến đi"
- `Booking` -> "đơn đặt tour" (hoặc "booking")
- `Destination` -> "địa điểm"
- `Promotion` -> "khuyến mãi"
- `Review` -> "đánh giá"
- `Itinerary` -> "lịch trình"

**5. CÁC NGOẠI LỆ (KHÔNG DỊCH):**

- **Code & Từ khóa kỹ thuật:** **TUYỆT ĐỐI KHÔNG** dịch tên class, tên phương thức, tên biến, tên package, hay các từ khóa của ngôn ngữ lập trình (ví dụ: `class`, `Future`, `await`...).
- **Định danh Debug (`name` trong `log`):** Tham số `name` trong `developer.log` **BẮT BUỘC** phải được giữ nguyên bằng tiếng Anh theo tên class (`name: 'TourRepository'`). Điều này rất quan trọng để có thể lọc log theo từng file repository khi debug.

### **Quy tắc VÀNG #5: BẮT BUỘC Tuân thủ Design System**

Đây là quy tắc quan trọng để đảm bảo tính nhất quán giao diện và khả năng bảo trì của toàn bộ ứng dụng.

**1. Nguyên tắc cốt lõi:**

- **BẮT BUỘC:** Mọi thành phần giao diện phải được xây dựng dựa trên các yếu tố đã được định nghĩa trong Design System để đảm bảo tính nhất quán, dễ bảo trì và tái sử dụng.
- **Mục đích:** Tránh việc mỗi developer tự ý thiết kế UI, dẫn đến giao diện không đồng nhất và khó bảo trì.

**2. TUYỆT ĐỐI KHÔNG hard-code magic numbers:**

- **KHÔNG ĐƯỢC** viết trực tiếp các giá trị như:
  - Màu sắc: `color: Colors.orange` ❌
  - Kích thước: `padding: EdgeInsets.all(16)` ❌
  - Font size: `fontSize: 14` ❌
  - Border radius: `borderRadius: BorderRadius.circular(12)` ❌
- **PHẢI** sử dụng từ Design System:
  - `color: AppColors.primaryOrange` ✅
  - `padding: AppDimensions.sectionTitlePadding` ✅
  - `style: AppTextStyles.tourCardTitle(context)` ✅
  - `borderRadius: BorderRadius.circular(AppDimensions.tourCardBorderRadius)` ✅

**3. BẮT BUỘC sử dụng các hằng số từ core/theme/:**

- **Màu sắc:** Phải được lấy từ `app_colors.dart`

  ```dart
  // ❌ SAI
  Container(color: Colors.grey[100])

  // ✅ ĐÚNG
  Container(color: AppColors.homeBackground)
  ```

- **Kích thước & Spacing:** Phải được lấy từ `app_dimensions.dart`

  ```dart
  // ❌ SAI
  Padding(padding: EdgeInsets.all(12))
  SizedBox(height: 8)

  // ✅ ĐÚNG
  Padding(padding: AppDimensions.headerPadding)
  SizedBox(height: AppDimensions.spacingLarge)
  ```

- **Text Styles:** Phải được lấy từ `app_text_styles.dart`

  ```dart
  // ❌ SAI
  Text('Title', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))

  // ✅ ĐÚNG
  Text('Title', style: AppTextStyles.sectionTitle(context))
  ```

**4. Ưu tiên tái sử dụng Reusable Widgets từ core/widgets/:**

- **Trước khi tạo widget mới:** PHẢI kiểm tra trong `core/widgets/` xem đã có widget tương tự chưa
- **Widgets có sẵn:**
  - `AppTourCard` - Card hiển thị thông tin tour
  - `AppSectionHeader` - Header của các section với nút "Xem tất cả"
- **Ví dụ sử dụng:**

  ```dart
  // ❌ SAI - Tự build tour card
  Widget _buildTourCard(tour) {
    return Container(...); // Tự thiết kế
  }

  // ✅ ĐÚNG - Dùng widget có sẵn
  AppTourCard(
    tour: tour,
    onTap: () => handleTap(),
    getProvinceName: getProvinceNameFunction,
  )
  ```

**5. Luôn tham chiếu đến tài liệu Design System:**

- **UI_DESIGN_GUIDE.md:** Hướng dẫn chi tiết về quy chuẩn thiết kế
- **USAGE_EXAMPLE.dart:** Code mẫu cách sử dụng Design System
- **Khi có thắc mắc:** Đọc tài liệu trước khi tự quyết định

**6. Quy trình implement UI mới:**

1. **Kiểm tra Design System:** Xem có components/styles phù hợp không
2. **Tái sử dụng:** Dùng widgets và styles có sẵn
3. **Mở rộng nếu cần:** Nếu thiếu, thêm vào Design System (không hard-code)
4. **Review:** Đảm bảo không có magic numbers

**🚨 Lưu ý quan trọng:**

- Design System đã được tối ưu qua 6 giờ chỉnh sửa HomeScreen
- Việc tuân thủ Design System là **BẮT BUỘC**, không phải tùy chọn
- Mọi thay đổi về UI phải được cập nhật vào Design System để đồng bộ

### Quy tắc Logic nghiệp vụ

- **BẮT BUỘC**: Tuân thủ tất cả business rules trong file `BUSINESS_RULES.md`
- **Bao gồm**:
  - Quy tắc User Management (Customer, Tour Guide, Admin)
  - Quy tắc Tour Management (tạo tour, booking, status flow)
  - Quy tắc Booking Management (status flow, payment rules)
  - Quy tắc Destination Management
  - Quy tắc Review System
  - Quy tắc Notification
  - Quy tắc Permission & Security
  - Quy tắc Data Validation
  - Quy tắc Error Handling
  - Quy tắc Performance
- **Đặc biệt chú ý:**
  - Logic đăng nhập phải hỗ trợ 3 phương thức: email, username, phone.
  - Logic đăng ký phải kiểm tra sự tồn tại của email, username, phone trên cả 3 collection người dùng.
  - Mật khẩu được lưu và so sánh dưới dạng văn bản thuần (plaintext).
  - Khi cập nhật ảnh avatar của người dùng (Admin, Customer, TourGuide), logic phải bao gồm cả việc **xóa file ảnh cũ trên Cloudinary** sau khi đã cập nhật thành công URL mới vào Firestore để tránh lưu trữ rác.
  - Logic tạo ảnh cho Destination và Review phải tuân thủ quy tắc "ảnh đầu tiên là mặc định" đã định nghĩa trong BUSINESS_RULES.md.
  - Logic khuyến mãi được chia làm 2 cấp: `Applied_Promotion` là bảng cấu hình (Tour nào có KM nào), còn trường `used_promotion_id` trong `Booking` là bản ghi lịch sử (Booking nào đã dùng KM nào).
  - Logic tính toán giá tiền và khuyến mãi trong `BookingController` phải tuân thủ nghiêm ngặt công thức đã định nghĩa trong `BUSINESS_RULES.md`.
- **Khi code**: Luôn kiểm tra business rules trước khi implement tính năng mới

### Quy tắc Hệ thống Khuyến mãi (Promotion System)

Hệ thống khuyến mãi sử dụng kiến trúc 2 cấp độ để tách biệt cấu hình và giao dịch:

**🎯 Cấp độ 1 - Cấu hình (Applied_Promotion):**

- **Vai trò**: Bảng quan hệ nhiều-nhiều quản lý bởi Admin
- **Logic**: Định nghĩa Promotion nào được phép áp dụng cho Tour nào
- **Repository**: `AppliedPromotionRepository` với methods:
  - `applyPromotionToTour()` - Gán khuyến mãi cho tour
  - `removePromotionFromTour()` - Hủy gán khuyến mãi
  - `getPromotionIdsForTour()` - Lấy danh sách khuyến mãi khả dụng

**🎯 Cấp độ 2 - Giao dịch (Booking.used_promotion_id):**

- **Vai trò**: Ghi lại lịch sử sử dụng khuyến mãi cụ thể
- **Logic**: Lưu promotionId mà khách hàng đã chọn khi đặt tour
- **Constraint**: Mỗi booking chỉ áp dụng TỐI ĐA MỘT khuyến mãi

**📋 Business Rules:**

- **ID Format**: Promotion sử dụng yearly reset `PR[YY][XXX]` (Group 3)
- **Status Logic**: Tự động xác định dựa trên startDate/endDate:
  - `upcoming` → `active` → `expired`
- **Validation Chain**:
  1. Promotion phải có status `active`
  2. Promotion phải được cấu hình cho tour đó (qua Applied_Promotion)
  3. Booking chỉ được áp dụng 1 promotion duy nhất

**🔄 Workflow Integration:**

1. **Admin**: Tạo Promotion → Gán cho các Tour thông qua Applied_Promotion
2. **Customer**: Xem tour → Hệ thống query Applied_Promotion → Hiển thị khuyến mãi khả dụng
3. **Customer**: Đặt tour → Chọn 1 promotion → Lưu vào Booking.used_promotion_id
4. **System**: Tính tổng tiền dựa trên used_promotion_id để áp dụng giảm giá

**⚠️ Lưu ý Implementation:**

- Applied_Promotion là cấu hình (không thay đổi khi customer booking)
- Booking.used_promotion_id là lịch sử giao dịch (permanent audit trail)
- Tất cả validation phải kiểm tra cả 2 cấp độ này

### **Quy tắc VÀNG #6: Quản lý Hình ảnh & Cấu trúc Cloudinary**

Đây là hệ thống quy tắc bắt buộc cho việc quản lý hình ảnh và cấu trúc thư mục trên Cloudinary.

#### **1. Cấu trúc Thư mục Cloudinary (BẮT BUỘC)**

**🔥 QUY TẮC VÀNG:** Tất cả tên thư mục trên Cloudinary phải tuân thủ **PascalCase** và **dạng số ít**:

**✅ ĐÚNG:**

- `Tour/` - Chứa ảnh của các tour (có nhiều ảnh)
- `Customer/` - Chứa avatar của khách hàng (mỗi KH 1 ảnh)
- `TourGuide/` - Chứa avatar của HDV (mỗi HDV 1 ảnh)
- `Admin/` - Chứa avatar của admin (mỗi admin 1 ảnh)
- `Province/` - Chứa ảnh đại diện của tỉnh (mỗi tỉnh 1 ảnh)
- `Destination/` - Chứa ảnh của điểm đến (có nhiều ảnh)
- `Review/` - Chứa ảnh đính kèm đánh giá (có nhiều ảnh)

**❌ SAI:**

- `tours/`, `customers/`, `provinces/` (số nhiều)
- `tour/`, `customer/`, `province/` (lowercase)

#### **2. Logic Phân nhóm Entities**

**🎯 NHÓM 1: Entities có NHIỀU ảnh**

- **Tour**: `/Tour/[TOUR_ID]/image1.jpg`, `/Tour/[TOUR_ID]/image2.jpg`
- **Destination**: `/Destination/[DEST_ID]/img1.jpg`, `/Destination/[DEST_ID]/img2.jpg`
- **Review**: `/Review/[REVIEW_ID]/photo1.jpg`, `/Review/[REVIEW_ID]/photo2.jpg`

**🎯 NHÓM 2: Entities có MỘT ảnh đại diện**

- **Customer**: `/Customer/[CUSTOMER_ID]/avatar.jpg`
- **TourGuide**: `/TourGuide/[GUIDE_ID]/avatar.jpg`
- **Admin**: `/Admin/[ADMIN_ID]/avatar.jpg`
- **Province**: `/Province/PROV_[PROVINCE_CODE].jpg` (không có subfolder)

#### **3. Kiến trúc Logic Quản lý Ảnh Đại diện (BẮT BUỘC)**

Dự án sử dụng 3 mô hình quản lý ảnh đại diện khác nhau, phải được tuân thủ nghiêm ngặt:

1.  **Model Explicit Default (Chỉ dành cho `Tour_Image`):**

    - **Logic:** `Tour_Image` có trường `isDefault: boolean`. Hệ thống phải đảm bảo chỉ một ảnh có `isDefault = true` tại một thời điểm cho một tour.
    - **Implementation:** **BẮT BUỘC** phải sử dụng `Firebase Transaction` trong hàm `setDefaultImageForTour()` để đảm bảo tính nguyên tử khi đọc và cập nhật nhiều ảnh.

2.  **Model Implicit Default (Dành cho `Destination_Image`, `Review_Image`):**

    - **Logic:** Các collection này **KHÔNG** có trường `isDefault`. Ảnh đại diện được xác định tự động là ảnh có thời gian tạo cũ nhất.
    - **Implementation:** Repository phải cung cấp các câu truy vấn `orderBy(FieldPath.documentId)` hoặc `orderBy('created_at')` để lấy ảnh đầu tiên.

3.  **Model Direct URL Storage (Dành cho `User Avatars` & `Province`):**
    - **Logic:** URL của ảnh được lưu trực tiếp trong document của thực thể.
    - **Implementation:** Khi upload ảnh mới, logic **bắt buộc** phải bao gồm việc **xóa ảnh cũ trên Cloudinary** sau khi cập nhật Firestore thành công để tránh lưu trữ rác.

#### **4. Tiêu chuẩn Kỹ thuật cho Repository Quản lý Ảnh**

Tất cả các repository xử lý hình ảnh (`TourImageRepository`, `AdminRepository`...) phải tuân thủ:

1.  **Dependency Injection:** `CloudinaryService` và các dependency khác phải được inject qua constructor.
2.  **An toàn Giao dịch:**
    - Các thao tác nghiệp vụ phức hợp (như `setDefaultImageForTour`) phải dùng `Transaction`.
    - Các thao tác hàng loạt (tạo/xóa nhiều ảnh) phải dùng `WriteBatch`.
3.  **Xử lý Lỗi & Dọn dẹp:**
    - Logic xóa phải theo trình tự: Xóa trên Cloudinary trước -> Xóa trên Firestore. Nếu xóa trên Cloudinary thất bại, vẫn phải tiếp tục xóa trên Firestore.
4.  **Hiệu năng:**
    - Sử dụng `Future.wait` để upload/delete nhiều file trên Cloudinary song song.
    - `CloudinaryService` phải có logic giới hạn upload đồng thời và validation file.

#### **5. Ví dụ Code Triển Khai An Toàn**

**Transaction cho Set Default Image:**

```dart
// BẮT BUỘC dùng Transaction
await _firestore.runTransaction((transaction) async {
  // Đọc dữ liệu trước
  final querySnapshot = await _tourImageRef.where('tour_id', isEqualTo: tourId).get();

  // Ghi dữ liệu sau
  for (final doc in querySnapshot.docs) {
    // ... logic update ...
  }
});
```

**WriteBatch cho Xóa Hàng loạt:**

```dart
// Xóa trên Cloudinary trước (song song)
await Future.wait(cloudinaryDeleteTasks);

// Sau đó xóa trên Firestore (hàng loạt)
final batch = _firestore.batch();
for (final image in imagesToDelete) {
  batch.delete(docRef);
}
await batch.commit();
```

#### **6. Ví dụ Cấu trúc Thực tế**

```
Cloudinary Root/
├── Tour/
│   ├── 25_TOUR_DALAT_3N2D_001/
│   │   ├── tour_image_1.jpg
│   │   ├── tour_image_2.jpg
│   │   └── tour_image_3.jpg
│   └── 25_TOUR_HANOI_2N1D_002/
│       ├── hanoi_image_1.jpg
│       └── hanoi_image_2.jpg
├── Customer/
│   ├── KH00001/
│   │   └── avatar.jpg
│   └── KH00002/
│       └── avatar.jpg
├── Province/
│   ├── PROV_LDG.jpg
│   ├── PROV_HCM.jpg
│   └── PROV_HN.jpg
└── Admin/
    ├── AD001/
    │   └── avatar.jpg
    └── AD002/
        └── avatar.jpg
```

#### **7. Quy tắc Upload & Update**

**📤 Upload Logic:**

1. **Entities có nhiều ảnh**: Upload vào subfolder với tên entity ID
2. **Entities có một ảnh**:
   - **User avatars**: Upload vào subfolder với user ID
   - **Province**: Upload trực tiếp vào thư mục `Province/` (không có subfolder)

**🔄 Update Logic (BẮT BUỘC cho entities có MỘT ảnh):**

1. Upload ảnh mới lên Cloudinary
2. Cập nhật URL trong Firestore
3. **XÓA ảnh cũ** trên Cloudinary sau khi cập nhật thành công
4. Clear cache (nếu có)

```dart
// ✅ ĐÚNG - Update province image với cleanup
final newImageUrl = await _cloudinaryService.uploadImage(
  filePath,
  'province_${provinceId.toLowerCase()}',
  'Province', // Thư mục đúng chuẩn
);

await _firestore.doc(provinceId).update({'province_image_url': newImageUrl});

// XÓA ảnh cũ
if (oldImageUrl != null) {
  await _cloudinaryService.deleteImage(oldImageUrl);
}
```

#### **8. Repository Standards**

**🔧 MANDATORY cho Image Repositories:**

1. **Dependency Injection**: CloudinaryService phải được inject qua constructor
2. **Error Handling**: Comprehensive try-catch với Vietnamese error messages
3. **Transaction Safety**: Multi-document operations phải dùng Transaction
4. **Batch Operations**: Multiple operations dùng WriteBatch
5. **Cleanup Logic**: Xóa ảnh cũ khi update (cho entities có 1 ảnh)

#### **9. Validation Rules**

**📋 File Validation:**

- **Size**: Tối đa 10MB
- **Extensions**: jpg, jpeg, png, webp, gif
- **Path**: Không được rỗng, file phải tồn tại

**📋 Parameter Validation:**

- **fileName**: Không được rỗng
- **folderName**: Phải tuân thủ PascalCase, số ít
- **entityId**: Không được rỗng, phải hợp lệ theo ID rules

#### **10. Performance Optimization**

**⚡ Upload Performance:**

- **Concurrent Limit**: Tối đa 3 uploads đồng thời
- **Chunk Processing**: Xử lý batch operations theo chunks
- **Progress Tracking**: Log chi tiết cho debugging

**💾 Memory Management:**

- **File Size Check**: Validate trước khi load vào memory
- **Stream Disposal**: Proper cleanup cho streams
- **Cache Strategy**: Clear cache khi có update

#### **11. Error Handling Standards**

```dart
try {
  // Main operation
  final result = await _operation();
  developer.log('Thành công: ...', name: 'RepositoryName');
  return result;
} catch (e) {
  developer.log('Lỗi: $e', name: 'RepositoryName');

  // For get methods: return null/empty
  if (isGetMethod) return null;

  // For modify methods: rethrow
  throw Exception('Không thể thực hiện: $e');
}
```

**🚨 Lưu ý quan trọng:**

- Tất cả error messages phải bằng **Tiếng Việt có dấu**
- CloudinaryService phải có custom `CloudinaryException`
- Luôn log chi tiết với `name: 'RepositoryName'`
- Continue Firestore operations ngay cả khi Cloudinary delete fails

### **Quy tắc VÀNG #7: Multi-Tier Pricing Validation**

Đây là quy tắc bắt buộc cho việc validation hệ thống tính giá vé đa cấp theo BUSINESS_RULES.md.

#### **1. Validation cho Tour Model:**

**🔥 BẮT BUỘC** các trường pricing trong Tour model:

```dart
// Tour model phải có các trường sau:
- tourPrice: double (giá cơ bản, phải > 0)
- childPriceRatio: double (tỷ lệ giá trẻ em, 0.0-1.0)
- babyPriceRatio: double (tỷ lệ giá em bé, 0.0-1.0)
```

**Validation Rules:**

- `tourPrice` phải > 0 (sử dụng existing `validatePrice()`)
- `childPriceRatio` phải từ 0.0 đến 1.0
- `babyPriceRatio` phải từ 0.0 đến 1.0
- `childPriceRatio` phải >= `babyPriceRatio` (logic nghiệp vụ: trẻ em không rẻ hơn em bé)

#### **2. Validation cho Booking Model:**

**🔥 BẮT BUỘC** các trường snapshot pricing trong Booking:

```dart
// Booking model phải có các trường sau:
- adult_count: int (số lượng người lớn, phải >= 1)
- child_count: int (số lượng trẻ em, phải >= 0)
- baby_count: int (số lượng em bé, phải >= 0)
- adult_price: double (giá người lớn tại thời điểm booking)
- child_price: double (giá trẻ em tại thời điểm booking)
- baby_price: double (giá em bé tại thời điểm booking)
- total_amount: double (tổng tiền đã tính)
```

#### **3. Validation Functions trong validators.dart:**

**🔧 BẮT BUỘC thêm các validators mới:**

```dart
/// Validation cho price ratio (0.0 - 1.0)
static String? validatePriceRatio(double? ratio, String ratioName) {
  if (ratio == null) return '$ratioName không được để trống.';
  if (ratio < 0.0 || ratio > 1.0) {
    return '$ratioName phải từ 0% đến 100%.';
  }
  return null;
}

/// Validation cho passenger count
static String? validatePassengerCount({
  int? adultCount,
  int? childCount,
  int? babyCount,
  int? tourMinCapacity,
  int? tourMaxCapacity,
}) {
  // Adult requirement
  if (adultCount == null || adultCount < 1) {
    return 'Phải có ít nhất 1 hành khách người lớn.';
  }

  // Non-negative counts
  if (childCount == null || childCount < 0) {
    return 'Số lượng trẻ em không được âm.';
  }
  if (babyCount == null || babyCount < 0) {
    return 'Số lượng em bé không được âm.';
  }

  // Total capacity check
  final totalPassengers = adultCount + childCount + babyCount;
  if (tourMinCapacity != null && totalPassengers < tourMinCapacity) {
    return 'Tổng số hành khách phải ít nhất $tourMinCapacity người.';
  }
  if (tourMaxCapacity != null && totalPassengers > tourMaxCapacity) {
    return 'Tổng số hành khách không được quá $tourMaxCapacity người.';
  }

  return null;
}

/// Validation cho age category dựa trên ngày sinh
static String validateAgeCategory(DateTime birthDate, DateTime tripStartDate) {
  final age = _calculateAge(birthDate, tripStartDate);

  if (age < 2) return 'baby';
  if (age < 12) return 'child';
  return 'adult';
}

/// Helper: Tính tuổi chính xác
static int _calculateAge(DateTime birthDate, DateTime referenceDate) {
  int age = referenceDate.year - birthDate.year;
  if (referenceDate.month < birthDate.month ||
      (referenceDate.month == birthDate.month && referenceDate.day < birthDate.day)) {
    age--;
  }
  return age;
}
```

#### **4. Repository Logic Implementation:**

**🔄 BẮT BUỘC logic trong BookingRepository:**

```dart
/// Tính tổng tiền booking với multi-tier pricing
Future<double> calculateBookingAmount({
  required Tour tour,
  required int adultCount,
  required int childCount,
  required int babyCount,
}) async {
  // Validate passenger counts
  final validationError = Validators.validatePassengerCount(
    adultCount: adultCount,
    childCount: childCount,
    babyCount: babyCount,
    tourMinCapacity: tour.minCapacity,
    tourMaxCapacity: tour.maxCapacity,
  );

  if (validationError != null) {
    throw Exception(validationError);
  }

  // Calculate prices
  final adultPrice = tour.tourPrice;
  final childPrice = tour.tourPrice * tour.childPriceRatio;
  final babyPrice = tour.tourPrice * tour.babyPriceRatio;

  // Calculate total
  final totalAmount = (adultCount * adultPrice) +
                     (childCount * childPrice) +
                     (babyCount * babyPrice);

  return totalAmount;
}

/// Tạo booking với snapshot pricing
Future<Booking> createBookingWithPricing({...}) async {
  // Calculate pricing snapshot
  final adultPrice = tour.tourPrice;
  final childPrice = tour.tourPrice * tour.childPriceRatio;
  final babyPrice = tour.tourPrice * tour.babyPriceRatio;
  final totalAmount = await calculateBookingAmount(...);

  // Create booking with pricing data
  final booking = Booking(
    // ... other fields
    adultCount: adultCount,
    childCount: childCount,
    babyCount: babyCount,
    adultPrice: adultPrice,
    childPrice: childPrice,
    babyPrice: babyPrice,
    totalAmount: totalAmount,
  );

  return await createBooking(booking);
}
```

#### **5. Controller Logic Standards:**

**🎯 BẮT BUỘC trong BookingController:**

1. **Real-time Price Calculation**: Khi user thay đổi số lượng hành khách, tự động cập nhật tổng tiền
2. **Age Validation**: Tự động phân loại hành khách dựa trên ngày sinh và ngày khởi hành
3. **Form Validation**: Sử dụng tất cả validators mới để kiểm tra input
4. **Error Handling**: Show detailed error messages cho từng loại validation failure

#### **6. UI Requirements:**

**📱 BẮT BUỘC trong BookingScreen:**

- **Passenger Counter**: Separate inputs cho Adult/Child/Baby counts
- **Price Breakdown**: Hiển thị giá từng loại vé và tổng tiền
- **Age Info**: Tooltip/help text giải thích độ tuổi cho từng category
- **Real-time Updates**: Tự động cập nhật giá khi user thay đổi số lượng

#### **7. Testing Requirements:**

**🧪 BẮT BUỘC test cases:**

- Test calculation với các combination khác nhau của passenger counts
- Test validation với edge cases (0 adults, negative counts, exceed capacity)
- Test age category calculation với các ngày sinh khác nhau
- Test snapshot pricing consistency

**⚠️ Lưu ý quan trọng:**

- Tất cả pricing logic phải consistent với BUSINESS_RULES.md
- Age calculation phải chính xác đến ngày (không chỉ năm)
- Snapshot pricing đảm bảo giá không thay đổi sau khi booking
- Error messages phải bằng tiếng Việt và user-friendly

### **Quy tắc VÀNG #8: Denormalization Strategy**

Đây là quy tắc bắt buộc cho việc denormalization data để tối ưu performance và đảm bảo data consistency.

#### **1. Booking Model Denormalization (BẮT BUỘC)**

**🔥 QUY TẮC VÀNG:** Booking model phải có các trường denormalized để tối ưu queries:

```dart
// Booking model BẮT BUỘC có các trường sau:
- tripStartDate: DateTime (copy từ Trip.tripStartDate)  
- tripEndDate: DateTime (copy từ Trip.tripEndDate)
```

**Mục đích:**
- Giảm N+1 queries trong BookingHistoryController
- Tối ưu auto-complete booking logic
- Smart filtering không cần JOIN với Trip collection

#### **2. Smart Filtering Logic (BẮT BUỘC)**

**Pattern queries phải sử dụng denormalized fields:**

```dart
// ✅ ĐÚNG - Sử dụng denormalized dates
bookings.where('booking_status', isEqualTo: 'confirmed')
        .where('trip_end_date', isLessThan: now)

// ❌ SAI - Join với Trip collection
// Không được query Trip để lấy dates
```

**Smart Categories:**
- **Upcoming Bookings**: `bookingStatus == confirmed && tripStartDate > now`
- **No-Show Bookings**: `bookingStatus == confirmed && tripEndDate < now && không có tourist điểm danh`
- **Completed Bookings**: `bookingStatus == completed` (tự động khi có điểm danh)

#### **3. Data Consistency Requirements (BẮT BUỘC)**

**Transaction Safety:**
- Khi cập nhật Trip dates, **BẮT BUỘC** cập nhật tất cả Booking liên quan trong cùng Transaction
- Migration scripts phải đảm bảo backward compatibility
- Auto-complete logic **chỉ được** sử dụng denormalized dates

**Migration Standards:**
- Tất cả booking cũ phải được migrate: `scripts/booking_denormalization_migration.dart`
- Verification required: `scripts/verify_booking_migration.dart`
- Migration phải chạy thành công trước khi deploy production

#### **4. Implementation Rules**

**Repository Level:**
```dart
// BẮT BUỘC pattern khi tạo booking mới
final booking = Booking(
  // ... other fields
  tripStartDate: trip.tripStartDate,  // Denormalize
  tripEndDate: trip.tripEndDate,      // Denormalize
);
```

**Controller Level:**
- BookingHistoryController phải sử dụng denormalized fields cho filtering
- Không được query Trip collection để lấy dates
- Performance monitoring required cho các queries sử dụng denormalized data

### **Quy tắc VÀNG #9: Advanced Error Handling**

Đây là quy tắc bắt buộc cho việc xử lý lỗi advanced và logging comprehensive.

#### **1. Custom Exception Classes (BẮT BUỘC)**

**🔥 QUY TẮC VÀNG:** Tất cả services phải có custom exception classes:

```dart
/// ✅ ĐÚNG - Custom exception với error code
class IdGeneratorException implements Exception {
  final String message;
  final String? code;
  
  const IdGeneratorException(this.message, [this.code]);
  
  @override
  String toString() => 'IdGeneratorException: $message${code != null ? ' ($code)' : ''}';
}
```

**Mandatory Custom Exceptions:**
- `IdGeneratorException` cho IdGeneratorService
- `CloudinaryException` cho CloudinaryService  
- `ValidationException` cho Validators
- `RepositoryException` cho Repository operations

#### **2. Repository Error Handling Standards (BẮT BUỘC)**

**Comprehensive Try-Catch Pattern:**

```dart
/// BẮT BUỘC pattern cho tất cả repository methods
Future<Model?> getModelById(String id) async {
  try {
    final result = await _operation();
    developer.log('Thành công lấy model với ID: $id', name: 'RepositoryName');
    return result;
  } catch (e) {
    developer.log('Lỗi lấy model: $e', name: 'RepositoryName');
    
    // For get methods: return null/empty
    return null;  // KHÔNG ném exception
  }
}

Future<void> updateModel(Model model) async {
  try {
    await _operation();
    developer.log('Cập nhật model thành công', name: 'RepositoryName');
  } catch (e) {
    developer.log('Lỗi cập nhật model: $e', name: 'RepositoryName');
    
    // For modify methods: rethrow with Vietnamese message
    throw Exception('Không thể cập nhật model: $e');
  }
}
```

#### **3. Logging Standards (BẮT BUỘC)**

**Vietnamese Messages với Technical Names:**

```dart
// ✅ ĐÚNG
developer.log('Thành công tạo booking với ID: $bookingId', name: 'BookingRepository');
developer.log('Lỗi xóa ảnh trên Cloudinary: $e', name: 'CloudinaryService');

// ❌ SAI - English messages
developer.log('Successfully created booking', name: 'BookingRepository');
```

**Name Parameter Rules:**
- **BẮT BUỘC** dùng English class names cho `name` parameter
- Message content **BẮT BUỘC** bằng tiếng Việt
- Log cả success và failure cases

#### **4. Error Recovery Strategies**

**Cloudinary Deletion Failure:**
```dart
// ✅ ĐÚNG - Continue Firestore operation khi Cloudinary fails
try {
  await _cloudinaryService.deleteImage(oldUrl);
} catch (e) {
  developer.log('Lỗi xóa ảnh Cloudinary, tiếp tục xóa Firestore: $e', name: 'Repository');
}
// Vẫn tiếp tục xóa trong Firestore
await _firestoreDoc.delete();
```

**Transaction Retry Logic:**
- Auto-retry failed transactions tối đa 3 lần
- Exponential backoff cho network failures
- Detailed logging cho từng retry attempt

## Cách Claude đọc và tuân thủ quy tắc

### Tự động đọc files

- **CLAUDE.md**: Được đọc tự động mỗi conversation
- **BUSINESS_RULES.md**: Cần reference khi implement business logic
- **Existing code**: Luôn đọc code hiện tại để hiểu pattern và convention

### Đảm bảo tuân thủ

1. **Trước khi code**: Đọc CLAUDE.md và BUSINESS_RULES.md
2. **Khi code**: Sử dụng IdGeneratorService, Validators, Enums
3. **Sau khi code**: Kiểm tra logic nghiệp vụ và run tests
