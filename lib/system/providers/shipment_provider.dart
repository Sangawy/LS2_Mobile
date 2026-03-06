import 'package:flutter/material.dart';
import '../models/shipment.dart';
import '../services/api_service.dart';

class ShipmentProvider extends ChangeNotifier {
  final ApiService apiService = ApiService();
  final ApiService _apiService = ApiService();

  List<ShipmentModel> _newShipments = [];
  List<ShipmentModel> _dispatchedShipments = [];
  List<ShipmentModel> _arrivedShipments = [];
  List<ShipmentModel> _allStaffShipments = [];

  bool _isLoading = false;
  String? _error;
  String _staffSearchQuery = '';

  // Cache for form metadata
  Map<String, dynamic>? _cachedFormMetadata;

  List<ShipmentModel> get newShipments => _newShipments;
  List<ShipmentModel> get dispatchedShipments => _dispatchedShipments;
  List<ShipmentModel> get arrivedShipments => _arrivedShipments;
  List<ShipmentModel> get allStaffShipments => _allStaffShipments;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get staffSearchQuery => _staffSearchQuery;

  void setStaffSearchQuery(String query) {
    _staffSearchQuery = query;
    notifyListeners();
  }

  Future<void> fetchShipments(int customerId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getShipments(customerId);
      if (response.data['success'] == true) {
        final data = response.data['data'];

        _newShipments = (data['new'] as List)
            .map((e) => ShipmentModel.fromJson(e))
            .toList();

        _dispatchedShipments = (data['dispatched'] as List)
            .map((e) => ShipmentModel.fromJson(e))
            .toList();

        _arrivedShipments = (data['delivered'] as List)
            .map((e) => ShipmentModel.fromJson(e))
            .toList();
      } else {
        _error = response.data['message'];
      }
    } catch (e) {
      _error = 'Failed to fetch shipments.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchUserShipments(int userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getUserShipments(userId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        _allStaffShipments = (data['shipments'] as List)
            .map((e) => ShipmentModel.fromJson(e))
            .toList();
      } else {
        _error = response.data['message'];
      }
    } catch (e) {
      _error = 'Failed to fetch staff shipments.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> fetchShipmentDetails(int shipmentId) async {
    _isLoading = true;
    _error = null;
    try {
      final response = await _apiService.getShipmentDetails(shipmentId);
      if (response.data['success'] == true) {
        _isLoading = false;
        return response.data['data'];
      } else {
        _error = response.data['message'] ?? 'Failed to retrieve details.';
      }
    } catch (e) {
      _error = 'Error fetching details: $e';
    }
    _isLoading = false;
    return null;
  }

  Future<List<Map<String, dynamic>>> getAllStatuses() async {
    try {
      final response = await _apiService.getAllStatuses();
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data.containsKey('statuses')) {
          return List<Map<String, dynamic>>.from(data['statuses']);
        }
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        }
        return [];
      }
    } catch (e) {
      debugPrint('Error fetching statuses: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getBranches({int? userId}) async {
    try {
      final response = await _apiService.getBranches(userId: userId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data.containsKey('warehouses')) {
          return List<Map<String, dynamic>>.from(data['warehouses']);
        }
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        }
      }
    } catch (e) {
      debugPrint('Error fetching branches: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getManifestStatuses() async {
    try {
      final response = await _apiService.getManifestStatuses();
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data.containsKey('statuses')) {
          return List<Map<String, dynamic>>.from(data['statuses']);
        }
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        }
      }
    } catch (e) {
      debugPrint('Error fetching manifest statuses: $e');
    }
    return [];
  }

  Future<bool> updateManifestStatusBulk({
    required int manifestId,
    int? manifestStatusId,
    int? shipmentStatusId,
    required String updateDate,
    required int userId,
    String? notes,
  }) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final response = await _apiService.updateManifestStatusBulk(
        manifestId: manifestId,
        manifestStatusId: manifestStatusId,
        shipmentStatusId: shipmentStatusId,
        updateDate: updateDate,
        userId: userId,
        notes: notes,
      );

      if (response.data['success'] == true) {
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = response.data['message'] ?? 'Failed to update manifest status.';
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<List<ShipmentModel>> searchShipments(String term,
      {int? userId}) async {
    try {
      final response = await _apiService.searchShipments(term, userId: userId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is List) {
          return data.map((e) => ShipmentModel.fromJson(e)).toList();
        }
        if (data is Map && data.containsKey('shipments')) {
          final List ships = data['shipments'];
          return ships.map((e) => ShipmentModel.fromJson(e)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error searching: $e');
    }
    return [];
  }

  Future<bool> updateShipmentStatus(
      int shipmentId, String statusCode, String notes,
      {int userId = 0}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.updateShipmentStatus(
        shipmentId: shipmentId,
        statusCode: statusCode,
        notes: notes,
        userId: userId,
      );
      if (response.data['success'] == true) {
        if (userId > 0) {
          await fetchUserShipments(userId);
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = response.data['message'];
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateStatus({
    required int shipmentId,
    int? statusId,
    String? statusCode,
    int? locationId,
    required String notes,
    required int userId,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.updateShipmentStatus(
        shipmentId: shipmentId,
        statusId: statusId,
        statusCode: statusCode,
        locationId: locationId,
        notes: notes,
        userId: userId,
      );

      _isLoading = false;
      if (response.data['success'] == true) {
        // Refresh shipments after update
        await fetchUserShipments(userId);
        return true;
      } else {
        _error = response.data['message'] ?? 'Failed to update status.';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error updating status: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchStickerData(int shipmentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getStickerData(shipmentId);
      _isLoading = false;
      if (response.data['success'] == true) {
        notifyListeners();
        return response.data['data'];
      } else {
        _error = response.data['error'] ?? 'Failed to retrieve sticker data.';
        notifyListeners();
      }
    } catch (e) {
      _error = 'Error fetching sticker data: $e';
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  Future<Map<String, dynamic>?> getInitialShipmentFormData(
      {bool forceRefresh = false}) async {
    if (_cachedFormMetadata != null && !forceRefresh) {
      return _cachedFormMetadata;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _apiService.getInitialShipmentFormData();
      _isLoading = false;
      if (response.data != null && response.data['success'] == true) {
        _cachedFormMetadata = Map<String, dynamic>.from(response.data['data']);
        notifyListeners();
        return _cachedFormMetadata;
      }
      _error = response.data?['message'] ?? 'Failed to retrieve form data.';
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching form data: $e');
      _error = 'Error fetching form data: $e';
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getPersons() async {
    try {
      final response = await _apiService.getPersons();
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data.containsKey('persons')) {
          return List<Map<String, dynamic>>.from(data['persons']);
        }
        if (data is List) {
          return List<Map<String, dynamic>>.from(data);
        }
        return [];
      }
    } catch (e) {
      debugPrint('Error fetching persons: $e');
    }
    return [];
  }

  Future<bool> addShipment(Map<String, dynamic> data, {int? userId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.addShipment(data);
      if (response.data['success'] == true) {
        if (userId != null) {
          await fetchUserShipments(userId);
        } else {
          _isLoading = false;
          notifyListeners();
        }
        return true;
      } else {
        _error = response.data['message'] ?? 'Failed to add shipment.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error adding shipment: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getCommodityTypes() async {
    try {
      final response = await _apiService.getInitialShipmentFormData();
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is Map && data['commodityTypes'] is List) {
          return List<Map<String, dynamic>>.from(data['commodityTypes']);
        }
      }
    } catch (e) {
      debugPrint('Error fetching commodity types: $e');
    }
    return [];
  }

  Future<bool> updateShipment(int shipmentId, Map<String, dynamic> data,
      {int? userId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.updateShipment(shipmentId, data);
      if (response.data['success'] == true) {
        if (userId != null) {
          await fetchUserShipments(userId);
        } else {
          _isLoading = false;
          notifyListeners();
        }
        return true;
      } else {
        _error = response.data['message'] ?? 'Failed to update shipment.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error updating shipment: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchShipmentBoxes(int shipmentId) async {
    try {
      final response = await _apiService.getShipmentBoxes(shipmentId);
      if (response.data['success'] == true) {
        final data = response.data['data'];
        if (data is List) return List<Map<String, dynamic>>.from(data);
        if (data is Map && data.containsKey('boxes')) {
          return List<Map<String, dynamic>>.from(data['boxes']);
        }
      }
    } catch (e) {
      debugPrint('Error fetching boxes: $e');
    }
    return [];
  }

  Future<bool> updateShipmentBoxes(
      int shipmentId, List<Map<String, dynamic>> boxes,
      {int? userId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _apiService.updateShipmentBoxes(shipmentId, boxes);
      if (response.data['success'] == true) {
        if (userId != null) {
          await fetchUserShipments(userId);
        } else {
          _isLoading = false;
          notifyListeners();
        }
        return true;
      }
      _error = response.data['message'] ?? 'Failed to update boxes.';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> distributeBoxTotals({
    required int shipmentId,
    double? totalWeight,
    double? totalCbm,
    int? totalPieces,
    int? targetCount,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _apiService.distributeBoxTotals(
        shipmentId: shipmentId,
        totalWeight: totalWeight,
        totalCbm: totalCbm,
        totalPieces: totalPieces,
        targetCount: targetCount,
      );
      _isLoading = false;
      if (response.data['success'] == true) {
        notifyListeners();
        return true;
      }
      _error = response.data['message'];
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
