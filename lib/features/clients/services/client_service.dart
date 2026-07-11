import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../models/client_model.dart';

class ClientService {
  final dbHelper = DatabaseHelper.instance;

  Future<ClientModel> addClientLocally(String name, String? phone, String? company) async {
    final db = await dbHelper.database;
    final uuid = dbHelper.uuid.v4(); // Generate UUID offline
    
    final newClient = ClientModel(
      id: uuid,
      name: name,
      phone: phone,
      company: company,
      syncStatus: 'pending_insert', // Marked for upload later
      createdAt: DateTime.now().toIso8601String(),
    );

    await db.insert('clients', newClient.toMap());
    return newClient;
  }

  Future<List<ClientModel>> getAllClients() async {
    final db = await dbHelper.database;
    final result = await db.query('clients', orderBy: 'name ASC');
    
    return result.map((map) => ClientModel.fromMap(map)).toList();
  }

  Future<int> getClientsCount() async {
    final db = await dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) FROM clients');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
