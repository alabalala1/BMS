import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:my_erp_andriod/core/layout/navigation_state.dart';
import 'package:my_erp_andriod/core/theme/theme_provider.dart';
import 'package:my_erp_andriod/features/auth/providers/auth_provider.dart';
import 'package:my_erp_andriod/features/clients/models/client_model.dart';
import 'package:my_erp_andriod/features/clients/providers/clients_provider.dart';
import 'package:my_erp_andriod/features/dashboard/screens/dashboard_screen.dart';
import 'package:my_erp_andriod/features/invoices/models/invoice_model.dart';
import 'package:my_erp_andriod/features/invoices/providers/invoices_provider.dart';
import 'package:my_erp_andriod/features/projects/models/project_model.dart';
import 'package:my_erp_andriod/features/projects/models/project_item_model.dart';
import 'package:my_erp_andriod/features/projects/models/project_expense_model.dart';
import 'package:my_erp_andriod/features/projects/providers/projects_provider.dart';
import 'package:my_erp_andriod/features/projects/providers/project_purchases_provider.dart';
import 'package:my_erp_andriod/features/projects/providers/project_expenses_provider.dart';
import 'package:my_erp_andriod/features/projects/providers/project_funds_provider.dart';
import 'package:my_erp_andriod/features/settings/providers/settings_provider.dart';
import 'package:my_erp_andriod/features/treasury/providers/treasury_provider.dart';

