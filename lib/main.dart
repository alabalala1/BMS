import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/clients/providers/clients_provider.dart';
import 'features/projects/providers/projects_provider.dart';
import 'features/quotations/providers/quotations_provider.dart';
import 'features/invoices/providers/invoices_provider.dart';
import 'features/treasury/providers/treasury_provider.dart';
import 'features/projects/providers/project_funds_provider.dart';
import 'features/projects/providers/project_purchases_provider.dart';
import 'features/projects/providers/project_expenses_provider.dart';
import 'features/projects/providers/project_documents_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/inventory/providers/catalog_provider.dart';
import 'features/memos/providers/memos_provider.dart';
import 'services/http_server/http_server_provider.dart';
import 'services/google_drive/backup_provider.dart';
import 'core/theme/theme_provider.dart';
import 'features/settings/screens/setup_wizard_screen.dart';
import 'features/auth/screens/pin_screen.dart';
import 'core/layout/main_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ClientsProvider()),
        ChangeNotifierProvider(create: (_) => ProjectsProvider()),
        ChangeNotifierProvider(create: (_) => QuotationsProvider()),
        ChangeNotifierProvider(create: (_) => InvoicesProvider()),
        ChangeNotifierProvider(create: (_) => TreasuryProvider()),
        ChangeNotifierProvider(create: (_) => ProjectFundsProvider()),
        ChangeNotifierProvider(create: (_) => ProjectPurchasesProvider()),
        ChangeNotifierProvider(create: (_) => ProjectExpensesProvider()),
        ChangeNotifierProvider(create: (_) => ProjectDocumentsProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => MemosProvider()),
        ChangeNotifierProvider(create: (_) => HttpServerProvider()),
        ChangeNotifierProvider(create: (_) => BackupProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MyBmsApp(),
    ),
  );
}

class MyBmsApp extends StatelessWidget {
  const MyBmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, SettingsProvider>(
      builder: (context, themeProvider, settingsProvider, child) {
        return MaterialApp(
          title: 'My BMS',
          debugShowCheckedModeBanner: false,
          theme: themeProvider.getTheme(primaryColor: settingsProvider.brandColor),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl, // RTL for Arabic interface
              child: child!,
            );
          },
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('ar', 'AE'), // Arabic locale
            Locale('en', 'US'),
          ],
          locale: const Locale('ar', 'AE'),
          home: Consumer2<AuthProvider, SettingsProvider>(
            builder: (context, auth, settings, child) {
              if (!auth.isInitialized || settings.isLoading) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!auth.isAuthenticated) {
                return const PinScreen();
              }
              
              bool isSetupCompleted = settings.getSetting('is_setup_completed', 'false') == 'true';
              if (!isSetupCompleted) {
                return const SetupWizardScreen();
              }
              
              return const MainLayout();
            },
          ),
        );
      },
    );
  }
}
