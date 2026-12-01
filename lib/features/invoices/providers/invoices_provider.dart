import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';
import 'package:uuid/uuid.dart';

class InvoicesProvider with ChangeNotifier {
  List<InvoiceModel> _invoices = [];
  bool _isLoading = false;

  List<InvoiceModel> get invoices => _invoices;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchInvoices() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query('invoices', orderBy: 'created_at DESC');

      _invoices = [];
      for (var map in maps) {
        final invoice = InvoiceModel.fromMap(map);
        
        // Fetch payments for this invoice to calculate paidAmount
        final paymentsResult = await db.query('payments', where: 'invoice_id = ?', whereArgs: [invoice.id]);
        double paidAmt = 0.0;
        for (var p in paymentsResult) {
          paidAmt += (p['amount'] as num).toDouble();
        }
        invoice.paidAmount = paidAmt;
        
        _invoices.add(invoice);
      }
    } catch (e) {
      debugPrint('Error fetching invoices: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addInvoice(String projectId, double totalAmount, String dueDate, List<InvoiceItemModel> items, {String? quoteId, String currency = '', double discount = 0}) async {
    if (currency.isEmpty) {
      final metadataDb = await _dbHelper.database;
      final settings = await metadataDb.query('settings', where: 'key = ?', whereArgs: ['currency']);
      currency = settings.isEmpty ? 'USD' : settings.first['value'] as String;
    }
    final invoice = InvoiceModel(
      id: _uuid.v4(),
      projectId: projectId, currency: currency, discount: discount,
      totalAmount: totalAmount,
      status: 'unpaid',
      dueDate: dueDate,
      quoteId: quoteId,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      
      await db.transaction((txn) async {
        await txn.insert('invoices', invoice.toMap());
        
        for (var item in items) {
          final itemModel = InvoiceItemModel(
            id: _uuid.v4(),
            invoiceId: invoice.id,
            customName: item.itemName,
            qty: item.qty,
            unitCost: item.unitCost,
            unitPrice: item.unitPrice,
            updatedAt: DateTime.now().toIso8601String(),
          );
          await txn.insert('invoice_items', itemModel.toMap());
        }
      });
      
      _invoices.insert(0, invoice);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding invoice: $e');
      rethrow;
    }
  }

  Future<void> addPayment(String invoiceId, double amount, String paymentMethod, String? transactionId, String? notes, {double? treasuryAmount}) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('يجب أن يكون مبلغ الدفعة أكبر من صفر');
    }
    final payment = PaymentModel(
      id: _uuid.v4(),
      invoiceId: invoiceId,
      amount: amount,
      paymentMethod: paymentMethod,
      transactionId: transactionId,
      notes: notes,
      paymentDate: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      
      await db.transaction((txn) async {
        final invoiceRows = await txn.query(
          'invoices', where: 'id = ?', whereArgs: [invoiceId],
        );
        if (invoiceRows.isEmpty) throw StateError('الفاتورة غير موجودة');
        final settings = await txn.query('settings');
        String primaryCurrency = 'USD';
        for (final row in settings) { if (row['key'] == 'currency') primaryCurrency = row['value'] as String; }
        final currency = invoiceRows.first['currency'] as String? ?? '';
        final foreign = currency.isNotEmpty && currency != primaryCurrency;
        if (foreign && (treasuryAmount == null || !treasuryAmount.isFinite || treasuryAmount <= 0)) {
          throw ArgumentError('أدخل القيمة المقابلة للدفعة بعملة الخزينة $primaryCurrency');
        }
        final cashAmount = foreign ? treasuryAmount! : amount;
        final invoiceTotal = (invoiceRows.first['total_amount'] as num).toDouble();

        final paymentsResult = await txn.query(
          'payments', where: 'invoice_id = ?', whereArgs: [invoiceId],
        );
        final totalPaid = paymentsResult.fold<double>(
          0,
          (sum, row) => sum + (row['amount'] as num).toDouble(),
        );
        final remaining = invoiceTotal - totalPaid;
        if (remaining <= 0.005) throw StateError('الفاتورة مسددة بالكامل');
        if (amount - remaining > 0.005) {
          throw StateError('مبلغ الدفعة يتجاوز المتبقي (${remaining.toStringAsFixed(2)})');
        }

        await txn.insert('payments', payment.toMap());
        final updatedTotalPaid = totalPaid + amount;
        final newStatus = updatedTotalPaid >= invoiceTotal - 0.005
            ? 'paid'
            : 'partially_paid';
        final now = DateTime.now().toIso8601String();
        await txn.update(
          'invoices',
          {'status': newStatus, 'sync_status': 'pending_update', 'updated_at': now},
          where: 'id = ?',
          whereArgs: [invoiceId],
        );

        final shortId = invoiceId.length > 8
            ? invoiceId.substring(0, 8).toUpperCase()
            : invoiceId.toUpperCase();
        final reference = transactionId == null || transactionId.isEmpty
            ? ''
            : ' - مرجع: $transactionId';
        await txn.insert('capital_log', {
          'id': _uuid.v4(),
          'amount': cashAmount,
          'transaction_type': 'deposit',
          'description': 'دفعة من فاتورة INV-$shortId$reference ($amount $currency)',
          'transaction_date': now,
          'sync_status': 'pending_insert',
          'updated_at': now,
        });
      });
      
      await fetchInvoices();
    } catch (e) {
      debugPrint('Error adding payment: $e');
      rethrow;
    }
  }

  Future<List<PaymentModel>> getPayments(String invoiceId) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query('payments', where: 'invoice_id = ?', whereArgs: [invoiceId], orderBy: 'payment_date DESC');
      return List.generate(maps.length, (i) => PaymentModel.fromMap(maps[i]));
    } catch (e) {
      debugPrint('Error fetching payments: $e');
      return [];
    }
  }

  Future<List<InvoiceItemModel>> getInvoiceItems(String invoiceId) async {
    try {
      final db = await _dbHelper.database;
      final maps = await db.query('invoice_items', where: 'invoice_id = ?', whereArgs: [invoiceId]);
      return List.generate(maps.length, (i) => InvoiceItemModel.fromMap(maps[i]));
    } catch (e) {
      debugPrint('Error fetching invoice items: $e');
      return [];
    }
  }

  Future<void> deleteInvoice(String invoiceId) async {
    try {
      final db = await _dbHelper.database;
      
      final invoiceResult = await db.query('invoices', where: 'id = ?', whereArgs: [invoiceId]);
      String? quoteId;
      if (invoiceResult.isNotEmpty && invoiceResult.first['quote_id'] != null) {
        quoteId = invoiceResult.first['quote_id'] as String;
      }
      
      await db.transaction((txn) async {
        await txn.delete('payments', where: 'invoice_id = ?', whereArgs: [invoiceId]);
        await txn.delete('invoice_items', where: 'invoice_id = ?', whereArgs: [invoiceId]);
        await txn.delete('invoices', where: 'id = ?', whereArgs: [invoiceId]);
        
        if (quoteId != null) {
          await txn.update(
            'quotes',
            {'status': 'draft', 'sync_status': 'pending_update', 'updated_at': DateTime.now().toIso8601String()},
            where: 'id = ?',
            whereArgs: [quoteId],
          );
        }
      });
      
      _invoices.removeWhere((i) => i.id == invoiceId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting invoice: $e');
    }
  }
}


