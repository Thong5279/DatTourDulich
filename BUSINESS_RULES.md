# BUSINESS RULES - Quy tắc nghiệp vụ

File này định nghĩa các quy tắc nghiệp vụ chi tiết cho ứng dụng đặt tour du lịch trong nước.

## 1. Quy tắc User Management

### **Luồng Đăng Nhập Theo Vai Trò**

- Sau khi đăng nhập thành công, người dùng sẽ được điều hướng đến một màn hình chính riêng biệt tùy thuộc vào vai trò của họ:
  - **Customer:** Được điều hướng đến Trang chủ (`HomeScreen`), nơi có các chức năng dành cho khách hàng.
  - **TourGuide:** Được điều hướng đến Bảng điều khiển Hướng dẫn viên (`TourGuideDashboard`), nơi hiển thị các tour được phân công.
  - **Admin:** Được điều hướng đến Bảng điều khiển Quản trị (`AdminDashboard`), nơi có các chức năng quản lý toàn hệ thống.

### **Guest User (Khách vãng lai)**

- Người dùng có thể truy cập và sử dụng ứng dụng mà không cần đăng nhập.
- **Quyền hạn:** Khách vãng lai có thể thực hiện các chức năng chỉ đọc (read-only) như: xem danh sách tour, xem chi tiết tour, tìm kiếm tour.
- **Giới hạn:** Khi thực hiện bất kỳ hành động nào yêu cầu định danh (như "Đặt tour", "Viết đánh giá"), hệ thống phải yêu cầu họ Đăng nhập hoặc Đăng ký.

### Customer

- Khách hàng đăng ký tài khoản mới bằng email
- Khách hàng có thể đăng nhập bằng **Email**, **Username**, hoặc **Số Điện Thoại**
- Mật khẩu được lưu dưới dạng văn bản thuần (plaintext) trong Firestore để Admin có thể xem và sửa trực tiếp
- Khách hàng có thể đặt nhiều tour cùng lúc
- Mỗi khách hàng chỉ được phép có 1 tài khoản duy nhất (kiểm tra trên email, username, phone)
- **Vai trò:** Là người dùng cuối, sử dụng ứng dụng để tìm kiếm và đặt tour.
- **Tài khoản:** Tự đăng ký qua ứng dụng.
- **Quyền hạn & Chức năng cốt lõi:** Đặt tour, quản lý các booking của chính mình, viết đánh giá cho các chuyến đi đã hoàn thành.
- **Bắt buộc cung cấp Ngày sinh khi đăng ký.**
- **Số CCCD có thể trống khi đăng ký, nhưng sẽ được yêu cầu và tự động cập nhật vào hồ sơ trong lần đặt tour đầu tiên.**

### **Tourist (Hành khách)**

- **Vai trò:** Là một thực thể dữ liệu **bị động**, chứa thông tin của một người tham gia chuyến đi.
- **Tài khoản:** `Tourist` **KHÔNG** phải là một người dùng hệ thống, không có tài khoản, không thể đăng nhập.
- **Mối quan hệ:** Thông tin `Tourist` được `Customer` khai báo khi tạo một `Booking`.
- **Validation:**
  - `Tourist` dưới 14 tuổi không bắt buộc có CCCD.
  - `Tourist` từ 14 tuổi trở lên bắt buộc có CCCD.
  - **Số điện thoại (`touristPhone`):** Chỉ **bắt buộc** đối với **hành khách đầu tiên** trong danh sách. Các hành khách còn lại có thể để trống.
  - **Số điện thoại được phép trùng lặp.**
- **Tính duy nhất (Uniqueness Rule):**
  - Một hành khách (xác định bằng `touristNationalId`) chỉ có thể được đăng ký **MỘT LẦN DUY NHẤT** cho một `Trip` cụ thể.
  - **Ghi chú về Giới hạn (Design Limitation):** Quy tắc này chủ yếu áp dụng cho các hành khách có CCCD. Hệ thống chấp nhận rủi ro rất thấp về việc một hành khách không có CCCD (Trẻ em/Em bé) có thể bị đăng ký trùng, vì kịch bản này hiếm khi xảy ra trong thực tế và việc kiểm tra trùng lặp dựa trên (Họ tên + Ngày sinh) là quá phức tạp và không cần thiết cho phạm vi dự án.

### Tour Guide

- Hướng dẫn viên phải đủ 18 tuổi
- Bắt buộc có CCCD hợp lệ
- Chỉ những hướng dẫn viên có `status` là `active` mới được hiển thị trong danh sách để phân công cho tour
- Có thể hướng dẫn nhiều tour khác nhau (không trùng lịch)
- **Vai trò:** Là người trực tiếp thực thi và quản lý các chuyến đi đã được phân công.
- **Tài khoản:** Được tạo bởi Admin.
- **Chức năng cốt lõi:**
  - **Xem Lịch trình:** Xem danh sách các chuyến đi (`Trip`) mà mình được phân công.
  - **Xem Danh sách Hành khách:** Với mỗi chuyến đi, có thể xem danh sách chi tiết của tất cả các `Tourist`.
  - **Điểm danh:** Với các chuyến đi đang diễn ra (`on_going`), có chức năng điểm danh để ghi nhận trạng thái tham dự của `Tourist`.
  - **Quản lý Thông tin cá nhân:** Tự cập nhật thông tin và đổi mật khẩu.
- **Logic Điểm danh:** Chức năng "Điểm danh" của HDV dùng để ghi nhận trạng thái tham dự của `Tourist` (`isCheckedIn = true`). Việc điểm danh này **CỰC KỲ QUAN TRỌNG** vì nó là **ĐIỀU KIỆN BẮT BUỘC** để booking có thể chuyển sang `completed`.
- **Logic Auto-Complete Booking:** Booking chỉ được tự động chuyển sang `completed` khi đáp ứng **CẢ HAI** điều kiện:
  1. **Trip đã kết thúc:** `tripEndDate` < hiện tại
  2. **Có tourist điểm danh:** Ít nhất 1 tourist trong booking có `isCheckedIn = true`

### Admin

- **Vai trò:** Là người dùng có quyền lực cao nhất, quản lý toàn bộ hệ thống.
- **Tài khoản:** Được tạo thủ công trực tiếp trên Firebase Console.
- **Chức năng cốt lõi:**
  1.  **Quản lý Tour:** Tạo mới, xem, sửa, và thay đổi trạng thái (`draft`, `active`, `inactive`) của các "sản phẩm Tour".
  2.  **Quản lý Chuyến đi (Trip):** Tạo các chuyến đi cụ thể từ một Tour mẫu, gán Hướng dẫn viên và ngày khởi hành.
  3.  **Quản lý Đơn đặt tour (`Booking`):**
      - Xem danh sách tất cả các đơn đặt tour.
      - **Xác nhận đặt cọc:** Thay đổi `paymentStatus` thành `deposit_paid`, kích hoạt việc chuyển `bookingStatus` sang `confirmed`.
      - **Hủy đơn thủ công:** Có quyền hủy bất kỳ đơn đặt tour nào (ví dụ: do chuyến đi không đủ khách).
  4.  **Quản lý Hướng dẫn viên:** Tạo tài khoản mới, xem, sửa, và khóa/mở khóa tài khoản HDV.
  5.  **Quản lý Khách hàng:** Xem danh sách, xem lịch sử đặt tour, và khóa/mở khóa tài khoản khách hàng.
  6.  **Quản lý Dữ liệu khác:** Quản lý `Destination`, `Promotion`, `Province`...
  7.  **Dashboard & Analytics:** Xem thống kê tổng quan và thống kê theo tháng hiện tại của hệ thống.

