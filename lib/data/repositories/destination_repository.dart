// file: lib/data/repositories/destination_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:developer' as developer;

import '../models/destination_model.dart';
import '../../core/services/id_generator_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/repository_constants.dart';
import '../../core/utils/enums/destination_status.dart';
import '../../core/utils/validators.dart';

/// Repository quản lý dữ liệu Destination với Firebase Firestore
/// Tuân thủ nghiêm ngặt Enhanced Enum Pattern và Business Rules
class DestinationRepository {
  final FirebaseFirestore _firestore;
  final IdGeneratorService _idGenerator;

  /// Constructor với dependency injection
  DestinationRepository({
    required FirebaseFirestore firestore,
    required IdGeneratorService idGenerator,
  }) : _firestore = firestore,
       _idGenerator = idGenerator;

  /// Collection reference cho Destination
  CollectionReference get _destinationRef =>
      _firestore.collection(AppConstants.collectionDestination);

  // === CORE METHODS ===

  /// Tạo địa điểm du lịch mới
  /// Sử dụng IdGeneratorService để tạo ID theo quy tắc DEST_[TÊN VIẾT TẮT]_[STT]
  Future<Destination> createDestination({
    required String name,
    required String provinceName,
    required String provinceId,
    required String address,
    String? phone,
    required bool isFree,
    double? entranceFee,
    double? gameFee,
    double? packageFee,
    required String description,
  }) async {
    try {
      // Validation các trường bắt buộc
      if (name.trim().isEmpty) {
        throw Exception('Tên địa điểm không được để trống');
      }
      if (provinceId.trim().isEmpty) {
        throw Exception('ID tỉnh không được để trống');
      }
      if (address.trim().isEmpty) {
        throw Exception('Địa chỉ không được để trống');
      }
      if (description.trim().isEmpty) {
        throw Exception('Mô tả không được để trống');
      }

      // Validation phí địa điểm theo BUSINESS_RULES.md
      final feeError = Validators.validateDestinationFee(
        isFree: isFree,
        entranceFee: entranceFee,
        gameFee: gameFee,
        packageFee: packageFee,
      );
      if (feeError != null) {
        throw Exception(feeError);
      }

      // Validation số điện thoại nếu có
      if (phone != null && phone.isNotEmpty) {
        final phoneError = Validators.validatePhone(phone);
        if (phoneError != null) {
          throw Exception(phoneError);
        }
      }

      // Tạo ID theo quy tắc DEST_[TÊN VIẾT TẮT]_[STT]
      final destId = await _idGenerator.generateForDestination(
        destinationName: name,
      );

      // Tạo đối tượng Destination mới
      final newDestination = Destination(
        destId: destId,
        provinceId: provinceId,
        destName: name.trim(),
        destAddress: address.trim(),
        destPhone: phone?.trim(),
        isFree: isFree,
        entranceFee: entranceFee,
        gameFee: gameFee,
        packageFee: packageFee,
        destDescription: description.trim(),
        destStatus: DestinationStatus.active, // Mặc định là active
        destCreatedAt: DateTime.now(),
        destUpdatedAt: null,
      );

      // Validate đối tượng trước khi lưu
      newDestination.validate();

      // Lưu lên Firestore bằng .doc(newId).set()
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum
      await _destinationRef.doc(destId).set(newDestination.toMap());

      developer.log(
        'Tạo địa điểm thành công: $destId',
        name: 'DestinationRepository',
      );

      return newDestination;
    } catch (e) {
      developer.log(
        'Lỗi tạo địa điểm: $e',
        name: 'DestinationRepository',
      );
      rethrow;
    }
  }

  /// Lấy địa điểm theo ID
  Future<Destination?> getDestinationById(String destId) async {
    try {
      if (destId.trim().isEmpty) {
        developer.log(
          'ID địa điểm không được để trống',
          name: 'DestinationRepository',
        );
        return null;
      }

      final docSnapshot = await _destinationRef.doc(destId).get();

      if (!docSnapshot.exists) {
        developer.log(
          'Không tìm thấy địa điểm với ID: $destId',
          name: 'DestinationRepository',
        );
        return null;
      }

      final data = docSnapshot.data() as Map<String, dynamic>;
      return Destination.fromMap(data, docSnapshot.id);
    } catch (e) {
      developer.log(
        'Lỗi lấy địa điểm theo ID $destId: $e',
        name: 'DestinationRepository',
      );
      return null;
    }
  }

