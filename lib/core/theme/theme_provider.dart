import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppTheme { defaultTheme, youthTheme, feminineTheme }

class ThemeProvider with ChangeNotifier {
  AppTheme _currentTheme = AppTheme.defaultTheme;
  bool _isDarkMode = false;
  
  AppTheme get currentTheme => _currentTheme;
  bool get isDarkMode => _isDarkMode;

  ThemeProvider() {
    _loadThemePreferences();
  }

  Future<void> _loadThemePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    int themeIndex = prefs.getInt('appTheme') ?? 0;
    _currentTheme = AppTheme.values[themeIndex];
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    notifyListeners();
  }

  Future<void> setAppTheme(AppTheme theme) async {
    _currentTheme = theme;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('appTheme', theme.index);
    notifyListeners();
  }

  ThemeData getTheme() {
    switch (_currentTheme) {
      case AppTheme.youthTheme:
        return _buildYouthTheme();
      case AppTheme.feminineTheme:
        return _buildFeminineTheme();
      case AppTheme.defaultTheme:
        return _buildDefaultTheme();
    }
  }

  ThemeData _buildDefaultTheme() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1976D2), // Professional Blue
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      ),
      useMaterial3: true,
      fontFamily: 'Tajawal',
      appBarTheme: AppBarTheme(
        backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.blue[50],
        foregroundColor: _isDarkMode ? Colors.white : Colors.black87,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        elevation: 0,
      ),
    );
  }

  ThemeData _buildYouthTheme() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFF5722), // Vibrant Orange/Deep Orange
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      ),
      useMaterial3: true,
      fontFamily: 'Tajawal',
      appBarTheme: AppBarTheme(
        backgroundColor: _isDarkMode ? Colors.black : Colors.orange[50],
        foregroundColor: _isDarkMode ? Colors.white : Colors.black87,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
        elevation: 2,
      ),
    );
  }

  ThemeData _buildFeminineTheme() {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFE91E63), // Soft Pink
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
      ),
      useMaterial3: true,
      fontFamily: 'Tajawal',
      appBarTheme: AppBarTheme(
        backgroundColor: _isDarkMode ? Colors.pink[900] : Colors.pink[50],
        foregroundColor: _isDarkMode ? Colors.white : Colors.black87,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
        elevation: 1,
      ),
    );
  }
}
