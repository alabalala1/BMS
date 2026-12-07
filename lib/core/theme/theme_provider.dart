import 'package:flutter/material.dart';
import 'bms_design.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppTheme { defaultTheme, youthTheme, feminineTheme }
enum DesignStyle { material, neumorphism, cupertino }

class ThemeProvider with ChangeNotifier {
  AppTheme _currentTheme = AppTheme.defaultTheme;
  DesignStyle _currentStyle = DesignStyle.material;
  bool _isDarkMode = false;
  
  AppTheme get currentTheme => _currentTheme;
  DesignStyle get currentStyle => _currentStyle;
  bool get isDarkMode => _isDarkMode;

  ThemeProvider() {
    _loadThemePreferences();
  }

  Future<void> _loadThemePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    int themeIndex = prefs.getInt('appTheme') ?? 0;
    int styleIndex = prefs.getInt('designStyle') ?? 0;
    _currentTheme = AppTheme.values[themeIndex.clamp(0, AppTheme.values.length - 1)];
    _currentStyle = DesignStyle.values[styleIndex.clamp(0, DesignStyle.values.length - 1)];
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

  Future<void> setDesignStyle(DesignStyle style) async {
    _currentStyle = style;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('designStyle', style.index);
    notifyListeners();
  }

  ThemeData getTheme({Color? primaryColor}) {
    final legacy = switch (_currentTheme) {
      AppTheme.youthTheme => const Color(0xFFFF5722),
      AppTheme.feminineTheme => const Color(0xFFE91E63),
      _ => BmsDesign.primary,
    };
    return _applyDesignStyle(BmsDesign.theme(_isDarkMode, brand: primaryColor ?? legacy));
  }

  ThemeData _applyDesignStyle(ThemeData base) {
    switch (_currentStyle) {
      case DesignStyle.material:
        return base;
      case DesignStyle.cupertino:
        return base.copyWith(
          platform: TargetPlatform.iOS,
          appBarTheme: base.appBarTheme.copyWith(
            centerTitle: true,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          cardTheme: base.cardTheme.copyWith(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: base.colorScheme.outline.withValues(alpha: 0.2)),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        );
      case DesignStyle.neumorphism:
        final bgColor = _isDarkMode ? const Color(0xFF292D32) : const Color(0xFFE0E0E0);
        return base.copyWith(
          scaffoldBackgroundColor: bgColor,
          appBarTheme: base.appBarTheme.copyWith(
            backgroundColor: bgColor,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          cardTheme: base.cardTheme.copyWith(
            color: bgColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: bgColor,
              foregroundColor: base.colorScheme.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: bgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
          ),
        );
    }
  }

}
