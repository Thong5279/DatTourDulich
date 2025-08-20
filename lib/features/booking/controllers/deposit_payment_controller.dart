import 'dart:io';
import 'dart:ui' as ui;
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dat_tour_du_lich/data/models/booking_model.dart';
import 'package:dat_tour_du_lich/data/models/customer_model.dart';
import 'package:dat_tour_du_lich/data/repositories/booking_repository.dart';
import 'package:dat_tour_du_lich/features/main/main_controller.dart';
import 'package:dat_tour_du_lich/core/constants/business_rules.dart';
import 'package:dat_tour_du_lich/core/utils/enums/payment_status.dart';
import 'package:dat_tour_du_lich/core/utils/snackbar_helper.dart';
import 'package:dat_tour_du_lich/routes/app_routes.dart';

class DepositPaymentController extends GetxController {
  // Dependencies
  final BookingRepository _bookingRepository = Get.find();
  final MainController _mainController = Get.find();

  // State Management
  final Rxn<Booking> currentBooking = Rxn<Booking>();
  final isLoading = false.obs;

  // Loading states riêng biệt cho từng action
  final isConfirmPaymentLoading = false.obs;
  final isSaveQrLoading = false.obs;
  final isShareQrLoading = false.obs;

  // GlobalKey để capture QR code (fallback)
  final GlobalKey qrKey = GlobalKey();

  // URL của QR code VietQR
  final qrImageUrl = ''.obs;

  // Getter để lấy thông tin customer hiện tại một cách an toàn
  Customer? get currentCustomer =>
      _mainController.currentUser.value as Customer?;

  @override
  void onInit() {
    super.onInit();
    final dynamic arguments = Get.arguments;
    if (arguments is Booking) {
      currentBooking.value = arguments;
      developer.log(
        'Loaded booking ${arguments.bookingId} with payment status: ${arguments.paymentStatus}',
        name: 'DepositPaymentController',
      );
    } else {
      developer.log('Invalid arguments passed to DepositPaymentController',
          name: 'DepositPaymentController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể tải thông tin đơn đặt tour.',
      );
      Get.back();
    }
  }

  // ====================== GETTER THÔNG MINH ======================

  /// Tính toán số tiền cần thanh toán dựa trên payment status
  double get amountToPay {
    final booking = currentBooking.value;
    if (booking == null) return 0.0;

    // Hệ thống đơn giản hóa: chỉ có thanh toán cọc 50%
    return booking.finalTotalAmount * BusinessRules.depositRatio;
  }

  /// Nhãn hiển thị cho số tiền cần thanh toán
  String get paymentLabel {
    final booking = currentBooking.value;
    if (booking == null) return 'Số tiền';

    final depositPercent = (BusinessRules.depositRatio * 100).toInt();
    return 'Số tiền (cọc $depositPercent%)';
  }

  /// Tỷ lệ phần trăm thanh toán
  String get paymentPercentageLabel {
    final booking = currentBooking.value;
    if (booking == null) return '0%';

    return '${(BusinessRules.depositRatio * 100).toInt()}%';
  }

  /// Mô tả chi tiết về loại thanh toán
  String get paymentDescription {
    final booking = currentBooking.value;
    if (booking == null) return '';

    return 'Thanh toán đặt cọc để giữ chỗ cho chuyến đi';
  }

  // ====================== BUSINESS LOGIC ======================

  /// Xác nhận đã thanh toán từ phía khách hàng
  Future<void> confirmPaymentByUser() async {
    try {
      isConfirmPaymentLoading.value = true;

      final booking = currentBooking.value;
      if (booking == null) {
        throw Exception('Không tìm thấy thông tin đơn đặt tour');
      }

      developer.log(
        'Customer confirming payment for booking ${booking.bookingId}',
        name: 'DepositPaymentController',
      );

      // Cập nhật trạng thái isConfirmedByCus = true
      await _bookingRepository.markAsPaymentConfirmedByCus(booking.bookingId);

      // Thông báo thành công
      SnackbarHelper.showSuccess(
        title: 'Xác nhận thành công',
        message:
            'Đã ghi nhận xác nhận đã chuyển tiền của bạn. Vui lòng chờ Admin kiểm tra và xác nhận.',
        duration: const Duration(seconds: 4),
      );

      // Chuyển đến màn hình lịch sử booking
      Get.offAllNamed(AppRoutes.BOOKING_HISTORY);
    } catch (e) {
      developer.log('Lỗi xác nhận đã chuyển tiền: $e',
          name: 'DepositPaymentController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể xác nhận đã chuyển tiền. Vui lòng thử lại.',
      );
    } finally {
      isConfirmPaymentLoading.value = false;
    }
  }

  // ====================== QR CODE UTILITIES ======================