  /// Cập nhật thông tin địa điểm
  Future<void> updateDestination(Destination destination) async {
    try {
      if (destination.destId.trim().isEmpty) {
        throw Exception('ID địa điểm không được để trống');
      }

      // Validation dữ liệu trước khi cập nhật
      destination.validate();

      // Dùng copyWith để tạo bản sao và chỉ cập nhật trường destUpdatedAt
      final updatedDestination = destination.copyWith(
        destUpdatedAt: DateTime.now(),
      );

      // Cập nhật lên Firestore
      // Tuân thủ Enhanced Enum Pattern: toMap() sử dụng .value cho enum
      await _destinationRef
          .doc(destination.destId)
          .update(updatedDestination.toMap());

      developer.log(
        'Cập nhật địa điểm thành công: ${destination.destId}',
        name: 'DestinationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật địa điểm ${destination.destId}: $e',
        name: 'DestinationRepository',
      );
      rethrow;
    }
  }

  /// Xóa mềm địa điểm (archive)
  /// Đây là hàm "xóa mềm" - cập nhật dest_status thành archived
  Future<void> archiveDestination(String destId) async {
    try {
      if (destId.trim().isEmpty) {
        throw Exception('ID địa điểm không được để trống');
      }

      // Kiểm tra destination có tồn tại không
      final existingDest = await getDestinationById(destId);
      if (existingDest == null) {
        throw Exception('Không tìm thấy địa điểm với ID: $destId');
      }

      // Cập nhật status thành archived
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum
      await _destinationRef.doc(destId).update({
        'dest_status': DestinationStatus.archived.value,
        'dest_updated_at': DateTime.now(),
      });

      developer.log(
        'Lưu trữ địa điểm thành công: $destId',
        name: 'DestinationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi lưu trữ địa điểm $destId: $e',
        name: 'DestinationRepository',
      );
      rethrow;
    }
  }

  /// Lấy danh sách tất cả các địa điểm
  /// KHÔNG lấy các địa điểm có status là archived (theo yêu cầu)
  /// 
  /// **Parameters:**
  /// - [limit]: Số lượng destinations tối đa (null = sử dụng RepositoryConstants.defaultPageSize)
  /// 
  /// **Returns:** Stream danh sách Destination active và inactive, sắp xếp theo ngày tạo mới nhất
  Stream<List<Destination>> getAllDestinations({int? limit}) {
    try {
      // Xác định limit để sử dụng
      final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
      
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum trong query
      return _destinationRef
          .where(
            'dest_status',
            whereIn: [
              DestinationStatus.active.value,
              DestinationStatus.inactive.value,
            ],
          )
          .orderBy('dest_created_at', descending: true)
          .limit(effectiveLimit)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Destination.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy danh sách địa điểm: $e',
        name: 'DestinationRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Destination>[]);
    }
  }

  // === ADDITIONAL METHODS ===

  /// Lấy các địa điểm theo tỉnh
  /// 
  /// **Parameters:**
  /// - [provinceId]: ID của tỉnh thành cần lấy destinations
  /// - [limit]: Số lượng destinations tối đa (null = sử dụng RepositoryConstants.defaultPageSize)
  /// 
  /// **Returns:** Stream danh sách Destination thuộc tỉnh, chỉ bao gồm active và inactive
  Stream<List<Destination>> getDestinationsByProvince(String provinceId, {int? limit}) {
    try {
      if (provinceId.trim().isEmpty) {
        developer.log(
          'ID tỉnh thành không được để trống',
          name: 'DestinationRepository',
        );  
        return Stream.value(<Destination>[]);
      }

      // Xác định limit để sử dụng
      final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
      
      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum trong query
      return _destinationRef
          .where('province_id', isEqualTo: provinceId)
          .where(
            'dest_status',
            whereIn: [
              DestinationStatus.active.value,
              DestinationStatus.inactive.value,
            ],
          )
          .orderBy('dest_created_at', descending: true)
          .limit(effectiveLimit)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Destination.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy địa điểm theo tỉnh thành $provinceId: $e',
        name: 'DestinationRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Destination>[]);
    }
  }

