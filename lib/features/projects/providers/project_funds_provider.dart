import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/project_fund_model.dart';
import 'package:uuid/uuid.dart';

class ProjectFundsProvider with ChangeNotifier {
  List<ProjectFundModel> _funds = [];
  bool _isLoading = false;

  List<ProjectFundModel> get funds => _funds;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchFundsForProject(String projectId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_funds',
        where: 'project_id = ?',
        whereArgs: [projectId],
        orderBy: 'created_at DESC',
      );

      _funds = List.generate(maps.length, (i) {
        return ProjectFundModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching project funds: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllFunds() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_funds',
        orderBy: 'created_at DESC',
      );

      _funds = List.generate(maps.length, (i) {
        return ProjectFundModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching all project funds: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addFund(String projectId, double amount, String fundType, String source, String? lenderName) async {
    final fund = ProjectFundModel(
      id: _uuid.v4(),
      projectId: projectId,
      amount: amount,
      fundType: fundType,
      source: source,
      lenderName: lenderName,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('project_funds', fund.toMap());
      _funds.insert(0, fund);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding project fund: $e');
      rethrow;
    }
  }

  Future<double> getRemainingAdvances() async {
    try {
      final db = await _dbHelper.database;
      
      // Get all external loans
      final funds = await db.query(
        'project_funds',
        where: 'fund_type = ?',
        whereArgs: ['external_loan'],
      );

      double totalLoans = 0.0;
      for (var f in funds) {
        totalLoans += (f['amount'] as num).toDouble();
      }

      // Get all repayments
      final repayments = await db.query('fund_repayments');
      double totalRepayments = 0.0;
      for (var r in repayments) {
        totalRepayments += (r['amount'] as num).toDouble();
      }

      return totalLoans - totalRepayments;
    } catch (e) {
      debugPrint('Error calculating remaining advances: $e');
      return 0.0;
    }
  }

  Future<void> repayFund(String fundId, double amount, String repaidFrom, String? notes) async {
    try {
      final db = await _dbHelper.database;
      final repayment = {
        'id': _uuid.v4(),
        'fund_id': fundId,
        'amount': amount,
        'repaid_from': repaidFrom,
        'notes': notes,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      await db.insert('fund_repayments', repayment);
      notifyListeners();
    } catch (e) {
      debugPrint('Error repaying fund: $e');
      rethrow;
    }
  }

  Future<double> getProjectRepayments(String projectId) async {
    try {
      final db = await _dbHelper.database;
      final funds = await db.query(
        'project_funds',
        where: 'project_id = ? AND fund_type = ?',
        whereArgs: [projectId, 'external_loan'],
      );
      
      double totalRepayments = 0.0;
      for (var f in funds) {
        final fundId = f['id'];
        final repayments = await db.query('fund_repayments', where: 'fund_id = ?', whereArgs: [fundId]);
        for (var r in repayments) {
          totalRepayments += (r['amount'] as num).toDouble();
        }
      }
      return totalRepayments;
    } catch (e) {
      debugPrint('Error getting project repayments: $e');
      return 0.0;
    }
  }
}
