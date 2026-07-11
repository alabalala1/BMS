import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/project_item_model.dart';
import 'package:uuid/uuid.dart';

class ProjectPurchasesProvider with ChangeNotifier {
  List<ProjectItemModel> _purchases = [];
  bool _isLoading = false;

  List<ProjectItemModel> get purchases => _purchases;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchProjectPurchases(String projectId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_items',
        where: 'project_id = ?',
        whereArgs: [projectId],
        orderBy: 'updated_at DESC',
      );

      _purchases = List.generate(maps.length, (i) {
        return ProjectItemModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching project purchases: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllPurchases() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_items',
        orderBy: 'updated_at DESC',
      );

      _purchases = List.generate(maps.length, (i) {
        return ProjectItemModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching all project purchases: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addManualPurchase({
    required String projectId,
    required String customName,
    required double qty,
    required double unitCost,
    String? invoiceNumber,
    String? purchaseDate,
  }) async {
    final item = ProjectItemModel(
      id: _uuid.v4(),
      projectId: projectId,
      customName: customName,
      qty: qty,
      unitCost: unitCost,
      totalCost: qty * unitCost,
      invoiceNumber: invoiceNumber,
      purchaseDate: purchaseDate ?? DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('project_items', item.toMap());
      _purchases.insert(0, item);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding manual purchase: $e');
      rethrow;
    }
  }

  Future<void> importFromQuote(String projectId, String quoteId) async {
    try {
      final db = await _dbHelper.database;
      
      // Fetch quote items
      final quoteItems = await db.query(
        'quote_items',
        where: 'quote_id = ?',
        whereArgs: [quoteId],
      );

      if (quoteItems.isEmpty) return;

      List<ProjectItemModel> importedItems = [];
      
      await db.transaction((txn) async {
        for (var qItem in quoteItems) {
          final qty = (qItem['qty'] is int ? (qItem['qty'] as int).toDouble() : qItem['qty'] as double?) ?? 1.0;
          final unitCost = (qItem['unit_cost'] is int ? (qItem['unit_cost'] as int).toDouble() : qItem['unit_cost'] as double?) ?? 0.0;
          
          final item = ProjectItemModel(
            id: _uuid.v4(),
            projectId: projectId,
            catalogItemId: qItem['catalog_item_id'] as String?,
            customName: qItem['custom_name'] as String?,
            qty: qty,
            unitCost: unitCost,
            totalCost: qty * unitCost,
            purchaseDate: DateTime.now().toIso8601String(),
            updatedAt: DateTime.now().toIso8601String(),
          );
          
          await txn.insert('project_items', item.toMap());
          importedItems.add(item);
        }
      });
      
      _purchases.insertAll(0, importedItems);
      notifyListeners();
    } catch (e) {
      debugPrint('Error importing purchases from quote: $e');
      rethrow;
    }
  }
}