### **Admin Dashboard & Analytics**

Admin Dashboard cung cấp hai mức độ thống kê để Admin theo dõi hiệu quả vận hành:

#### **1. Thống kê Tổng quan (Overall Statistics)**

- **Tổng số Người dùng:** Bao gồm Customer + TourGuide đang active
- **Tổng số Tours:** Bao gồm tours có status `active` + `inactive` (không tính `draft`)
- **Tổng số Bookings:** Tất cả bookings trừ `canceled`
- **Tổng Doanh thu:** Doanh thu từ tất cả bookings đã thanh toán (`deposit_paid` và `fully_paid`)

#### **2. Thống kê Tháng hiện tại (Current Month Statistics)**

Để Admin theo dõi hiệu quả kinh doanh trong tháng:

- **Bookings tháng này:** Số lượng booking được tạo trong tháng hiện tại (tính theo `booking_created_date`)
- **Doanh thu tháng này:** Tổng doanh thu từ các booking được tạo trong tháng hiện tại mà đã được thanh toán
- **Tours mới tháng này:** Số lượng tour được tạo trong tháng hiện tại (tính theo `tour_created_date`)
- **Customers mới tháng này:** Số lượng khách hàng đăng ký trong tháng hiện tại (tính theo `cus_created_date`)

#### **Quy tắc Thống kê Tháng hiện tại**

- **Phạm vi thời gian:** Từ ngày 1 đến ngày cuối cùng của tháng hiện tại, theo timezone Việt Nam
- **Doanh thu tháng:** Chỉ tính các booking được tạo trong tháng AND đã có `paymentStatus` >= `deposit_paid`
- **Filtering Logic:**
  - Bookings: `created_date >= firstDayOfMonth && created_date <= lastDayOfMonth`
  - Revenue: Bookings trong tháng + `paymentStatus` in [`deposit_paid`, `fully_paid`]
  - Tours: `tour_created_date >= firstDayOfMonth && tour_created_date <= lastDayOfMonth`
  - Customers: `cus_created_date >= firstDayOfMonth && cus_created_date <= lastDayOfMonth`
- **Cập nhật:** Realtime khi Admin refresh dashboard hoặc mở app

## 2. Quy tắc Tour Management

### Tour Creation

- Tour phải có ít nhất 1 destination.
- `tourStatus` ban đầu khi tạo là `draft`.
- Giá tour (`tourPrice`) phải lớn hơn 0.
- `minCapacity` phải nhỏ hơn hoặc bằng `maxCapacity`.

#### **Quy trình Tạo/Sửa Tour**

- **Khi Tạo Tour Mới:** Admin có hai lựa chọn:
  - **"Lưu nháp":** Lưu tour với `tourStatus` = `draft`.
  - **"Đăng tour":** Lưu tour với `tourStatus` = `active`.
- **Khi Sửa Tour (bất kỳ trạng thái nào):**
  - Admin sẽ quản lý trạng thái (`active`, `inactive`, `draft`) thông qua một `DropdownButton` trên form.
  - Chỉ có một nút hành động duy nhất là **"Lưu thay đổi"**.
  - Khi nhấn "Lưu thay đổi", hệ thống sẽ lưu lại cả các thay đổi về nội dung và trạng thái đã được chọn trong `DropdownButton`.

### Tour Visibility & Status

- Chỉ những Tour có `tourStatus` là `active` mới được hiển thị cho khách hàng.
- Tour ở trạng thái `draft` hoặc `inactive` chỉ hiển thị cho Admin.
- **Tour** đóng vai trò là một "sản phẩm mẫu". Vòng đời thực tế của một chuyến đi sẽ được quản lý bởi `TripStatus`.

### **Cập nhật Dữ liệu Tour (Denormalization)**

- Để tối ưu hiệu năng và thống kê chính xác, trường `booking_count` của `Tour` phải được cập nhật trong các trường hợp sau:
  - **Tăng thêm 1:** Khi một `Booking` chuyển từ `pending_payment` sang `confirmed` (Admin xác nhận đặt cọc).
  - **Giảm đi 1:** Khi một `Booking` đã `confirmed` bị hủy (chuyển sang `canceled`).
- Việc này phải được thực hiện trong cùng một **Transaction** với việc cập nhật `booking_status` để đảm bảo tính nhất quán dữ liệu.
- **Lưu ý:** Chỉ tính các booking đã được xác nhận (đã đặt cọc), không tính booking ở trạng thái `pending_payment` hoặc `canceled`.

### Tour Status Flow (Quản lý bởi Admin)

- **DRAFT (Bản nháp):** Trạng thái ban đầu (`draft`). Admin có thể chỉnh sửa.
- **ACTIVE (Hoạt động):** Admin đăng tải tour (`active`). Tour hiển thị cho khách hàng.
- **INACTIVE (Không hoạt động):** Admin tạm ẩn tour (`inactive`).

### **Phân loại Tour Đặc Biệt**

- **Tour Nổi bật (Featured Tour):** Admin có thể đánh dấu một `Tour` là "nổi bật" bằng cách set trường boolean `is_featured` thành `true`. Các tour này sẽ được ưu tiên hiển thị ở các vị trí quan trọng trên Trang chủ.
- **Tour Mới nhất (Newest Tour):** Các tour mới tạo sẽ được tự động xem là "mới nhất" và hiển thị trong một section riêng.
- **Tour Bán Chạy Nhất (Best-Seller Tour):** Các tour sẽ được sắp xếp dựa trên trường `booking_count` để xác định tour bán chạy nhất.

### **Luồng Trải nghiệm Người dùng (User Flow)**

- Màn hình Chi tiết Tour (`TourDetailScreen`) **BẮT BUỘC** phải hiển thị danh sách các chuyến đi (`Trip`) sắp diễn ra.
- Người dùng sẽ chọn một `Trip` cụ thể ngay trên `TourDetailScreen` trước khi nhấn "Đặt Tour".
- Sau khi đã chọn `Trip`, họ mới được điều hướng đến màn hình Đặt Tour (`CreateBookingScreen`).

## 3. Quy tắc Booking Management

### Tour Booking

- Booking phải được tạo trước startDate ít nhất 3 ngày.

### Luồng Tương Tác Giữa Các Trạng Thái

Hệ thống quản lý đơn hàng dựa trên sự tương tác giữa 3 loại trạng thái: `TripStatus`, `BookingStatus`, và `PaymentStatus`.

1.  **Khách hàng tạo Booking:**
    - `Booking` được tạo với `bookingStatus` = `pending_payment`.
    - `paymentStatus` = `pending_deposit`.
2.  **Admin xác nhận đã nhận cọc:**
    - Admin thay đổi `paymentStatus` thành `deposit_paid`.
    - Hệ thống **tự động** thay đổi `bookingStatus` thành `confirmed`.
