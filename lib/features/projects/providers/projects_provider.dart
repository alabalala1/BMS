import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/project_model.dart';
import 'package:uuid/uuid.dart';

class ProjectsProvider with ChangeNotifier {
  List<ProjectModel> _projects = [];
  bool _isLoading = false;

  List<ProjectModel> get projects => _projects;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchProjects() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query('projects', orderBy: 'created_at DESC');

      _projects = List.generate(maps.length, (i) {
        return ProjectModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching projects: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addProject(String clientId, String name, String? notes, {double? budget, String? startDate, String? endDate}) async {
    final project = ProjectModel(
      id: _uuid.v4(),
      clientId: clientId,
      name: name,
      notes: notes,
      createdAt: DateTime.now().toIso8601String(),
      budget: budget, timelineStartDate: startDate, timelineEndDate: endDate,
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('projects', project.toMap());
      _projects.insert(0, project);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding project: $e');
      rethrow;
    }
  }

  Future<void> updateProject(String projectId, String clientId, String name, String? notes) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'projects',
        {
          'client_id': clientId,
          'name': name,
          'notes': notes,
          'sync_status': 'pending_update'
        },
        where: 'id = ?',
        whereArgs: [projectId],
      );

      final index = _projects.indexWhere((p) => p.id == projectId);
      if (index != -1) {
        final old = _projects[index];
        _projects[index] = ProjectModel(
          budget: old.budget,
          id: old.id,
          clientId: clientId,
          name: name,
          status: old.status,
          notes: notes,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          timelineStartDate: old.timelineStartDate,
          timelineEndDate: old.timelineEndDate,
          timelineType: old.timelineType,
          excludedDays: old.excludedDays,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating project: $e');
      rethrow;
    }
  }

  Future<void> updateProjectStatus(String projectId, String newStatus) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'projects',
        {'status': newStatus, 'sync_status': 'pending_update'},
        where: 'id = ?',
        whereArgs: [projectId],
      );

      final index = _projects.indexWhere((p) => p.id == projectId);
      if (index != -1) {
        final old = _projects[index];
        _projects[index] = ProjectModel(
          budget: old.budget,
          id: old.id,
          clientId: old.clientId,
          name: old.name,
          status: newStatus,
          notes: old.notes,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          timelineStartDate: old.timelineStartDate, timelineEndDate: old.timelineEndDate,
          timelineType: old.timelineType, excludedDays: old.excludedDays,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating project status: $e');
    }
  }

  Future<void> updateProjectTimeline(
    String projectId,
    String? startDate,
    String? endDate,
    String? type,
    String? excludedDays,
  ) async {
    try {
      final db = await _dbHelper.database;
      await db.update(
        'projects',
        {
          'timeline_start_date': startDate,
          'timeline_end_date': endDate,
          'timeline_type': type,
          'excluded_days': excludedDays,
          'sync_status': 'pending_update'
        },
        where: 'id = ?',
        whereArgs: [projectId],
      );

      final index = _projects.indexWhere((p) => p.id == projectId);
      if (index != -1) {
        final old = _projects[index];
        _projects[index] = ProjectModel(
          budget: old.budget,
          id: old.id,
          clientId: old.clientId,
          name: old.name,
          status: old.status,
          notes: old.notes,
          syncStatus: 'pending_update',
          createdAt: old.createdAt,
          timelineStartDate: startDate,
          timelineEndDate: endDate,
          timelineType: type,
          excludedDays: excludedDays,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating project timeline: $e');
    }
  }

  Future<void> deleteProject(String id) async {
    try {
      final db = await _dbHelper.database;
      await db.delete('projects', where: 'id = ?', whereArgs: [id]);
      _projects.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting project: $e');
    }
  }
}


