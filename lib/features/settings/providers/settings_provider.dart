import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import 'package:sqflite/sqflite.dart';

class SettingsProvider with ChangeNotifier {
  final dbHelper = DatabaseHelper.instance;
  Map<String, String> _settings = {};
  Map<String, String> get settings => _settings;
  bool _isLoading = true;
  bool get isLoading => _isLoading;
  SettingsProvider() { loadSettings(); }

  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();
    final db = await dbHelper.database;
    final maps = await db.query('settings');
    _settings = {for (final row in maps) row['key'] as String: row['value'] as String};
    _isLoading = false;
    notifyListeners();
  }

  static const defaultBrandHex = '0D9488';
  static String normalizeBrandHex(String value) {
    final hex = value.trim().replaceFirst('#', '').toUpperCase();
    return RegExp(r'^[0-9A-F]{6}$').hasMatch(hex) ? hex : defaultBrandHex;
  }
  Color get brandColor => Color(0xFF000000 | int.parse(normalizeBrandHex(getSetting('brand_color', defaultBrandHex)), radix: 16));
  String getSetting(String key, String defaultValue) => _settings[key] ?? defaultValue;

  Future<void> updateSetting(String key, String value) async => updateMultipleSettings({key: value});

  Future<void> updateMultipleSettings(Map<String, String> newSettings) async {
    final db = await dbHelper.database;
    final batch = db.batch();
    for (final entry in newSettings.entries) {
      batch.insert('settings', {
        'key': entry.key, 'value': entry.value, 'sync_status': 'pending_insert',
        'updated_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    _settings.addAll(newSettings);
    notifyListeners();
  }
}