3.  **Hệ thống tự động cập nhật (Logic nền):**
    - Khi ngày khởi hành của `Trip` đến, `tripStatus` chuyển thành `on_going`. Các `Booking` có `status` là `confirmed` **GIỮ NGUYÊN** trạng thái `confirmed` trong suốt quá trình trip diễn ra.
    - Khi ngày kết thúc của `Trip` qua đi, `tripStatus` chuyển thành `completed`. Các `Booking` có `status` là `confirmed` sẽ được chuyển thành `completed`.

### Booking Status Flow (Vòng đời của Đơn đặt tour)

1.  **PENDING_PAYMENT (Chờ thanh toán):**

    - **Khi nào:** Khách hàng tạo một đơn đặt tour mới. Trạng thái `enum` là `pending_payment`.
    - **Hành vi:** Đơn hàng chờ Admin xác nhận thanh toán đặt cọc.
    - **Chuyển tiếp:**
      - Khi `paymentStatus` chuyển sang `deposit_paid` -> `CONFIRMED`.
      - Bị hủy -> `CANCELED`.

2.  **CONFIRMED (Đã xác nhận):**

    - **Khi nào:** Admin xác nhận đã nhận được tiền đặt cọc. Trạng thái `enum` là `confirmed`.
    - **Hành vi:** Chỗ của khách hàng được giữ chắc chắn. Booking giữ trạng thái này trong suốt thời gian trip diễn ra.
    - **Chuyển tiếp:**
      - Khi `Trip` kết thúc (`tripStatus` → `completed`) -> `COMPLETED` (thông qua logic semi-automatic).
      - Bị hủy -> `CANCELED`.

3.  **COMPLETED (Đã hoàn thành):**

    - **Khi nào:** Chuyến đi (Trip) tương ứng đã kết thúc. Trạng thái `enum` là `completed`.
    - **Hành vi:** Khách hàng bây giờ có thể **viết đánh giá (review)** cho tour.

4.  **CANCELED (Đã hủy):**
    - **Khi nào:** Đơn hàng bị hủy. Trạng thái `enum` là `canceled`.
    - **Hành vi:** Chỗ đã giữ được trả lại.

### Payment Status Flow (Vòng đời của Thanh toán)

Luồng này được quản lý thủ công bởi Admin.

1.  **PENDING_DEPOSIT (Chờ đặt cọc):**

    - **Khi nào:** Trạng thái ban đầu khi Booking được tạo.
    - **Trạng thái:** `paymentStatus` = `pending_deposit`.
    - **Yêu cầu:** Thanh toán đặt cọc 50%.
    - Chờ Admin kiểm tra giao dịch chuyển khoản.

2.  **DEPOSIT_PAID (Đã đặt cọc):**

    - **Khi nào:** Admin xác nhận đã nhận được tiền cọc 50%.
    - **Trạng thái:** `paymentStatus` = `deposit_paid`.
    - **Hành vi:** Kích hoạt chuyển `bookingStatus` từ `pending_payment` sang `confirmed`.

3.  **FULLY_PAID (Đã thanh toán đủ):**

    - **Khi nào:** Hệ thống tự động cập nhật khi booking chuyển sang `completed` (sau khi chuyến đi kết thúc).
    - **Trạng thái:** `paymentStatus` = `fully_paid`.
    - **Hành vi:** Đánh dấu khách hàng đã hoàn thành toàn bộ quy trình thanh toán và trải nghiệm tour.

4.  **REFUND_REQUIRED (Cần hoàn tiền):**

    - **Khi nào:** Booking bị hủy sau khi đã đặt cọc.
    - **Trạng thái:** `paymentStatus` = `refund_required`.
    - **Hành vi:** Admin cần xử lý hoàn tiền theo quy tắc hoàn tiền.

5.  **REFUNDED (Đã hoàn tiền):**
    - **Khi nào:** Admin xác nhận đã hoàn tiền cho khách hàng.
    - **Trạng thái:** `paymentStatus` = `refunded`.

### **Payment Rules**

- **Tất cả các booking**, bất kể thời gian đặt, đều chỉ yêu cầu **đặt cọc 50%**.
- **Phần còn lại** (50%) sẽ được thu thủ công ngoài ứng dụng (trực tiếp hoặc chuyển khoản riêng).
- **Không phân biệt** thời điểm đặt tour sớm hay sát ngày.

#### **Quy tắc Hoàn tiền (Refund Rules)**

- **Khách hàng tự hủy (đã thanh toán cọc):**
  - Hủy **trước ngày khởi hành >= 5 ngày:** Hoàn lại **70% tổng số tiền đã thanh toán**.
  - Hủy **trong vòng 4 ngày** trước ngày khởi hành: **Không hoàn tiền**.
- **Admin/Công ty hủy:** Hoàn lại **100% tổng số tiền đã thanh toán**.

### **Quy tắc Tính Giá Vé Đa Cấp (Multi-Tier Pricing)**

Hệ thống hỗ trợ ba loại vé khác nhau dựa trên độ tuổi của hành khách:

**1. Phân Loại Hành Khách (Passenger Categories):**

- **Adult (Người lớn):** Từ 12 tuổi trở lên
- **Child (Trẻ em):** Từ 5 đến dưới 12 tuổi
- **Baby (Em bé):** Dưới 5 tuổi

**2. Cấu Trúc Giá (Price Structure):**

- **Adult Price:** 100% giá tour cơ bản (`tour.tourPrice`)
- **Child Price:** Tỷ lệ phần trăm được định nghĩa trong `tour.childPriceRatio` (ví dụ: 0.7 = 70% giá người lớn)
- **Baby Price:** Tỷ lệ phần trăm được định nghĩa trong `tour.babyPriceRatio` (ví dụ: 0.1 = 10% giá người lớn)

**3. Công Thức Tính Tổng Tiền Booking:**

```
totalAmount = (adultCount × tourPrice) +
              (childCount × tourPrice × childPriceRatio) +
              (babyCount × tourPrice × babyPriceRatio)
```

**4. Lưu Trữ Dữ Liệu Booking:**

Mỗi `Booking` phải lưu trữ thông tin sau tại thời điểm đặt tour để đảm bảo tính nhất quán:

- `adult_count`: Số lượng hành khách người lớn
- `child_count`: Số lượng hành khách trẻ em
- `baby_count`: Số lượng hành khách em bé
- `adult_price`: Giá vé người lớn tại thời điểm booking
- `child_price`: Giá vé trẻ em tại thời điểm booking
- `baby_price`: Giá vé em bé tại thời điểm booking
- `total_amount`: Tổng tiền đã tính toán

**5. Quy Tắc Nghiệp Vụ (Business Rules):**

- **Snapshot Pricing:** Giá vé được "chụp lại" tại thời điểm booking, không thay đổi theo tour price sau đó
- **Minimum Booking:** Tổng số hành khách (adult + child + baby) phải >= `tour.minCapacity`
- **Maximum Booking:** Tổng số hành khách (adult + child + baby) phải <= `tour.maxCapacity`
- **Adult Requirement:** Mỗi booking phải có ít nhất 1 hành khách người lớn
- **Age Validation:** Tuổi được tính dựa trên `tourist.dateOfBirth` so với ngày khởi hành `trip.tripStartDate`

