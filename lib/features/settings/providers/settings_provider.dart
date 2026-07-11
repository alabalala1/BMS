import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import 'package:sqflite/sqflite.dart';

class SettingsProvider with ChangeNotifier {
  final dbHelper = DatabaseHelper.instance;

  Map<String, String> _settings = {};
  Map<String, String> get settings => _settings;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  SettingsProvider() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();

    final db = await dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('settings');

    _settings = {};
    for (var map in maps) {
      _settings[map['key'] as String] = map['value'] as String;
    }

    _isLoading = false;
    notifyListeners();
  }

  String getSetting(String key, String defaultValue) {
    return _settings[key] ?? defaultValue;
  }

  Future<void> updateSetting(String key, String value) async {
    final db = await dbHelper.database;
    await db.insert(
      'settings',
      {
        'key': key,
        'value': value,
        'sync_status': 'pending_insert',
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    _settings[key] = value;
    notifyListeners();
  }

  Future<void> updateMultipleSettings(Map<String, String> newSettings) async {
    final db = await dbHelper.database;
    final batch = db.batch();

    for (var entry in newSettings.entries) {
      batch.insert(
        'settings',
        {
          'key': entry.key,
          'value': entry.value,
          'sync_status': 'pending_insert',
          'updated_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _settings[entry.key] = entry.value;
    }

    await batch.commit(noResult: true);
    notifyListeners();
  }
}
