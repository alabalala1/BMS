import 'dart:ui';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'http_server_service.dart';
import '../../core/database/database_helper.dart';
import '../../features/clients/providers/clients_provider.dart';
import '../../features/projects/providers/projects_provider.dart';
import '../../features/invoices/providers/invoices_provider.dart';
import '../../features/quotations/providers/quotations_provider.dart';
import '../../features/treasury/providers/treasury_provider.dart';
import '../../features/inventory/providers/catalog_provider.dart';
import '../../features/memos/providers/memos_provider.dart';

Future<void> initializeBackgroundService() async {
  final service = FlutterBackgroundService();

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'bms_server_channel', 
    'BMS Local Server', 
    description: 'يبقي السيرفر المحلي قيد التشغيل',
    importance: Importance.high, 
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  if (Platform.isAndroid) {
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'bms_server_channel',
      initialNotificationTitle: 'خادم BMS يعمل',
      initialNotificationContent: 'يتم الآن استقبال الطلبات في الخلفية',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  WidgetsFlutterBinding.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  try {
    // Initialize DB in this isolate
    await DatabaseHelper.instance.database;

    // Initialize Providers
    final clientsProv = ClientsProvider();
    final projectsProv = ProjectsProvider();
    final invoicesProv = InvoicesProvider();
    final quotationsProv = QuotationsProvider();
    final treasuryProv = TreasuryProvider();
    final catalogProv = CatalogProvider();
    final memosProv = MemosProvider();

    // Fetch data
    await clientsProv.fetchClients();
    await projectsProv.fetchProjects();
    await invoicesProv.fetchInvoices();
    await quotationsProv.fetchQuotations();
    await treasuryProv.fetchTransactions();
    await catalogProv.fetchItems();
    await memosProv.fetchMemos();

    final httpServer = HttpServerService();
    await httpServer.startServer(
      clientsProv,
      projectsProv,
      invoicesProv,
      quotationsProv,
      treasuryProv,
      catalogProv,
      memosProv,
    );

  } catch (e) {
    debugPrint('Error in background service: $e');
  }
}