**6. Ví Dụ Tính Toán:**

```
Tour Price: 1,000,000 VND
Child Ratio: 0.7 (70%)
Baby Ratio: 0.1 (10%)

Booking: 2 Adults + 1 Child + 1 Baby
= (2 × 1,000,000) + (1 × 1,000,000 × 0.7) + (1 × 1,000,000 × 0.1)
= 2,000,000 + 700,000 + 100,000
= 2,800,000 VND
```

### **Quy tắc Số lượng Hành khách & Validation**

- **Validation Trực quan (UI Level):**
  - Khi tổng số hành khách đạt đến số chỗ còn lại, nút `+` phải bị vô hiệu hóa.
  - Khi tỷ lệ hành khách (người lớn/trẻ em/em bé) vi phạm quy tắc, các nút `+` tương ứng cũng phải bị vô hiệu hóa.
- **Validation Tổng thể (Controller Level):**
  - Khi người dùng nhấn "Đặt tour", hệ thống phải thực hiện một lần kiểm tra cuối cùng cho tất cả các quy tắc (capacity, tỷ lệ, phân loại tuổi, form thông tin) trước khi tiến hành giao dịch.
- **Quy tắc Tỷ lệ:**
  1.  Tối đa 1 em bé (< 5 tuổi) cho mỗi 1 người lớn.
  2.  Tối đa 2 trẻ em (5-11 tuổi) cho mỗi 1 người lớn.
  3.  Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn.
- **Quy tắc Phân loại Tuổi:** Số lượng hành khách đã khai báo theo từng loại tuổi (dựa trên ngày sinh) phải khớp với số lượng vé đã chọn.

### **Quy tắc Khai báo Hành khách**

- Khi đặt tour, người dùng (`Customer`) sẽ thấy một ô checkbox với nội dung "Tôi cũng tham gia chuyến đi này".
- Nếu ô này được chọn, form thông tin cho hành khách đầu tiên sẽ được tự động điền sẵn thông tin của `Customer` (Họ tên, SĐT...).
- Nếu không được chọn, `Customer` sẽ phải tự nhập thông tin cho tất cả hành khách.
- `Customer` có quyền chỉnh sửa lại các thông tin được điền tự động.

### Atomic Operations (Tính Nguyên Tử)

- Việc xác nhận một booking (thay đổi `paymentStatus` thành `deposit_paid`) và việc cập nhật số chỗ trống của chuyến đi (`current_capacity` trong `Trip`) phải được thực hiện trong cùng một giao dịch (Transaction) để đảm bảo dữ liệu luôn nhất quán.

## 4. Quy tắc Destination Management

### Destination Rules

- Phí tham quan có thể = 0 (miễn phí)
- Phải có ít nhất 1 hình ảnh
- Mô tả không được để trống

## 5. Quy tắc Quản lý Hình ảnh

Hệ thống có 3 logic quản lý ảnh đại diện khác nhau cho từng loại thực thể.

### 1. Logic cho Ảnh Tour (`Tour_Image`)

- Mỗi `Tour` có thể có nhiều ảnh phụ, được lưu trong collection `Tour_Image`.
- Trường `isDefault` (boolean) được lưu trực tiếp trong mỗi document `Tour_Image`.
- Hệ thống phải đảm bảo **chỉ có duy nhất MỘT ảnh** được đánh dấu là `isDefault = true` cho một tour tại một thời điểm.
- Khi Admin chọn một ảnh mới làm ảnh đại diện, hệ thống phải **tự động** tìm và bỏ đánh dấu (`isDefault = false`) cho ảnh đại diện cũ (nếu có).
- **Atomic Operations Requirement:** Việc set một ảnh làm default và clear các ảnh default cũ phải được thực hiện trong một Transaction để đảm bảo data consistency.

### 2. Logic cho Ảnh Địa điểm & Ảnh Đánh giá (`Destination_Image`, `Review_Image`)

- Hai collection này **KHÔNG** có trường `isDefault` trong CSDL.
- Ảnh đại diện được xác định **một cách tự động (logic trong code)**: Ảnh có **thời gian tạo cũ nhất** (ảnh đầu tiên được upload) sẽ được coi là ảnh đại diện.
- Giao diện người dùng sẽ chịu trách nhiệm lấy ảnh đầu tiên trong danh sách để hiển thị làm ảnh đại diện.
- **Query Pattern:** Sử dụng `.orderBy('created_at')` hoặc `.orderBy(FieldPath.documentId)` để lấy ảnh đầu tiên.

### 3. Logic cho Ảnh Avatar (Người dùng)

- Mỗi người dùng (Admin, Customer, TourGuide) chỉ có một ảnh đại diện duy nhất.
- URL của ảnh được lưu trực tiếp trong một trường (ví dụ: `cus_avatar`, `ad_avatar`, `tg_avatar`) của document người dùng tương ứng.
- **Upload Process:** Khi upload ảnh avatar mới, ảnh cũ trên Cloudinary phải được xóa để tránh orphaned files.

### Quy tắc Chung cho Upload & Delete

- **Upload Safety:** Tất cả upload operations phải có file validation (size, type, format).
- **Delete Strategy:** Khi xóa entity chính (Tour, Destination, Review), tất cả ảnh liên quan phải được xóa cả trên Cloudinary và Firestore.
- **Error Handling:** Nếu xóa Cloudinary failed, vẫn phải xóa document trong Firestore để tránh orphaned data.
- **Batch Operations:** Khi có nhiều ảnh cần xử lý, sử dụng WriteBatch cho Firestore operations.

## 6. Quy tắc Review System

### Quy tắc Validation Nghiêm ngặt

- **Xác thực phân quyền**: Chỉ khách hàng (`Customer`) mới có thể tạo review.
- **Validation 3 tầng**: Booking phải đáp ứng đồng thời 3 điều kiện:
  1. **`bookingStatus == BookingStatus.completed`** (booking đã hoàn thành)
  2. **Ít nhất một tourist đã check-in**: `tourist.isCheckedIn == true` trong danh sách tourists của booking
  3. **Mỗi booking chỉ được review một lần**: Kiểm tra không trùng lặp theo `bookingId`

### Quy tắc Cơ bản

- Đánh giá được gắn trực tiếp với `bookingId`, `customerId`, `tripId`, và `tourId`.
- **Hiển thị:** Mặc dù đánh giá được thực hiện cho một `Booking` (trải nghiệm cụ thể), nhưng khi hiển thị, chúng sẽ được tổng hợp và hiển thị trên trang chi tiết của **`Tour`** tương ứng để những khách hàng khác tham khảo.
- **Rating hợp lệ**: Phải từ 1.0 đến 5.0 (có thể dùng step 0.5).
- **Nội dung review**: Không được rỗng và có độ dài phù hợp.
- **Xử lý ảnh**: Review có thể kèm theo ảnh minh họa (tùy chọn).

### Logic Cập nhật Tour (Denormalization)

