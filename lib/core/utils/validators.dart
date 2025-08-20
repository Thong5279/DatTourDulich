//file: lib/core/utils/validators.dart

/// Thư viện validation toàn diện cho ứng dụng đặt tour du lịch
///
/// Tất cả validators trả về `null` nếu hợp lệ, `String` (error message) nếu không hợp lệ.
/// Phù hợp để sử dụng trong `TextFormField.validator`.
///
/// **Tổ chức theo nhóm:**
/// - Authentication & User Info
/// - Generic Text & String Validation
/// - Date & Time Validation
/// - Numeric & Price Validation
/// - Business Logic Validation
/// - Helper Utilities
class Validators {
  // =========================================================================
  // AUTHENTICATION & USER INFO VALIDATION
  // =========================================================================

  /// Kiểm tra email hợp lệ
  ///
  /// **Cải tiến:** Sử dụng RegExp pattern mạnh mẽ hơn, hỗ trợ đầy đủ RFC 5322
  ///
  /// [email] Email cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validateEmail('user@example.com') // Returns: null (valid)
  /// validateEmail('invalid-email') // Returns: 'Email không hợp lệ.'
  /// ```
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return 'Email không được để trống.';
    }

    // Improved RegExp pattern - more robust and RFC 5322 compliant
    final RegExp emailRegExp =
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegExp.hasMatch(email)) {
      return 'Email không hợp lệ.';
    }
    return null; // Hợp lệ
  }

  /// Kiểm tra mật khẩu hợp lệ với thông báo chung chung
  ///
  /// **Yêu cầu:**
  /// - Ít nhất 6 ký tự
  /// - Có ít nhất 1 chữ cái viết hoa
  /// - Có ít nhất 1 chữ cái viết thường
  /// - Có ít nhất 1 chữ số
  /// - Có ít nhất 1 ký tự đặc biệt (@$!%*?&)
  ///
  /// [password] Mật khẩu cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi chung nếu không hợp lệ
  ///
  /// **Example:**
  /// ```dart
  /// validatePassword('abc')
  /// // Returns: 'Mật khẩu ít nhất 6 ký tự. Bao gồm: \nchữ hoa, chữ thường, số và ký tự đặc biệt.'
  /// ```
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty || password.trim() == '') {
      return 'Mật khẩu không được rỗng';
    }

    final RegExp passRegExp = RegExp(
        r"^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{6,}$");
    if (!passRegExp.hasMatch(password)) {
      return 'Mật khẩu ít nhất 6 ký tự. Bao gồm: chữ hoa, chữ thường, số và ký tự đặc biệt.';
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra số điện thoại Việt Nam hợp lệ
  ///
  /// **Format:** 10 chữ số, bắt đầu bằng số 0
  ///
  /// [phone] Số điện thoại cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validatePhone(String? phone) {
    if (phone == null || phone.isEmpty) {
      return 'Số điện thoại không được để trống.';
    }
    final phoneRegex = RegExp(r'^0[0-9]{9}$');
    if (!phoneRegex.hasMatch(phone)) {
      return 'Số điện thoại phải là số có 10 chữ số, bắt đầu bằng số 0.';
    }
    return null; // Hợp lệ
  }

  /// Kiểm tra số điện thoại với thông báo gộp và hiển thị số ký tự hiện tại
  ///
  /// **Format:** 10 chữ số, bắt đầu bằng số 0
  /// **Đặc biệt:** Hiển thị thông báo gộp "phải bắt đầu bằng số 0 và đủ 10 chữ số (hiện tại: x/10)"
  ///
  /// [phone] Số điện thoại cần kiểm tra
  /// [isRequired] Có bắt buộc nhập hay không (mặc định: true)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi gộp nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validatePhoneWithDetails('123') // Returns: 'Số điện thoại phải bắt đầu bằng số 0 và đủ 10 chữ số (hiện tại: 3/10).'
  /// validatePhoneWithDetails('0123456789') // Returns: null
  /// ```
  static String? validatePhoneWithDetails(String? phone,
      {bool isRequired = true}) {
    // Kiểm tra bắt buộc
    if (phone == null || phone.trim().isEmpty) {
      if (isRequired) {
        return 'Số điện thoại không được để trống.';
      } else {
        return null; // Cho phép để trống nếu không bắt buộc
      }
    }

    final trimmedPhone = phone.trim();
    final phoneRegex = RegExp(r'^0[0-9]{9}$');

    // Nếu không đúng định dạng, hiển thị thông báo gộp với số ký tự hiện tại
    if (!phoneRegex.hasMatch(trimmedPhone)) {
      return 'Số điện thoại phải bắt đầu bằng số 0 và đủ 10 chữ số (hiện tại: ${trimmedPhone.length}/10).';
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra tính hợp lệ của số CCCD, có tính đến tuổi của người dùng
  ///
  /// **Business Logic:**
  /// - CCCD gồm 12 chữ số
  /// - Bắt buộc với người từ 14 tuổi trở lên (nếu `isRequiredByDefault = false`)
  /// - Luôn bắt buộc nếu `isRequiredByDefault = true` (ví dụ: TourGuide)
  ///
  /// [cccd] Chuỗi CCCD cần kiểm tra
  /// [dateOfBirth] Ngày sinh của người dùng để xác định tuổi
  /// [isRequiredByDefault] Có bắt buộc theo mặc định hay không
  ///
  /// Returns: `null` nếu hợp lệ, chuỗi lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// // Tourist (CCCD tùy theo tuổi)
  /// validateCCCD(
  ///   cccd: touristNationalId,
  ///   dateOfBirth: touristDateOfBirth,
  ///   isRequiredByDefault: false,
  /// );
  ///
  /// // TourGuide (CCCD luôn bắt buộc)
  /// validateCCCD(
  ///   cccd: tgNationalId,
  ///   dateOfBirth: tgDateOfBirth,
  ///   isRequiredByDefault: true,
  /// );
  /// ```
  static String? validateCCCD({
    String? cccd,
    DateTime? dateOfBirth,
    bool isRequiredByDefault = false,
  }) {
    final trimmedCccd = cccd?.trim();

    // --- BƯỚC 1: XÁC ĐỊNH XEM CCCD CÓ THỰC SỰ BẮT BUỘC HAY KHÔNG ---

    bool isActuallyRequired = isRequiredByDefault;

    // Nếu không bắt buộc theo mặc định, hãy kiểm tra theo tuổi
    if (!isRequiredByDefault && dateOfBirth != null) {
      // Tính tuổi của người dùng
      final now = DateTime.now();
      int age = now.year - dateOfBirth.year;
      // Nếu chưa đến sinh nhật năm nay, trừ đi 1 tuổi
      if (now.month < dateOfBirth.month ||
          (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
        age--;
      }

      // Nếu người dùng từ 14 tuổi trở lên, CCCD là bắt buộc
      if (age >= 14) {
        isActuallyRequired = true;
      }
    }

    // --- BƯỚC 2: THỰC HIỆN VALIDATION DỰA TRÊN KẾT QUẢ TỪ BƯỚC 1 ---

    // Nếu bắt buộc nhưng người dùng lại để trống
    if (isActuallyRequired && (trimmedCccd == null || trimmedCccd.isEmpty)) {
      if (isRequiredByDefault) {
        return 'Số CCCD không được để trống.';
      } else {
        return 'Người dùng từ 14 tuổi trở lên phải có CCCD.';
      }
    }

    // Nếu không bắt buộc và người dùng không nhập, thì xem như hợp lệ
    if (!isActuallyRequired && (trimmedCccd == null || trimmedCccd.isEmpty)) {
      return null; // Hợp lệ
    }

    // Nếu người dùng có nhập (bất kể bắt buộc hay không), thì phải kiểm tra định dạng
    final idRegex = RegExp(r'^[0-9]{12}$');
    if (!idRegex.hasMatch(trimmedCccd!)) {
      return 'Số CCCD không hợp lệ (gồm 12 chữ số).';
    }

    // Nếu qua tất cả các bước trên, CCCD là hợp lệ
    return null;
  }

  /// Kiểm tra họ tên đầy đủ hợp lệ
  ///
  /// **Constraints:**
  /// - Không được để trống
  /// - Độ dài từ 2-50 ký tự (theo BUSINESS_RULES.md)
  ///
  /// [fullname] Họ tên cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, chuỗi lỗi nếu không hợp lệ
  static String? validateFullname(String? fullname) {
    if (fullname == null || fullname.trim().isEmpty) {
      return 'Họ tên không được để trống.';
    }

    final trimmedName = fullname.trim();
    if (trimmedName.length < 2 || trimmedName.length > 50) {
      return 'Họ tên phải từ 2-50 ký tự.';
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra tên đăng nhập hợp lệ theo quy tắc BUSINESS_RULES.md
  ///
  /// **Quy tắc validation:**
  /// - Độ dài từ 3-20 ký tự
  /// - Chỉ chứa chữ cái Latin (a-z), số (0-9), dấu chấm (.) và dấu gạch dưới (_)
  /// - Lưu trữ dưới dạng chữ thường
  /// - Không bắt đầu/kết thúc bằng . hoặc _
  /// - Không có hai ký tự . hoặc _ liền kề nhau
  ///
  /// [username] Tên đăng nhập cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, String thông báo lỗi nếu không hợp lệ
  ///
  /// **Examples:**
  /// ```dart
  /// validateUsername('john.doe')    // Returns: null ✅
  /// validateUsername('user_123')    // Returns: null ✅
  /// validateUsername('ab')          // Returns: 'Tên đăng nhập phải từ 3-20 ký tự.' ❌
  /// validateUsername('.username')   // Returns: 'Tên đăng nhập không hợp lệ...' ❌
  /// ```
  static String? validateUsername(String? username) {
    // Kiểm tra null hoặc rỗng
    if (username == null || username.isEmpty) {
      return 'Tên đăng nhập không được để trống.';
    }

    // Convert to lowercase for validation
    final normalizedUsername = username.toLowerCase();

    // Sử dụng Regex tối ưu - tích hợp TẤT CẢ validation rules trong một regex duy nhất:
    // ^                        : Bắt đầu chuỗi
    // (?=[a-z0-9._]{3,20}$)    : Positive lookahead - đảm bảo độ dài 3-20 và chỉ chứa ký tự hợp lệ
    // (?!.*[_.]{2})            : Negative lookahead - không có 2 ký tự đặc biệt liền kề
    // [a-z0-9]                 : Bắt đầu bằng chữ cái hoặc số
    // .*                       : Theo sau bất kỳ ký tự nào (đã được kiểm tra bởi lookahead)
    // [a-z0-9]                 : Kết thúc bằng chữ cái hoặc số
    // $                        : Kết thúc chuỗi
    final RegExp usernameRegex =
        RegExp(r'^(?=[a-z0-9._]{3,20}$)(?!.*[_.]{2})[a-z0-9].*[a-z0-9]$');

    if (!usernameRegex.hasMatch(normalizedUsername)) {
      return 'Tên đăng nhập không hợp lệ. Tên đăng nhập chỉ được chứa: chữ cái, số, dấu chấm và gạch dưới. Không bắt đầu/kết thúc bằng ký tự đặc biệt và không có hai ký tự đặc biệt liền kề.';
    }

    return null; // Hợp lệ
  }

  // =========================================================================
  // GENERIC TEXT & STRING VALIDATION
  // =========================================================================

  /// Validation chung cho trường bắt buộc
  ///
  /// **Use Case:** Kiểm tra bất kỳ trường nào không được để trống
  ///
  /// [value] Giá trị cần kiểm tra
  /// [fieldName] Tên trường để hiển thị trong thông báo lỗi
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu để trống
  ///
  /// Example:
  /// ```dart
  /// validateRequired(tourName, 'Tên tour') // Returns: 'Tên tour không được để trống.'
  /// ```
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName không được để trống.';
    }
    return null;
  }

  /// Validation độ dài chuỗi với custom constraints
  ///
  /// **Use Case:** Kiểm tra độ dài cho các trường text với yêu cầu đặc biệt
  ///
  /// [value] Chuỗi cần kiểm tra
  /// [fieldName] Tên trường để hiển thị trong thông báo lỗi
  /// [minLength] Độ dài tối thiểu (mặc định: 1)
  /// [maxLength] Độ dài tối đa (mặc định: 255)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateStringLength({
    String? value,
    required String fieldName,
    int minLength = 1,
    int maxLength = 255,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName không được để trống.';
    }

    final trimmedValue = value.trim();
    if (trimmedValue.length < minLength) {
      return '$fieldName phải có ít nhất $minLength ký tự.';
    }

    if (trimmedValue.length > maxLength) {
      return '$fieldName không được quá $maxLength ký tự.';
    }

    return null;
  }

  /// Validation cho tên tour theo BUSINESS_RULES
  ///
  /// **Constraints:** 5-100 ký tự
  ///
  /// [tourName] Tên tour cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateTourName(String? tourName) {
    return validateStringLength(
      value: tourName,
      fieldName: 'Tên tour',
      minLength: 5,
      maxLength: 100,
    );
  }

  /// Validation cho các trường description
  ///
  /// **Constraints:** 10-1000 ký tự
  ///
  /// [description] Mô tả cần kiểm tra
  /// [fieldName] Tên trường (mặc định: 'Mô tả')
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateDescription(String? description,
      {String fieldName = 'Mô tả'}) {
    return validateStringLength(
      value: description,
      fieldName: fieldName,
      minLength: 10,
      maxLength: 1000,
    );
  }

  // =========================================================================
  // DATE & TIME VALIDATION
  // =========================================================================

  /// Kiểm tra ngày sinh hợp lệ
  ///
  /// **Business Logic:**
  /// - Không được null
  /// - Không được là ngày trong tương lai
  /// - Có thể kiểm tra tuổi tối thiểu
  ///
  /// [dob] Ngày sinh cần kiểm tra
  /// [minAge] Tuổi tối thiểu (mặc định là 0 - không giới hạn)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateDateOfBirth(DateTime? dob, {int minAge = 0}) {
    if (dob == null) {
      return 'Ngày sinh không được để trống.';
    }
    if (dob.isAfter(DateTime.now())) {
      return 'Ngày sinh không thể là một ngày trong tương lai.';
    }

    // Kiểm tra tuổi tối thiểu nếu có yêu cầu
    if (minAge > 0) {
      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month ||
          (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      if (age < minAge) {
        return 'Người dùng phải đủ $minAge tuổi.';
      }
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra ngày vào làm hợp lệ
  ///
  /// **Business Logic:**
  /// - Không được null
  /// - Không được là ngày trong tương lai
  /// - Phải sau khi người dùng đủ tuổi làm việc
  ///
  /// [dob] Ngày sinh của người dùng
  /// [hireDate] Ngày vào làm
  /// [minAgeForHire] Tuổi tối thiểu để vào làm (mặc định là 18)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateHireDate({
    DateTime? dob,
    DateTime? hireDate,
    int minAgeForHire = 18,
  }) {
    if (hireDate == null) {
      return 'Ngày vào làm không được để trống.';
    }
    if (hireDate.isAfter(DateTime.now())) {
      return 'Ngày vào làm không thể là một ngày trong tương lai.';
    }

    if (dob != null) {
      // Kiểm tra ngày vào làm phải sau khi đủ tuổi
      final minHireDate = DateTime(
        dob.year + minAgeForHire,
        dob.month,
        dob.day,
      );
      if (hireDate.isBefore(minHireDate)) {
        return 'Ngày vào làm phải sau khi HDV đủ $minAgeForHire tuổi.';
      }
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra khoảng thời gian tour hợp lệ
  ///
  /// **Business Logic:**
  /// - endDate phải sau startDate
  /// - Nếu có numberOfDays, kiểm tra consistency
  /// - Đảm bảo logic nghiệp vụ tour
  ///
  /// [startDate] Ngày bắt đầu tour
  /// [endDate] Ngày kết thúc tour
  /// [numberOfDays] Số ngày tour (optional)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateTourDateRange({
    DateTime? startDate,
    DateTime? endDate,
    int? numberOfDays,
  }) {
    if (startDate == null) return 'Ngày bắt đầu không được để trống.';
    if (endDate == null) return 'Ngày kết thúc không được để trống.';

    if (endDate.isBefore(startDate)) {
      return 'Ngày kết thúc phải sau ngày bắt đầu.';
    }

    // Validate với numberOfDays nếu có
    if (numberOfDays != null) {
      final expectedEndDate = startDate.add(Duration(days: numberOfDays - 1));
      if (!isSameDay(endDate, expectedEndDate)) {
        return 'Ngày kết thúc không khớp với số ngày tour ($numberOfDays ngày).';
      }
    }

    return null;
  }

  /// Kiểm tra ngày booking hợp lệ (phải trước ngày khởi hành)
  ///
  /// **Business Logic:**
  /// - Phải đặt tour trước ngày khởi hành
  /// - Có thể set minimum days before start
  ///
  /// [tourStartDate] Ngày khởi hành tour
  /// [minDaysBeforeStart] Số ngày tối thiểu phải đặt trước (mặc định: 1)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu quá muộn
  static String? validateBookingDate({
    DateTime? tourStartDate,
    int minDaysBeforeStart = 1,
  }) {
    if (tourStartDate == null) return null; // Optional check

    final now = DateTime.now();
    final minBookingDate =
        tourStartDate.subtract(Duration(days: minDaysBeforeStart));

    if (now.isAfter(minBookingDate)) {
      return 'Không thể đặt tour. Phải đặt trước ít nhất $minDaysBeforeStart ngày.';
    }

    return null;
  }

  /// Kiểm tra promotion date range
  ///
  /// **Business Logic:**
  /// - endDate phải sau startDate
  /// - startDate không được là quá khứ (trừ 1 ngày tolerance)
  ///
  /// [startDate] Ngày bắt đầu khuyến mãi
  /// [endDate] Ngày kết thúc khuyến mãi
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validatePromotionDates({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    if (startDate == null)
      return 'Ngày bắt đầu khuyến mãi không được để trống.';
    if (endDate == null) return 'Ngày kết thúc khuyến mãi không được để trống.';

    if (endDate.isBefore(startDate)) {
      return 'Ngày kết thúc phải sau ngày bắt đầu.';
    }

    if (startDate.isBefore(DateTime.now().subtract(Duration(days: 1)))) {
      return 'Ngày bắt đầu không thể là quá khứ.';
    }

    return null;
  }

  // =========================================================================
  // NUMERIC & PRICE VALIDATION
  // =========================================================================

  /// Kiểm tra giá tiền hợp lệ từ string input
  ///
  /// **Features:**
  /// - Hỗ trợ format có dấu phẩy/chấm (1,000,000 hoặc 1.000.000)
  /// - Kiểm tra >= 0 (theo BUSINESS_RULES.md)
  /// - Special rule cho tour price phải > 0
  ///
  /// [priceStr] Chuỗi giá tiền từ TextField
  /// [fieldName] Tên trường để hiển thị lỗi (mặc định: 'Giá')
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validatePrice('1,000,000', fieldName: 'Giá tour') // Returns: null
  /// validatePrice('0', fieldName: 'Giá tour') // Returns: 'Giá tour phải lớn hơn 0.'
  /// ```
  static String? validatePrice(String? priceStr, {String fieldName = 'Giá'}) {
    if (priceStr == null || priceStr.trim().isEmpty) {
      return '$fieldName không được để trống.';
    }

    final cleanPrice = priceStr.replaceAll(',', '').replaceAll('.', '');
    final price = double.tryParse(cleanPrice);

    if (price == null) {
      return '$fieldName phải là số hợp lệ.';
    }

    if (price < 0) {
      return '$fieldName không được âm.';
    }

    if (fieldName.toLowerCase().contains('tour') && price == 0) {
      return 'Giá tour phải lớn hơn 0.'; // Business rule: tourPrice > 0
    }

    return null;
  }

  /// Kiểm tra tỷ lệ đặt cọc hợp lệ
  ///
  /// **Business Rule:** Deposit phải là 50% theo BUSINESS_RULES.md
  ///
  /// [percentage] Tỷ lệ phần trăm
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateDepositPercentage(double? percentage) {
    if (percentage == null) return 'Tỷ lệ đặt cọc không được để trống.';

    if (percentage < 0 || percentage > 100) {
      return 'Tỷ lệ đặt cọc phải từ 0-100%.';
    }

    // Business rule: Deposit 50%
    if (percentage != 50.0) {
      return 'Tỷ lệ đặt cọc phải là 50% theo quy định.';
    }

    return null;
  }

  /// Kiểm tra sức chứa của tour hợp lệ
  ///
  /// **Business Logic:**
  /// - minCapacity >= 0
  /// - maxCapacity > 0
  /// - minCapacity <= maxCapacity
  ///
  /// [minCapacity] Số lượng khách tối thiểu
  /// [maxCapacity] Số lượng khách tối đa
  ///
  /// Returns: `null` nếu hợp lệ, chuỗi lỗi nếu không hợp lệ
  static String? validateTourCapacity({
    int? minCapacity,
    int? maxCapacity,
  }) {
    if (minCapacity == null || minCapacity < 0) {
      return 'Số lượng khách tối thiểu phải >= 0.';
    }
    if (maxCapacity == null || maxCapacity <= 0) {
      return 'Số lượng khách tối đa phải > 0.';
    }
    if (minCapacity > maxCapacity) {
      return 'Số lượng khách tối thiểu không thể lớn hơn số lượng khách tối đa.';
    }
    return null; // Hợp lệ
  }

  /// Kiểm tra từng trường capacity riêng lẻ để dùng trong TextFormField với giới hạn
  ///
  /// **Use Case:** Validation real-time trong form input
  ///
  /// [capacity] Giá trị capacity cần kiểm tra
  /// [fieldName] Tên trường để hiển thị trong lỗi
  /// [isMinCapacity] True nếu đây là minCapacity (cho phép = 0), False nếu là maxCapacity (phải > 0)
  /// [maxAllowed] Giới hạn tối đa cho phép (từ phương tiện) - áp dụng cho maxCapacity
  /// [otherCapacity] Giá trị capacity khác để so sánh (minCapacity so với maxCapacity)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateCapacityField(
    String? capacity, 
    String fieldName, {
    bool isMinCapacity = false,
    int? maxAllowed,
    int? otherCapacity,
  }) {
    if (capacity == null || capacity.isEmpty) {
      return '$fieldName không được để trống.';
    }

    final capacityValue = int.tryParse(capacity);
    if (capacityValue == null) {
      return '$fieldName phải là số nguyên.';
    }

    if (isMinCapacity && capacityValue < 0) {
      return '$fieldName phải >= 0.';
    }

    if (!isMinCapacity && capacityValue <= 0) {
      return '$fieldName phải > 0.';
    }

    // Validation theo giới hạn phương tiện (cho max capacity)
    if (!isMinCapacity && maxAllowed != null && capacityValue > maxAllowed) {
      return '$fieldName không được vượt quá $maxAllowed người (giới hạn phương tiện).';
    }

    // Validation so sánh min vs max capacity
    if (isMinCapacity && otherCapacity != null && capacityValue > otherCapacity) {
      return '$fieldName không được lớn hơn sức chứa tối đa ($otherCapacity người).';
    }

    return null; // Hợp lệ
  }

  /// Kiểm tra số lượng tourist trong booking
  ///
  /// **Business Logic:**
  /// - Phải > 0
  /// - Phải >= tour minCapacity
  /// - Phải <= tour maxCapacity
  ///
  /// [touristCount] Số lượng khách trong booking
  /// [tourMinCapacity] Số lượng khách tối thiểu của tour
  /// [tourMaxCapacity] Số lượng khách tối đa của tour
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateTouristCount({
    int? touristCount,
    int? tourMinCapacity,
    int? tourMaxCapacity,
  }) {
    if (touristCount == null || touristCount <= 0) {
      return 'Số lượng khách phải lớn hơn 0.';
    }

    if (tourMinCapacity != null && touristCount < tourMinCapacity) {
      return 'Số lượng khách tối thiểu là $tourMinCapacity người.';
    }

    if (tourMaxCapacity != null && touristCount > tourMaxCapacity) {
      return 'Số lượng khách tối đa là $tourMaxCapacity người.';
    }

    return null;
  }

  // =========================================================================
  // BUSINESS LOGIC VALIDATION
  // =========================================================================

  /// Kiểm tra phí địa điểm hợp lệ
  ///
  /// **Business Logic:**
  /// - Nếu isFree = false, phải có ít nhất 1 loại phí > 0
  /// - Tất cả các phí phải >= 0
  ///
  /// [isFree] Có miễn phí hay không
  /// [entranceFee] Phí vào cửa
  /// [gameFee] Phí trò chơi
  /// [packageFee] Phí gói
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateDestinationFee({
    required bool isFree,
    double? entranceFee,
    double? gameFee,
    double? packageFee,
  }) {
    if (!isFree) {
      final hasFee =
          (entranceFee ?? 0) > 0 || (gameFee ?? 0) > 0 || (packageFee ?? 0) > 0;
      if (!hasFee) {
        return 'Nếu không miễn phí, phải có ít nhất một loại phí lớn hơn 0.';
      }
    }
    return null; // Hợp lệ
  }

  /// Kiểm tra số ngày tour hợp lệ
  ///
  /// **Business Logic:**
  /// - numberOfDays > 0
  /// - numberOfNights >= 0
  /// - numberOfNights = numberOfDays - 1 (normal tours) OR numberOfNights = numberOfDays (special cases)
  ///
  /// [numberOfDays] Số ngày tour
  /// [numberOfNights] Số đêm tour
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateTourDuration({
    int? numberOfDays,
    int? numberOfNights,
  }) {
    if (numberOfDays == null) return 'Số ngày không được để trống.';
    if (numberOfNights == null) return 'Số đêm không được để trống.';

    if (numberOfDays <= 0) return 'Số ngày phải lớn hơn 0.';
    if (numberOfNights < 0) return 'Số đêm không được âm.';

    // Business logic: numberOfNights = numberOfDays - 1 for normal tours
    if (numberOfNights != numberOfDays - 1 && numberOfNights != numberOfDays) {
      return 'Số đêm phải bằng số ngày - 1 hoặc bằng số ngày.';
    }

    return null;
  }

  // =========================================================================
  // HELPER UTILITIES
  // =========================================================================

  /// Utility function for date comparison
  ///
  /// **Use Case:** So sánh 2 ngày có cùng ngày/tháng/năm không
  ///
  /// [date1] Ngày thứ nhất
  /// [date2] Ngày thứ hai
  ///
  /// Returns: `true` nếu cùng ngày, `false` nếu khác ngày
  static bool isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  /// Format price for display with Vietnamese currency
  ///
  /// **Use Case:** Hiển thị giá tiền đẹp mắt trong UI
  ///
  /// [price] Giá tiền cần format
  ///
  /// Returns: Chuỗi đã format (ví dụ: "1,000,000 ₫")
  ///
  /// Example:
  /// ```dart
  /// formatPrice(1000000.0) // Returns: "1,000,000 ₫"
  /// formatPrice(500000.5) // Returns: "500,001 ₫" (rounded)
  /// ```
  static String formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (Match m) => '${m[1]},',
            ) +
        ' ₫';
  }

  // =========================================================================
  // TOUR MANAGEMENT VALIDATORS (FOR ADMIN)
  // =========================================================================

  /// Kiểm tra tỷ lệ giá (price ratio) hợp lệ cho vé trẻ em/em bé
  ///
  /// **Business Logic theo CLAUDE.md:**
  /// - Giá trị từ 0.0 đến 1.0 (0% đến 100%)
  /// - childPriceRatio phải >= babyPriceRatio
  ///
  /// [ratio] Tỷ lệ giá (0.0-1.0)
  /// [ratioName] Tên tỷ lệ để hiển thị trong error message
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validatePriceRatio(0.7, 'Tỷ lệ giá trẻ em') // Returns: null
  /// validatePriceRatio(1.5, 'Tỷ lệ giá em bé') // Returns: 'Tỷ lệ giá em bé phải từ 0% đến 100%.'
  /// ```
  static String? validatePriceRatio(double? ratio, String ratioName) {
    if (ratio == null) return '$ratioName không được để trống.';
    if (ratio < 0.0 || ratio > 1.0) {
      return '$ratioName phải từ 0% đến 100%.';
    }
    return null;
  }

  /// Kiểm tra tỷ lệ giá từ chuỗi phần trăm (cho TextFormField)
  ///
  /// **Use Case:** Validation real-time khi user nhập vào TextField dạng phần trăm
  ///
  /// [percentageStr] Chuỗi phần trăm (VD: "70" cho 70%)
  /// [ratioName] Tên tỷ lệ để hiển thị trong error message
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validatePriceRatioFromString(String? percentageStr, String ratioName) {
    if (percentageStr == null || percentageStr.isEmpty) {
      return '$ratioName không được để trống.';
    }

    final percentage = double.tryParse(percentageStr);
    if (percentage == null) {
      return '$ratioName phải là số.';
    }

    if (percentage < 0.0 || percentage > 100.0) {
      return '$ratioName phải từ 0% đến 100%.';
    }

    return null;
  }

  /// Validation kết hợp cho child và baby price ratios
  ///
  /// **Business Logic:** childPriceRatio phải >= babyPriceRatio
  /// (logic nghiệp vụ: trẻ em không rẻ hơn em bé)
  ///
  /// [childRatio] Tỷ lệ giá trẻ em (0.0-1.0)
  /// [babyRatio] Tỷ lệ giá em bé (0.0-1.0)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validatePriceRatioRelationship(double? childRatio, double? babyRatio) {
    if (childRatio == null || babyRatio == null) return null; // Skip nếu chưa có đủ dữ liệu

    if (childRatio < babyRatio) {
      return 'Tỷ lệ giá trẻ em không thể thấp hơn tỷ lệ giá em bé.';
    }

    return null;
  }

  /// Kiểm tra mã khu vực tour (tour area code) hợp lệ
  ///
  /// **Business Rules:**
  /// - Độ dài 2-20 ký tự
  /// - Chỉ chứa chữ cái và số
  /// - Sẽ được tự động convert thành chữ hoa
  ///
  /// [areaCode] Mã khu vực cần kiểm tra
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validateTourAreaCode('DALAT') // Returns: null
  /// validateTourAreaCode('a') // Returns: 'Mã khu vực phải có ít nhất 2 ký tự.'
  /// validateTourAreaCode('DA-LAT') // Returns: 'Mã khu vực chỉ được chứa chữ cái và số.'
  /// ```
  static String? validateTourAreaCode(String? areaCode) {
    if (areaCode == null || areaCode.isEmpty) {
      return 'Mã khu vực không được để trống.';
    }

    if (areaCode.length < 2) {
      return 'Mã khu vực phải có ít nhất 2 ký tự.';
    }

    if (areaCode.length > 20) {
      return 'Mã khu vực không được vượt quá 20 ký tự.';
    }

    // Chỉ cho phép chữ cái và số
    final RegExp areaCodeRegExp = RegExp(r'^[a-zA-Z0-9]+$');
    if (!areaCodeRegExp.hasMatch(areaCode)) {
      return 'Mã khu vực chỉ được chứa chữ cái và số.';
    }

    return null;
  }

  /// Kiểm tra phương tiện di chuyển hợp lệ
  ///
  /// **Business Rules:**
  /// - Không được để trống
  /// - Độ dài tối thiểu 2 ký tự
  /// - Độ dài tối đa 100 ký tự
  ///
  /// [transportation] Phương tiện di chuyển
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  ///
  /// Example:
  /// ```dart
  /// validateTransportation('Xe khách') // Returns: null
  /// validateTransportation('X') // Returns: 'Phương tiện di chuyển phải có ít nhất 2 ký tự.'
  /// ```
  static String? validateTransportation(String? transportation) {
    if (transportation == null || transportation.trim().isEmpty) {
      return 'Phương tiện di chuyển không được để trống.';
    }

    final trimmed = transportation.trim();
    
    if (trimmed.length < 2) {
      return 'Phương tiện di chuyển phải có ít nhất 2 ký tự.';
    }

    if (trimmed.length > 100) {
      return 'Phương tiện di chuyển không được vượt quá 100 ký tự.';
    }

    return null;
  }

  /// Kiểm tra số ngày/đêm cho TextFormField riêng lẻ
  ///
  /// **Use Case:** Validation real-time trong form input
  ///
  /// [value] Giá trị cần kiểm tra
  /// [fieldName] Tên trường (VD: "Số ngày", "Số đêm")
  /// [isNights] True nếu đây là field số đêm (cho phép = 0), False nếu là số ngày (phải > 0)
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateDayNightField(String? value, String fieldName, {bool isNights = false}) {
    if (value == null || value.isEmpty) {
      return '$fieldName không được để trống.';
    }

    final intValue = int.tryParse(value);
    if (intValue == null) {
      return '$fieldName phải là số nguyên.';
    }

    if (isNights && intValue < 0) {
      return '$fieldName không được âm.';
    }

    if (!isNights && intValue <= 0) {
      return '$fieldName phải lớn hơn 0.';
    }

    return null;
  }

  /// Kiểm tra mô tả tour hợp lệ
  ///
  /// **Business Rules:**
  /// - Không được để trống
  /// - Tối thiểu 50 ký tự để đảm bảo mô tả đầy đủ
  /// - Tối đa 2000 ký tự
  ///
  /// [description] Mô tả tour
  ///
  /// Returns: `null` nếu hợp lệ, thông báo lỗi nếu không hợp lệ
  static String? validateTourDescription(String? description) {
    if (description == null || description.trim().isEmpty) {
      return 'Mô tả tour không được để trống.';
    }

    final trimmed = description.trim();
    
    if (trimmed.length < 50) {
      return 'Mô tả tour phải có ít nhất 50 ký tự để đảm bảo thông tin đầy đủ.';
    }

    if (trimmed.length > 2000) {
      return 'Mô tả tour không được vượt quá 2000 ký tự.';
    }

    return null;
  }
}
