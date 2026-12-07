import 'package:flutter/material.dart';
import 'dart:convert';
import '../../../core/database/database_helper.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/theme/theme_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/project_model.dart';
import '../providers/projects_provider.dart';
import '../providers/project_expenses_provider.dart';
import 'project_workspace_screen.dart';
import 'project_create_sheet.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String _search = '', _filter = 'الكل';
  String? _loadError;
  Map<String,List<int>> _taskCounts = {};
  static const _filters = ['الكل', 'قيد التنفيذ', 'مسودة / عرض سعر', 'مكتمل', 'متأخر'];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }
  Future<void> _refresh() async {
    try {
      await Future.wait([
        context.read<ProjectsProvider>().fetchProjects(),
        context.read<ClientsProvider>().fetchClients(),
        context.read<InvoicesProvider>().fetchInvoices(),
        context.read<ProjectExpensesProvider>().fetchAllExpenses(),
      ]);
      final db = await DatabaseHelper.instance.database;
      final taskRows = await db.query('project_workspace_entries', where: 'kind = ?', whereArgs: ['tasks']);
      final taskCounts = <String,List<int>>{};
      for (final r in taskRows) {
        final counts = taskCounts.putIfAbsent(r['project_id'] as String, () => [0,0]);
        counts[0]++;
        if ((jsonDecode(r['payload'] as String) as Map)['done'] == true) counts[1]++;
      }
      if (mounted) setState(() { _loadError = null; _taskCounts = taskCounts; });
    } catch (_) {
      if (mounted) setState(() => _loadError = 'تعذر تحميل البيانات، اسحب لإعادة المحاولة');
    }
  }
  bool _late(ProjectModel p) {
    final date = DateTime.tryParse(p.timelineEndDate ?? '');
    final today = DateUtils.dateOnly(DateTime.now());
    return date != null && date.isBefore(today) && !['completed', 'cancelled', 'lost'].contains(p.status);
  }
  String _status(ProjectModel p) => switch (p.status) {
    'lead' => 'بانتظار الموافقة', 'won' => 'معتمد', 'in_progress' => 'قيد التنفيذ',
    'completed' => 'مكتمل', 'lost' => 'مرفوض', 'cancelled' => 'ملغي', _ => p.status,
  };
  String _client(ProjectModel p) {
    for (final c in context.read<ClientsProvider>().clients) {
      if (c.id == p.clientId) return c.name;
    }
    return 'عميل غير متاح';
  }
  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsProvider>();
    context.watch<ClientsProvider>();
    context.watch<InvoicesProvider>();
    context.watch<ProjectExpensesProvider>();
    final dark = context.watch<ThemeProvider>().isDarkMode;
    final overdue = projects.projects.where(_late).toList();
    final list = projects.projects.where((p) {
      final matchesSearch = '${p.name} ${_client(p)}'.toLowerCase().contains(_search.toLowerCase().trim());
      final matchesFilter = switch (_filter) {
        'قيد التنفيذ' => p.status == 'in_progress',
        'مسودة / عرض سعر' => p.status == 'lead',
        'مكتمل' => p.status == 'completed',
        'متأخر' => _late(p), _ => true,
      };
      return matchesSearch && matchesFilter;
    }).toList();
    return Theme(data: BmsDesign.theme(dark, brand: BmsDesign.primaryOf(context)), child: Builder(builder: (context) => Scaffold(
      appBar: AppBar(
        leading: Padding(padding: const EdgeInsets.all(10), child: CircleAvatar(
          backgroundColor: BmsDesign.tintOf(context), child: Text('م', style: TextStyle(color: BmsDesign.primaryOf(context), fontWeight: FontWeight.w800)))),
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('نظام إدارة الأعمال • BMS', style: TextStyle(fontSize: 10)),
          Text('إدارة المشاريع', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        ]),
        actions: [
          IconButton(tooltip: 'تبديل المظهر', onPressed: () => context.read<ThemeProvider>().toggleDarkMode(), icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined)),
          IconButton(tooltip: 'تنبيهات التسليم', onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true,
            builder: (_) => SafeArea(child: ListView(shrinkWrap: true, children: [
              const ListTile(title: Text('تنبيهات تسليم المشاريع')),
              if (overdue.isEmpty) const ListTile(title: Text('لا توجد مشاريع متأخرة')),
              ...overdue.map((p) => ListTile(title: Text(p.name), subtitle: Text('التسليم: ${p.timelineEndDate?.split('T').first}'),
                onTap: () { Navigator.pop(context); _open(p); })),
            ]))), icon: Badge(isLabelVisible: overdue.isNotEmpty, smallSize: 7, child: const Icon(Icons.notifications_none))),
        ],
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), sliver: SliverToBoxAdapter(child: Column(children: [
          LayoutBuilder(builder: (context, constraints) => Wrap(spacing: 10, runSpacing: 10, children: [
            _metric(context, 'إجمالي المشاريع', projects.projects.length, Icons.folder_outlined, constraints.maxWidth),
            _metric(context, 'قيد التنفيذ', projects.projects.where((p) => p.status == 'in_progress').length, Icons.timelapse, constraints.maxWidth),
            _metric(context, 'بانتظار الموافقة', projects.projects.where((p) => p.status == 'lead').length, Icons.hourglass_empty, constraints.maxWidth),
            _metric(context, 'مكتمل', projects.projects.where((p) => p.status == 'completed').length, Icons.task_alt, constraints.maxWidth),
          ])),
          const SizedBox(height: 16),
          TextField(onChanged: (value) => setState(() => _search = value), decoration: InputDecoration(
            hintText: 'بحث باسم المشروع أو العميل...', hintStyle: const TextStyle(fontSize: 12), prefixIcon: const Icon(Icons.search),
            isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 10), filled: true, fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _border(context))))),
          const SizedBox(height: 10),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: _filters.map((f) => Padding(
            padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(label: Text(f, style: const TextStyle(fontSize: 11)),
              selected: _filter == f, onSelected: (_) => setState(() => _filter = f), selectedColor: BmsDesign.tintOf(context),
              labelStyle: TextStyle(color: _filter == f ? BmsDesign.primaryOf(context) : null), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))).toList())),
          const SizedBox(height: 12),
          if (_loadError != null) Text(_loadError!),
        ]))),
        if (projects.isLoading) const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('لا توجد مشاريع مطابقة')))
        else SliverPadding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), sliver: SliverList(delegate: SliverChildBuilderDelegate(
          (context, i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _card(context, list[i])), childCount: list.length))),
      ])),
      floatingActionButton: FloatingActionButton.extended(backgroundColor: BmsDesign.primaryOf(context), foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () async { await showProjectCreateSheet(context); if (mounted) await _refresh(); },
        icon: const Icon(Icons.add), label: const Text('مشروع جديد')),
    )));
  }
  Color _border(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? BmsDesign.darkBorder : BmsDesign.lightBorder;
  Widget _metric(BuildContext c, String label, int value, IconData icon, double width) => Container(
    width: (width - 10) / 2, padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Theme.of(c).colorScheme.surface, border: Border.all(color: _border(c)), borderRadius: BorderRadius.circular(16)),
    child: Row(children: [Icon(icon, color: BmsDesign.primaryOf(context), size: 22), const SizedBox(width: 8), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(fontSize: 10))]))]));
  Future<void> _open(ProjectModel p) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ProjectWorkspaceScreen(projectId: p.id, projectName: p.name, clientName: _client(p))));
    if (mounted) await _refresh();
  }
  Widget _card(BuildContext c, ProjectModel p) {
    final primaryCurrency = context.read<SettingsProvider>().getSetting('currency','USD');
    final invoices = context.read<InvoicesProvider>().invoices.where((i) => i.projectId == p.id && (i.currency.isEmpty || i.currency == primaryCurrency));
    final invoiced = invoices.fold(0.0, (s, i) => s + i.totalAmount);
    final collected = invoices.fold(0.0, (s, i) => s + i.paidAmount);
    final expenses = context.read<ProjectExpensesProvider>().expenses.where((e) => e.projectId == p.id).fold(0.0, (s, e) => s + e.amount);
    final currency = context.read<SettingsProvider>().getSetting('currency', 'USD');
    String money(double n) => '${n.toStringAsFixed(2)} $currency';
    final counts = _taskCounts[p.id] ?? [0,0];
    final progress = p.status == 'completed' ? 1.0 : counts[0] > 0 ? counts[1]/counts[0] : 0.0;
    final color = _late(p) ? const Color(0xFFF43F5E) : BmsDesign.primaryOf(context);
    return Material(color: Theme.of(c).colorScheme.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: _border(c))),
      clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => _open(p), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_client(p), style: const TextStyle(fontSize: 11, color: Colors.grey)), const SizedBox(height: 4),
          Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ])), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(20)),
          child: Text(_late(p) ? 'متأخر' : _status(p), style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)))]),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: BmsDesign.primaryOf(context).withValues(alpha: .06), borderRadius: BorderRadius.circular(14)), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('الميزانية / القيمة', style: TextStyle(fontSize: 10)),
            Text(p.budget != null ? money(p.budget!) : 'غير محددة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            Text('الفواتير: ${money(invoiced)}', style: const TextStyle(fontSize: 10)),
          ])), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('المصروفات / المحصل', style: TextStyle(fontSize: 10)),
            Text(money(expenses), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            Text('المحصل: ${money(collected)}', style: TextStyle(fontSize: 10, color: BmsDesign.primaryOf(context))),
          ])),
        ])),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('نسبة الإنجاز', style: TextStyle(fontSize: 11)),
          Text(counts[0] == 0 && p.status != 'completed' ? 'غير مسجلة' : ((progress*100).toStringAsFixed(0) + '%'), style: const TextStyle(fontSize: 11))]),
        const SizedBox(height: 6),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(minHeight: 8, value: progress,
          color: BmsDesign.primaryOf(context), backgroundColor: _border(c))),
        const SizedBox(height: 14),
        Row(children: [const Icon(Icons.calendar_today_outlined, size: 14), const SizedBox(width: 6),
          Expanded(child: Text('التسليم: ${p.timelineEndDate?.split('T').first ?? 'غير محدد'}', style: const TextStyle(fontSize: 10))),
          const Tooltip(message: 'مدير المشروع غير معيّن', child: CircleAvatar(radius: 14, child: Icon(Icons.person_outline, size: 16))),
        ]),
      ]))));
  }
}