- **Tối ưu hiệu năng**: Mỗi khi một `Review` mới được tạo, điểm đánh giá trung bình (`tourRatingAvg`) và số lượng đánh giá (`ratingCount`) của `Tour` tương ứng phải được cập nhật lại trong cùng một giao dịch (Transaction).
- **Atomic Operations**: Việc tạo review và cập nhật tour rating phải được thực hiện trong một transaction để đảm bảo tính nhất quán dữ liệu.

## 7. Quy tắc Notification

### Notification Types

- Booking confirmation
- Payment reminder
- Tour reminder (3 ngày trước khởi hành)
- Tour guide assignment
- Review reminder

### Notification Rules

- Tự động gửi khi có sự kiện trigger
- Lưu vào database để tracking
- Có thể gửi qua email/push notification
- **Nhắc nhở Khởi hành:** Hệ thống sẽ tự động gửi thông báo cho khách hàng trước ngày khởi hành **3 ngày**. Mỗi booking chỉ được nhận thông báo này một lần duy nhất.

## 8. Quy tắc Permission & Security

### Role-based Access

- **Guest:** Quyền truy cập read-only vào dữ liệu công khai (tours, destinations...). Không có quyền ghi (write).
- Customer: Chỉ thao tác với data của mình
- Tour Guide: Chỉ thao tác với tour được phân công
- Admin: Toàn quyền truy cập tất cả dữ liệu.

### Data Security

- **CẢNH BÁO:** Mật khẩu được lưu dưới dạng văn bản thuần. Đây là một rủi ro bảo mật nhưng được chấp nhận trong phạm vi của dự án này để phục vụ mục đích quản lý trực tiếp.
- Log tất cả các thao tác quan trọng (tạo, cập nhật, khóa tài khoản).

## 9. Quy tắc Data Validation

### Required Fields

- **User**: email, password, fullName, phone, username
- **Tour**: tourName, departureProvinceId, arrivalProvinceId, tourAreaCode, numberOfDays, numberOfNights, tourPrice, maxCapacity, minCapacity, tourDescription, transportation
- **Booking**: tourId, customerId, totalAmount, tourists
- **Trip**: bookingId, tourId, status, tourists
- **Tourist**: fullName, dateOfBirth, cccd (nếu ≥ 14 tuổi)
- **Destination**: name, provinceId, description, fee
- **Province**: provinceId, name (quản lý danh sách tỉnh/thành phố)
- **TourItinerary**: tourId, dayNumber, activities, destinations

### Data Constraints

- **Email, Username, Phone**: unique trên toàn bộ hệ thống người dùng (Customer, Admin, TourGuide)
- **Username:**
  - Phải là duy nhất trên toàn hệ thống.
  - Độ dài từ 3 đến 20 ký tự.
  - Chỉ được chứa chữ cái Latin (a-z), số (0-9), và hai ký tự đặc biệt: dấu chấm `.` và dấu gạch dưới `_`.
  - Phải được lưu trữ dưới dạng chữ thường.
  - Không được bắt đầu hoặc kết thúc bằng `.` hoặc `_`.
  - Không được chứa hai ký tự `.` hoặc `_` liền kề nhau (ví dụ: `user__name` hay `user..name` là không hợp lệ).
- **Phone**: format Việt Nam (10 số, bắt đầu 0)
- **CCCD**: 12 số, unique, bắt buộc cho người ≥ 14 tuổi
- **Price/Fee**: >= 0, không âm
- **Status**: phải là giá trị hợp lệ trong enum tương ứng
- **Counter**: để quản lý ID tự động tăng, không được sửa thủ công

## 10. Quy tắc Hệ thống Khuyến mãi (Promotion System)

### Cấu trúc và Trạng thái

- **`promotionStatus` (Trạng thái do Admin quản lý):** Được lưu trong Firestore, sử dụng `enum PromotionStatus` với 2 giá trị:
  - `active`: Admin cho phép khuyến mãi được hoạt động.
  - `inactive`: Admin tạm dừng khuyến mãi, nó sẽ không hiển thị cho khách hàng dù còn hạn.
- **Trạng thái Động (Computed State):** Được tính toán trong code, không lưu vào CSDL. Nó kết hợp `promotionStatus` và thời gian hiện tại để xác định trạng thái thực tế:
  - `paused`: Nếu `promotionStatus` là `inactive`.
  - `upcoming`: Nếu chưa đến `promotionStartDate`.
  - `expired`: Nếu đã qua `promotionEndDate`.
  - `active`: Nếu đang trong thời gian hiệu lực và `promotionStatus` là `active`.

### Quy tắc Áp dụng

- Một `Promotion` chỉ có thể được khách hàng nhìn thấy và áp dụng khi **Trạng thái Động** của nó là **`active`**.
- Logic áp dụng và tính toán chiết khấu giữ nguyên như cũ.

### Cấu trúc và Mối quan hệ

- `Promotion`: Là các chương trình khuyến mãi (ví dụ: giảm giá 20% hoặc giảm 500.000đ).
- **Loại Khuyến mãi:** Hệ thống hỗ trợ 2 loại: giảm theo `%` (`percentage`) và giảm theo số tiền cố định (`fixed_amount`).
- `Applied_Promotion`: Bảng cấu hình do Admin quản lý, định nghĩa `Promotion` nào được áp dụng cho `Tour` nào.
- `Booking.used_promotion_id`: Trường trong `Booking` để ghi lại `promotionId` mà khách hàng đã sử dụng.

### Quy tắc Áp dụng & Tính toán

1.  **Hiển thị:** Trên trang chi tiết tour, hệ thống sẽ hiển thị các `Promotion` hợp lệ (có **Trạng thái Động** là `active` và đã được gán cho tour đó thông qua `Applied_Promotion`).
2.  **Tự động chọn KM tốt nhất:** Hệ thống sẽ tự động tính toán giá trị giảm giá của tất cả các khuyến mãi khả dụng (lấy từ `Applied_Promotion`) và chỉ áp dụng khuyến mãi có lợi nhất cho khách hàng `Booking`. Khách hàng không cần phải tự lựa chọn.
3.  **Công thức Tính toán (BẮT BUỘC):**
    - Logic tính toán `discountAmount` sẽ dựa trên `promotionType` của `Promotion` được áp dụng, bao gồm cả việc kiểm tra `maxDiscountAmount` nếu là loại `percentage`.
    - `totalAmount` (Tổng tiền gốc) = `(số người lớn * giá người lớn) + (số trẻ em * giá trẻ em) + (số em bé * giá em bé)`.
    - **Nếu có `bestPromotion`:**
      - `discountAmount` = `bestPromotion.calculateDiscount(totalAmount)`.
    - **Nếu không có `bestPromotion`:**
      - `discountAmount` = `0`.
    - `finalTotalAmount` (Tổng tiền cuối) = `totalAmount - discountAmount`.

- Tất cả các giá trị này (`totalAmount`, `discountAmount`, `finalTotalAmount`) phải được tính toán và lưu trữ lại trong document `Booking` tại thời điểm tạo.

### Quy tắc Nghiệp vụ Chi tiết

**Promotion Rules:**

- Mỗi `Promotion` có ngày bắt đầu (`startDate`) và ngày kết thúc (`endDate`)
- **Loại khuyến mãi (`promotionType`):**
  - `percentage`: Giảm theo phần trăm với `discountValue` từ 0.0 đến 1.0 (ví dụ: 0.2 = giảm 20%), có thể kèm `maxDiscountAmount` để giới hạn số tiền giảm tối đa
  - `fixed_amount`: Giảm theo số tiền cố định với `discountValue` là số tiền cụ thể (ví dụ: 500000 = giảm 500.000đ)
