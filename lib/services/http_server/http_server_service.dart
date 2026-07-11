import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'api_router.dart';
import '../../features/clients/providers/clients_provider.dart';
import '../../features/projects/providers/projects_provider.dart';
import '../../features/invoices/providers/invoices_provider.dart';
import '../../features/quotations/providers/quotations_provider.dart';
import '../../features/treasury/providers/treasury_provider.dart';
import '../../features/inventory/providers/catalog_provider.dart';
import '../../features/memos/providers/memos_provider.dart';

class HttpServerService {
  HttpServer? _server;
  bool get isRunning => _server != null;

  Future<String?> startServer(
    ClientsProvider clientsProvider,
    ProjectsProvider projectsProvider,
    InvoicesProvider invoicesProvider,
    QuotationsProvider quotationsProvider,
    TreasuryProvider treasuryProvider,
    CatalogProvider catalogProvider,
    MemosProvider memosProvider,
  ) async {
    if (_server != null) return await getLocalIp();

    final router = ApiRouter(
      clientsProvider,
      projectsProvider,
      invoicesProvider,
      quotationsProvider,
      treasuryProvider,
      catalogProvider,
      memosProvider,
    ).build();
    final handler = const Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(_corsMiddleware())
        .addHandler(router.call);

    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 8080);
    return await getLocalIp();
  }

  Future<void> stopServer() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<String?> getLocalIp() async {
    for (final interface in await NetworkInterface.list()) {
      for (final addr in interface.addresses) {
        if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
          return '${addr.address}:8080';
        }
      }
    }
    return null;
  }

  Middleware _corsMiddleware() {
    return (Handler handler) {
      return (Request request) async {
        if (request.method == 'OPTIONS') {
          return Response.ok('', headers: _corsHeaders());
        }
        final response = await handler(request);
        return response.change(headers: _corsHeaders());
      };
    };
  }

  Map<String, String> _corsHeaders() => {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  };
}
