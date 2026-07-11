import 'package:flutter/foundation.dart';
import '../../../core/database/database_helper.dart';
import '../models/client_model.dart';
import 'package:uuid/uuid.dart';

class ClientsProvider with ChangeNotifier {
  List<ClientModel> _clients = [];
  bool _isLoading = false;

  List<ClientModel> get clients => _clients;
  bool get isLoading => _isLoading;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  Future<void> fetchClients() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await _dbHelper.database;
      final List<Map<String, dynamic>> maps = await db.query('clients', orderBy: 'created_at DESC');

      _clients = List.generate(maps.length, (i) {
        return ClientModel.fromMap(maps[i]);
      });
    } catch (e) {
      debugPrint('Error fetching clients: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> addClient(String name, String? phone, String? company) async {
    final client = ClientModel(
      id: _uuid.v4(),
      name: name,
      phone: phone,
      company: company,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    try {
      final db = await _dbHelper.database;
      await db.insert('clients', client.toMap());
      _clients.insert(0, client);
      notifyListeners();
      return client.id;
    } catch (e) {
      debugPrint('Error adding client: $e');
      rethrow;
    }
  }

  Future<void> updateClient(ClientModel client) async {
    try {
      final db = await _dbHelper.database;
      
      final updatedClient = ClientModel(
        id: client.id,
        name: client.name,
        phone: client.phone,
        company: client.company,
        syncStatus: 'pending_update',
        createdAt: client.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );

      await db.update(
        'clients',
        updatedClient.toMap(),
        where: 'id = ?',
        whereArgs: [client.id],
      );

      final index = _clients.indexWhere((c) => c.id == client.id);
      if (index != -1) {
        _clients[index] = updatedClient;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating client: $e');
    }
  }

  Future<void> deleteClient(String id) async {
    try {
      final db = await _dbHelper.database;
      // Soft delete can be implemented later. For now, hard delete.
      await db.delete('clients', where: 'id = ?', whereArgs: [id]);
      _clients.removeWhere((c) => c.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting client: $e');
    }
  }
}
