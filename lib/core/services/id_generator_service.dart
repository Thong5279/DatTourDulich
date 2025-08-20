// file: lib/core/services/id_generator_service.dart
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import '../constants/app_constants.dart';
import '../utils/enums/promotion_type.dart';

/// Custom exception cho IdGeneratorService
class IdGeneratorException implements Exception {
  final String message;
  final String? code;
  
  const IdGeneratorException(this.message, [this.code]);
  
  @override
  String toString() => 'IdGeneratorException: $message${code != null ? ' ($code)' : ''}';
}

/// Service tạo ID theo các quy tắc khác nhau cho từng Collection
/// Hỗ trợ 10 nhóm quy tắc đặt tên ID khác nhau
class IdGeneratorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- NHÓM 1: TỰ ĐỘNG THEO FIREBASE ---
  /// Nhóm 1: Để Firebase tự động tạo ID
  /// Áp dụng cho: Destination_Image, Tour_Image, Applied_Promotion,
  /// Review, Review_Image, Notification, Broadcast
  ///
  /// Không cần method riêng vì sử dụng Firebase auto-generated ID
  /// Khi tạo document mới, không truyền ID, Firebase sẽ tự tạo
  ///
  /// Cách sử dụng:
  /// await _firestore.collection(AppConstants.collectionDestinationImage).add(data);
  /// await _firestore.collection(AppConstants.collectionTourImage).add(data);
  /// await _firestore.collection(AppConstants.collectionAppliedPromotion).add(data);
  /// await _firestore.collection(AppConstants.collectionReview).add(data);
  /// await _firestore.collection(AppConstants.collectionReviewImage).add(data);
  /// await _firestore.collection(AppConstants.collectionNotification).add(data);
  /// await _firestore.collection(AppConstants.collectionBroadcast).add(data);

  // --- NHÓM 2 & 3: DÙNG BỘ ĐẾM COUNTER (Cần Transaction) ---
  /// Tạo ID cho các đối tượng cần bộ đếm tăng dần (Admin, Customer, Promotion...).
  /// Phải được gọi bên trong một Firestore Transaction.
  /// 
  /// **Parameters:**
  /// - [counterName]: Tên counter cần sử dụng
  /// - [transaction]: Firestore transaction đang active
  /// 
  /// **Returns:** ID được tạo theo format của counter
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  Future<String> generateIdFromCounter({
    required String counterName,
    required Transaction transaction,
  }) async {
    try {
      // Input validation
      if (counterName.trim().isEmpty) {
        throw const IdGeneratorException(
          'Counter name không được để trống', 
          'INVALID_COUNTER_NAME'
        );
      }

      developer.log(
        'Bắt đầu tạo ID từ counter: $counterName',
        name: 'IdGeneratorService',
      );

      final counterRef =
          _firestore.collection(AppConstants.collectionCounter).doc(counterName);
      final counterSnapshot = await transaction.get(counterRef);

      if (!counterSnapshot.exists) {
        throw IdGeneratorException(
          "Counter document '$counterName' không tồn tại!",
          'COUNTER_NOT_FOUND'
        );
      }

      final data = counterSnapshot.data()!;
      final String prefix = data['prefix'] ?? '';
      final String formatType = data['format_type'] ?? 'SIMPLE_INCREMENT';
      final int paddingLength = data['padding_length'] ?? 3;
      int currentCount = data['current_count'] ?? 0;

      // Validate counter data
      if (prefix.isEmpty) {
        throw IdGeneratorException(
          'Counter "$counterName" thiếu prefix',
          'INVALID_COUNTER_DATA'
        );
      }

      String generatedId;
      
      // Xử lý cho Nhóm 3 (Promotion): Reset theo năm
      if (formatType == 'YEARLY_INCREMENT') {
        final int lastYear = data['last_year'] ?? 0;
        final int currentYear = DateTime.now().year;

        if (currentYear > lastYear) {
          currentCount = 0; // Reset
          transaction.update(counterRef, {
            'last_year': currentYear,
            'current_count': 1,
          });
        } else {
          transaction.update(counterRef, {'current_count': currentCount + 1});
        }
        final int newCount = currentCount + 1;
        final String yearShort = currentYear.toString().substring(2);
        final String paddedNumber =
            newCount.toString().padLeft(paddingLength, '0');
        generatedId = '${yearShort}_${prefix}${paddedNumber}';
      } else {
        // Xử lý cho Nhóm 2 (Admin, Customer...): Tăng đơn giản
        final int newCount = currentCount + 1;
        transaction.update(counterRef, {'current_count': newCount});
        final String paddedNumber =
            newCount.toString().padLeft(paddingLength, '0');
        generatedId = '$prefix$paddedNumber';
      }

      developer.log(
        'Tạo ID thành công từ counter $counterName: $generatedId',
        name: 'IdGeneratorService',
      );

      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo ID từ counter $counterName: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo ID từ counter: $e',
        'COUNTER_GENERATION_ERROR'
      );
    }
  }

  // --- METHOD CHUYÊN DỤNG CHO PROMOTION (NHÓM 3) ---
  /// Tạo ID cho Promotion với mã phân loại theo loại khuyến mãi
  /// Format: [YY]_PR_[TYPE_CODE][STT]
  /// Ví dụ: 25_PR_P001 (percentage), 25_PR_F002 (fixed amount)
  /// 
  /// **Parameters:**
  /// - [promotionType]: Loại khuyến mãi (percentage hoặc fixedAmount)
  /// - [transaction]: Firestore transaction đang active
  /// 
  /// **Returns:** ID promotion với type code
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  Future<String> generateForPromotion({
    required PromotionType promotionType,
    required Transaction transaction,
  }) async {
    try {
      developer.log(
        'Tạo promotion ID cho loại: ${promotionType.value}',
        name: 'IdGeneratorService',
      );

      // Xác định counter name và type code dựa trên promotion type
      String counterName;
      String typeCode;
      
      switch (promotionType) {
        case PromotionType.percentage:
          counterName = 'promotion_percentage';
          typeCode = 'P';
          break;
        case PromotionType.fixedAmount:
          counterName = 'promotion_fixed';
          typeCode = 'F';
          break;
      }

      // Gọi hàm private để generate ID với yearly reset
      final generatedId = await _generateIdWithYearlyReset(
        counterName: counterName,
        typeCode: typeCode,
        transaction: transaction,
      );

      developer.log(
        'Tạo promotion ID thành công: $generatedId',
        name: 'IdGeneratorService',
      );

      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo promotion ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo promotion ID: $e',
        'PROMOTION_ID_GENERATION_ERROR'
      );
    }
  }

  /// Private method để generate ID với yearly reset logic
  /// Được sử dụng bởi generateForPromotion
  Future<String> _generateIdWithYearlyReset({
    required String counterName,
    required String typeCode,
    required Transaction transaction,
  }) async {
    try {
      final counterRef = _firestore
          .collection(AppConstants.collectionCounter)
          .doc(counterName);
      
      final counterSnapshot = await transaction.get(counterRef);

      // Nếu counter chưa tồn tại, tạo mới
      if (!counterSnapshot.exists) {
        final currentYear = DateTime.now().year;
        transaction.set(counterRef, {
          'prefix': 'PR',
          'format_type': 'YEARLY_INCREMENT',
          'padding_length': 3,
          'current_count': 1,
          'last_year': currentYear,
          'type_code': typeCode,
        });
        
        final yearShort = currentYear.toString().substring(2);
        return '${yearShort}_PR_${typeCode}001';
      }

      // Counter đã tồn tại, xử lý logic yearly reset
      final data = counterSnapshot.data()!;
      final int lastYear = data['last_year'] ?? 0;
      final int currentYear = DateTime.now().year;
      int currentCount = data['current_count'] ?? 0;

      if (currentYear > lastYear) {
        // Reset counter cho năm mới
        currentCount = 0;
        transaction.update(counterRef, {
          'last_year': currentYear,
          'current_count': 1,
          'type_code': typeCode,
        });
      } else {
        // Tăng counter trong cùng năm
        transaction.update(counterRef, {
          'current_count': currentCount + 1,
        });
      }

      final int newCount = currentCount + 1;
      final String yearShort = currentYear.toString().substring(2);
      final String paddedNumber = newCount.toString().padLeft(3, '0');
      
      return '${yearShort}_PR_${typeCode}${paddedNumber}';
    } catch (e) {
      throw IdGeneratorException(
        'Lỗi trong _generateIdWithYearlyReset: $e',
        'YEARLY_RESET_ERROR'
      );
    }
  }

  // --- NHÓM 4: NHẬP THỦ CÔNG TỪ ADMIN ---
  /// Nhóm 4: ID nhập thủ công từ Admin
  /// Áp dụng cho: Province, Counter
  ///
  /// Không cần method riêng vì Admin sẽ nhập trực tiếp
  /// Khi tạo Province, Admin sẽ tự nhập ID theo format mong muốn
  ///
  /// Cách sử dụng:
  /// await _firestore.collection(AppConstants.collectionProvince).doc('MANUAL_ID').set(data);

  // --- NHÓM 5: TIME-BASED (Booking) ---
  /// Nhóm 5: ID dựa trên thời gian cho Booking
  /// Format: [YYMMDD]-[HHMMSS]-[SUFFIX NGẪU NHIÊN 6 KÝ TỰ]
  /// Ví dụ: 240722-153045-X4B9CF
  /// 
  /// **Returns:** ID booking với timestamp và random suffix
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  String generateForBooking() {
    try {
      developer.log(
        'Tạo booking ID',
        name: 'IdGeneratorService',
      );

      final now = DateTime.now();
      final datePart = DateFormat('yyMMdd').format(now);
      final timePart = DateFormat('HHmmss').format(now);
      const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
      
      // Tăng từ 4 lên 6 ký tự để giảm nguy cơ xung đột
      final randomPart = String.fromCharCodes(Iterable.generate(
          6, (_) => chars.codeUnitAt(Random().nextInt(chars.length))));
      
      final generatedId = '$datePart-$timePart-$randomPart';
      
      developer.log(
        'Tạo booking ID thành công: $generatedId',
        name: 'IdGeneratorService',
      );
      
      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo booking ID: $e',
        name: 'IdGeneratorService',
      );
      throw IdGeneratorException(
        'Lỗi tạo booking ID: $e',
        'BOOKING_ID_GENERATION_ERROR'
      );
    }
  }

  // --- NHÓM 6: DỰA TRÊN BOOKING ID (Tourist) ---
  /// Nhóm 6: ID cho Tourist dựa trên Booking ID
  /// Format: [BOOKING_ID]_[SỐ THỨ TỰ]
  /// Ví dụ: 240722-153045-X4B9CF_1
  /// 
  /// **Parameters:**
  /// - [bookingId]: ID của booking liên quan
  /// - [touristIndex]: Số thứ tự của tourist trong booking
  /// 
  /// **Returns:** ID tourist
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  String generateForTourist({
    required String bookingId, 
    required int touristIndex
  }) {
    try {
      // Input validation
      if (bookingId.trim().isEmpty) {
        throw const IdGeneratorException(
          'Booking ID không được để trống',
          'INVALID_BOOKING_ID'
        );
      }
      if (touristIndex < 1) {
        throw const IdGeneratorException(
          'Tourist index phải lớn hơn 0',
          'INVALID_TOURIST_INDEX'
        );
      }

      developer.log(
        'Tạo tourist ID cho booking: $bookingId, index: $touristIndex',
        name: 'IdGeneratorService',
      );

      final generatedId = '${bookingId}_$touristIndex';
      
      developer.log(
        'Tạo tourist ID thành công: $generatedId',
        name: 'IdGeneratorService',
      );
      
      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo tourist ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo tourist ID: $e',
        'TOURIST_ID_GENERATION_ERROR'
      );
    }
  }

  // --- NHÓM 7: DESTINATION ---
  /// Nhóm 7: ID cho Destination
  /// Format: DEST_[TÊN VIẾT TẮT ĐỊA DANH]_[SỐ THỨ TỰ]
  /// Ví dụ: DEST_VHL_01 (Vịnh Hạ Long), DEST_PCHA_01 (Phố cổ Hội An)
  ///
  /// **⚠️ LƯU Ý QUAN TRỌNG:**
  /// Hàm này CHỈ ĐỌC dữ liệu để tạo ID. Việc bảo vệ tính an toàn khi ghi dữ liệu
  /// (tạo Destination mới) sẽ do Repository gọi hàm này đảm nhiệm bằng Transaction.
  ///
  /// Logic tạo ID:
  /// 1. Nhận tên địa danh từ form: "Vịnh Hạ Long"
  /// 2. Tạo tên viết tắt: lấy chữ cái đầu của mỗi từ -> "VHL"
  /// 3. Tạo prefix: DEST_VHL_
  /// 4. Truy vấn đếm số destination có cùng prefix
  /// 5. Tạo số thứ tự tiếp theo: 01, 02, 03...
  /// 6. Ghép thành ID hoàn chỉnh: DEST_VHL_01
  /// 
  /// **Parameters:**
  /// - [destinationName]: Tên địa danh cần tạo ID
  /// 
  /// **Returns:** ID destination được tạo
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  Future<String> generateForDestination({
    required String destinationName
  }) async {
    try {
      // Input validation
      if (destinationName.trim().isEmpty) {
        throw const IdGeneratorException(
          'Tên địa danh không được để trống',
          'INVALID_DESTINATION_NAME'
        );
      }

      developer.log(
        'Bắt đầu tạo destination ID cho: $destinationName',
        name: 'IdGeneratorService',
      );

      // Tạo tên viết tắt: lấy chữ cái đầu của mỗi từ
      final abbreviation = _createDestinationAbbreviation(destinationName);
      if (abbreviation.isEmpty) {
        throw const IdGeneratorException(
          'Không thể tạo tên viết tắt cho địa danh',
          'INVALID_ABBREVIATION'
        );
      }

      // Xây dựng tiền tố để truy vấn tìm số thứ tự
      final idPrefixToQuery = 'DEST_${abbreviation}_';

      developer.log(
        'Truy vấn destinations với prefix: $idPrefixToQuery',
        name: 'IdGeneratorService',
      );

      // Truy vấn tìm số lượng destination đã tồn tại có cùng prefix
      final query = _firestore
          .collection(AppConstants.collectionDestination)
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: idPrefixToQuery)
          .where(FieldPath.documentId, isLessThan: idPrefixToQuery + 'z');
      
      final querySnapshot = await query.get();
      final existingCount = querySnapshot.docs.length;
      final newSequenceNumber = (existingCount + 1).toString().padLeft(2, '0');
      final generatedId = idPrefixToQuery + newSequenceNumber;

      developer.log(
        'Tạo destination ID thành công: $generatedId (số hiện có: $existingCount)',
        name: 'IdGeneratorService',
      );

      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo destination ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo destination ID: $e',
        'DESTINATION_ID_GENERATION_ERROR'
      );
    }
  }

  /// Hàm tạo tên viết tắt cho địa danh
  /// Lấy chữ cái đầu tiên của mỗi từ trong tên địa danh
  /// 
  /// **Parameters:**
  /// - [input]: Tên địa danh cần tạo viết tắt
  /// 
  /// **Returns:** Tên viết tắt hoặc chuỗi rỗng nếu không hợp lệ
  String _createDestinationAbbreviation(String input) {
    try {
      if (input.trim().isEmpty) {
        developer.log(
          'Input rỗng cho viết tắt',
          name: 'IdGeneratorService',
        );
        return '';
      }

      // Tách thành các từ và lấy chữ cái đầu tiên của mỗi từ
      final words = input.trim().split(' ');
      final abbreviation = words
          .where((word) => word.isNotEmpty) // Loại bỏ từ rỗng
          .map((word) => word[0]) // Lấy chữ cái đầu tiên
          .join('')
          .toUpperCase();

      developer.log(
        'Tạo viết tắt "$abbreviation" từ "$input"',
        name: 'IdGeneratorService',
      );

      return abbreviation;
    } catch (e) {
      developer.log(
        'Lỗi tạo viết tắt: $e',
        name: 'IdGeneratorService',
      );
      return '';
    }
  }

  // --- NHÓM 8: TOUR ---
  /// Nhóm 8: ID cho Tour
  /// Format: [YY]_TOUR_[tour_area_code]_[SỐ NGÀY]N[SỐ ĐÊM]D_[STT]
  /// Ví dụ: 24_TOUR_DALAT_3N2D_001
  ///
  /// **⚠️ LƯU Ý QUAN TRỌNG:**
  /// Hàm này CHỈ ĐỌC dữ liệu để tạo ID. Việc bảo vệ tính an toàn khi ghi dữ liệu
  /// (tạo Tour mới) sẽ do Repository gọi hàm này đảm nhiệm bằng Transaction.
  ///
  /// Logic tạo ID:
  /// 1. Lấy năm hiện tại (YY): 24
  /// 2. Lấy tour_area_code từ form: DALAT
  /// 3. Tạo duration từ số ngày/đêm: 3N2D
  /// 4. Tạo prefix: 24_TOUR_DALAT_3N2D_
  /// 5. Truy vấn đếm số tour có cùng prefix trong năm hiện tại
  /// 6. Tạo số thứ tự tiếp theo: 001, 002, 003...
  /// 7. Ghép thành ID hoàn chỉnh: 24_TOUR_DALAT_3N2D_001
  /// 
  /// **Parameters:**
  /// - [areaCode]: Mã vùng tour (VD: DALAT, HANOI)
  /// - [numberOfDays]: Số ngày tour
  /// - [numberOfNights]: Số đêm tour
  /// 
  /// **Returns:** ID tour được tạo
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  Future<String> generateForTour({
    required String areaCode,
    required int numberOfDays,
    required int numberOfNights,
  }) async {
    try {
      // Input validation
      if (areaCode.trim().isEmpty) {
        throw const IdGeneratorException(
          'Mã vùng tour không được để trống',
          'INVALID_AREA_CODE'
        );
      }
      if (numberOfDays < 1 || numberOfNights < 0) {
        throw const IdGeneratorException(
          'Số ngày phải ≥ 1 và số đêm phải ≥ 0',
          'INVALID_DURATION'
        );
      }
      if (numberOfDays <= numberOfNights) {
        throw const IdGeneratorException(
          'Số ngày phải lớn hơn số đêm',
          'INVALID_DURATION_LOGIC'
        );
      }

      developer.log(
        'Bắt đầu tạo tour ID cho: $areaCode, ${numberOfDays}N${numberOfNights}D',
        name: 'IdGeneratorService',
      );

      final yearShort = DateTime.now().year.toString().substring(2);
      final duration = '${numberOfDays}N${numberOfNights}D';

      // Xây dựng tiền tố để truy vấn tìm số thứ tự
      final idPrefixToQuery = '${yearShort}_TOUR_${areaCode.toUpperCase()}_${duration}_';

      developer.log(
        'Truy vấn tours với prefix: $idPrefixToQuery',
        name: 'IdGeneratorService',
      );

      // Truy vấn để đếm số tour cùng loại trong NĂM HIỆN TẠI
      final query = _firestore
          .collection(AppConstants.collectionTour)
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: idPrefixToQuery)
          .where(FieldPath.documentId, isLessThan: idPrefixToQuery + 'z');
      
      final querySnapshot = await query.get();
      final existingCount = querySnapshot.docs.length;
      final newSequenceNumber = (existingCount + 1).toString().padLeft(3, '0');
      final generatedId = idPrefixToQuery + newSequenceNumber;

      developer.log(
        'Tạo tour ID thành công: $generatedId (số hiện có: $existingCount)',
        name: 'IdGeneratorService',
      );

      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo tour ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo tour ID: $e',
        'TOUR_ID_GENERATION_ERROR'
      );
    }
  }

  // --- NHÓM 9: TRIP ---
  /// Nhóm 9: ID cho Trip
  /// Format: TRIP_[MÃ TOUR RÚT GỌN]_[NGÀY KHỞI HÀNH YYYYMMDD]
  /// Ví dụ: TRIP_DALAT3N2D001_20240815
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour cần tạo trip
  /// - [startDate]: Ngày khởi hành của trip
  /// 
  /// **Returns:** ID trip được tạo
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  String generateForTrip({
    required String tourId, 
    required DateTime startDate
  }) {
    try {
      // Input validation
      if (tourId.trim().isEmpty) {
        throw const IdGeneratorException(
          'Tour ID không được để trống',
          'INVALID_TOUR_ID'
        );
      }
      
      final now = DateTime.now();
      if (startDate.isBefore(now.subtract(const Duration(days: 365)))) {
        throw const IdGeneratorException(
          'Ngày khởi hành không được quá 1 năm trong quá khứ',
          'INVALID_START_DATE'
        );
      }

      developer.log(
        'Tạo trip ID cho tour: $tourId, ngày khởi hành: ${DateFormat('yyyy-MM-dd').format(startDate)}',
        name: 'IdGeneratorService',
      );

      // Rút gọn tour ID: 24_TOUR_DALAT_3N2D_001 -> DALAT3N2D001
      final shortTourId = tourId.replaceFirst(RegExp(r'^\d{2}_TOUR_'), '').replaceAll('_', '');
      if (shortTourId.isEmpty) {
        throw const IdGeneratorException(
          'Không thể tạo tour ID rút gọn từ tour ID đã cho',
          'INVALID_TOUR_ID_FORMAT'
        );
      }
      
      final datePart = DateFormat('yyyyMMdd').format(startDate);
      final generatedId = 'TRIP_${shortTourId}_$datePart';
      
      developer.log(
        'Tạo trip ID thành công: $generatedId',
        name: 'IdGeneratorService',
      );
      
      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo trip ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo trip ID: $e',
        'TRIP_ID_GENERATION_ERROR'
      );
    }
  }

  // --- NHÓM 10: TOUR ITINERARY ---
  /// Nhóm 10: ID cho Tour Itinerary
  /// Format: [TOUR_ID]_[DAY_NUMBER]_[VISIT_ORDER]
  /// Ví dụ: 24_TOUR_DALAT_3N2D_001_DAY2_1
  /// 
  /// **Parameters:**
  /// - [tourId]: ID của tour
  /// - [dayNumber]: Số ngày trong lịch trình (1-30)
  /// - [visitOrder]: Thứ tự tham quan trong ngày (1-20)
  /// 
  /// **Returns:** ID tour itinerary được tạo
  /// 
  /// **Throws:** IdGeneratorException nếu có lỗi
  String generateForTourItinerary({
    required String tourId,
    required int dayNumber,
    required int visitOrder,
  }) {
    try {
      // Input validation
      if (tourId.trim().isEmpty) {
        throw const IdGeneratorException(
          'Tour ID không được để trống',
          'INVALID_TOUR_ID'
        );
      }
      if (dayNumber < 1 || dayNumber > 30) {
        throw const IdGeneratorException(
          'Số ngày phải từ 1 đến 30',
          'INVALID_DAY_NUMBER'
        );
      }
      if (visitOrder < 1 || visitOrder > 20) {
        throw const IdGeneratorException(
          'Thứ tự tham quan phải từ 1 đến 20',
          'INVALID_VISIT_ORDER'
        );
      }

      developer.log(
        'Tạo tour itinerary ID cho: $tourId, ngày: $dayNumber, thứ tự: $visitOrder',
        name: 'IdGeneratorService',
      );

      final generatedId = '${tourId}_DAY${dayNumber}_$visitOrder';
      
      developer.log(
        'Tạo tour itinerary ID thành công: $generatedId',
        name: 'IdGeneratorService',
      );
      
      return generatedId;
    } catch (e) {
      developer.log(
        'Lỗi tạo tour itinerary ID: $e',
        name: 'IdGeneratorService',
      );
      if (e is IdGeneratorException) {
        rethrow;
      }
      throw IdGeneratorException(
        'Lỗi tạo tour itinerary ID: $e',
        'TOUR_ITINERARY_ID_GENERATION_ERROR'
      );
    }
  }

  // --- CÁC METHOD TIỆN ÍCH ---

  /// Kiểm tra xem ID có hợp lệ theo format không
  bool isValidId(String id, String type) {
    switch (type) {
      case 'booking':
        // Format: YYMMDD-HHMMSS-XXXXXX (updated to 6 characters)
        return RegExp(r'^\d{6}-\d{6}-[A-Z0-9]{6}$').hasMatch(id);
      case 'tourist':
        // Format: BOOKING_ID_NUMBER
        return RegExp(r'^.+_\d+$').hasMatch(id);
      case 'destination':
        // Format: DEST_XXX_XX
        return RegExp(r'^DEST_[A-Z]+_\d{2}$').hasMatch(id);
      case 'tour':
        // Format: YY_TOUR_XXX_XNX_X
        return RegExp(r'^\d{2}_TOUR_[A-Z]+_\d+N\d+D_\d{3}$').hasMatch(id);
      case 'trip':
        // Format: TRIP_XXX_YYYYMMDD
        return RegExp(r'^TRIP_.+_\d{8}$').hasMatch(id);
      case 'tour_itinerary':
        // Format: TOUR_ID_DAYX_X
        return RegExp(r'^.+_DAY\d+_\d+$').hasMatch(id);
      default:
        return true;
    }
  }

  /// Lấy thông tin từ ID
  Map<String, dynamic>? parseId(String id, String type) {
    if (!isValidId(id, type)) return null;

    switch (type) {
      case 'booking':
        final parts = id.split('-');
        return {
          'date': parts[0],
          'time': parts[1],
          'suffix': parts[2],
        };
      case 'tourist':
        final lastUnderscore = id.lastIndexOf('_');
        return {
          'bookingId': id.substring(0, lastUnderscore),
          'touristIndex': int.parse(id.substring(lastUnderscore + 1)),
        };
      case 'destination':
        final parts = id.split('_');
        return {
          'prefix': parts[1],
          'count': int.parse(parts[2]),
        };
      case 'tour':
        final parts = id.split('_');
        return {
          'year': parts[0],
          'areaCode': parts[2],
          'duration': parts[3],
          'count': int.parse(parts[4]),
        };
      case 'trip':
        final parts = id.split('_');
        return {
          'shortTourId': parts[1],
          'startDate': parts[2],
        };
      case 'tour_itinerary':
        final parts = id.split('_');
        final dayPart = parts[parts.length - 2];
        final orderPart = parts[parts.length - 1];
        return {
          'tourId': parts.take(parts.length - 2).join('_'),
          'dayNumber': int.parse(dayPart.replaceFirst('DAY', '')),
          'visitOrder': int.parse(orderPart),
        };
      default:
        return null;
    }
  }
}
