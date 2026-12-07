import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/layout/navigation_state.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/theme/theme_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../clients/screens/client_details_screen.dart';
import '../../invoices/models/invoice_model.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../invoices/screens/invoices_screen.dart';
import '../../projects/providers/projects_provider.dart';
import '../../projects/providers/project_purchases_provider.dart';
import '../../projects/providers/project_expenses_provider.dart';
import '../../projects/providers/project_funds_provider.dart';
import '../../projects/screens/project_workspace_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/screens/settings_screen.dart';
import '../../treasury/providers/treasury_provider.dart';
import 'activity_log_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _advances = 0;
  ProjectFundsProvider? _funds;
  int _advanceGeneration = 0;
  bool _refreshing = true;
  bool _secondary = false;
  String? _refreshError;
  String? _viewedAlerts;
  static const _rose = Color(0xFFF43F5E);
  static const _amber = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    _funds = context.read<ProjectFundsProvider>();
    _funds!.addListener(_fundsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _funds?.removeListener(_fundsChanged);
    super.dispose();
  }

  void _fundsChanged() {
    _reloadAdvances().catchError((Object error) {
      if (mounted) { setState(() => _refreshError = 'تعذر تحديث بيانات السلف'); }
    });
  }

  Future<void> _reloadAdvances() async {
    final generation = ++_advanceGeneration;
    final value = await _funds!.getRemainingAdvances();
    if (mounted && generation == _advanceGeneration) { setState(() => _advances = value); }
  }

  Future<void> _refresh() async {
    final funds = context.read<ProjectFundsProvider>();
    try {
      await Future.wait([
        context.read<ProjectsProvider>().fetchProjects(),
        context.read<ClientsProvider>().fetchClients(),
        context.read<TreasuryProvider>().fetchTransactions(),
        context.read<InvoicesProvider>().fetchInvoices(),
        context.read<ProjectPurchasesProvider>().fetchAllPurchases(),
        context.read<ProjectExpensesProvider>().fetchAllExpenses(),
        funds.fetchAllFunds(),
      ]);
      await _reloadAdvances();
      if (mounted) {
        setState(() { _refreshing = false; _refreshError = null; });
      }
    } catch (_) {
      if (mounted) {
        setState(() { _refreshing = false; _refreshError = 'تعذر تحديث البيانات، اسحب لإعادة المحاولة'; });
      }
    }
  }

  List<InvoiceModel> get _overdue {
    final now = DateTime.now();
    return context.read<InvoicesProvider>().invoices.where((invoice) {
      final due = DateTime.tryParse(invoice.dueDate ?? '');
      return invoice.status != 'paid' && due != null && due.isBefore(now);
    }).toList();
  }

  String get _primary => context.read<SettingsProvider>().getSetting('currency', 'USD');
  String get _secondaryCode => context.read<SettingsProvider>().getSetting('secondary_currency', 'USD');
  double? get _configuredRate {
    final rate = double.tryParse(context.read<SettingsProvider>().getSetting('exchange_rate', ''));
    return rate != null && rate.isFinite && rate > 0 ? rate : null;
  }
  bool get _canConvert => _secondaryCode.isNotEmpty && _secondaryCode != _primary && _configuredRate != null;
  String get _displayCurrency => _secondary && _canConvert ? _secondaryCode : _primary;
  double get _multiplier => _secondary && _canConvert ? _configuredRate! : 1;
  String _figure(double amount) => (amount * _multiplier).toStringAsFixed(2);
  String get _alertSignature {
    final ids = _overdue.map((i) => i.id).toList()..sort();
    return '${ids.join(',')}|${_advances.toStringAsFixed(2)}';
  }
  Color _border(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? BmsDesign.darkBorder : BmsDesign.lightBorder;

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) { await _refresh(); }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    context.watch<SettingsProvider>();
    context.watch<InvoicesProvider>();
    context.watch<ProjectsProvider>();
    context.watch<ClientsProvider>();
    context.watch<TreasuryProvider>();
    context.watch<ProjectPurchasesProvider>();
    context.watch<ProjectExpensesProvider>();
    final hasAlerts = _overdue.isNotEmpty || _advances > 0;
    final unread = hasAlerts && _viewedAlerts != _alertSignature;
    return Theme(data: BmsDesign.theme(theme.isDarkMode, brand: BmsDesign.primaryOf(context)), child: Builder(builder: (c) => Scaffold(
      appBar: AppBar(
        leading: Padding(padding: const EdgeInsets.all(8), child: Container(
          decoration: BoxDecoration(color: BmsDesign.tintOf(context), borderRadius: BorderRadius.circular(14)),
          child: Icon(Icons.view_in_ar_rounded, color: BmsDesign.primaryOf(context), size: 24))),
        titleSpacing: 4,
        title: const Text('My BMS', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'تبديل المظهر', onPressed: theme.toggleDarkMode,
            icon: Icon(theme.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined)),
          IconButton(tooltip: 'التنبيهات', onPressed: () => _notifications(c), icon: Badge(
            key: const ValueKey('dashboard-unread'), isLabelVisible: unread, smallSize: 7, backgroundColor: _rose,
            child: const Icon(Icons.notifications_none_rounded))),
          IconButton(tooltip: 'تسجيل الخروج', style: IconButton.styleFrom(backgroundColor: _rose.withValues(alpha: .10)),
            onPressed: () => context.read<AuthProvider>().logout(), icon: const Icon(Icons.logout_rounded, color: _rose)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: RefreshIndicator(onRefresh: _refresh, child: ListView(
        physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
          _welcome(c), const SizedBox(height: 20),
          if (_refreshing) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
          if (_refreshError != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_refreshError!, style: const TextStyle(color: _rose))),
          _financialSummary(c),
          if (_secondary && _canConvert) Padding(padding: const EdgeInsets.only(top: 8), child: Text('عرض تقديري بسعر التحويل المسجل: 1 $_primary = ${_configuredRate!} $_secondaryCode', style: const TextStyle(fontSize: 10, color: Colors.grey))),
          const SizedBox(height: 20), _section('تنبيهات اليوم'), _alerts(c),
          const SizedBox(height: 20), _section('المشاريع النشطة', onAll: () => bmsNavigationIndex.value = 1),
          _projects(c), const SizedBox(height: 20), _section('أحدث العملاء'), _clients(c),
        ]))),
    )));
  }

  Widget _welcome(BuildContext c) {
    final now = DateTime.now();
    final date = '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
      gradient: LinearGradient(colors: [BmsDesign.primaryOf(context), BmsDesign.deepOf(context)], begin: Alignment.topRight, end: Alignment.bottomLeft),
      borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: BmsDesign.primaryOf(context).withValues(alpha: .18), blurRadius: 20, offset: const Offset(0, 8))]),
      child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('مرحباً، مدير النظام', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 10), Row(children: [const Icon(Icons.calendar_today_outlined, color: Colors.white70, size: 14), const SizedBox(width: 6),
          Flexible(child: Text(date, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white70, fontSize: 12)))]),
      ])), const SizedBox(width: 12),
      Material(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(20), child: PopupMenuButton<String>(
        tooltip: 'عملة عرض المؤشرات', onSelected: (value) async {
          if (value == 'settings') { await _open(const SettingsScreen()); }
          else { setState(() => _secondary = value == 'secondary'); }
        }, itemBuilder: (_) => [
          PopupMenuItem(value: 'primary', child: Text('$_primary • العملة الأساسية')),
          if (_secondaryCode != _primary && _secondaryCode.isNotEmpty) PopupMenuItem(value: 'secondary', enabled: _canConvert, child: Text('$_secondaryCode • العملة الثانوية')),
          const PopupMenuDivider(), const PopupMenuItem(value: 'settings', child: Text('إعدادات العملة')),
        ], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_displayCurrency, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 12)),
          const Icon(Icons.expand_more, color: Colors.white, size: 18),
        ])))),
    ]));
  }

  Widget _financialSummary(BuildContext c) {
    final invoices = context.read<InvoicesProvider>().invoices.where((i) => i.currency.isEmpty || i.currency == _primary);
    final total = invoices.fold(0.0, (sum, i) => sum + i.totalAmount);
    final costs = context.read<ProjectPurchasesProvider>().purchases.fold(0.0, (sum, p) => sum + p.totalCost)
      + context.read<ProjectExpensesProvider>().expenses.fold(0.0, (sum, e) => sum + e.amount);
    return LayoutBuilder(builder: (c, constraints) => GridView.count(
      crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: ((constraints.maxWidth - 12) / 2) / (156 + (MediaQuery.textScalerOf(c).scale(12) - 12) * 6),
      children: [
        _kpi(c, 'treasury', 'رصيد الخزينة ($_displayCurrency)', context.read<TreasuryProvider>().currentBalance, Icons.account_balance_wallet_outlined, BmsDesign.primaryOf(context)),
        _kpi(c, 'invoices', 'إجمالي الفواتير ($_displayCurrency)', total, Icons.receipt_long_outlined, const Color(0xFF0EA5E9)),
        _kpi(c, 'costs', 'التكاليف والمصروفات', costs, Icons.trending_down_rounded, _rose),
        _kpi(c, 'profit', 'صافي الربح المتوقع', total - costs, Icons.monetization_on_outlined, const Color(0xFFA855F7), primaryFigure: true),
      ]));
  }
  Widget _kpi(BuildContext c, String id, String label, double amount, IconData icon, Color color, {bool primaryFigure = false}) => Container(
    key: ValueKey('kpi-$id'), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Theme.of(c).colorScheme.surface,
      border: Border.all(color: _border(c)), borderRadius: BorderRadius.circular(22)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
      const SizedBox(height: 6), Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Theme.of(c).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6), Align(alignment: AlignmentDirectional.centerStart, child: FittedBox(fit: BoxFit.scaleDown, child: Text(_figure(amount), textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: primaryFigure ? BmsDesign.primaryOf(context) : Theme.of(c).colorScheme.onSurface)))),
    ]));

  Widget _section(String label, {VoidCallback? onAll}) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [
    Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
    if (onAll != null) TextButton(onPressed: onAll, child: Text('عرض الكل', style: TextStyle(fontSize: 12, color: BmsDesign.primaryOf(context)))),
  ]));

  Widget _alerts(BuildContext c, {VoidCallback? beforeTap}) => Column(children: [
    if (_overdue.isNotEmpty) _alert(c, 'overdue-alert', _rose, Icons.warning_amber_rounded, '${_overdue.length} فواتير غير مدفوعة متأخرة',
      () { beforeTap?.call(); _open(const InvoicesScreen(filterUnpaid: true, filterOverdue: true)); }),
    if (_advances > 0) _alert(c, 'advances-alert', _amber, Icons.payments_outlined, 'يوجد سلف متبقية مسجلة بقيمة ${_figure(_advances)} $_displayCurrency', () { beforeTap?.call(); _showRepayFundDialog(c); }),
    if (_overdue.isEmpty && _advances <= 0) Padding(padding: const EdgeInsets.all(16), child: Text(_refreshing ? 'جارٍ تحميل التنبيهات...' : 'لا توجد تنبيهات حالياً', style: const TextStyle(color: Colors.grey, fontSize: 12))),
  ]);
  Widget _alert(BuildContext c, String id, Color color, IconData icon, String message, VoidCallback tap) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Material(
    key: ValueKey(id), color: color.withValues(alpha: Theme.of(c).brightness == Brightness.dark ? .14 : .08), borderRadius: BorderRadius.circular(16),
    child: InkWell(borderRadius: BorderRadius.circular(16), onTap: tap, child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
      Icon(icon, color: color, size: 22), const SizedBox(width: 10), Expanded(child: Text(message, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800))),
      const SizedBox(width: 8), Icon(Icons.chevron_left_rounded, color: color, size: 20),
    ])))));

  Future<void> _notifications(BuildContext c) async {
    setState(() => _viewedAlerts = _alertSignature);
    await showModalBottomSheet<void>(context: c, useSafeArea: true, showDragHandle: true, builder: (sheet) => Theme(data: Theme.of(c), child: SingleChildScrollView(
      padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _section('تنبيهات اليوم'), _alerts(c, beforeTap: () => Navigator.pop(sheet)),
        TextButton.icon(onPressed: () { Navigator.pop(sheet); _open(const ActivityLogScreen()); }, icon: const Icon(Icons.history), label: const Text('سجل النشاط')),
        TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('إغلاق')),
      ]))));
  }

  Widget _projects(BuildContext c) {
    final projects = context.read<ProjectsProvider>().projects.where((p) => p.status != 'completed').take(3).toList();
    final clients = context.read<ClientsProvider>().clients;
    if (projects.isEmpty) { return const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد مشاريع نشطة.', style: TextStyle(color: Colors.grey))); }
    return Column(children: projects.map((p) {
      final matches = clients.where((client) => client.id == p.clientId);
      final name = matches.isEmpty ? 'غير محدد' : matches.first.name;
      final status = {'lead':'فرصة بيعية','won':'معتمد','in_progress':'قيد التنفيذ','completed':'مكتمل','lost':'مرفوض','cancelled':'ملغي'}[p.status] ?? p.status;
      return Padding(padding: const EdgeInsets.only(bottom: 12), child: Material(color: Theme.of(c).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _border(c))), clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: () => _open(ProjectWorkspaceScreen(projectId: p.id, projectName: p.name, clientName: name)), child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text('العميل: $name', style: TextStyle(fontSize: 11, color: Theme.of(c).colorScheme.onSurfaceVariant))])),
          const SizedBox(width: 10), Flexible(child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: BmsDesign.primaryOf(context).withValues(alpha: .10), borderRadius: BorderRadius.circular(20)), child: Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: BmsDesign.primaryOf(context))))),
        ])))));
    }).toList());
  }

  Widget _clients(BuildContext c) {
    final clients = context.read<ClientsProvider>().clients.take(3).toList();
    if (clients.isEmpty) { return const Padding(padding: EdgeInsets.all(16), child: Text('لا يوجد عملاء حتى الآن.', style: TextStyle(color: Colors.grey))); }
    return Column(children: clients.map((client) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Material(
      color: Theme.of(c).colorScheme.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: _border(c))), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: () => _open(ClientDetailsScreen(client: client)), child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: BmsDesign.primaryOf(context).withValues(alpha: .10), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.business_outlined, color: BmsDesign.primaryOf(context), size: 20)),
        const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(client.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          if ((client.company ?? '').isNotEmpty) Text(client.company!, style: const TextStyle(fontSize: 10, color: Colors.grey))])),
        const Icon(Icons.chevron_left_rounded, size: 20, color: Colors.grey),
      ])))))).toList());
  }

  void _showRepayFundDialog(BuildContext c) => showDialog<void>(context: c, builder: (dialog) => AlertDialog(
    title: const Text('سداد السلف'), content: const Text('اختر المشروع ثم افتح العهد ← التمويل والسلف والسداد لتسجيل السداد على السلفة الصحيحة.'),
    actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('إغلاق')), FilledButton(onPressed: () { Navigator.pop(dialog); bmsNavigationIndex.value = 1; }, child: const Text('عرض المشاريع'))],
  ));
}