  /// Download ảnh QR từ URL VietQR
  Future<Uint8List?> _downloadQrImage() async {
    try {
      if (qrImageUrl.value.isEmpty) {
        developer.log('QR URL rỗng, fallback sang capture',
            name: 'DepositPaymentController');
        return await _captureQrCode();
      }

      developer.log('Bắt đầu download QR từ: ${qrImageUrl.value}',
          name: 'DepositPaymentController');

      // Download ảnh từ URL với timeout
      final response = await http.get(
        Uri.parse(qrImageUrl.value),
        headers: {'Accept': 'image/png'},
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Timeout khi download QR code');
        },
      );

      if (response.statusCode == 200) {
        developer.log(
            'Download QR thành công, size: ${response.bodyBytes.length} bytes',
            name: 'DepositPaymentController');
        return response.bodyBytes;
      } else {
        throw Exception(
            'Download QR thất bại với status: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('Lỗi download QR, thử fallback: $e',
          name: 'DepositPaymentController');

      // Retry một lần nữa
      try {
        await Future.delayed(const Duration(seconds: 1));

        final retryResponse = await http
            .get(
              Uri.parse(qrImageUrl.value),
            )
            .timeout(
              const Duration(seconds: 5),
            );

        if (retryResponse.statusCode == 200) {
          developer.log('Retry download QR thành công',
              name: 'DepositPaymentController');
          return retryResponse.bodyBytes;
        }
      } catch (retryError) {
        developer.log('Retry thất bại: $retryError',
            name: 'DepositPaymentController');
      }

      // Fallback sang capture từ màn hình
      developer.log('Sử dụng fallback capture QR từ màn hình',
          name: 'DepositPaymentController');
      return await _captureQrCode();
    }
  }

  /// Capture QR code thành Uint8List (Fallback)
  Future<Uint8List?> _captureQrCode() async {
    try {
      final boundary =
          qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('Không thể tìm thấy mã QR');
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Không thể chuyển đổi ảnh');
      }

      return byteData.buffer.asUint8List();
    } catch (e) {
      developer.log('Lỗi capture QR code: $e',
          name: 'DepositPaymentController');
      return null;
    }
  }

  /// Lưu mã QR vào thư viện ảnh
  Future<void> saveQrCode() async {
    try {
      isSaveQrLoading.value = true;

      // Kiểm tra và yêu cầu quyền storage
      final status = await _requestStoragePermission();
      if (!status) {
        SnackbarHelper.showWarning(
          title: 'Cần cấp quyền',
          message: 'Vui lòng cấp quyền truy cập thư viện ảnh để lưu mã QR',
        );
        return;
      }

      // Download hoặc capture QR code
      SnackbarHelper.showInfo(
        title: 'Đang xử lý',
        message: 'Đang tải mã QR...',
        duration: const Duration(seconds: 1),
      );

      final imageData = await _downloadQrImage();
      if (imageData == null) {
        throw Exception('Không thể tải mã QR');
      }

      // Lưu ảnh vào gallery
      final result = await ImageGallerySaver.saveImage(
        imageData,
        quality: 100,
        name: 'QR_Payment_${currentBooking.value?.bookingId ?? ""}',
      );

      if (result['isSuccess'] == true) {
        SnackbarHelper.showSuccess(
          title: 'Thành công',
          message: 'Đã lưu mã QR vào thư viện ảnh',
        );
      } else {
        throw Exception('Lưu ảnh thất bại');
      }
    } catch (e) {
      developer.log('Lỗi lưu QR code: $e', name: 'DepositPaymentController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể lưu mã QR. Vui lòng thử lại',
      );
    } finally {
      isSaveQrLoading.value = false;
    }
  }

  /// Chia sẻ mã QR qua các ứng dụng khác
  Future<void> shareQrCode() async {
    try {
      isShareQrLoading.value = true;

      // Download hoặc capture QR code
      final imageData = await _downloadQrImage();
      if (imageData == null) {
        throw Exception('Không thể tải mã QR');
      }

      // Lấy thư mục tạm thời
      final tempDir = await getTemporaryDirectory();
      final tempPath =
          '${tempDir.path}/qr_payment_${currentBooking.value?.bookingId ?? ""}.png';

      // Tạo file tạm thời
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(imageData);

      // Tạo text mô tả
      final amount = amountToPay;
      final formattedAmount =
          '${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} đ';
      final shareText = 'Mã QR thanh toán tour du lịch\n'
          'Mã đơn đặt tour: ${currentBooking.value?.bookingId ?? ""}\n'
          'Số tiền cọc: $formattedAmount\n';
      // 'Loại: ${paymentPercentageLabel}';

      // Chia sẻ file
      final result = await Share.shareXFiles(
        [XFile(tempPath)],
        text: shareText,
      );

      // Xóa file tạm sau khi chia sẻ
      if (await tempFile.exists()) {
        await tempFile.delete();
      }

      if (result.status == ShareResultStatus.success) {
        developer.log('Chia sẻ QR code thành công',
            name: 'DepositPaymentController');
      }
    } catch (e) {
      developer.log('Lỗi chia sẻ QR code: $e',
          name: 'DepositPaymentController');
      SnackbarHelper.showError(
        title: 'Lỗi',
        message: 'Không thể chia sẻ mã QR. Vui lòng thử lại',
      );
    } finally {
      isShareQrLoading.value = false;
    }
  }

  /// Yêu cầu quyền truy cập storage
  Future<bool> _requestStoragePermission() async {
    if (GetPlatform.isAndroid) {
      final androidInfo = await Permission.mediaLibrary.status;
      if (androidInfo.isDenied) {
        final result = await Permission.mediaLibrary.request();
        return result.isGranted;
      }
      return androidInfo.isGranted;
    } else if (GetPlatform.isIOS) {
      final status = await Permission.photos.status;
      if (status.isDenied) {
        final result = await Permission.photos.request();
        return result.isGranted;
      }
      return status.isGranted;
    }
    return true;
  }

  @override
  void onClose() {
    developer.log('DepositPaymentController disposed',
        name: 'DepositPaymentController');
    super.onClose();
  }
}
