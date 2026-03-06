import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  Future<void> init() async {
    _user = await StorageService.getUser();
    notifyListeners();
  }

  Future<bool> login(String username, String password,
      {String userType = 'customer'}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response =
          await _apiService.login(username, password, userType: userType);
      if (response.data['success'] == true) {
        _user = UserModel.fromJson(response.data['data']['user']);
        await StorageService.saveUser(_user!);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = response.data['message'];
      }
    } catch (e) {
      _error = 'Connection error. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await StorageService.removeUser();
    _user = null;
    notifyListeners();
  }
}
