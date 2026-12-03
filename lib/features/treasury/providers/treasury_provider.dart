import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/treasury_transaction_model.dart';
import 'package:uuid/uuid.dart';

class TreasuryProvider with ChangeNotifier {
  List<TreasuryTransactionModel> _transactions = [];
  bool _isLoading = false;

  List<TreasuryTransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;

  double get totalDeposits {
    return _transactions.where((t) => t.type == 'deposit').fold(0.0, (sum, item) => sum + item.amount);
  }

  double get totalWithdrawals {
    return _transactions.where((t) => t.type == 'withdrawal').fold(0.0, (sum, item) => sum + item.amount);
  }

  double get currentBalance => totalDeposits - totalWithdrawals;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query('capital_log', orderBy: 'transaction_date DESC');

      _transactions = List.generate(maps.length, (i) {
        return TreasuryTransactionModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching treasury transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(String type, double amount, String? description) async {
    if (!amount.isFinite || amount <= 0) throw ArgumentError('المبلغ يجب أن يكون أكبر من صفر');
    if (type != 'deposit' && type != 'withdrawal') throw ArgumentError('نوع الحركة غير صحيح');
    final transaction = TreasuryTransactionModel(
      id: _uuid.v4(),
      type: type,
      amount: amount,
      description: description,
      transactionDate: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('capital_log', transaction.toMap());
      _transactions.insert(0, transaction);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding treasury transaction: $e');
      rethrow;
    }
  }
}

