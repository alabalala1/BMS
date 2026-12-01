import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'http_server_service.dart';
import '../../features/clients/providers/clients_provider.dart';
import '../../features/projects/providers/projects_provider.dart';
import '../../features/invoices/providers/invoices_provider.dart';
import '../../features/quotations/providers/quotations_provider.dart';
import '../../features/treasury/providers/treasury_provider.dart';
import '../../features/inventory/providers/catalog_provider.dart';
import '../../features/memos/providers/memos_provider.dart';

class HttpServerProvider with ChangeNotifier {
  final HttpServerService _httpServer = HttpServerService();

  bool _isServerRunning = false;
  bool get isServerRunning => _isServerRunning;

  bool _isWakelockEnabled = false;
  bool get isWakelockEnabled => _isWakelockEnabled;

  String? _serverAddress;
  String? get serverAddress => _serverAddress;

  String? _accessToken;
  String? get accessToken => _accessToken;

  HttpServerProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _isWakelockEnabled = prefs.getBool('isWakelockEnabled') ?? false;
    notifyListeners();
  }

  Future<void> setWakelock(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isWakelockEnabled', value);
    _isWakelockEnabled = value;

    if (_isServerRunning && _isWakelockEnabled) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
    notifyListeners();
  }

  Future<void> startServer(
    ClientsProvider clientsProvider,
    ProjectsProvider projectsProvider,
    InvoicesProvider invoicesProvider,
    QuotationsProvider quotationsProvider,
    TreasuryProvider treasuryProvider,
    CatalogProvider catalogProvider,
    MemosProvider memosProvider,
  ) async {
    try {
      if (clientsProvider.clients.isEmpty) await clientsProvider.fetchClients();
      if (projectsProvider.projects.isEmpty) await projectsProvider.fetchProjects();
      if (invoicesProvider.invoices.isEmpty) await invoicesProvider.fetchInvoices();
      if (quotationsProvider.quotations.isEmpty) await quotationsProvider.fetchQuotations();
      if (treasuryProvider.transactions.isEmpty) await treasuryProvider.fetchTransactions();
      if (catalogProvider.items.isEmpty) await catalogProvider.fetchItems();
      if (memosProvider.memos.isEmpty) await memosProvider.fetchMemos();

      _serverAddress = await _httpServer.startServer(
        clientsProvider,
        projectsProvider,
        invoicesProvider,
        quotationsProvider,
        treasuryProvider,
        catalogProvider,
        memosProvider,
      );
      _accessToken = _httpServer.accessToken;
      _isServerRunning = _httpServer.isRunning;

      if (_isWakelockEnabled) {
        WakelockPlus.enable();
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error starting server: $e');
    }
  }

  Future<void> stopServer() async {
    try {
      await _httpServer.stopServer();
      WakelockPlus.disable();

      _isServerRunning = false;
      _serverAddress = null;
      _accessToken = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error stopping server: $e');
    }
  }

  @override
  void dispose() {
    stopServer();
    super.dispose();
  }
}
