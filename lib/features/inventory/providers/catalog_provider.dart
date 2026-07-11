import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/database_helper.dart';

class CatalogItemModel {
  final String id;
  final String category;
  final String name;
  final String unit;
  final String? description;
  final double currentPrice;
  final String syncStatus;
  final String? updatedAt;

  CatalogItemModel({
    required this.id,
    required this.category,
    required this.name,
    required this.unit,
    this.description,
    this.currentPrice = 0.0,
    this.syncStatus = 'pending_insert',
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'name': name,
      'unit': unit,
      'description': description,
      'current_price': currentPrice,
      'sync_status': syncStatus,
      'updated_at': updatedAt,
    };
  }

  factory CatalogItemModel.fromMap(Map<String, dynamic> map) {
    return CatalogItemModel(
      id: map['id'],
      category: map['category'],
      name: map['name'],
      unit: map['unit'],
      description: map['description'],
      currentPrice: map['current_price'] is int ? (map['current_price'] as int).toDouble() : (map['current_price'] ?? 0.0),
      syncStatus: map['sync_status'] ?? 'synced',
      updatedAt: map['updated_at'],
    );
  }
}

class CatalogProvider with ChangeNotifier {
  List<CatalogItemModel> _items = [];
  bool _isLoading = false;

  List<CatalogItemModel> get items => _items;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchItems() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query('catalog_items', orderBy: 'updated_at DESC');

      _items = List.generate(maps.length, (i) {
        return CatalogItemModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching catalog items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> addItem(String category, String name, String unit, String? description, double price) async {
    final item = CatalogItemModel(
      id: _uuid.v4(),
      category: category,
      name: name,
      unit: unit,
      description: description,
      currentPrice: price,
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('catalog_items', item.toMap());
      _items.insert(0, item);
      notifyListeners();
      return item.id;
    } catch (e) {
      debugPrint('Error adding catalog item: $e');
      rethrow;
    }
  }

  Future<void> updateItem(String id, String category, String name, String unit, String? description, double price) async {
    try {
      final db = await _dbHelper.database;
      final updatedAt = DateTime.now().toIso8601String();
      
      await db.update(
        'catalog_items',
        {
          'category': category,
          'name': name,
          'unit': unit,
          'description': description,
          'current_price': price,
          'sync_status': 'pending_update',
          'updated_at': updatedAt,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      final index = _items.indexWhere((i) => i.id == id);
      if (index != -1) {
        _items[index] = CatalogItemModel(
          id: id,
          category: category,
          name: name,
          unit: unit,
          description: description,
          currentPrice: price,
          syncStatus: 'pending_update',
          updatedAt: updatedAt,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating catalog item: $e');
      rethrow;
    }
  }

  Future<void> deleteItem(String id) async {
    try {
      final db = await _dbHelper.database;
      await db.delete('catalog_items', where: 'id = ?', whereArgs: [id]);
      _items.removeWhere((i) => i.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting catalog item: $e');
      rethrow;
    }
  }
}
