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
      colorScheme: base.colorScheme.copyWith(
        primary: primary, primaryContainer: primaryContainer,
        surface: dark ? const Color(0xFF131C31) : Colors.white),
    );
  }
}