- **Trạng thái Admin (`promotionStatus`):** Admin có toàn quyền bật/tắt khuyến mãi thông qua `active`/`inactive`
- **Trạng thái Động:** Hệ thống tự động tính toán dựa trên thời gian và quyết định của Admin
- ID Promotion sử dụng format yearly reset và có mã phân loại: `[YY]_PR_[TYPE_CODE][STT]` (ví dụ: `25_PR_P001` cho percentage, `25_PR_F002` cho fixed amount)

**Applied_Promotion Rules:**

- Chỉ Admin được quyền gán/hủy gán khuyến mãi cho tour
- Một tour có thể có nhiều khuyến mãi khả dụng cùng lúc
- Khách hàng chỉ được chọn **MỘT** khuyến mãi khi đặt tour
- Việc áp dụng khuyến mãi không ảnh hưởng đến cấu hình - chỉ ảnh hưởng đến giao dịch cụ thể

**Booking Integration Rules:**

- Trường `used_promotion_id` trong `Booking` có thể null (nếu không sử dụng khuyến mãi)
- Các trường bắt buộc trong `Booking` cho promotion system:
  - `total_amount`: Tổng tiền gốc (trước giảm giá)
  - `discount_amount`: Số tiền được giảm giá
  - `final_total_amount`: Tổng tiền cuối cùng (sau giảm giá)
  - `used_promotion_id`: ID khuyến mãi đã sử dụng (nullable)
- Lịch sử sử dụng khuyến mãi được lưu vĩnh viễn trong `Booking` để audit

**Validation Rules:**

- Chỉ cho phép áp dụng khuyến mãi có **Trạng thái Động** là `active`
- Kiểm tra khuyến mãi có được cấu hình cho tour đó không (qua bảng `Applied_Promotion`)
- Validation date range khi tạo/cập nhật `Promotion`
- **Validation `discountValue`:**
  - Nếu `promotionType` là `percentage`: phải từ 0.0 đến 1.0
  - Nếu `promotionType` là `fixed_amount`: phải > 0
- `maxDiscountAmount` chỉ được áp dụng khi `promotionType` là `percentage`
- Tất cả calculation fields (`totalAmount`, `discountAmount`, `finalTotalAmount`) phải được validate

### **Luồng Trải nghiệm Người dùng (UX Flow)**

1. **Tab "Khuyến mãi":** Người dùng nhấn vào tab "Khuyến mãi" trên `BottomNavigationBar` sẽ được điều hướng đến màn hình `PromotionsScreen`. Màn hình này hiển thị danh sách các `Promotion` đang ở trạng thái `active` (đã được tính toán động).
2. **Xem Chi tiết Khuyến mãi:** Khi người dùng nhấn vào một `Promotion` trong danh sách, họ sẽ được điều hướng đến màn hình `PromotionDetailScreen`.
3. **Hiển thị Tour được Áp dụng:** Màn hình `PromotionDetailScreen` sẽ hiển thị thông tin chi tiết của `Promotion` đó, và bên dưới là danh sách tất cả các `Tour` đang được áp dụng khuyến mãi này.

## 11. Quy tắc Hệ thống Tự động (Semi-Automatic)

- **Cập nhật Trạng thái Trip:** Hệ thống tự động chuyển `TripStatus` từ `upcoming` → `on_going` (khi đến ngày khởi hành) và từ `on_going` → `completed` (khi qua ngày kết thúc).
- **Cập nhật Trạng thái Booking:** Hệ thống sẽ tự động chuyển các `Booking` từ `confirmed` sang `completed` khi đáp ứng **CẢ HAI** điều kiện:

  1. **`tripEndDate` của chuyến đi tương ứng đã qua đi**
  2. **Có ít nhất 1 tourist trong booking đã được HDV điểm danh** (`isCheckedIn = true`)

  **Đồng thời, `paymentStatus` cũng được tự động cập nhật từ `deposit_paid` sang `fully_paid` để phản ánh việc khách hàng đã hoàn thành toàn bộ chuyến đi.**

- **Tạo Thông báo Hoàn thành:** Khi booking chuyển sang `completed`, hệ thống tự động tạo notification thông báo hoàn thành chuyến đi với tên tour rút gọn và ngày khởi hành.
- **Cơ chế Kích hoạt:** Logic này được kích hoạt "bán tự động" mỗi khi người dùng đăng nhập và mở ứng dụng (do `MainController` thực thi), không phải background job.

## 11.1. Quy tắc Denormalization cho Performance

### **Booking Model Denormalization**

- **Mục đích:** Tối ưu performance bằng cách giảm N+1 queries trong `BookingHistoryController` và auto-complete logic.
- **Trường được denormalize:**
  - `tripStartDate`: Ngày khởi hành chuyến đi (copy từ `Trip.tripStartDate`)
  - `tripEndDate`: Ngày kết thúc chuyến đi (copy từ `Trip.tripEndDate`)

### **Smart Filtering Logic**

- **Upcoming Bookings**: `bookingStatus == confirmed && tripStartDate > now`
- **No-Show Bookings**: `bookingStatus == confirmed && tripEndDate < now && không có tourist nào điểm danh`
- **Completed Bookings**: `bookingStatus == completed` (tự động khi có điểm danh)

### **Migration Requirements**

- Tất cả booking cũ phải được migrate để thêm `tripStartDate` và `tripEndDate`
- Migration script: `scripts/booking_denormalization_migration.dart`
- Verification script: `scripts/verify_booking_migration.dart`

### **Data Consistency**

- Denormalized data phải được cập nhật khi Trip dates thay đổi
- Sử dụng Firebase Transaction để đảm bảo atomic operations
- Auto-complete logic phải sử dụng denormalized dates thay vì query Trip

## 12. Quy tắc Advanced Validation

### **Multi-Tier Pricing Validation**

**1. Tour Model Validation:**

- `tourPrice` phải > 0 (sử dụng existing `validatePrice()`)
- `childPriceRatio` phải từ 0.0 đến 1.0
- `babyPriceRatio` phải từ 0.0 đến 1.0
- `childPriceRatio` phải >= `babyPriceRatio` (logic nghiệp vụ: trẻ em không rẻ hơn em bé)

**2. Booking Model Validation:**

- `adult_count`: Số lượng người lớn (phải >= 1)
- `child_count`: Số lượng trẻ em (phải >= 0)
- `baby_count`: Số lượng em bé (phải >= 0)
- Snapshot pricing fields: `adult_price`, `child_price`, `baby_price`, `total_amount`

**3. Advanced Validators trong validators.dart:**

- `validatePriceRatio(double? ratio, String ratioName)`: Validation cho price ratio (0.0 - 1.0)
- `validatePassengerCount()`: Validation số lượng hành khách với capacity checks
- `validateAgeCategory(DateTime birthDate, DateTime tripStartDate)`: Tự động phân loại độ tuổi
- `_calculateAge(DateTime birthDate, DateTime referenceDate)`: Helper tính tuổi chính xác

