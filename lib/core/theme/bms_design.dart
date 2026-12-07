import 'package:flutter/material.dart';

abstract final class BmsDesign {
  static const primary = Color(0xFF0D9488);
  static const primaryContainer = Color(0xFFF0FDFA);
  static const lightBorder = Color(0xFFE2E8F0);
  static const darkBorder = Color(0xFF1E293B);

  static Color primaryOf(BuildContext context) => Theme.of(context).colorScheme.primary;
  static Color tintOf(BuildContext context) => Theme.of(context).colorScheme.primaryContainer;
  static Color deepOf(BuildContext context) => Color.lerp(primaryOf(context), Colors.black, .22)!;

  static ThemeData theme(bool dark, {Color brand = primary}) {
    final tint = Color.lerp(brand, dark ? const Color(0xFF131C31) : Colors.white, dark ? .82 : .94)!;
    final base = dark ? ThemeData.dark() : ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
      textTheme: base.textTheme.apply(fontFamily: 'Cairo'),
      appBarTheme: AppBarTheme(backgroundColor: dark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC), elevation: 0, titleTextStyle: TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w800, color: dark ? Colors.white : const Color(0xFF0F172A))),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: brand, foregroundColor: Colors.white, minimumSize: const Size(48, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: brand, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      cardTheme: CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: dark ? darkBorder : lightBorder))),
      inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), contentPadding: const EdgeInsets.all(14)),
      bottomSheetTheme: const BottomSheetThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32)))),
      colorScheme: base.colorScheme.copyWith(
        primary: brand, onPrimary: Colors.white, primaryContainer: tint, onPrimaryContainer: dark ? Colors.white : const Color(0xFF0F172A),
        surface: dark ? const Color(0xFF131C31) : Colors.white),
    );
  }
}

