import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/quotation_model.dart';
import 'package:uuid/uuid.dart';

class QuotationsProvider with ChangeNotifier {
  List<QuotationModel> _quotations = [];
  bool _isLoading = false;

  List<QuotationModel> get quotations => _quotations;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<String> _primaryCurrency() async {
    final db = await _dbHelper.database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: ['currency']);
    return rows.isEmpty ? 'USD' : rows.first['value'] as String;
  }

  Future<void> fetchQuotations() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.rawQuery('''
        SELECT q.*, 
               MAX(0, COALESCE((SELECT SUM(MAX(0, qi.qty * qi.unit_price - qi.item_discount)) FROM quote_items qi WHERE qi.quote_id = q.id), 0) - q.discount) as calculated_total
        FROM quotes q
        ORDER BY q.created_at DESC
      ''');

      _quotations = List.generate(maps.length, (i) {
        return QuotationModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching quotations: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addQuotation(String projectId, double totalAmount, double discount, String status, String? notes, List<QuotationItemModel> items, {String currency = '', String? quoteDate}) async {
    if (currency.isEmpty) currency = await _primaryCurrency();
    quoteDate ??= DateTime.now().toIso8601String();
    final quotation = QuotationModel(
      id: _uuid.v4(),
      projectId: projectId, currency: currency, quoteDate: quoteDate,
      discount: discount,
      status: status,
      notes: notes,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
      calculatedTotal: totalAmount,
    );

    try {
      final db = await _dbHelper.database;
      
      // Use transaction for adding quotation and its items
      await db.transaction((txn) async {
        await txn.insert('quotes', quotation.toMap());
        
        for (var item in items) {
          final itemModel = QuotationItemModel(
            id: _uuid.v4(),
            quoteId: quotation.id,
            catalogItemId: item.catalogItemId,
            customName: item.customName ?? item.itemName,
            qty: item.qty, unit: item.unit, itemDiscount: item.itemDiscount,
            unitCost: item.unitCost,
            markupPercent: item.markupPercent,
            unitPrice: item.unitPrice,
            notes: item.notes,
            updatedAt: DateTime.now().toIso8601String(),
          );
          await txn.insert('quote_items', itemModel.toMap());
        }
      });
      
      _quotations.insert(0, quotation);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding quotation: $e');
      rethrow;
    }
  }

  Future<void> updateQuotation(String quotationId, String projectId, double totalAmount, double discount, String status, String? notes, List<QuotationItemModel> items, {String currency = '', String? quoteDate}) async {
    final metadataDb = await _dbHelper.database;
    final metadataRows = await metadataDb.query('quotes', where: 'id = ?', whereArgs: [quotationId]);
    if (metadataRows.isNotEmpty) {
      if (currency.isEmpty) currency = metadataRows.first['currency'] as String? ?? '';
      quoteDate ??= metadataRows.first['quote_date'] as String?;
    }
    if (currency.isEmpty) currency = await _primaryCurrency();
    try {
      final db = await _dbHelper.database;
      
      final updatedAt = DateTime.now().toIso8601String();
      
      await db.transaction((txn) async {
        await txn.update(
          'quotes',
          {
            'project_id': projectId, 'currency': currency, 'quote_date': quoteDate,
            'discount': discount,
            'status': status,
            'notes': notes,
            'sync_status': 'pending_update',
            'updated_at': updatedAt,
          },
          where: 'id = ?',
          whereArgs: [quotationId],
        );
        
        // Delete old items
        await txn.delete('quote_items', where: 'quote_id = ?', whereArgs: [quotationId]);
        
        // Insert new items
        for (var item in items) {
          final itemModel = QuotationItemModel(
            id: _uuid.v4(),
            quoteId: quotationId,
            catalogItemId: item.catalogItemId,
            customName: item.customName ?? item.itemName,
            qty: item.qty, unit: item.unit, itemDiscount: item.itemDiscount,
            unitCost: item.unitCost,
            markupPercent: item.markupPercent,
            unitPrice: item.unitPrice,
            notes: item.notes,
            updatedAt: updatedAt,
          );
          await txn.insert('quote_items', itemModel.toMap());
        }
      });
      
      final index = _quotations.indexWhere((q) => q.id == quotationId);
      if (index != -1) {
        final old = _quotations[index];
        _quotations[index] = QuotationModel(
          id: old.id,
          projectId: projectId, currency: currency, quoteDate: quoteDate,
          discount: discount,
          status: status,
          notes: notes,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          updatedAt: updatedAt,
          calculatedTotal: totalAmount,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating quotation: $e');
      rethrow;
    }
  }

  Future<void> updateQuotationStatus(String quotationId, String newStatus) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'quotes',
        {'status': newStatus, 'sync_status': 'pending_update', 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [quotationId],
      );
      
      final index = _quotations.indexWhere((q) => q.id == quotationId);
      if (index != -1) {
        final old = _quotations[index];
        _quotations[index] = QuotationModel(
          id: old.id,
          projectId: old.projectId, currency: old.currency, quoteDate: old.quoteDate,
          discount: old.discount,
          status: newStatus,
          notes: old.notes,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          updatedAt: DateTime.now().toIso8601String(),
          calculatedTotal: old.calculatedTotal,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating quotation status: $e');
      rethrow;
    }
  }

  Future<void> deleteQuotation(String quotationId) async {
    try {
      final db = await _dbHelper.database;
      await db.transaction((txn) async {
        await txn.delete('quote_items', where: 'quote_id = ?', whereArgs: [quotationId]);
        await txn.delete('quotes', where: 'id = ?', whereArgs: [quotationId]);
      });
      _quotations.removeWhere((q) => q.id == quotationId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting quotation: $e');
      rethrow;
    }
  }

  Future<List<QuotationItemModel>> getQuotationItems(String quotationId) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query('quote_items', where: 'quote_id = ?', whereArgs: [quotationId]);
      return List.generate(maps.length, (i) => QuotationItemModel.fromMap(maps[i]));
    } catch (e) {
      debugPrint('Error fetching quotation items: $e');
      return [];
    }
  }
}



