import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/project_expense_model.dart';
import 'package:uuid/uuid.dart';

class ProjectExpensesProvider with ChangeNotifier {
  List<ProjectExpenseModel> _expenses = [];
  bool _isLoading = false;

  List<ProjectExpenseModel> get expenses => _expenses;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchProjectExpenses(String projectId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_expenses',
        where: 'project_id = ?',
        whereArgs: [projectId],
        orderBy: 'created_at DESC',
      );

      _expenses = List.generate(maps.length, (i) {
        return ProjectExpenseModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching project expenses: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchAllExpenses() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_expenses',
        orderBy: 'created_at DESC',
      );

      _expenses = List.generate(maps.length, (i) {
        return ProjectExpenseModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching all expenses: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addExpense({
    required String projectId,
    required String description,
    required double amount,
    required String type,
  }) async {
    final expense = ProjectExpenseModel(
      id: _uuid.v4(),
      projectId: projectId,
      description: description,
      amount: amount,
      type: type,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('project_expenses', expense.toMap());
      _expenses.insert(0, expense);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding expense: $e');
      rethrow;
    }
  }
}