  /// Lấy danh sách destinations cho Admin (bao gồm cả archived)
  /// 
  /// **Parameters:**
  /// - [limit]: Số lượng destinations tối đa (null = sử dụng RepositoryConstants.defaultPageSize)
  /// 
  /// **Returns:** Stream danh sách tất cả Destination (bao gồm archived), sắp xếp theo ngày tạo mới nhất
  Stream<List<Destination>> getAllDestinationsForAdmin({int? limit}) {
    try {
      // Xác định limit để sử dụng
      final effectiveLimit = limit ?? RepositoryConstants.defaultPageSize;
      
      return _destinationRef
          .orderBy('dest_created_at', descending: true)
          .limit(effectiveLimit)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Destination.fromMap(data, doc.id);
        }).toList();
      });
    } catch (e) {
      developer.log(
        'Lỗi lấy tất cả địa điểm cho quản trị viên: $e',
        name: 'DestinationRepository',
      );
      return Stream.value(<Destination>[]);
    }
  }

  /// Cập nhật status của destination
  /// Tuân thủ Enhanced Enum Pattern cho Repository
  Future<void> updateDestinationStatus(
    String destId,
    DestinationStatus newStatus,
  ) async {
    try {
      if (destId.trim().isEmpty) {
        throw Exception('ID địa điểm không được để trống');
      }

      // Kiểm tra destination có tồn tại không
      final existingDest = await getDestinationById(destId);
      if (existingDest == null) {
        throw Exception('Không tìm thấy địa điểm với ID: $destId');
      }

      // Tuân thủ Enhanced Enum Pattern: sử dụng .value cho enum trong update
      await _destinationRef.doc(destId).update({
        'dest_status': newStatus.value,
        'dest_updated_at': DateTime.now(),
      });

      developer.log(
        'Cập nhật trạng thái địa điểm thành công: $destId -> ${newStatus.value}',
        name: 'DestinationRepository',
      );
    } catch (e) {
      developer.log(
        'Lỗi cập nhật trạng thái địa điểm $destId: $e',
        name: 'DestinationRepository',
      );
      rethrow;
    }
  }

  /// Kiểm tra tên destination có trùng không (trong cùng tỉnh)
  Future<bool> isDestinationNameExists({
    required String destName,
    required String provinceId,
    String? excludeDestId,
  }) async {
    try {
      Query query = _destinationRef
          .where('dest_name', isEqualTo: destName.trim())
          .where('province_id', isEqualTo: provinceId)
          .where(
            'dest_status',
            whereIn: [
              DestinationStatus.active.value,
              DestinationStatus.inactive.value,
            ],
          );

      final snapshot = await query.get();

      // Nếu có excludeDestId, loại trừ destination đó khỏi kết quả
      if (excludeDestId != null) {
        return snapshot.docs
            .any((doc) => doc.id != excludeDestId.trim());
      }

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      developer.log(
        'Lỗi kiểm tra tên địa điểm: $e',
        name: 'DestinationRepository',
      );
      return false;
    }
  }

  /// Lấy danh sách destinations theo trạng thái
  /// 
  /// **Use Cases:**
  /// - Filter destinations theo status cho admin management
  /// - Hiển thị destinations active cho customers
  /// - Quản lý destinations inactive/archived
  /// 
  /// **Parameters:**
  /// - [status]: Trạng thái cần filter (active, inactive, archived)
  /// 
  /// **Returns:** Stream real-time danh sách destinations theo status
  /// 
  /// **Note:** Sắp xếp theo thời gian tạo mới nhất
  Stream<List<Destination>> getDestinationsByStatus(DestinationStatus status) {
    try {
      developer.log(
        'Bắt đầu stream destinations với status: ${status.value}',
        name: 'DestinationRepository',
      );

      return _destinationRef
          .where('dest_status', isEqualTo: status.value)
          .orderBy('dest_created_at', descending: true)
          .snapshots()
          .map((snapshot) {
        final destinations = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Destination.fromMap(data, doc.id);
        }).toList();

        developer.log(
          'Stream trả về ${destinations.length} destinations với status ${status.value}',
          name: 'DestinationRepository',
        );

        return destinations;
      });
    } catch (e) {
      developer.log(
        'Lỗi tạo stream destinations theo status ${status.value}: $e',
        name: 'DestinationRepository',
      );
      // Trả về empty stream khi có lỗi
      return Stream.value(<Destination>[]);
    }
  }
}