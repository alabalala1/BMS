import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'web_ui_dashboard.dart';
import '../../features/clients/providers/clients_provider.dart';
import '../../features/projects/providers/projects_provider.dart';
import '../../features/invoices/providers/invoices_provider.dart';
import '../../features/invoices/models/invoice_model.dart';
import '../../features/quotations/providers/quotations_provider.dart';
import '../../features/quotations/models/quotation_model.dart';
import '../../features/treasury/providers/treasury_provider.dart';
import '../../features/inventory/providers/catalog_provider.dart';
import '../../features/memos/providers/memos_provider.dart';
import '../../core/database/database_helper.dart';

class ApiRouter {
  final ClientsProvider _clientsProvider;
  final ProjectsProvider _projectsProvider;
  final InvoicesProvider _invoicesProvider;
  final QuotationsProvider _quotationsProvider;
  final TreasuryProvider _treasuryProvider;
  final CatalogProvider _catalogProvider;
  final MemosProvider _memosProvider;

  ApiRouter(
    this._clientsProvider,
    this._projectsProvider,
    this._invoicesProvider,
    this._quotationsProvider,
    this._treasuryProvider,
    this._catalogProvider,
    this._memosProvider,
  );

  Router build() {
    final router = Router();

    // --- Health check ---
    router.get('/api/health', _healthCheck);

    // --- Dashboard stats ---
    router.get('/api/dashboard/stats', _dashboardStats);

    // --- Web UI (الصفحة الرئيسية) ---
    router.get('/', _serveWebUI);

    // --- Clients ---
    router.get('/api/clients', _getClients);
    router.post('/api/clients', _addClient);
    router.put('/api/clients/<id>', _updateClient);
    router.delete('/api/clients/<id>', _deleteClient);

    // --- Projects ---
    router.get('/api/projects', _getProjects);
    router.post('/api/projects', _addProject);
    router.delete('/api/projects/<id>', _deleteProject);
    router.put('/api/projects/<id>/timeline', _updateProjectTimeline);
    
    // --- Project Funds & Details ---
    router.get('/api/projects/<id>/funds', _getProjectFunds);
    router.post('/api/projects/<id>/funds', _addProjectFund);
    router.get('/api/projects/<id>/purchases', _getProjectPurchases);
    router.post('/api/projects/<id>/purchases', _addProjectPurchase);
    router.post('/api/projects/<id>/purchases/import_quote', _importPurchasesFromQuote);
    router.get('/api/projects/<id>/expenses', _getProjectExpenses);
    router.post('/api/projects/<id>/expenses', _addProjectExpense);
    router.get('/api/projects/<id>/documents', _getProjectDocuments);
    router.post('/api/projects/<id>/documents', _addProjectDocument);
    router.delete('/api/projects/<id>/documents/<docId>', _deleteProjectDocument);
    // --- Quotations ---
    router.get('/api/quotations', _getQuotations);
    router.post('/api/quotations', _addQuotation);
    router.delete('/api/quotations/<id>', _deleteQuotation);

    // --- Invoices ---
    router.get('/api/invoices', _getInvoices);
    router.post('/api/invoices', _addInvoice);
    router.delete('/api/invoices/<id>', _deleteInvoice);
    router.post('/api/invoices/<id>/payments', _addPayment);

    // --- Treasury ---
    router.get('/api/treasury', _getTreasury);
    router.post('/api/treasury', _addTreasuryTxn);

    // --- Catalog ---
    router.get('/api/catalog', _getCatalog);
    router.post('/api/catalog', _addCatalogItem);
    router.delete('/api/catalog/<id>', _deleteCatalogItem);

    // --- Memos ---
    router.get('/api/memos', _getMemos);
    router.post('/api/memos', _addMemo);
    router.delete('/api/memos/<id>', _deleteMemo);

    return router;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Response _ok(dynamic body) =>
      Response.ok(jsonEncode(body), headers: _jsonHeaders);
  Response _bad(String error) =>
      Response(400, body: jsonEncode({'error': error}), headers: _jsonHeaders);
  Response _err(Object e) => Response.internalServerError(
      body: jsonEncode({'error': e.toString()}), headers: _jsonHeaders);

  static const _jsonHeaders = {
    'Content-Type': 'application/json; charset=utf-8'
  };

  double _num(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  String? _str(dynamic v) => (v == null)
      ? null
      : v.toString().trim().isEmpty
          ? null
          : v.toString().trim();

  // ---------------------------------------------------------------------------
  // Health & UI
  // ---------------------------------------------------------------------------
  Response _healthCheck(Request req) => _ok({'status': 'ok', 'app': 'My BMS'});

  Response _serveWebUI(Request req) => Response.ok(webDashboardHtml,
      headers: {'Content-Type': 'text/html; charset=utf-8'});

  Response _dashboardStats(Request req) {
    double invoicesTotal =
        _invoicesProvider.invoices.fold(0.0, (s, i) => s + i.totalAmount);
    double invoicesPaid =
        _invoicesProvider.invoices.fold(0.0, (s, i) => s + i.paidAmount);
    return _ok({
      'clients': _clientsProvider.clients.length,
      'projects': _projectsProvider.projects.length,
      'quotations': _quotationsProvider.quotations.length,
      'invoices': _invoicesProvider.invoices.length,
      'invoicesTotal': invoicesTotal,
      'invoicesPaid': invoicesPaid,
      'treasuryBalance': _treasuryProvider.currentBalance,
      'treasuryDeposits': _treasuryProvider.totalDeposits,
      'treasuryWithdrawals': _treasuryProvider.totalWithdrawals,
      'catalog': _catalogProvider.items.length,
      'memos': _memosProvider.memos.length,
    });
  }

  // ---------------------------------------------------------------------------
  // Clients
  // ---------------------------------------------------------------------------
  Response _getClients(Request req) =>
      _ok(_clientsProvider.clients.map((c) => c.toMap()).toList());

  Future<Response> _addClient(Request req) async {
    try {
      final b = await _body(req);
      if (b['name'] == null) return _bad('الاسم مطلوب');
      final id = await _clientsProvider.addClient(
        b['name'],
        b['phone'],
        b['company_name'],
      );
      return _ok({'id': id, 'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteClient(Request req, String id) async {
    try {
      await _clientsProvider.deleteClient(id);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _updateClient(Request req, String id) async {
    try {
      final b = await _body(req);
      final client = _clientsProvider.clients.firstWhere((c) => c.id == id);
      final updated = client.copyWith(
        name: b['name'] ?? client.name,
        phone: b['phone'] ?? client.phone,
        company: b['company_name'] ?? client.company,
      );
      await _clientsProvider.updateClient(updated);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Projects
  // ---------------------------------------------------------------------------
  Response _getProjects(Request req) =>
      _ok(_projectsProvider.projects.map((p) => p.toMap()).toList());

  Future<Response> _addProject(Request req) async {
    try {
      final b = await _body(req);
      if (b['client_id'] == null) return _bad('العميل مطلوب');
      if (b['name'] == null) return _bad('اسم المشروع مطلوب');
      await _projectsProvider.addProject(
          b['client_id'], b['name'], _str(b['notes']));
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteProject(Request request, String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete('projects', where: 'id = ?', whereArgs: [id]);
      await _projectsProvider.fetchProjects(); // Reload memory
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _updateProjectTimeline(Request req, String id) async {
    try {
      final b = await _body(req);
      final db = await DatabaseHelper.instance.database;
      
      await db.update('projects', {
        'timeline_start_date': _str(b['timeline_start_date']),
        'timeline_end_date': _str(b['timeline_end_date']),
        'timeline_type': _str(b['timeline_type']),
        'updated_at': DateTime.now().toIso8601String(),
        'sync_status': 'pending_update'
      }, where: 'id = ?', whereArgs: [id]);
      
      await _projectsProvider.fetchProjects(); // Reload memory
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Project Funds
  // ---------------------------------------------------------------------------
  Future<Response> _getProjectFunds(Request request, String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final funds = await db.query(
        'project_funds',
        where: 'project_id = ?',
        whereArgs: [id],
        orderBy: 'created_at DESC',
      );
      return _ok(funds);
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _addProjectFund(Request req, String id) async {
    try {
      final b = await _body(req);
      final db = await DatabaseHelper.instance.database;
      await db.insert('project_funds', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'project_id': id,
        'amount': _num(b['amount']),
        'fund_type': _str(b['fund_type']) ?? 'loan',
        'source': _str(b['source']) ?? 'external',
        'lender_name': _str(b['lender_name']),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Project Purchases (project_items)
  // ---------------------------------------------------------------------------
  Future<Response> _getProjectPurchases(Request request, String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final items = await db.rawQuery('''
        SELECT pi.*, ci.name as catalog_item_name
        FROM project_items pi
        LEFT JOIN catalog_items ci ON pi.catalog_item_id = ci.id
        WHERE pi.project_id = ?
        ORDER BY pi.updated_at DESC
      ''', [id]);
      
      final mapped = items.map((i) {
        return {
          'id': i['id'],
          'item_name': i['custom_name'] ?? i['catalog_item_name'] ?? 'مادة غير معروفة',
          'quantity': i['qty'],
          'unit_price': i['buy_price'],
          'supplier_name': i['notes'], // Using notes as supplier temporarily since schema differs
          'created_at': i['updated_at']
        };
      }).toList();
      
      return _ok(mapped);
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _addProjectPurchase(Request req, String id) async {
    try {
      final b = await _body(req);
      final db = await DatabaseHelper.instance.database;
      await db.insert('project_items', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'project_id': id,
        'custom_name': _str(b['item_name']),
        'qty': _num(b['quantity']),
        'buy_price': _num(b['unit_price']),
        'notes': _str(b['supplier_name']),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _importPurchasesFromQuote(Request req, String id) async {
    try {
      final b = await _body(req);
      final quoteId = b['quote_id'];
      if(quoteId == null) return _bad('quote_id is required');
      
      final items = await _quotationsProvider.getQuotationItems(quoteId);
      final db = await DatabaseHelper.instance.database;
      
      await db.transaction((txn) async {
        int i = 0;
        for (var item in items) {
          await txn.insert('project_items', {
            'id': '${DateTime.now().millisecondsSinceEpoch}_${i++}',
            'project_id': id,
            'custom_name': item.itemName,
            'qty': item.qty,
            'buy_price': item.unitPrice,
            'notes': 'مستورد من عرض سعر',
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
      });
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Project Expenses
  // ---------------------------------------------------------------------------
  Future<Response> _getProjectExpenses(Request request, String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final exp = await db.query(
        'project_expenses',
        where: 'project_id = ?',
        whereArgs: [id],
        orderBy: 'created_at DESC',
      );
      
      final mapped = exp.map((e) {
        return {
          'id': e['id'],
          'description': e['description'],
          'category': e['type'],
          'amount': e['amount'],
          'beneficiary': e['type'], // No beneficiary field in schema, fallback to type
          'created_at': e['created_at']
        };
      }).toList();
      
      return _ok(mapped);
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _addProjectExpense(Request req, String id) async {
    try {
      final b = await _body(req);
      final db = await DatabaseHelper.instance.database;
      await db.insert('project_expenses', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'project_id': id,
        'description': _str(b['description']) ?? 'بدون وصف',
        'amount': _num(b['amount']),
        'type': _str(b['category']) ?? 'عامة',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Quotations
  // ---------------------------------------------------------------------------
  Response _getQuotations(Request req) =>
      _ok(_quotationsProvider.quotations.map((q) => q.toMap()).toList());

  Future<Response> _addQuotation(Request req) async {
    try {
      final b = await _body(req);
      if (b['project_id'] == null) return _bad('المشروع مطلوب');
      final discount = _num(b['discount']);
      final items = _parseQuoteItems(b['items']);
      final total = _num(b['total_amount']);
      await _quotationsProvider.addQuotation(
        b['project_id'],
        total,
        discount,
        _str(b['status']) ?? 'draft',
        _str(b['notes']),
        items,
      );
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteQuotation(Request req, String id) async {
    try {
      await _quotationsProvider.deleteQuotation(id);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  List<QuotationItemModel> _parseQuoteItems(dynamic raw) {
    final list = raw is List ? raw : const [];
    return list.map<QuotationItemModel>((it) {
      final m = (it is Map) ? it : <String, dynamic>{};
      // Provide a placeholder quoteId; addQuotation re-stamps the real one.
      return QuotationItemModel(
        id: '',
        quoteId: '',
        customName: _str(m['name']) ?? _str(m['custom_name']),
        qty: _num(m['qty']).abs() <= 0 ? 1.0 : _num(m['qty']),
        unitCost: _num(m['unit_cost']),
        unitPrice: _num(m['unit_price']),
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Invoices
  // ---------------------------------------------------------------------------
  Response _getInvoices(Request req) {
    final out = _invoicesProvider.invoices.map((i) {
      final m = i.toMap();
      m['paid_amount'] = i.paidAmount;
      return m;
    }).toList();
    return _ok(out);
  }

  Future<Response> _addInvoice(Request req) async {
    try {
      final b = await _body(req);
      if (b['project_id'] == null) return _bad('المشروع مطلوب');
      final items = _parseInvoiceItems(b['items']);
      if (items.isEmpty) return _bad('أضف بنداً واحداً على الأقل');
      final total = _num(b['total_amount']);
      await _invoicesProvider.addInvoice(
        b['project_id'],
        total,
        _str(b['due_date']) ?? DateTime.now().toIso8601String(),
        items,
        quoteId: _str(b['quote_id']),
      );
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteInvoice(Request req, String id) async {
    try {
      await _invoicesProvider.deleteInvoice(id);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _addPayment(Request req, String id) async {
    try {
      final b = await _body(req);
      final amount = _num(b['amount']);
      if (amount <= 0) return _bad('أدخل مبلغاً صحيحاً');
      await _invoicesProvider.addPayment(
        id,
        amount,
        _str(b['payment_method']) ?? 'cash',
        _str(b['transaction_id']),
        _str(b['notes']),
      );
      await _treasuryProvider.fetchTransactions();
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  List<InvoiceItemModel> _parseInvoiceItems(dynamic raw) {
    final list = raw is List ? raw : const [];
    return list.map<InvoiceItemModel>((it) {
      final m = (it is Map) ? it : <String, dynamic>{};
      return InvoiceItemModel(
        id: '',
        invoiceId: '',
        customName: _str(m['name']) ?? _str(m['custom_name']),
        qty: _num(m['qty']).abs() <= 0 ? 1.0 : _num(m['qty']),
        unitCost: _num(m['unit_cost']),
        unitPrice: _num(m['unit_price']),
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Treasury
  // ---------------------------------------------------------------------------
  Response _getTreasury(Request req) =>
      _ok(_treasuryProvider.transactions.map((t) => t.toMap()).toList());

  Future<Response> _addTreasuryTxn(Request req) async {
    try {
      final b = await _body(req);
      final amount = _num(b['amount']);
      if (amount <= 0) return _bad('أدخل مبلغاً صحيحاً');
      final type = _str(b['type']) ?? 'deposit';
      if (type != 'deposit' && type != 'withdrawal') {
        return _bad('النوع يجب أن يكون deposit أو withdrawal');
      }
      await _treasuryProvider.addTransaction(
          type, amount, _str(b['description']));
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Catalog
  // ---------------------------------------------------------------------------
  Response _getCatalog(Request req) =>
      _ok(_catalogProvider.items.map((i) => i.toMap()).toList());

  Future<Response> _addCatalogItem(Request req) async {
    try {
      final b = await _body(req);
      if (b['name'] == null) return _bad('اسم المادة مطلوب');
      if (b['unit'] == null) return _bad('الوحدة مطلوبة');
      await _catalogProvider.addItem(
        _str(b['category']) ?? 'عام',
        b['name'],
        b['unit'],
        _str(b['description']),
        _num(b['current_price']),
      );
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteCatalogItem(Request req, String id) async {
    try {
      await _catalogProvider.deleteItem(id);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Memos
  // ---------------------------------------------------------------------------
  Response _getMemos(Request req) =>
      _ok(_memosProvider.memos.map((m) => m.toMap()).toList());

  Future<Response> _addMemo(Request req) async {
    try {
      final b = await _body(req);
      if (b['title'] == null) return _bad('العنوان مطلوب');
      if (b['content'] == null) return _bad('المحتوى مطلوب');
      await _memosProvider.addMemo(
        b['title'],
        _str(b['to_name']) ?? '',
        b['content'],
        _str(b['date']) ?? DateTime.now().toIso8601String(),
      );
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteMemo(Request req, String id) async {
    try {
      await _memosProvider.deleteMemo(id);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Project Workspace Tabs
  // ---------------------------------------------------------------------------

  Future<Response> _getProjectDocuments(Request request, String id) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final docs = await db.query('project_documents', where: 'project_id = ?', whereArgs: [id], orderBy: 'created_at DESC');
      return _ok(docs);
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _addProjectDocument(Request req, String id) async {
    try {
      final b = await _body(req);
      final db = await DatabaseHelper.instance.database;
      await db.insert('project_documents', {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'project_id': id,
        'title': _str(b['title']) ?? 'بدون عنوان',
        'document_type': _str(b['document_type']) ?? 'general',
        'content': _str(b['content']),
        'document_date': _str(b['document_date']) ?? DateTime.now().toIso8601String(),
        'addressed_to': _str(b['addressed_to']),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  Future<Response> _deleteProjectDocument(Request req, String id, String docId) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.delete('project_documents', where: 'id = ?', whereArgs: [docId]);
      return _ok({'success': true});
    } catch (e) {
      return _err(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Body reader
  // ---------------------------------------------------------------------------
  Future<Map<String, dynamic>> _body(Request req) async {
    final raw = await req.readAsString();
    if (raw.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }
}