class _Theme extends ChangeNotifier implements ThemeProvider {
  @override
  bool isDarkMode;
  _Theme(this.isDarkMode);
  @override
  Future<void> toggleDarkMode() async { isDarkMode = !isDarkMode; notifyListeners(); }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Settings extends ChangeNotifier implements SettingsProvider {
  @override
  final settings = {'currency':'USD','secondary_currency':'SAR','exchange_rate':'3.75'};
  @override
  String getSetting(String key, String fallback) => settings[key] ?? fallback;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Projects extends ChangeNotifier implements ProjectsProvider {
  @override
  final projects = [ProjectModel(id:'project',clientId:'missing-client',name:'مشروع تجريبي')];
  int refreshes = 0;
  @override
  Future<void> fetchProjects() async { refreshes++; }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Clients extends ChangeNotifier implements ClientsProvider {
  @override
  final clients = <ClientModel>[];
  @override
  Future<void> fetchClients() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Invoices extends ChangeNotifier implements InvoicesProvider {
  @override
  final invoices = [
    InvoiceModel(id:'overdue',projectId:'project',totalAmount:2000,currency:'USD',dueDate:'2020-01-01'),
    InvoiceModel(id:'foreign',projectId:'project',totalAmount:9000,currency:'SAR',status:'paid'),
  ];
  @override
  Future<void> fetchInvoices() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Purchases extends ChangeNotifier implements ProjectPurchasesProvider {
  @override
  final purchases = [ProjectItemModel(id:'purchase',projectId:'project',qty:1,unitCost:50,totalCost:50)];
  @override
  Future<void> fetchAllPurchases() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Expenses extends ChangeNotifier implements ProjectExpensesProvider {
  @override
  final expenses = [ProjectExpenseModel(id:'expense',projectId:'project',description:'نقل',amount:100,type:'other')];
  @override
  Future<void> fetchAllExpenses() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Funds extends ChangeNotifier implements ProjectFundsProvider {
  @override
  Future<void> fetchAllFunds() async {}
  @override
  Future<double> getRemainingAdvances() async => amount;
  double amount = 98;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Treasury extends ChangeNotifier implements TreasuryProvider {
  @override
  double get currentBalance => 800;
  @override
  Future<void> fetchTransactions() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Auth extends ChangeNotifier implements AuthProvider {
  bool loggedOut = false;
  @override
  void logout() { loggedOut = true; notifyListeners(); }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
class _Fixture {
  final theme = _Theme(false), settings = _Settings(), projects = _Projects(), invoices = _Invoices(), auth = _Auth(), funds = _Funds();
  Widget app({double scale = 1}) => MultiProvider(providers: [
    ChangeNotifierProvider<ThemeProvider>.value(value:theme),
    ChangeNotifierProvider<SettingsProvider>.value(value:settings),
    ChangeNotifierProvider<ProjectsProvider>.value(value:projects),
    ChangeNotifierProvider<ClientsProvider>(create:(_)=>_Clients()),
    ChangeNotifierProvider<InvoicesProvider>.value(value:invoices),
    ChangeNotifierProvider<ProjectPurchasesProvider>(create:(_)=>_Purchases()),
    ChangeNotifierProvider<ProjectExpensesProvider>(create:(_)=>_Expenses()),
    ChangeNotifierProvider<ProjectFundsProvider>.value(value:funds),
    ChangeNotifierProvider<TreasuryProvider>(create:(_)=>_Treasury()),
    ChangeNotifierProvider<AuthProvider>.value(value:auth),
  ], child: MaterialApp(builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(scale)),child:Directionality(textDirection:TextDirection.rtl,child:child!)),home:const DashboardScreen()));
}
void main() {
  testWidgets('Dashboard keeps source totals and changes display currency only', (tester) async {
    final fixture = _Fixture();
    await tester.pumpWidget(fixture.app()); await tester.pumpAndSettle();
    expect(find.text('800.00'),findsOneWidget);
    expect(find.text('2000.00'),findsOneWidget);
    expect(find.text('150.00'),findsOneWidget);
    expect(find.text('1850.00'),findsOneWidget);
    await tester.tap(find.byTooltip('عملة عرض المؤشرات')); await tester.pumpAndSettle();
    await tester.tap(find.text('SAR • العملة الثانوية')); await tester.pumpAndSettle();
    expect(find.text('3000.00'),findsOneWidget);
    expect(find.text('7500.00'),findsOneWidget);
    expect(fixture.settings.settings['currency'],'USD');
    expect(fixture.invoices.invoices.first.totalAmount,2000);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Unread alerts clear when opened and return when alerts change', (tester) async {
    final fixture=_Fixture();
    await tester.pumpWidget(fixture.app()); await tester.pumpAndSettle();
    Badge badge()=>tester.widget<Badge>(find.byKey(const ValueKey('dashboard-unread')));
    expect(badge().isLabelVisible,isTrue);
    await tester.tap(find.byTooltip('التنبيهات')); await tester.pumpAndSettle();
    expect(badge().isLabelVisible,isFalse);
    await tester.tap(find.text('إغلاق')); await tester.pumpAndSettle();
    fixture.invoices.invoices.add(InvoiceModel(id:'new',projectId:'project',totalAmount:50,dueDate:'2020-01-01'));
    fixture.invoices.notifyListeners(); await tester.pumpAndSettle();
    expect(badge().isLabelVisible,isTrue);
    fixture.funds.amount = 55;
    fixture.funds.notifyListeners(); await tester.pumpAndSettle();
    expect(find.textContaining('55.00 USD'), findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final dark in [false,true]) {
    testWidgets('Dashboard fits a small RTL screen with large text: dark=$dark', (tester) async {
      tester.view.physicalSize=const Size(320,640); tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
      final fixture=_Fixture();fixture.theme.isDarkMode=dark;
      await tester.pumpWidget(fixture.app(scale:2)); await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      await tester.scrollUntilVisible(find.text('مشروع تجريبي'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('العميل: غير محدد'),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Theme and logout buttons call the existing providers', (tester) async {
    final fixture=_Fixture();await tester.pumpWidget(fixture.app());await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('تبديل المظهر'));await tester.pumpAndSettle();
    expect(fixture.theme.isDarkMode,isTrue);
    await tester.tap(find.byTooltip('تسجيل الخروج'));await tester.pumpAndSettle();expect(fixture.auth.loggedOut,isTrue);
  });
}

