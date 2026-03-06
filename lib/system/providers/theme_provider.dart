import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  final ThemeMode _themeMode = ThemeMode.light;
  int _currentThemeIndex = 0; // 0 for Original/Medical, 1 for Wallet Style

  ThemeMode get themeMode => _themeMode;
  int get currentThemeIndex => _currentThemeIndex;

  void setTheme(int index) {
    _currentThemeIndex = index;
    notifyListeners();
  }
}