### **Passenger Count Validation Rules**

**1. Tỷ lệ Hành khách:**

- Tối đa 1 em bé (< 5 tuổi) cho mỗi 1 người lớn
- Tối đa 2 trẻ em (5-11 tuổi) cho mỗi 1 người lớn
- Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn

**2. Age Categories:**

- **Adult (Người lớn):** Từ 12 tuổi trở lên
- **Child (Trẻ em):** Từ 5 đến dưới 12 tuổi
- **Baby (Em bé):** Dưới 5 tuổi

**3. Validation Requirements:**

- **Minimum Booking:** Tổng số hành khách >= `tour.minCapacity`
- **Maximum Booking:** Tổng số hành khách <= `tour.maxCapacity`
- **Adult Requirement:** Mỗi booking phải có ít nhất 1 hành khách người lớn
- **Age Validation:** Tuổi tính dựa trên `tourist.dateOfBirth` so với `trip.tripStartDate`

### **Form Validation Standards**

**1. UI Level Validation:**

- Khi tổng số hành khách đạt số chỗ còn lại, nút `+` bị vô hiệu hóa
- Khi vi phạm tỷ lệ hành khách, nút `+` tương ứng bị vô hiệu hóa
- Real-time price calculation khi user thay đổi số lượng

**2. Controller Level Validation:**

- Final validation trước khi submit: capacity, tỷ lệ, phân loại tuổi, form data
- Error handling với detailed Vietnamese messages
- Snapshot pricing consistency checks

## 13. Quy tắc LockReason System

### **LockReason Enum Architecture**

**1. Predefined Lock Reasons:**

- `spamming`: Gửi spam
- `violatingTerms`: Vi phạm điều khoản
- `fraudulentActivity`: Hoạt động gian lận
- `inappropriateContent`: Nội dung không phù hợp
- `other`: Lý do khác (custom)

**2. Custom Reason Handling:**

- Khi `lockReasonCategory = LockReason.other` và input không match với enum values
- `customLockReason` field chứa lý do tùy chỉnh do Admin nhập
- Display logic: Hiển thị `customLockReason` nếu `lockReasonCategory == other` và có value

**3. Model Integration:**

- `Customer.cusLockReason`: String field lưu raw reason trong Firestore
- `Customer.lockReasonCategory`: Computed enum từ `cusLockReason`
- `Customer.customLockReason`: Computed custom reason khi category là `other`

### **Lock/Unlock Workflow**

**1. Lock User Process:**

- Admin chọn predefined reason hoặc nhập custom reason
- System lưu exact text vào `cusLockReason` field
- Auto-categorize bằng `LockReason.fromString()` logic

**2. Display Logic:**

- Nếu `lockReasonCategory != LockReason.other`: Hiển thị `lockReasonCategory.displayName`
- Nếu `lockReasonCategory == LockReason.other`: Hiển thị `customLockReason`
- Fallback: Hiển thị "Lý do khác" nếu không có custom reason

**3. Validation Rules:**

- Lock reason không được empty khi lock user
- Custom reason phải có ít nhất 5 ký tự
- Chỉ Admin mới được quyền lock/unlock users

## 12. Quy tắc Error Handling

### Error Types

- Validation errors: 400 Bad Request
- Authentication errors: 401 Unauthorized
- Permission errors: 403 Forbidden
- Not found errors: 404 Not Found
- Server errors: 500 Internal Server Error

### Error Messages

- Luôn bằng tiếng Việt
- Cụ thể và hướng dẫn user cách sửa
- Không expose technical details

## X. Quy tắc Hệ thống Bán tự động & Quy trình Admin

Hệ thống bán tự động được kích hoạt khi người dùng mở app và nhằm hỗ trợ quy trình làm việc của Admin. Tất cả các tác vụ sau được thực hiện theo thứ tự ưu tiên và chỉ khi các Feature Flags tương ứng được bật trong `BusinessRules`.

### Các Logic Tự động (Theo thứ tự thực hiện)

1. **Cập nhật Trạng thái Hoàn thành & Nhắc nhở Khởi hành:**

   - **Auto-Complete Booking Logic:** Tự động chuyển các `Booking` từ `confirmed` sang `completed` khi đáp ứng **CẢ HAI** điều kiện:
     1. `tripEndDate` của chuyến đi tương ứng đã qua đi
     2. Có ít nhất 1 tourist trong booking đã được HDV điểm danh (`isCheckedIn = true`)
   - **Payment Status Auto-Update:** Đồng thời cập nhật `paymentStatus` từ `deposit_paid` sang `fully_paid`
   - **Completion Notification:** Tự động tạo notification thông báo hoàn thành chuyến đi với tên tour rút gọn
   - **Departure Reminder Logic:** Gửi thông báo nhắc nhở khởi hành cho khách hàng 3 ngày trước ngày khởi hành (mỗi booking chỉ nhận một lần)

2. **Nhắc nhở Khách hàng Đặt cọc (24 giờ):**

   - **Điều kiện:** `BookingAge >= 24 giờ` AND `bookingStatus = pending_payment` AND `isConfirmedByCus = false`
   - **Hành động:** Gửi `Notification` loại `payment_reminder` cho `Customer`
   - **Template:** "Đơn đặt tour $bookingId sẽ hết hạn sau 24 giờ. Vui lòng thanh toán để giữ chỗ."
   - **Duplicate Prevention:** Kiểm tra qua `hasPaymentReminderBeenSent(bookingId)`
   - **Feature Flag:** `BusinessRules.enablePaymentReminder`

3. **Cảnh báo Admin về Đơn hàng "Im lặng" Sắp Hết Hạn (36 giờ):**

   - **Điều kiện:** `BookingAge >= 36 giờ` (còn 12 giờ là hết hạn) AND `bookingStatus = pending_payment` AND `isConfirmedByCus = false`
   - **Hành động:** Gửi `Notification` cảnh báo đến **TẤT CẢ Admin**
   - **Template:** "⚠️ Đơn hàng sắp hết hạn - Booking $bookingId còn 12 giờ sẽ tự động hủy. Khách chưa xác nhận thanh toán."
   - **Duplicate Prevention:** Kiểm tra qua `hasAdminWarningBeenSent(bookingId)`
   - **Feature Flag:** `BusinessRules.enableAdminWarning`

4. **Tự động Hủy đơn Quá hạn (48 giờ):**
   - **Điều kiện:** `BookingAge > 48 giờ` AND `bookingStatus = pending_payment` AND `isConfirmedByCus = false`
   - **Hành động:** Tự động gọi hàm `cancelBooking(bookingId)` và gửi thông báo cho khách hàng
   - **Template:** "Đơn đặt tour $bookingId đã bị hủy do quá hạn thanh toán 48 giờ."
   - **Feature Flag:** `BusinessRules.enableAutoCancel`

### **Giao diện Quản lý Đơn hàng (Admin Dashboard)**

Màn hình quản lý booking của Admin sẽ được chia thành các tab ưu tiên để hỗ trợ quy trình làm việc:

1. **"Ưu Tiên Cao":**

   - Các đơn khách hàng đã xác nhận (`isConfirmedByCus = true` và `paymentStatus = pending_deposit`)
   - Cần Admin xác minh và chuyển sang `deposit_paid`

