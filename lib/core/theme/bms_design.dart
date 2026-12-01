import 'package:flutter/material.dart';

abstract final class BmsDesign {
  static const primary = Color(0xFF0D9488);
  static const primaryContainer = Color(0xFFF0FDFA);
  static const lightBorder = Color(0xFFE2E8F0);
  static const darkBorder = Color(0xFF1E293B);

  static ThemeData theme(bool dark) {
    final base = dark ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
      textTheme: base.textTheme.apply(fontFamily: 'Cairo'),
      appBarTheme: AppBarTheme(backgroundColor: dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC), elevation: 0, titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w800, color: dark ? Colors.white : const Color(0xFF0F172A))),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white, minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      cardTheme: CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: dark ? darkBorder : lightBorder))),
      inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), contentPadding: const EdgeInsets.all(14)),
      bottomSheetTheme: const BottomSheetThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32)))),
      colorScheme: base.colorScheme.copyWith(
        primary: primary, primaryContainer: primaryContainer,
        surface: dark ? const Color(0xFF131C31) : Colors.white),
    );
  }
}

