import 'dart:io';
import 'dart:math';
import 'dart:convert';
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
  String? _accessToken;
  bool get isRunning => _server != null;
  String? get accessToken => _accessToken;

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

    final tokenBytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    _accessToken = base64UrlEncode(tokenBytes).replaceAll('=', '');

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
        .addMiddleware(_tokenAuthMiddleware(_accessToken!))
        .addHandler(router.call);

    try {
      _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 8080);
    } catch (_) {
      _accessToken = null;
      rethrow;
    }
    return await getLocalIp();
  }

  Future<void> stopServer() async {
    await _server?.close(force: true);
    _server = null;
    _accessToken = null;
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
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  };

  Middleware _tokenAuthMiddleware(String token) {
    return (Handler handler) {
      return (Request request) async {
        if (request.method == 'OPTIONS' ||
            request.url.path == '/' ||
            request.url.path == '/api/health') {
          return handler(request);
        }

        final authorization = request.headers['authorization'] ?? '';
        final supplied = authorization.startsWith('Bearer ')
            ? authorization.substring(7)
            : '';
        if (!_constantTimeEquals(supplied, token)) {
          return Response(401,
              body: '{"error":"رمز الوصول غير صحيح أو غير موجود"}',
              headers: {'Content-Type': 'application/json; charset=utf-8'});
        }
        return handler(request);
      };
    };
  }

  bool _constantTimeEquals(String left, String right) {
    var difference = left.length ^ right.length;
    final length = max(left.length, right.length);
    for (var i = 0; i < length; i++) {
      final a = i < left.length ? left.codeUnitAt(i) : 0;
      final b = i < right.length ? right.codeUnitAt(i) : 0;
      difference |= a ^ b;
    }
    return difference == 0;
  }
}
