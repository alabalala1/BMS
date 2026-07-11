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

  Future<void> addInvoice(String projectId, double totalAmount, String dueDate, List<InvoiceItemModel> items, {String? quoteId}) async {
    final invoice = InvoiceModel(
      id: _uuid.v4(),
      projectId: projectId,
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

  Future<void> addPayment(String invoiceId, double amount, String paymentMethod, String? transactionId, String? notes) async {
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
        // Add the payment
        await txn.insert('payments', payment.toMap());
        
        // Fetch all payments for this invoice to calculate total paid
        final paymentsResult = await txn.query('payments', where: 'invoice_id = ?', whereArgs: [invoiceId]);
        double totalPaid = 0.0;
        for (var p in paymentsResult) {
           final pAmount = p['amount'];
           totalPaid += (pAmount as num).toDouble();
        }

        // Fetch invoice to check total amount
        final invoiceResult = await txn.query('invoices', where: 'id = ?', whereArgs: [invoiceId]);
        if (invoiceResult.isNotEmpty) {
          final invoiceTotal = invoiceResult.first['total_amount'];
          final iTotal = (invoiceTotal as num).toDouble();
          
          String newStatus = 'unpaid';
          if (totalPaid >= iTotal) {
            newStatus = 'paid';
          } else if (totalPaid > 0) {
            newStatus = 'partially_paid';
          }
          
          await txn.update(
            'invoices',
            {'status': newStatus, 'sync_status': 'pending_update', 'updated_at': DateTime.now().toIso8601String()},
            where: 'id = ?',
            whereArgs: [invoiceId],
          );
        }
      });
      
      await fetchInvoices();
    } catch (e) {
      debugPrint('Error adding payment: $e');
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
