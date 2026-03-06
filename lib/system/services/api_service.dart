import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio _dio;

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));
  }

  Future<Response> sendWhatsApp({
    required String phone,
    required String message,
    required String instanceId,
    required String token,
  }) async {
    try {
      final response = await _dio.post(
        '?action=sendWhatsApp',
        data: FormData.fromMap({
          'action': 'sendWhatsApp',
          'phone': phone,
          'message': message,
          'instance_id': instanceId,
          'token': token,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> login(String username, String password,
      {String userType = 'customer'}) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.loginAction,
          'username': username,
          'password': password,
          'user_type': userType,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getUserShipments(int userId) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.getUserShipmentsAction,
          'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getDashboardCounts() async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getDashboardCounts',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getHomeData() async {
    try {
      final response = await _dio.post(
        '',
        queryParameters: {'action': AppConstants.getHomeDataAction},
        data: FormData.fromMap({
          'action': AppConstants.getHomeDataAction,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getShipments(int customerId) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.getShipmentsAction,
          'customer_id': customerId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getShipmentDetails(int shipmentId) async {
    try {
      final response = await _dio.post(
        '?action=${AppConstants.getShipmentDetailsAction}',
        data: FormData.fromMap({
          'action': AppConstants.getShipmentDetailsAction,
          'shipment_id': shipmentId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getBranches({int? userId}) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.getBranchesAction,
          if (userId != null) 'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getAllStatuses() async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.getAllStatusesAction,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateShipmentStatus({
    required int shipmentId,
    int? statusId,
    String? statusCode,
    int? locationId,
    required String notes,
    required int userId,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.updateShipmentStatusAction,
          'shipment_id': shipmentId,
          if (statusId != null) 'status_id': statusId,
          if (statusCode != null) 'status_code': statusCode,
          'location_id': locationId ?? 0,
          'notes': notes,
          'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> searchShipments(String term, {int? userId}) async {
    try {
      final response = await _dio.post(
        '?action=searchShipments',
        data: FormData.fromMap({
          'action': 'searchShipments',
          'term': term,
          if (userId != null) 'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getPersons() async {
    try {
      final response = await _dio.post(
        '?action=getPersons',
        data: FormData.fromMap({
          'action': 'getPersons',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> searchPersons(String term) async {
    try {
      final response = await _dio.post(
        '?action=searchPersons',
        data: FormData.fromMap({
          'action': 'searchPersons',
          'term': term,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getManifests({
    int page = 1,
    String? search,
    String? status,
    String? manifestType,
    int? departureWarehouseId,
    int? arrivalWarehouseId,
  }) async {
    try {
      final response = await _dio.post(
        '?action=getManifests',
        data: FormData.fromMap({
          'action': 'getManifests',
          'page': page,
          if (search != null) 'search': search,
          if (status != null) 'status': status,
          if (manifestType != null) 'manifest_type': manifestType,
          if (departureWarehouseId != null)
            'departure_warehouse_id': departureWarehouseId,
          if (arrivalWarehouseId != null)
            'arrival_warehouse_id': arrivalWarehouseId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getManifestStatuses() async {
    try {
      final response = await _dio.post(
        '?action=getManifestStatuses',
        data: FormData.fromMap({
          'action': 'getManifestStatuses',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateManifestStatusBulk({
    required int manifestId,
    int? manifestStatusId,
    int? shipmentStatusId,
    required String updateDate,
    required int userId,
    String? notes,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'updatemanifeststatusbulk',
          'manifest_id': manifestId,
          if (manifestStatusId != null) 'manifest_status_id': manifestStatusId,
          if (shipmentStatusId != null) 'shipment_status_id': shipmentStatusId,
          'update_date': updateDate,
          'user_id': userId,
          if (notes != null) 'notes': notes,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> searchManifests(String term) async {
    try {
      final response = await _dio.post(
        '?action=searchManifests',
        data: FormData.fromMap({
          'action': 'searchManifests',
          'term': term,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getManifestDetails(int manifestId) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getManifestDetails',
          'manifest_id': manifestId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateManifestStatus({
    required int manifestId,
    int? statusId,
    bool updateShipments = false,
    int? shipmentStatusId,
    String? updateDate,
    required int userId,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'updateManifestStatus',
          'manifest_id': manifestId,
          if (statusId != null) 'status_id': statusId,
          'update_shipments': updateShipments.toString(),
          if (shipmentStatusId != null) 'shipment_status_id': shipmentStatusId,
          if (updateDate != null) 'update_date': updateDate,
          'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getStickerData(int shipmentId) async {
    try {
      final dio = Dio();
      final response = await dio.get(
        '${AppConstants.stickerBaseUrl}?shipment_id=$shipmentId',
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> register({
    required String naw,
    String? nameEn,
    required String username,
    required String mobil,
    String country = 'Iraq',
    required String password,
    String? address,
    String? email,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.registerAction,
          'naw': naw,
          'name_en': nameEn ?? naw,
          'username': username,
          'mobil': mobil,
          'country': country,
          'password': password,
          'address': address ?? '',
          'email': email ?? '',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getPendingPersons() async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getPendingPersons',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getNotifications(
      {int? userId, String? userType, bool showRead = false}) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getNotifications',
          if (userId != null) 'user_id': userId,
          if (userType != null) 'user_type': userType,
          'show_read': showRead.toString(),
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> markNotificationRead(int userId, String notifKey) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'markNotificationRead',
          'user_id': userId,
          'notif_key': notifKey,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> activatePerson(int personId) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'activatePerson',
          'person_id': personId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> addPerson({
    required String naw,
    required String nameEn,
    required String logo,
    required String mobil,
    String country = 'Iraq',
    String? password,
    String? address,
    String? email,
    String? notes,
    String? pCode,
    int isActive = 1,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'addPerson',
          'naw': naw,
          'name_en': nameEn,
          'logo': logo,
          'mobil': mobil,
          'country': country,
          'password': password ?? '',
          'address': address ?? '',
          'email': email ?? '',
          'notes': notes ?? '',
          'p_code': pCode ?? '',
          'is_active': isActive,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updatePerson({
    required int id,
    required String naw,
    required String nameEn,
    required String logo,
    required String mobil,
    String country = 'Iraq',
    String? address,
    String? email,
    String? notes,
    String? pCode,
    int isActive = 1,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'updatePerson',
          'id': id,
          'naw': naw,
          'name_en': nameEn,
          'logo': logo,
          'mobil': mobil,
          'country': country,
          'address': address ?? '',
          'email': email ?? '',
          'notes': notes ?? '',
          'p_code': pCode ?? '',
          'is_active': isActive,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> deletePerson(int id) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'deletePerson',
          'id': id,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getPersonDetails(int id) async {
    try {
      final response = await _dio.get(
        '',
        queryParameters: {
          'action': 'getPersonDetails',
          'id': id,
        },
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getAddressDropdownData() async {
    try {
      final response = await _dio.get(
        AppConstants.addressApiUrl,
        queryParameters: {'action': 'getAddressesForDropdown'},
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getAddressDetails(int addressId) async {
    try {
      final response = await _dio.get(
        AppConstants.addressApiUrl,
        queryParameters: {'action': 'getAddress', 'id': addressId},
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getAddressDesignSettings(int addressId) async {
    try {
      final response = await _dio.get(
        AppConstants.addressApiUrl,
        queryParameters: {
          'action': 'getAddressDesignSettings',
          'address_id': addressId
        },
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getInitialShipmentFormData() async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getInitialShipmentFormData',
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> addShipment(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'addShipment',
          ...data,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getShipmentBoxes(int shipmentId) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'getShipmentBoxes',
          'shipment_id': shipmentId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateShipmentBoxes(
      int shipmentId, List<Map<String, dynamic>> boxes) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'updateShipmentBoxes',
          'shipment_id': shipmentId,
          'boxes': jsonEncode(boxes),
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> distributeBoxTotals({
    required int shipmentId,
    double? totalWeight,
    double? totalCbm,
    int? totalPieces,
    int? targetCount,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'distributeBoxTotals',
          'shipment_id': shipmentId,
          if (totalWeight != null) 'total_weight': totalWeight,
          if (totalCbm != null) 'total_cbm': totalCbm,
          if (totalPieces != null) 'total_pieces': totalPieces,
          if (targetCount != null) 'target_count': targetCount,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateShipment(
      int shipmentId, Map<String, dynamic> data) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'updateShipment',
          'shipment_id': shipmentId,
          ...data,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> reportOffload({
    required int shipmentId,
    required int arrivedBoxes,
    required double arrivedWeight,
    required double arrivedCbm,
    required int userId,
  }) async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': 'reportOffload',
          'shipment_id': shipmentId,
          'arrived_boxes': arrivedBoxes,
          'arrived_weight': arrivedWeight,
          'arrived_cbm': arrivedCbm,
          'user_id': userId,
        }),
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getCompanyInfo() async {
    try {
      final response = await _dio.post(
        '',
        data: FormData.fromMap({
          'action': AppConstants.getHomeDataAction,
        }),
      );
      if (response.data is Map &&
          response.data['success'] == true &&
          response.data['data'] != null) {
        final data = response.data['data'];
        if (data is Map) {
          if (data['company_info'] != null) {
            return Map<String, dynamic>.from(data['company_info']);
          }
          // Fallback: if data itself is the company info (some APIs do this)
          if (data.containsKey('Company_Name_en') ||
              data.containsKey('Company_Name_EN')) {
            return Map<String, dynamic>.from(data);
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching company info: $e');
    }
    return {};
  }

  Future<Response> getUsers() async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({'action': 'getUsers'}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getRoles() async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({'action': 'getRoles'}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> addStaffUser(Map<String, dynamic> data) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({'action': 'addStaffUser', ...data}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateStaffUser(Map<String, dynamic> data) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({'action': 'updateStaffUser', ...data}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> deleteStaffUser(int id) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({'action': 'deleteStaffUser', 'id': id}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getSlides() async {
    try {
      return await _dio.post('',
          queryParameters: {'action': 'getSlides'},
          data: FormData.fromMap({'action': 'getSlides'}));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> addSlide(Map<String, dynamic> data) async {
    try {
      final Map<String, dynamic> fields = Map.from(data);
      final List<MapEntry<String, MultipartFile>> files = [];

      if (fields.containsKey('image_bytes') && fields['image_bytes'] != null) {
        files.add(MapEntry(
          'image',
          MultipartFile.fromBytes(
            fields['image_bytes'] as Uint8List,
            filename: fields['image_name']?.toString() ?? 'upload.jpg',
          ),
        ));
        fields.remove('image_bytes');
        fields.remove('image_name');
      } else if (fields.containsKey('local_image_path')) {
        final path = fields['local_image_path'].toString();
        files.add(MapEntry(
          'image',
          await MultipartFile.fromFile(path, filename: path.split('/').last),
        ));
        fields.remove('local_image_path');
      }

      final formData = FormData.fromMap({
        'action': 'addSlide',
        ...fields,
      });
      formData.files.addAll(files);

      return await _dio.post('', queryParameters: {'action': 'addSlide'}, data: formData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateSlide(Map<String, dynamic> data) async {
    try {
      final Map<String, dynamic> fields = Map.from(data);
      final List<MapEntry<String, MultipartFile>> files = [];

      if (fields.containsKey('image_bytes') && fields['image_bytes'] != null) {
        files.add(MapEntry(
          'image',
          MultipartFile.fromBytes(
            fields['image_bytes'] as Uint8List,
            filename: fields['image_name']?.toString() ?? 'upload.jpg',
          ),
        ));
        fields.remove('image_bytes');
        fields.remove('image_name');
      } else if (fields.containsKey('local_image_path')) {
        final path = fields['local_image_path'].toString();
        files.add(MapEntry(
          'image',
          await MultipartFile.fromFile(path, filename: path.split('/').last),
        ));
        fields.remove('local_image_path');
      }

      final formData = FormData.fromMap({
        'action': 'updateSlide',
        ...fields,
      });
      formData.files.addAll(files);

      return await _dio.post('', queryParameters: {'action': 'updateSlide'}, data: formData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> deleteSlide(int id) async {
    try {
      return await _dio.post('',
          queryParameters: {'action': 'deleteSlide'},
          data: FormData.fromMap({'action': 'deleteSlide', 'id': id}));
    } catch (e) {
      rethrow;
    }
  }

  // ====== RECEIPT ACTIONS ======

  Future<Response> getEligibleShipmentsForReceipt(int shipmentId) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({
            'action': 'getEligibleShipmentsForReceipt',
            'shipment_id': shipmentId
          }));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> createReceipt({
    required int customerId,
    required int warehouseId,
    required String receivedByName,
    required String receivedByPhone,
    required String notes,
    required int userId,
    required List<int> shipmentIds,
    dynamic idImageBytes,
    String? idImageName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'action': 'createReceipt',
        'customer_persson_id': customerId,
        'receiving_warehouse_id': warehouseId,
        'received_by_name': receivedByName,
        'received_by_phone': receivedByPhone,
        'notes': notes,
        'user_id': userId,
        'shipment_ids': jsonEncode(shipmentIds),
      });

      if (idImageBytes != null) {
        formData.files.add(MapEntry(
          'receiver_id_image',
          MultipartFile.fromBytes(
            idImageBytes,
            filename: idImageName ?? 'id_card.jpg',
          ),
        ));
      }

      return await _dio.post('', data: formData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> updateReceiptImage({
    required int receiptId,
    required dynamic idImageBytes,
    String? idImageName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'action': 'updateReceiptImage',
        'receipt_id': receiptId,
      });

      if (idImageBytes != null) {
        formData.files.add(MapEntry(
          'receiver_id_image',
          MultipartFile.fromBytes(
            idImageBytes,
            filename: idImageName ?? 'id_card.jpg',
          ),
        ));
      }

      return await _dio.post('', data: formData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getReceipts({int? customerId}) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({
            'action': 'getReceipts',
            if (customerId != null) 'customer_id': customerId,
          }));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getReceiptDetails(int receiptId) async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({
            'action': 'getReceiptDetails',
            'receipt_id': receiptId,
          }));
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> sendBroadcastNotification({
    required String title,
    required String content,
    dynamic imageBytes,
    String? imageName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'action': 'sendBroadcastNotification',
        'title': title,
        'content': content,
      });

      if (imageBytes != null) {
        formData.files.add(MapEntry(
          'image',
          MultipartFile.fromBytes(
            imageBytes,
            filename: imageName ?? 'notification.jpg',
          ),
        ));
      }

      return await _dio.post('', data: formData);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getBroadcastNotifications() async {
    try {
      return await _dio.post('',
          data: FormData.fromMap({
            'action': 'getBroadcastNotifications',
          }));
    } catch (e) {
      rethrow;
    }
  }
}