2. **"Sắp Hết Hạn":**

   - Các đơn "im lặng" (`isConfirmedByCus = false`) còn dưới 24 giờ sẽ hết hạn
   - Cần theo dõi sát để tránh mất khách

3. **"Chờ Thanh Toán":**

   - Các đơn "im lặng" mới tạo (trong 24 giờ đầu)
   - Theo dõi để chuyển sang các tab khác

4. **"Quá Hạn":**
   - Các đơn đã quá 48 giờ, đã bị hủy tự động
   - Để review và phân tích

### **Performance & Monitoring**

- **Query Limit:** Chỉ xử lý booking trong **30 ngày** gần nhất để tối ưu hiệu năng
- **Batch Processing:** Xử lý theo batch **50 booking** mỗi lần để tránh timeout
- **Statistics Tracking:** Trả về báo cáo chi tiết: `{processed, completed, reminders, warnings, canceled, errors}`
- **Error Handling:** Continue xử lý ngay cả khi có lỗi, log chi tiết từng bước

### **Timing Constants**

Các hằng số thời gian được định nghĩa trong `BusinessRules`:

- `bookingHoldingHours = 48` - Thời gian giữ chỗ tối đa
- `adminWarningHoursBeforeExpiry = 12` - Cảnh báo trước khi hết hạn
- `customerReminderHoursAfterCreation = 24` - Nhắc nhở sau khi tạo

## 11.2. Quy tắc Denormalization cho Performance

### **Booking Model Denormalization**

- **Mục đích:** Tối ưu performance bằng cách giảm N+1 queries trong `BookingHistoryController` và auto-complete logic.
- **Trường được denormalize:**
  - `tripStartDate`: Ngày khởi hành chuyến đi (copy từ `Trip.tripStartDate`)
  - `tripEndDate`: Ngày kết thúc chuyến đi (copy từ `Trip.tripEndDate`)

### **Smart Filtering Logic**

- **Upcoming Bookings**: `bookingStatus == confirmed && tripStartDate > now`
- **No-Show Bookings**: `bookingStatus == confirmed && tripEndDate < now && không có tourist nào điểm danh`
- **Completed Bookings**: `bookingStatus == completed` (tự động khi có điểm danh)

### **Migration Requirements**

- Tất cả booking cũ phải được migrate để thêm `tripStartDate` và `tripEndDate`
- Migration script: `scripts/booking_denormalization_migration.dart`
- Verification script: `scripts/verify_booking_migration.dart`

### **Data Consistency**

- Denormalized data phải được cập nhật khi Trip dates thay đổi
- Sử dụng Firebase Transaction để đảm bảo atomic operations
- Auto-complete logic phải sử dụng denormalized dates thay vì query Trip

## 12. Quy tắc Advanced Validation

### **Multi-Tier Pricing Validation**

**1. Tour Model Validation:**

- `tourPrice` phải > 0 (sử dụng existing `validatePrice()`)
- `childPriceRatio` phải từ 0.0 đến 1.0
- `babyPriceRatio` phải từ 0.0 đến 1.0
- `childPriceRatio` phải >= `babyPriceRatio` (logic nghiệp vụ: trẻ em không rẻ hơn em bé)

**2. Booking Model Validation:**

- `adult_count`: Số lượng người lớn (phải >= 1)
- `child_count`: Số lượng trẻ em (phải >= 0)
- `baby_count`: Số lượng em bé (phải >= 0)
- Snapshot pricing fields: `adult_price`, `child_price`, `baby_price`, `total_amount`

**3. Advanced Validators trong validators.dart:**

- `validatePriceRatio(double? ratio, String ratioName)`: Validation cho price ratio (0.0 - 1.0)
- `validatePassengerCount()`: Validation số lượng hành khách với capacity checks
- `validateAgeCategory(DateTime birthDate, DateTime tripStartDate)`: Tự động phân loại độ tuổi
- `_calculateAge(DateTime birthDate, DateTime referenceDate)`: Helper tính tuổi chính xác

### **Passenger Count Validation Rules**

**1. Tỷ lệ Hành khách:**

- Tối đa 1 em bé (< 5 tuổi) cho mỗi 1 người lớn
- Tối đa 2 trẻ em (5-11 tuổi) cho mỗi 1 người lớn
- Tối đa 2 (trẻ em + em bé) cho mỗi 1 người lớn

**2. Age Categories:**

- **Adult (Người lớn):** Từ 12 tuổi trở lên
- **Child (Trẻ em):** Từ 5 đến dưới 12 tuổi
- **Baby (Em bé):** Dưới 5 tuổi

**3. Validation Requirements:**

- **Minimum Booking:** Tổng số hành khách >= `tour.minCapacity`
- **Maximum Booking:** Tổng số hành khách <= `tour.maxCapacity`
- **Adult Requirement:** Mỗi booking phải có ít nhất 1 hành khách người lớn
- **Age Validation:** Tuổi tính dựa trên `tourist.dateOfBirth` so với `trip.tripStartDate`

### **Form Validation Standards**

**1. UI Level Validation:**

- Khi tổng số hành khách đạt số chỗ còn lại, nút `+` bị vô hiệu hóa
- Khi vi phạm tỷ lệ hành khách, nút `+` tương ứng bị vô hiệu hóa
- Real-time price calculation khi user thay đổi số lượng

**2. Controller Level Validation:**

- Final validation trước khi submit: capacity, tỷ lệ, phân loại tuổi, form data
- Error handling với detailed Vietnamese messages
- Snapshot pricing consistency checks

## 13. Quy tắc LockReason System

### **LockReason Enum Architecture**

**1. Predefined Lock Reasons:**

- `spamming`: Gửi spam
- `violatingTerms`: Vi phạm điều khoản
- `fraudulentActivity`: Hoạt động gian lận
- `inappropriateContent`: Nội dung không phù hợp
- `other`: Lý do khác (custom)

**2. Custom Reason Handling:**

- Khi `lockReasonCategory = LockReason.other` và input không match với enum values
- `customLockReason` field chứa lý do tùy chỉnh do Admin nhập
- Display logic: Hiển thị `customLockReason` nếu `lockReasonCategory == other` và có value

**3. Model Integration:**

- `Customer.cusLockReason`: String field lưu raw reason trong Firestore
- `Customer.lockReasonCategory`: Computed enum từ `cusLockReason`
- `Customer.customLockReason`: Computed custom reason khi category là `other`

### **Lock/Unlock Workflow**

**1. Lock User Process:**

- Admin chọn predefined reason hoặc nhập custom reason
- System lưu exact text vào `cusLockReason` field
- Auto-categorize bằng `LockReason.fromString()` logic

**2. Display Logic:**

- Nếu `lockReasonCategory != LockReason.other`: Hiển thị `lockReasonCategory.displayName`
- Nếu `lockReasonCategory == LockReason.other`: Hiển thị `customLockReason`
- Fallback: Hiển thị "Lý do khác" nếu không có custom reason

**3. Validation Rules:**

- Lock reason không được empty khi lock user
- Custom reason phải có ít nhất 5 ký tự
- Chỉ Admin mới được quyền lock/unlock users
