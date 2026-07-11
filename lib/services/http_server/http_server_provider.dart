import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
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

  bool _isBackgroundServiceEnabled = false;
  bool get isBackgroundServiceEnabled => _isBackgroundServiceEnabled;

  String? _serverAddress;
  String? get serverAddress => _serverAddress;

  HttpServerProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _isWakelockEnabled = prefs.getBool('isWakelockEnabled') ?? false;
    _isBackgroundServiceEnabled = prefs.getBool('isBackgroundServiceEnabled') ?? false;
    
    // Check if background service is already running
    final service = FlutterBackgroundService();
    if (await service.isRunning()) {
      _isServerRunning = true;
      _serverAddress = await _httpServer.getLocalIp(); 
    }
    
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

  Future<void> setBackgroundService(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isBackgroundServiceEnabled', value);
    _isBackgroundServiceEnabled = value;
    
    // If the server is currently running, restart it to apply the new mode
    if (_isServerRunning) {
      // Need to stop and restart externally via UI calling startServer again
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
      if (_isBackgroundServiceEnabled) {
        final service = FlutterBackgroundService();
        await service.startService();
        _isServerRunning = true;
        _serverAddress = await _httpServer.getLocalIp();
      } else {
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
        _isServerRunning = _httpServer.isRunning;
      }
      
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
      if (_isBackgroundServiceEnabled) {
        final service = FlutterBackgroundService();
        service.invoke("stopService");
      } else {
        await _httpServer.stopServer();
      }
      
      WakelockPlus.disable();
      
      _isServerRunning = false;
      _serverAddress = null;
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
