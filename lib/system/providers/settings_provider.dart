import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const String _waEnabledKey = 'whatsapp_enabled';
  static const String _waSenderKey = 'whatsapp_sender_number';
  static const String _waMethodKey = 'whatsapp_method'; // 'app' or 'api'
  static const String _waInstanceKey = 'whatsapp_instance_id';
  static const String _waTokenKey = 'whatsapp_token';

  bool _isWhatsAppEnabled = true;
  String _whatsappSenderNumber = '+964 771 950 1156';
  String _whatsappMethod = 'app'; // Default to existing behavior
  String _whatsappInstanceId = '';
  String _whatsappToken = '';

  bool get isWhatsAppEnabled => _isWhatsAppEnabled;
  String get whatsappSenderNumber => _whatsappSenderNumber;
  String get whatsappMethod => _whatsappMethod;
  String get whatsappInstanceId => _whatsappInstanceId;
  String get whatsappToken => _whatsappToken;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isWhatsAppEnabled = prefs.getBool(_waEnabledKey) ?? true;
    _whatsappSenderNumber =
        prefs.getString(_waSenderKey) ?? '+964 771 950 1156';
    _whatsappMethod = prefs.getString(_waMethodKey) ?? 'app';
    _whatsappInstanceId = prefs.getString(_waInstanceKey) ?? '';
    _whatsappToken = prefs.getString(_waTokenKey) ?? '';
    notifyListeners();
  }

  Future<void> setWhatsAppEnabled(bool enabled) async {
    _isWhatsAppEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_waEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setWhatsAppSenderNumber(String number) async {
    _whatsappSenderNumber = number;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_waSenderKey, number);
    notifyListeners();
  }

  Future<void> setWhatsAppMethod(String method) async {
    _whatsappMethod = method;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_waMethodKey, method);
    notifyListeners();
  }

  Future<void> setWhatsAppApiCredentials(
      String instanceId, String token) async {
    _whatsappInstanceId = instanceId;
    _whatsappToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_waInstanceKey, instanceId);
    await prefs.setString(_waTokenKey, token);
    notifyListeners();
  }
}
