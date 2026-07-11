import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/memo_model.dart';

class MemosProvider with ChangeNotifier {
  List<MemoModel> _memos = [];
  bool _isLoading = false;
  String? _error;

  List<MemoModel> get memos => _memos;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchMemos() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final db = await DatabaseHelper.instance.database;
      final maps = await db.query('memos', orderBy: 'created_at DESC');
      _memos = maps.map((map) => MemoModel.fromMap(map)).toList();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String> addMemo(String title, String toName, String content, String date) async {
    final id = DatabaseHelper.instance.uuid.v4();
    final newMemo = MemoModel(
      id: id,
      title: title,
      toName: toName,
      content: content,
      date: date,
      createdAt: DateTime.now().toIso8601String(),
    );

    final db = await DatabaseHelper.instance.database;
    await db.insert('memos', newMemo.toMap());
    
    _memos.insert(0, newMemo);
    notifyListeners();
    return id;
  }

  Future<void> updateMemo(String id, String title, String toName, String content, String date) async {
    final index = _memos.indexWhere((m) => m.id == id);
    if (index >= 0) {
      final updatedMemo = MemoModel(
        id: id,
        title: title,
        toName: toName,
        content: content,
        date: date,
        createdAt: _memos[index].createdAt,
        syncStatus: 'pending_update',
      );

      final db = await DatabaseHelper.instance.database;
      await db.update('memos', updatedMemo.toMap(), where: 'id = ?', whereArgs: [id]);
      
      _memos[index] = updatedMemo;
      notifyListeners();
    }
  }

  Future<void> deleteMemo(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('memos', where: 'id = ?', whereArgs: [id]);
    _memos.removeWhere((m) => m.id == id);
    notifyListeners();
  }
}
