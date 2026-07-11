import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/project_document_model.dart';
import 'package:uuid/uuid.dart';

class ProjectDocumentsProvider with ChangeNotifier {
  List<ProjectDocumentModel> _documents = [];
  bool _isLoading = false;

  List<ProjectDocumentModel> get documents => _documents;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchProjectDocuments(String projectId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final maps = await db.query(
        'project_documents',
        where: 'project_id = ?',
        whereArgs: [projectId],
        orderBy: 'created_at DESC',
      );

      _documents = List.generate(maps.length, (i) {
        return ProjectDocumentModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching project documents: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addDocument({
    required String projectId,
    required String title,
    required String content,
    String? documentDate,
    String? addressedTo,
    String documentType = 'general',
  }) async {
    final doc = ProjectDocumentModel(
      id: _uuid.v4(),
      projectId: projectId,
      title: title,
      content: content,
      documentDate: documentDate,
      addressedTo: addressedTo,
      documentType: documentType,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('project_documents', doc.toMap());
      _documents.insert(0, doc);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding document: $e');
      rethrow;
    }
  }

  Future<void> updateDocument({
    required String id,
    required String title,
    required String content,
    String? documentDate,
    String? addressedTo,
  }) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'project_documents',
        {
          'title': title,
          'content': content,
          'document_date': documentDate,
          'addressed_to': addressedTo,
          'updated_at': DateTime.now().toIso8601String(),
          'sync_status': 'pending_update', // Assuming any update needs sync
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      
      final index = _documents.indexWhere((d) => d.id == id);
      if (index != -1) {
        final old = _documents[index];
        _documents[index] = ProjectDocumentModel(
          id: old.id,
          projectId: old.projectId,
          documentType: old.documentType,
          title: title,
          content: content,
          documentDate: documentDate,
          addressedTo: addressedTo,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          updatedAt: DateTime.now().toIso8601String(),
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating document: $e');
      rethrow;
    }
  }

  Future<void> deleteDocument(String id) async {
    try {
      final db = await _dbHelper.database;
      await db.delete(
        'project_documents',
        where: 'id = ?',
        whereArgs: [id],
      );
      _documents.removeWhere((doc) => doc.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting document: $e');
      rethrow;
    }
  }
}
