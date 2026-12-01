import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static bool _deviceSecretsMigrated = false;
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  final Uuid uuid = const Uuid();

  DatabaseHelper._init();

  Future<Database> get database async {
    _database ??= await _initDB('my_bms_local_v3.db');
    if (!_deviceSecretsMigrated) {
      await _migrateLegacyDevicePasswords(_database!);
      _deviceSecretsMigrated = true;
    }
    return _database!;
  }

  Future<void> _migrateLegacyDevicePasswords(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(network_devices)');
    if (!columns.any((column) => column['name'] == 'password')) return;

    final devices = await db.query(
      'network_devices',
      columns: ['id', 'password'],
      where: 'password IS NOT NULL AND password != ?',
      whereArgs: [''],
    );
    for (final device in devices) {
      final id = device['id'];
      final password = device['password'] as String?;
      if (id == null || password == null || password.isEmpty) continue;
      await _secureStorage.write(
        key: 'network_device_password_$id',
        value: password,
      );
      await db.update(
        'network_devices',
        {'password': null},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 7,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT';
    const realType = 'REAL';
    const intType = 'INTEGER';

    // Settings Table
    await db.execute('''
      CREATE TABLE settings (
        key $textType PRIMARY KEY,
        value $textType,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Users Table
    await db.execute('''
      CREATE TABLE users (
        id $idType,
        username $textType NOT NULL UNIQUE,
        password_hash $textType NOT NULL,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Clients Table
    await db.execute('''
      CREATE TABLE clients (
        id $idType,
        name $textType NOT NULL,
        phone $textType,
        company $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Projects Table
    await db.execute('''
      CREATE TABLE projects (
        id $idType,
        client_id $textType NOT NULL,
        name $textType NOT NULL,
        status $textType NOT NULL DEFAULT 'lead',
        notes $textType,
        budget REAL,
        is_template $intType DEFAULT 0,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        closed_at $textType,
        timeline_start_date $textType,
        timeline_end_date $textType,
        timeline_type $textType,
        excluded_days $textType,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (client_id) REFERENCES clients(id)
      )
    ''');

    // Catalog Items
    await db.execute('''
      CREATE TABLE catalog_items (
        id $idType,
        category $textType NOT NULL,
        name $textType NOT NULL,
        unit $textType NOT NULL,
        description $textType,
        current_price $realType DEFAULT 0,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Price History
    await db.execute('''
      CREATE TABLE price_history (
        id $idType,
        catalog_item_id $textType NOT NULL,
        price $realType NOT NULL,
        supplier $textType,
        price_date $textType DEFAULT CURRENT_TIMESTAMP,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (catalog_item_id) REFERENCES catalog_items(id)
      )
    ''');

    // Quotes (Previously Quotations)
    await db.execute('''
      CREATE TABLE quotes (
        currency TEXT NOT NULL DEFAULT '',
        quote_date TEXT,
        id $idType,
        project_id $textType NOT NULL,
        status $textType DEFAULT 'draft',
        is_active $intType DEFAULT 1,
        discount $realType DEFAULT 0,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id)
      )
    ''');

    // Quote Items
    await db.execute('''
      CREATE TABLE quote_items (
        unit TEXT NOT NULL DEFAULT 'حبة',
        item_discount REAL NOT NULL DEFAULT 0,
        id $idType,
        quote_id $textType NOT NULL,
        catalog_item_id $textType,
        custom_name $textType,
        qty $realType NOT NULL,
        unit_cost $realType NOT NULL,
        markup_percent $realType DEFAULT 0,
        unit_price $realType NOT NULL,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (quote_id) REFERENCES quotes(id) ON DELETE CASCADE,
        FOREIGN KEY (catalog_item_id) REFERENCES catalog_items(id)
      )
    ''');

    // Project Items (Purchases equivalent)
    await db.execute('''
      CREATE TABLE project_items (
        id $idType,
        project_id $textType NOT NULL,
        catalog_item_id $textType,
        custom_name $textType,
        qty $realType NOT NULL,
        buy_price $realType NOT NULL,
        serial_number $textType,
        warranty_months $intType DEFAULT 0,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
        FOREIGN KEY (catalog_item_id) REFERENCES catalog_items(id)
      )
    ''');

    // Project Expenses
    await db.execute('''
      CREATE TABLE project_expenses (
        id $idType,
        project_id $textType NOT NULL,
        description $textType NOT NULL,
        amount $realType NOT NULL,
        type $textType NOT NULL,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');

    // Invoices
    await db.execute('''
      CREATE TABLE invoices (
        currency TEXT NOT NULL DEFAULT '',
        id $idType,
        project_id $textType NOT NULL,
        quote_id $textType,
        total_amount $realType NOT NULL,
        status $textType DEFAULT 'unpaid',
        due_date $textType,
        discount $realType DEFAULT 0,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id),
        FOREIGN KEY (quote_id) REFERENCES quotes(id)
      )
    ''');

    // Invoice Items
    await db.execute('''
      CREATE TABLE invoice_items (
        id $idType,
        invoice_id $textType NOT NULL,
        catalog_item_id $textType,
        custom_name $textType,
        qty $realType NOT NULL DEFAULT 1,
        unit_cost $realType NOT NULL DEFAULT 0,
        unit_price $realType NOT NULL DEFAULT 0,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE
      )
    ''');

    // Payments
    await db.execute('''
      CREATE TABLE payments (
        id $idType,
        invoice_id $textType NOT NULL,
        amount $realType NOT NULL,
        payment_date $textType DEFAULT CURRENT_TIMESTAMP,
        notes $textType,
        payment_method $textType,
        transaction_id $textType,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (invoice_id) REFERENCES invoices(id) ON DELETE CASCADE
      )
    ''');

    // Capital Log
    await db.execute('''
      CREATE TABLE capital_log (
        id $idType,
        amount $realType NOT NULL,
        transaction_type $textType NOT NULL,
        description $textType,
        transaction_date $textType DEFAULT CURRENT_TIMESTAMP,
        sync_status $textType DEFAULT 'pending_insert',
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Project Funds
    await db.execute('''
      CREATE TABLE project_funds (
        id $idType,
        project_id $textType NOT NULL,
        amount $realType NOT NULL,
        fund_type $textType NOT NULL,
        source $textType DEFAULT 'external',
        lender_name $textType,
        is_repaid $intType DEFAULT 0,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');

    // Fund Repayments
    await db.execute('''
      CREATE TABLE fund_repayments (
        id $idType,
        fund_id $textType NOT NULL,
        amount $realType NOT NULL,
        repaid_from $textType NOT NULL,
        repaid_date $textType DEFAULT CURRENT_TIMESTAMP,
        notes $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (fund_id) REFERENCES project_funds(id)
      )
    ''');

    // Project Capital Transfers
    await db.execute('''
      CREATE TABLE project_capital_transfers (
        id $idType,
        project_id $textType NOT NULL,
        amount $realType NOT NULL,
        notes $textType,
        capital_log_id $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE,
        FOREIGN KEY (capital_log_id) REFERENCES capital_log(id)
      )
    ''');

    // Project Documents
    await db.execute('''
      CREATE TABLE project_documents (
        id $idType,
        project_id $textType NOT NULL,
        document_type $textType,
        title $textType NOT NULL,
        content $textType,
        document_date $textType,
        addressed_to $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');

    // General Memos
    await db.execute('''
      CREATE TABLE memos (
        id $idType,
        title $textType NOT NULL,
        to_name $textType,
        content $textType,
        date $textType,
        sync_status $textType DEFAULT 'pending_insert',
        created_at $textType DEFAULT CURRENT_TIMESTAMP,
        updated_at $textType DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Network Devices
    await db.execute('''
      CREATE TABLE network_devices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        projectId TEXT NOT NULL,
        ipAddress TEXT NOT NULL,
        macAddress TEXT,
        name TEXT,
        make TEXT,
        model TEXT,
        hostname TEXT,
        type TEXT,
        state TEXT,
        firstSeen TEXT,
        physicalLocation TEXT,
        username TEXT,
        password TEXT,
        FOREIGN KEY (projectId) REFERENCES projects(id) ON DELETE CASCADE
      )
    ''');
    await _createWorkspaceSchema(db);
  }

  Future<void> _createWorkspaceSchema(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS project_workspace_entries (
      id INTEGER PRIMARY KEY AUTOINCREMENT, project_id TEXT NOT NULL,
      kind TEXT NOT NULL, payload TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )''');
    await db.execute('CREATE INDEX IF NOT EXISTS workspace_project_kind ON project_workspace_entries(project_id, kind)');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE project_documents ADD COLUMN document_date TEXT');
      await db.execute('ALTER TABLE project_documents ADD COLUMN addressed_to TEXT');
    }
    if (oldVersion < 3) {
      // Add memos table if it doesn't exist
      await db.execute('''
        CREATE TABLE IF NOT EXISTS memos (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          to_name TEXT,
          content TEXT,
          date TEXT,
          sync_status TEXT DEFAULT 'pending_insert',
          created_at TEXT DEFAULT CURRENT_TIMESTAMP,
          updated_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
      ''');
      
      // Add timeline columns to projects
      await db.execute('ALTER TABLE projects ADD COLUMN timeline_start_date TEXT');
      await db.execute('ALTER TABLE projects ADD COLUMN timeline_end_date TEXT');
      await db.execute('ALTER TABLE projects ADD COLUMN timeline_type TEXT');
      await db.execute('ALTER TABLE projects ADD COLUMN excluded_days TEXT');
    }
    if (oldVersion < 4) {
      // Add network_devices table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS network_devices (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          projectId TEXT NOT NULL,
          ipAddress TEXT NOT NULL,
          macAddress TEXT,
          name TEXT,
          make TEXT,
          model TEXT,
          hostname TEXT,
          type TEXT,
          state TEXT,
          firstSeen TEXT,
          FOREIGN KEY (projectId) REFERENCES projects(id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 7) {
      await _createWorkspaceSchema(db);
      await db.execute("ALTER TABLE quotes ADD COLUMN currency TEXT NOT NULL DEFAULT ''");
      await db.execute("ALTER TABLE quotes ADD COLUMN quote_date TEXT");
      await db.execute("ALTER TABLE quote_items ADD COLUMN unit TEXT NOT NULL DEFAULT 'حبة'");
      await db.execute("ALTER TABLE quote_items ADD COLUMN item_discount REAL NOT NULL DEFAULT 0");
      await db.execute("ALTER TABLE invoices ADD COLUMN currency TEXT NOT NULL DEFAULT ''");
      final currencyRows = await db.query('settings', where: 'key = ?', whereArgs: ['currency']);
      final legacyCurrency = currencyRows.isEmpty ? 'USD' : currencyRows.first['value'] as String;
      await db.update('quotes', {'currency': legacyCurrency}, where: 'currency = ?', whereArgs: ['']);
      await db.update('invoices', {'currency': legacyCurrency}, where: 'currency = ?', whereArgs: ['']);
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE projects ADD COLUMN budget REAL');
    }
    if (oldVersion < 5) {
      // Add V2 fields to network_devices
      await db.execute('ALTER TABLE network_devices ADD COLUMN physicalLocation TEXT');
      await db.execute('ALTER TABLE network_devices ADD COLUMN username TEXT');
      await db.execute('ALTER TABLE network_devices ADD COLUMN password TEXT');
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }

  Future<void> resetDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'my_bms_local_v3.db');
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    _deviceSecretsMigrated = false;
    await deleteDatabase(path);
  }

  Future<List<Map<String, dynamic>>> getRecentActivities() async {
    final db = await database;
    List<Map<String, dynamic>> activities = [];

    // Clients
    final clients = await db.query('clients', columns: ['id', 'name', 'created_at'], limit: 10, orderBy: 'created_at DESC');
    for (var c in clients) {
      activities.add({
        'title': 'إضافة عميل',
        'description': 'تم إضافة العميل: ${c['name']}',
        'date': c['created_at'],
        'icon': 'person',
      });
    }

    // Projects
    final projects = await db.query('projects', columns: ['id', 'name', 'created_at'], limit: 10, orderBy: 'created_at DESC');
    for (var p in projects) {
      activities.add({
        'title': 'إنشاء مشروع',
        'description': 'تم إنشاء مشروع: ${p['name']}',
        'date': p['created_at'],
        'icon': 'folder',
      });
    }

    // Quotes
    final quotes = await db.query('quotes', columns: ['id', 'created_at'], limit: 10, orderBy: 'created_at DESC');
    for (var q in quotes) {
      String shortId = q['id'].toString().length > 8 ? q['id'].toString().substring(0, 8).toUpperCase() : q['id'].toString().toUpperCase();
      activities.add({
        'title': 'عرض سعر',
        'description': 'تم إنشاء عرض سعر QUO-$shortId',
        'date': q['created_at'],
        'icon': 'request_quote',
      });
    }

    // Invoices
    final invoices = await db.query('invoices', columns: ['id', 'created_at'], limit: 10, orderBy: 'created_at DESC');
    for (var inv in invoices) {
      String shortId = inv['id'].toString().length > 8 ? inv['id'].toString().substring(0, 8).toUpperCase() : inv['id'].toString().toUpperCase();
      activities.add({
        'title': 'فاتورة جديدة',
        'description': 'تم إنشاء فاتورة INV-$shortId',
        'date': inv['created_at'],
        'icon': 'receipt',
      });
    }

    // Payments
    final payments = await db.query('payments', columns: ['id', 'amount', 'payment_date'], limit: 10, orderBy: 'payment_date DESC');
    for (var p in payments) {
      activities.add({
        'title': 'دفعة مالية',
        'description': 'تم تسجيل دفعة بقيمة ${p['amount']}',
        'date': p['payment_date'],
        'icon': 'payments',
      });
    }

    // Sort all by date descending
    activities.sort((a, b) {
      DateTime dateA = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      DateTime dateB = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateB.compareTo(dateA);
    });

    return activities.take(20).toList();
  }

  Future<void> clearAllData() async {
    final db = await instance.database;
    await db.execute('DELETE FROM invoice_items');
    await db.execute('DELETE FROM invoices');
    await db.execute('DELETE FROM quote_items');
    await db.execute('DELETE FROM quotes');
    await db.execute('DELETE FROM project_documents');
    await db.execute('DELETE FROM project_items');
    await db.execute('DELETE FROM project_expenses');
    await db.execute('DELETE FROM payments');
    await db.execute('DELETE FROM capital_log');
    await db.execute('DELETE FROM project_funds');
    await db.execute('DELETE FROM fund_repayments');
    await db.execute('DELETE FROM project_capital_transfers');
    await db.execute('DELETE FROM project_workspace_entries');
    await db.execute('DELETE FROM projects');
    await db.execute('DELETE FROM clients');
    
    // In case memos table exists (we will create it next)
    try {
      await db.execute('DELETE FROM memos');
    } catch (e) {
      // Ignore if memos table doesn't exist yet
    }
  }

  Future<String?> getDatabaseBackupPath() async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'my_bms_local_v3.db');
      
      // Close the database to ensure all data is written to disk
      if (_database != null) {
        await _database!.close();
        _database = null;
      }
      _deviceSecretsMigrated = false;

      final dbFile = File(path);
      if (await dbFile.exists()) {
        // We return the path of the original db file. 
        // The caller can copy it or share it directly.
        return path;
      }
      return null;
    } catch (e) {
      debugPrint('Export error: $e');
      return null;
    }
  }

  Future<bool> importDatabase(String sourcePath) async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'my_bms_local_v3.db');
      
      // Close current connection
      if (_database != null) {
        await _database!.close();
        _database = null;
      }
      _deviceSecretsMigrated = false;

      final sourceFile = File(sourcePath);
      if (await sourceFile.exists()) {
        // Replace current db file
        await sourceFile.copy(path);
        
        // Re-initialize database connection
        _database = await _initDB('my_bms_local_v3.db');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Import error: $e');
      return false;
    }
  }
  // --- Network Devices ---
  Future<int> insertNetworkDevice(Map<String, dynamic> deviceMap) async {
    final db = await database;
    return await db.insert('network_devices', deviceMap);
  }

  Future<List<Map<String, dynamic>>> getNetworkDevicesByProject(String projectId) async {
    final db = await database;
    return await db.query(
      'network_devices',
      where: 'projectId = ?',
      whereArgs: [projectId],
    );
  }

  Future<int> updateNetworkDevice(Map<String, dynamic> deviceMap) async {
    final db = await database;
    return await db.update(
      'network_devices',
      deviceMap,
      where: 'id = ?',
      whereArgs: [deviceMap['id']],
    );
  }

  Future<int> deleteNetworkDevice(int id) async {
    final db = await database;
    return await db.delete(
      'network_devices',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}



