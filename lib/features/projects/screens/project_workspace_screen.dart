import 'package:flutter/material.dart';
import 'dart:convert';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../../../core/widgets/document_preview_screen.dart';
import '../../../core/utils/pdf_helper.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/layout/navigation_state.dart';
import '../../invoices/screens/create_invoice_screen.dart';
import '../models/project_document_model.dart';
import 'workspace_entries.dart';
import 'package:provider/provider.dart';
import '../models/project_model.dart';
import '../providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../settings/providers/settings_provider.dart';

import '../../quotations/screens/create_quotation_screen.dart';
import '../../quotations/providers/quotations_provider.dart';
import '../../quotations/screens/quotation_details_screen.dart';
import '../../invoices/screens/invoice_details_screen.dart';
import '../providers/project_funds_provider.dart';
import '../providers/project_purchases_provider.dart';
import '../providers/project_expenses_provider.dart';
import '../providers/project_documents_provider.dart';
import 'create_document_screen.dart';
import 'tabs/network_tab.dart';
import 'create_project_screen.dart';

class ProjectWorkspaceScreen extends StatefulWidget {
  final String projectId;
  final String projectName;
  final String clientName;

  const ProjectWorkspaceScreen({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.clientName,
  });

  @override
  State<ProjectWorkspaceScreen> createState() => _ProjectWorkspaceScreenState();
}

class _ProjectWorkspaceScreenState extends State<ProjectWorkspaceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  double _totalRepayments = 0.0;
  int _taskCount = 0, _taskDone = 0;
  final _entryKeys = {for (final kind in ['boq','stock','tasks','custody','reports','meetings']) kind: GlobalKey<WorkspaceEntriesState>()};
  static const _tabs = ['نظرة عامة','تقدير التكلفة','عروض الأسعار','الفواتير','المشتريات','المصروفات','المخازن','المهام','العهد','المستندات','التقارير','الاجتماعات'];
  Future<void> _progress() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('project_workspace_entries', where: 'project_id = ? AND kind = ?', whereArgs: [widget.projectId, 'tasks']);
    if (mounted) setState(() { _taskCount = rows.length; _taskDone = rows.where((r) => (jsonDecode(r['payload'] as String) as Map)['done'] == true).length; });
  }
  WorkspaceEntries _entries(String kind, String title) => WorkspaceEntries(key: _entryKeys[kind], projectId: widget.projectId, kind: kind, title: title, currency: currency, onChanged: () { if(kind == 'tasks') _progress(); });
  Future<void> _utility(String title, Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(title)), body: page)));
    if (mounted) _progress();
  }
  void _chooseTab() => showModalBottomSheet<void>(context: context, showDragHandle: true, useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (c) => GridView.builder(shrinkWrap: true, padding: const EdgeInsets.all(16), itemCount: _tabs.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisExtent: 72, crossAxisSpacing: 8, mainAxisSpacing: 8),
      itemBuilder: (_, i) => OutlinedButton(onPressed: () { _tabController.animateTo(i); Navigator.pop(c); }, child: Text(_tabs[i], textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)))));
  Future<void> _newQuote() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CreateQuotationScreen(initialProjectId: widget.projectId)));
    if (mounted) context.read<QuotationsProvider>().fetchQuotations();
  }
  Future<void> _newInvoice() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CreateInvoiceScreen(initialProjectId: widget.projectId)));
    if (mounted) context.read<InvoicesProvider>().fetchInvoices();
  }
  Future<void> _newDocument() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CreateDocumentScreen(projectId: widget.projectId)));
    if (mounted) context.read<ProjectDocumentsProvider>().fetchProjectDocuments(widget.projectId);
  }
  Widget? _contextAction() {
    final index = _tabController.index;
    const labels = {1:'إضافة بند',2:'عرض سعر جديد',3:'فاتورة جديدة',4:'إضافة مشتريات',5:'تسجيل مصروف',6:'إضافة رصيد',7:'مهمة جديدة',8:'عهدة جديدة',9:'مستند جديد',10:'تقرير جديد',11:'اجتماع جديد'};
    if (!labels.containsKey(index)) return null;
    return FloatingActionButton.extended(onPressed: () {
      switch(index) {
        case 1: _entryKeys['boq']!.currentState?.addOrEdit(); break;
        case 2: _newQuote(); break;
        case 3: _newInvoice(); break;
        case 4: _showAddManualPurchaseDialog(context); break;
        case 5: _showAddExpenseDialog(context); break;
        case 6: _entryKeys['stock']!.currentState?.addOrEdit(); break;
        case 7: _entryKeys['tasks']!.currentState?.addOrEdit(); break;
        case 8: _entryKeys['custody']!.currentState?.addOrEdit(); break;
        case 9: _newDocument(); break;
        case 10: _entryKeys['reports']!.currentState?.addOrEdit(); break;
        case 11: _entryKeys['meetings']!.currentState?.addOrEdit(); break;
      }
    }, icon: const Icon(Icons.add), label: Text(labels[index]!));
  }


  String get currency => Provider.of<SettingsProvider>(context, listen: false)
      .getSetting('currency', 'USD');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 12, vsync: this);
    _tabController.addListener(() { if (mounted) setState(() {}); });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _progress();
      Provider.of<ProjectsProvider>(context, listen: false).fetchProjects();
      Provider.of<ClientsProvider>(context, listen: false).fetchClients();
      Provider.of<InvoicesProvider>(context, listen: false).fetchInvoices();
      Provider.of<QuotationsProvider>(context, listen: false).fetchQuotations();
      final fundsProv = Provider.of<ProjectFundsProvider>(context, listen: false);
      fundsProv.fetchFundsForProject(widget.projectId).then((_) async {
        final rep = await fundsProv.getProjectRepayments(widget.projectId);
        if (mounted) {
          setState(() {
            _totalRepayments = rep;
          });
        }
      });
      Provider.of<ProjectPurchasesProvider>(context, listen: false)
          .fetchProjectPurchases(widget.projectId);
      Provider.of<ProjectExpensesProvider>(context, listen: false)
          .fetchProjectExpenses(widget.projectId);
      Provider.of<ProjectDocumentsProvider>(context, listen: false)
          .fetchProjectDocuments(widget.projectId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: _buildProjectHeader(), actions: [
        IconButton(tooltip: 'تعديل المشروع', icon: const Icon(Icons.edit_outlined), onPressed: () async {
          final projects = context.read<ProjectsProvider>().projects.where((p) => p.id == widget.projectId);
          if(projects.isEmpty) return;
          await Navigator.push(context, MaterialPageRoute(builder: (_) => CreateProjectScreen(existingProject: projects.first)));
          if(mounted) context.read<ProjectsProvider>().fetchProjects();
        }),
      ]),
      body: SafeArea(child: Column(children: [
        Row(children: [
          TextButton.icon(onPressed: _chooseTab, icon: const Icon(Icons.grid_view_rounded,size:18), label: const Text('الكل')),
          Expanded(child: TabBar(controller: _tabController, isScrollable: true, tabAlignment: TabAlignment.start,
            dividerHeight: 0, indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(color: BmsDesign.tintOf(context),borderRadius: BorderRadius.circular(12)),
            labelColor: BmsDesign.primaryOf(context), unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
            labelStyle: const TextStyle(fontFamily:'Cairo',fontSize:12,fontWeight:FontWeight.w800),
            tabs: _tabs.map((t)=>Tab(text:t)).toList())),
        ]),
        const SizedBox(height:8),
        Expanded(child: TabBarView(controller:_tabController, children:[
          _buildOverviewTab(), _entries('boq','تقدير التكلفة'), _buildQuotationsTab(), _buildInvoicesTab(), _buildPurchasesTab(), _buildExpensesTab(),
          Column(children:[TextButton.icon(onPressed:()=>_utility('الشبكة',NetworkTab(projectId:widget.projectId)),icon:const Icon(Icons.router_outlined),label:const Text('إدارة أجهزة الشبكة')),Expanded(child:_entries('stock','المخازن'))]),
          _entries('tasks','المهام'),
          Column(children:[TextButton.icon(onPressed:()=>_utility('التمويل والسلف',_buildFinanceTab()),icon:const Icon(Icons.account_balance_outlined),label:const Text('التمويل والسلف والسداد')),Expanded(child:_entries('custody','العهد'))]),
          _buildDocumentsTab(), _buildReportsTab(), _entries('meetings','الاجتماعات'),
        ])),
      ])),
      floatingActionButton:_contextAction(),
      bottomNavigationBar:BottomNavigationBar(currentIndex:1,type:BottomNavigationBarType.fixed,selectedItemColor:BmsDesign.primaryOf(context),
        selectedLabelStyle:const TextStyle(fontFamily:'Cairo',fontSize:10),unselectedLabelStyle:const TextStyle(fontFamily:'Cairo',fontSize:10),
        items:bmsNavigationItems,onTap:(index){bmsNavigationIndex.value=index;Navigator.popUntil(context,(route)=>route.isFirst);}),
    );
  }

  Widget _buildProjectHeader() {
    final projects=context.watch<ProjectsProvider>().projects.where((p)=>p.id==widget.projectId);
    final project=projects.isEmpty?null:projects.first;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('PRJ-${widget.projectId.length>6?widget.projectId.substring(0,6).toUpperCase():widget.projectId} • ${widget.clientName}',style:TextStyle(fontSize:10,color:BmsDesign.primaryOf(context)),maxLines:1,overflow:TextOverflow.ellipsis),
      Row(children:[Expanded(child:Text(project?.name??widget.projectName,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800),maxLines:1,overflow:TextOverflow.ellipsis)),
        if(project!=null) PopupMenuButton<String>(tooltip:'حالة المشروع',onSelected:(value)=>context.read<ProjectsProvider>().updateProjectStatus(widget.projectId,value),
          itemBuilder:(_)=>const [PopupMenuItem(value:'lead',child:Text('بانتظار الموافقة')),PopupMenuItem(value:'won',child:Text('معتمد')),PopupMenuItem(value:'in_progress',child:Text('قيد التنفيذ')),PopupMenuItem(value:'completed',child:Text('مكتمل')),PopupMenuItem(value:'cancelled',child:Text('ملغي'))],
          child:BmsBadge(_getLocalizedStatus(project.status))),
      ]),
    ]);
  }

  Widget _buildOverviewTab() {
    final projects=context.watch<ProjectsProvider>().projects.where((p)=>p.id==widget.projectId);
    if(projects.isEmpty)return const Center(child:Text('المشروع غير موجود'));
    final project=projects.first;
    final invoices=context.watch<InvoicesProvider>().invoices.where((i)=>i.projectId==widget.projectId);
    final primary=invoices.where((i)=>i.currency.isEmpty||i.currency==currency);
    final collected=primary.fold(0.0,(s,i)=>s+i.paidAmount);
    final sales=primary.fold(0.0,(s,i)=>s+i.totalAmount);
    final expenses=context.watch<ProjectExpensesProvider>().expenses.where((e)=>e.projectId==widget.projectId).fold(0.0,(s,e)=>s+e.amount);
    final purchases=context.watch<ProjectPurchasesProvider>().purchases.where((e)=>e.projectId==widget.projectId).fold(0.0,(s,e)=>s+e.totalCost);
    final outstanding = context.watch<ProjectFundsProvider>().funds.where((f)=>f.projectId==widget.projectId && f.fundType=='external_loan').fold(0.0,(s,f)=>s+f.amount) - _totalRepayments;
    final progress=project.status=='completed'?1.0:_taskCount>0?_taskDone/_taskCount:0.0;
    return ListView(padding:const EdgeInsets.all(16),children:[
      BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('نسبة الإنجاز',style:TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:12),
        Text(_taskCount==0&&project.status!='completed'?'أضف مهاماً لقياس الإنجاز':'${(progress*100).toStringAsFixed(0)}% • $_taskDone / $_taskCount مهام'),
        const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:progress,minHeight:8,color:BmsDesign.primaryOf(context))),
      ])),
      LayoutBuilder(builder:(context,cs)=>Wrap(spacing:10,runSpacing:10,children:[
        _overviewMetric('الميزانية المعتمدة',project.budget==null?'غير محددة':'${project.budget!.toStringAsFixed(2)} $currency',cs.maxWidth),
        _overviewMetric('المبيعات المحصلة','${collected.toStringAsFixed(2)} $currency',cs.maxWidth),
        _overviewMetric('المصروفات الفعلية','${(expenses+purchases).toStringAsFixed(2)} $currency',cs.maxWidth),
        _overviewMetric('الربح المتوقع','${(sales-expenses-purchases).toStringAsFixed(2)} $currency',cs.maxWidth),
      ])),
      const SizedBox(height:12),
      BmsCard(child:_buildTimelineProgressBar(project)),
      if(outstanding>0) BmsCard(child:ListTile(contentPadding:EdgeInsets.zero,title:const Text('التزامات التمويل المتبقية'),subtitle:Text('${outstanding.toStringAsFixed(2)} $currency'),onTap:()=>_showRepayProjectLoanDialog(context,context.read<ProjectFundsProvider>()))),
      const SizedBox(height:12),const Text('الربح المتوقع = الفواتير ناقص المشتريات والمصروفات المسجلة؛ ليس رصيداً نقدياً.',style:TextStyle(fontSize:11,color:Colors.grey)),
      if(invoices.any((i)=>i.currency.isNotEmpty&&i.currency!=currency)) const Text('المؤشرات أعلاه بعملة التطبيق فقط؛ راجع الفواتير الأخرى بعملتها.',style:TextStyle(fontSize:11)),
      const SizedBox(height:20),const Text('اختصارات دورة المشروع',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18)),const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[
        ActionChip(label:const Text('تقدير التكلفة'),onPressed:()=>_tabController.animateTo(1)),
        ActionChip(label:const Text('عرض سعر'),onPressed:_newQuote),
        ActionChip(label:const Text('فاتورة'),onPressed:_newInvoice),
        ActionChip(label:const Text('المهام'),onPressed:()=>_tabController.animateTo(7)),
        ActionChip(label:const Text('الجدول الزمني'),onPressed:()=>_utility('الجدول الزمني',_buildTimelineTab())),
        ActionChip(label:const Text('التمويل'),onPressed:()=>_utility('التمويل',_buildFinanceTab())),
      ]),
      const SizedBox(height:16),BmsCard(child:Text(project.notes?.isNotEmpty==true?project.notes!:'لا توجد ملاحظات للمشروع')),
    ]);
  }
  Widget _overviewMetric(String title,String value,double width)=>SizedBox(width:(width-10)/2,child:BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(title,style:const TextStyle(fontSize:11)),const SizedBox(height:10),Text(value,style:TextStyle(fontSize:15,fontWeight:FontWeight.w800,color:BmsDesign.primaryOf(context))),
  ])));
  Widget _buildReportsTab()=>Column(children:[
    Padding(padding:const EdgeInsets.all(16),child:_buildStatCard('تقرير المشروع',widget.projectName,BmsDesign.primaryOf(context))),
    FilledButton.icon(onPressed:() async {
      final p=context.read<ProjectsProvider>().projects.firstWhere((p)=>p.id==widget.projectId);
      final invoices=context.read<InvoicesProvider>().invoices.where((i)=>i.projectId==widget.projectId);
      final grouped=<String,double>{};
      for(final inv in invoices){final code=inv.currency.isEmpty?currency:inv.currency;grouped[code]=(grouped[code]??0)+inv.paidAmount;}
      final report=ProjectDocumentModel(id:'report-${widget.projectId}',projectId:widget.projectId,title:'تقرير المشروع: ${p.name}',documentDate:DateTime.now().toIso8601String(),
        content:'العميل: ${widget.clientName}\nالحالة: ${_getLocalizedStatus(p.status)}\nالمهام المكتملة: $_taskDone / $_taskCount\nالمحصل: ${grouped.entries.map((e)=>"${e.value.toStringAsFixed(2)} ${e.key}").join("، ")}\nملاحظات: ${p.notes??""}');
      final settings=context.read<SettingsProvider>().settings;
      await Navigator.push(context,MaterialPageRoute(builder:(_)=>DocumentPreviewScreen(filename:'project-report.pdf',generate:()=>PdfHelper.generateDocumentPdf(report,settings,clientName:widget.clientName))));
    },icon:const Icon(Icons.picture_as_pdf_outlined),label:const Text('معاينة وتصدير تقرير المشروع')),
    Expanded(child:_entries('reports','التقارير')),
  ]);

  Widget _buildStatCard(String title, String value, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildFinanceTab() {
    return Consumer<ProjectFundsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final funds = provider.funds;

        return Column(
          children: [
            Expanded(
              child: funds.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.account_balance_wallet,
                      title: 'لا يوجد تمويل مسجل',
                      subtitle:
                          'قم بإضافة تمويل للمشروع من الخزينة العامة أو كسلفة خارجية.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: funds.length,
                      itemBuilder: (context, index) {
                        final f = funds[index];
                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: f.fundType == 'capital'
                                    ? (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? BmsDesign.primaryOf(context)
                                        : BmsDesign.tintOf(context))
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.orange.shade900
                                        : Colors.orange.shade50),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                f.fundType == 'capital'
                                    ? Icons.account_balance
                                    : Icons.monetization_on,
                                color: f.fundType == 'capital'
                                    ? BmsDesign.primaryOf(context)
                                    : Colors.orange,
                              ),
                            ),
                            title: Text(
                                f.fundType == 'capital'
                                    ? 'من الخزينة العامة'
                                    : 'سلفة خارجية',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                '${f.createdAt?.split('T')[0] ?? ''} ${f.lenderName != null ? "• ${f.lenderName}" : ""}'),
                            trailing: Text(
                                '${f.amount.toStringAsFixed(2)} $currency',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black,
                                    fontSize: 16)),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _showAddFundDialog(context);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('إضافة تمويل'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BmsDesign.primaryOf(context),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            )
          ],
        );
      },
    );
  }

  void _showAddFundDialog(BuildContext context) {
    String selectedType = 'capital';
    final amountController = TextEditingController();
    final lenderController = TextEditingController();

    showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(builder: (context, setState) {
            return AlertDialog(
              title: const Text('إضافة تمويل للمشروع',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration:
                          const InputDecoration(labelText: 'نوع التمويل'),
                      items: const [
                        DropdownMenuItem(
                            value: 'capital', child: Text('من الخزينة العامة')),
                        DropdownMenuItem(
                            value: 'external_loan', child: Text('سلفة خارجية')),
                      ],
                      onChanged: (val) {
                        setState(() {
                          selectedType = val!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: 'المبلغ', prefixText: '$currency '),
                    ),
                    if (selectedType == 'external_loan') ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: lenderController,
                        decoration: const InputDecoration(
                            labelText: 'اسم المقرض / الجهة'),
                      ),
                    ]
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('إلغاء')),
                ElevatedButton(
                  onPressed: () {
                    if (amountController.text.isNotEmpty) {
                      final double amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      if (amount > 0) {
                        Provider.of<ProjectFundsProvider>(context,
                                listen: false)
                            .addFund(
                          widget.projectId,
                          amount,
                          selectedType,
                          selectedType == 'external_loan'
                              ? 'external'
                              : 'internal',
                          selectedType == 'external_loan'
                              ? lenderController.text
                              : null,
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('تم إضافة التمويل بنجاح')));
                      }
                    }
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          });
        });
  }

  Widget _buildPurchasesTab() {
    return Consumer<ProjectPurchasesProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final purchases = provider.purchases;

        return Column(
          children: [
            Expanded(
              child: purchases.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.shopping_cart_outlined,
                      title: 'لا توجد مشتريات مسجلة',
                      subtitle:
                          'يمكنك إضافة مشتريات يدوياً أو استيرادها من عرض سعر معتمد للمشروع.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: purchases.length,
                      itemBuilder: (context, index) {
                        final item = purchases[index];
                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.teal.shade50,
                              child: const Icon(Icons.shopping_bag,
                                  color: Colors.teal),
                            ),
                            title: Text(item.itemName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                'الكمية: ${item.qty} × ${item.unitCost} $currency'),
                            trailing: Text(
                                '${item.totalCost.toStringAsFixed(2)} $currency',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal,
                                    fontSize: 16)),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showAddManualPurchaseDialog(context);
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة يدوية'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _showImportFromQuoteDialog(context);
                      },
                      icon: const Icon(Icons.download),
                      label: const Text('استيراد من عرض'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        );
      },
    );
  }

  void _showAddManualPurchaseDialog(BuildContext context) {
    final nameController = TextEditingController();
    final qtyController = TextEditingController(text: '1');
    final costController = TextEditingController();

    showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: const Text('إضافة مشتريات يدوياً',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'اسم الصنف'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: TextField(
                          controller: qtyController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'الكمية'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: costController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'سعر الوحدة'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء')),
              ElevatedButton(
                onPressed: () {
                  if (nameController.text.isNotEmpty &&
                      costController.text.isNotEmpty) {
                    final qty = double.tryParse(qtyController.text) ?? 1.0;
                    final cost = double.tryParse(costController.text) ?? 0.0;

                    Provider.of<ProjectPurchasesProvider>(context,
                            listen: false)
                        .addManualPurchase(
                      projectId: widget.projectId,
                      customName: nameController.text,
                      qty: qty,
                      unitCost: cost,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('تمت إضافة المشتريات بنجاح')));
                  }
                },
                child: const Text('إضافة'),
              ),
            ],
          );
        });
  }

  void _showImportFromQuoteDialog(BuildContext context) {
    final quotesProv = Provider.of<QuotationsProvider>(context, listen: false);
    final projectQuotes = quotesProv.quotations
        .where((q) => q.projectId == widget.projectId)
        .toList();

    showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: const Text('استيراد من عرض سعر',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              child: projectQuotes.isEmpty
                  ? const Text('لا توجد عروض أسعار مسجلة لهذا المشروع.')
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: projectQuotes.length,
                      itemBuilder: (context, index) {
                        final q = projectQuotes[index];
                        return ListTile(
                          leading: const Icon(Icons.request_quote,
                              color: Colors.orange),
                          title: Text('عرض سعر #${q.id.substring(0, 6)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              '${q.calculatedTotal} $currency - ${q.status}'),
                          trailing: const Icon(Icons.download),
                          onTap: () {
                            Provider.of<ProjectPurchasesProvider>(context,
                                    listen: false)
                                .importFromQuote(widget.projectId, q.id);
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'تم استيراد الأصناف بنجاح كـ مشتريات')));
                          },
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء')),
            ],
          );
        });
  }

  Widget _buildEmptyState(
      {required IconData icon,
      required String title,
      required String subtitle}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54)),
            const SizedBox(height: 8),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildExpensesTab() {
    return Consumer<ProjectExpensesProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final expenses = provider.expenses;

        return Column(
          children: [
            Expanded(
              child: expenses.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.money_off,
                      title: 'لا توجد مصاريف مسجلة',
                      subtitle:
                          'قم بتسجيل المصاريف التشغيلية والإدارية المتعلقة بهذا المشروع.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final exp = expenses[index];
                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.red.shade50,
                              child: const Icon(Icons.money_off,
                                  color: Colors.red),
                            ),
                            title: Text(exp.description,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                '${exp.createdAt?.split('T')[0] ?? ''} • ${exp.type}'),
                            trailing: Text(
                                '${exp.amount.toStringAsFixed(2)} $currency',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                    fontSize: 16)),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _showAddExpenseDialog(context);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('تسجيل مصروف'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            )
          ],
        );
      },
    );
  }

  void _showAddExpenseDialog(BuildContext context) {
    String selectedType = 'تشغيلية';
    final descController = TextEditingController();
    final amountController = TextEditingController();

    final expenseTypes = [
      'أجور وعمالة',
      'مواد ومشتريات',
      'مواصلات ونقل',
      'نثريات',
      'تشغيلية',
      'أخرى'
    ];

    showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(builder: (context, setState) {
            return AlertDialog(
              title: const Text('تسجيل مصروف',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: descController,
                      decoration:
                          const InputDecoration(labelText: 'البيان / الوصف'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: 'المبلغ', prefixText: '$currency '),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration:
                          const InputDecoration(labelText: 'نوع المصروف'),
                      items: expenseTypes.map((type) {
                        return DropdownMenuItem(value: type, child: Text(type));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedType = val!;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('إلغاء')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white),
                  onPressed: () {
                    if (descController.text.isNotEmpty &&
                        amountController.text.isNotEmpty) {
                      final double amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      if (amount > 0) {
                        Provider.of<ProjectExpensesProvider>(context,
                                listen: false)
                            .addExpense(
                          projectId: widget.projectId,
                          description: descController.text,
                          amount: amount,
                          type: selectedType,
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('تم تسجيل المصروف بنجاح')));
                      }
                    }
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          });
        });
  }

  Widget _buildQuotationsTab() {
    final quotes=context.watch<QuotationsProvider>().quotations.where((q)=>q.projectId==widget.projectId).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(16,16,16,90),children:[
      if(quotes.isEmpty)_buildEmptyState(icon:Icons.request_quote_outlined,title:'لا توجد عروض أسعار',subtitle:'أنشئ عرضاً لهذا المشروع'),
      ...quotes.map((q)=>BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text('QUO-${q.id.length>6?q.id.substring(0,6).toUpperCase():q.id}',textDirection:TextDirection.ltr,style:TextStyle(fontWeight:FontWeight.w800,color:BmsDesign.primaryOf(context)))),BmsBadge(q.status=='approved'?'معتمد':q.status=='sent'?'بانتظار العميل':'مسودة')]),
        const SizedBox(height:12),Text('${q.calculatedTotal.toStringAsFixed(2)} ${q.currency.isEmpty?currency:q.currency}',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18)),
        const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[
          OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>QuotationDetailsScreen(quotation:q,initialPreview:true))),icon:const Icon(Icons.description_outlined,size:18),label:const Text('معاينة المستند')),
          FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>QuotationDetailsScreen(quotation:q,initialConvert:true))),child:const Text('تحويل إلى فاتورة')),
          TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>QuotationDetailsScreen(quotation:q))),child:const Text('تفاصيل العرض')),
        ]),
      ]))),
    ]);
  }
  Widget _buildInvoicesTab() {
    final invoices=context.watch<InvoicesProvider>().invoices.where((i)=>i.projectId==widget.projectId).toList();
    return ListView(padding:const EdgeInsets.fromLTRB(16,16,16,90),children:[
      if(invoices.isEmpty)_buildEmptyState(icon:Icons.receipt_long_outlined,title:'لا توجد فواتير',subtitle:'أنشئ فاتورة لهذا المشروع'),
      ...invoices.map((i){final code=i.currency.isEmpty?currency:i.currency;final remaining=(i.totalAmount-i.paidAmount).clamp(0,double.infinity);
        return BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Text('INV-${i.id.length>6?i.id.substring(0,6).toUpperCase():i.id}',textDirection:TextDirection.ltr,style:TextStyle(color:BmsDesign.primaryOf(context),fontWeight:FontWeight.w800))),BmsBadge(remaining<=.005?'مدفوعة':i.paidAmount>0?'جزئية':'غير مدفوعة',color:remaining<=.005?BmsDesign.primaryOf(context):const Color(0xFFF59E0B))]),
          bmsAmountRow('إجمالي الفاتورة','${i.totalAmount.toStringAsFixed(2)} $code'),bmsAmountRow('المدفوع','${i.paidAmount.toStringAsFixed(2)} $code',color:BmsDesign.primaryOf(context)),
          bmsAmountRow('المتبقي للتحصيل','${remaining.toStringAsFixed(2)} $code',color:const Color(0xFFF43F5E)),
          ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('البنود',style:TextStyle(fontSize:12)),children:[
            FutureBuilder(future:context.read<InvoicesProvider>().getInvoiceItems(i.id),builder:(context,snapshot){
              if(!snapshot.hasData)return const LinearProgressIndicator();
              return Column(children:snapshot.data!.map((item)=>ListTile(dense:true,title:Text(item.itemName),subtitle:Text('${item.qty} × ${item.unitPrice.toStringAsFixed(2)}'),trailing:Text('${item.total.toStringAsFixed(2)} $code'))).toList());
            }),
          ]),
          Wrap(spacing:8,runSpacing:8,children:[
            OutlinedButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>InvoiceDetailsScreen(invoice:i,initialPreview:true))),child:const Text('معاينة السند')),
            if(remaining>.005)FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>InvoiceDetailsScreen(invoice:i,initialPayment:true))),child:const Text('تسجيل دفعة')),
            TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>InvoiceDetailsScreen(invoice:i))),child:const Text('تفاصيل الفاتورة')),
          ]),
        ]));
      }),
    ]);
  }

  Widget _buildDocumentsTab() {
    return Consumer<ProjectDocumentsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = provider.documents;

        return Column(
          children: [
            Expanded(
              child: documents.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.description_outlined,
                      title: 'لا توجد وثائق',
                      subtitle: 'قم بإنشاء الوثائق الخاصة بالمشروع وحفظها هنا.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: documents.length,
                      itemBuilder: (context, index) {
                        final doc = documents[index];
                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.purple.shade50,
                              child: const Icon(Icons.description,
                                  color: Colors.purple),
                            ),
                            title: Text(doc.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                'تاريخ الإنشاء: ${doc.createdAt?.split('T')[0] ?? ''}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('حذف الوثيقة',
                                            style:
                                                TextStyle(color: Colors.red)),
                                        content: const Text(
                                            'هل أنت متأكد من رغبتك في حذف هذه الوثيقة؟'),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('إلغاء')),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red,
                                                foregroundColor: Colors.white),
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text('حذف'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await provider.deleteDocument(doc.id);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text(
                                                    'تم حذف الوثيقة بنجاح')));
                                      }
                                    }
                                  },
                                ),
                                const Icon(Icons.arrow_forward_ios,
                                    size: 16, color: Colors.grey),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CreateDocumentScreen(
                                    projectId: widget.projectId,
                                    document: doc,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            CreateDocumentScreen(projectId: widget.projectId),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('إنشاء وثيقة جديدة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildTimelineTab() {
    return Consumer<ProjectsProvider>(
      builder: (context, provider, child) {
        final project = provider.projects.firstWhere(
          (p) => p.id == widget.projectId,
          orElse: () => throw Exception(),
        );

        return _TimelineForm(project: project);
      },
    );
  }

  Widget _buildTimelineProgressBar(ProjectModel project) {
    if (project.timelineStartDate == null || project.timelineEndDate == null) {
      return const SizedBox.shrink();
    }
    
    final start = DateTime.tryParse(project.timelineStartDate!);
    final end = DateTime.tryParse(project.timelineEndDate!);
    
    if (start == null || end == null) return const SizedBox.shrink();

    int totalDays = 0;
    int elapsedDays = 0;
    
    List<int> excludedDaysList = [];
    if (project.timelineType == 'working_days' && project.excludedDays != null) {
      try {
        final decoded = jsonDecode(project.excludedDays!);
        if (decoded is List) {
          excludedDaysList = decoded.map((e) => int.parse(e.toString())).toList();
        }
      } catch (e) {
        debugPrint('Error decoding excluded days: $e');
      }
    }

    final today = DateTime.now();
    // Normalize today to start of day for accurate calculation
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(end.year, end.month, end.day);

    for (var date = normalizedStart; date.isBefore(normalizedEnd) || date.isAtSameMomentAs(normalizedEnd); date = date.add(const Duration(days: 1))) {
      if (!excludedDaysList.contains(date.weekday)) {
        totalDays++;
        if (date.isBefore(normalizedToday) || date.isAtSameMomentAs(normalizedToday)) {
          elapsedDays++;
        }
      }
    }

    if (elapsedDays > totalDays) elapsedDays = totalDays;
    if (elapsedDays < 0) elapsedDays = 0;
    
    final remainingDays = totalDays - elapsedDays;
    final progress = totalDays > 0 ? (elapsedDays / totalDays).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('المنصرم: $elapsedDays يوم', style: TextStyle(fontWeight: FontWeight.bold, color: BmsDesign.primaryOf(context))),
            Text('المتبقي: $remainingDays يوم', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.orange.shade100,
            color: BmsDesign.primaryOf(context),
            minHeight: 12,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  String _getLocalizedStatus(String status) {
    switch (status) {
      case 'lead':
        return 'فرصة بيعية';
      case 'won':
        return 'مشروع معتمد';
      case 'lost':
        return 'مرفوض';
      case 'in_progress':
        return 'قيد التنفيذ';
      case 'completed':
        return 'مكتمل';
      case 'cancelled':
        return 'ملغي';
      default:
        return status;
    }
  }

  void _showRepayProjectLoanDialog(BuildContext context, ProjectFundsProvider fundsProv) {
    final externalLoans = fundsProv.funds.where((f) => f.fundType == 'external_loan').toList();
    if (externalLoans.isEmpty) return;

    final targetFund = externalLoans.first;
    final amountController = TextEditingController();
    String source = 'treasury';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('سداد السلف', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'المبلغ المراد سداده'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: source,
                    items: const [
                      DropdownMenuItem(value: 'treasury', child: Text('من الخزينة')),
                      DropdownMenuItem(value: 'external', child: Text('مصدر خارجي')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() { source = val; });
                    },
                    decoration: const InputDecoration(labelText: 'مصدر السداد'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text) ?? 0.0;
                    if (amount <= 0) return;
                    
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    
                    await fundsProv.repayFund(targetFund.id, amount, source, 'سداد سلفة للمشروع');
                    if (mounted) {
                      final rep = await fundsProv.getProjectRepayments(widget.projectId);
                      setState(() { _totalRepayments = rep; });
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('تم تسجيل السداد بنجاح')),
                    );
                  },
                  child: const Text('سداد'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TimelineForm extends StatefulWidget {
  final dynamic project; // Using dynamic or ProjectModel
  const _TimelineForm({required this.project});

  @override
  State<_TimelineForm> createState() => _TimelineFormState();
}

class _TimelineFormState extends State<_TimelineForm> {
  DateTime? _startDate;
  DateTime? _endDate;
  String _timelineType = 'regular';
  List<int> _excludedDays = [];

  final Map<int, String> _weekDays = {
    6: 'السبت',
    7: 'الأحد',
    1: 'الإثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
  };

  @override
  void initState() {
    super.initState();
    if (widget.project.timelineStartDate != null) {
      _startDate = DateTime.tryParse(widget.project.timelineStartDate!);
    }
    if (widget.project.timelineEndDate != null) {
      _endDate = DateTime.tryParse(widget.project.timelineEndDate!);
    }
    _timelineType = widget.project.timelineType ?? 'regular';
    if (widget.project.excludedDays != null) {
      try {
        final decoded = jsonDecode(widget.project.excludedDays!);
        if (decoded is List) {
          _excludedDays = decoded.map((e) => int.parse(e.toString())).toList();
        }
      } catch (_) {}
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final initialDate = isStart 
        ? (_startDate ?? DateTime.now()) 
        : (_endDate ?? _startDate ?? DateTime.now());
    
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate; // Reset end date if before start
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _saveTimeline() {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء اختيار تاريخ البداية والنهاية')),
      );
      return;
    }

    final excludedStr = jsonEncode(_excludedDays);

    Provider.of<ProjectsProvider>(context, listen: false).updateProjectTimeline(
      widget.project.id,
      _startDate!.toIso8601String(),
      _endDate!.toIso8601String(),
      _timelineType,
      excludedStr,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الجدول الزمني بنجاح')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('نوع الجدول الزمني', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _timelineType,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'regular', child: Text('متصل (حساب جميع الأيام)')),
                    DropdownMenuItem(value: 'working_days', child: Text('مخصص (استثناء أيام محددة)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _timelineType = val;
                      });
                    }
                  },
                ),
                if (_timelineType == 'working_days') ...[
                  const SizedBox(height: 24),
                  const Text('الأيام المستثناة (مثل الجمعة والسبت)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _weekDays.entries.map((entry) {
                      final isSelected = _excludedDays.contains(entry.key);
                      return FilterChip(
                        label: Text(entry.value),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _excludedDays.add(entry.key);
                            } else {
                              _excludedDays.remove(entry.key);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('الفترة الزمنية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(context, true),
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'تاريخ البداية', border: OutlineInputBorder()),
                          child: Text(_startDate != null ? _startDate!.toString().split(' ')[0] : 'اختر التاريخ'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(context, false),
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'تاريخ النهاية', border: OutlineInputBorder()),
                          child: Text(_endDate != null ? _endDate!.toString().split(' ')[0] : 'اختر التاريخ'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _saveTimeline,
            icon: const Icon(Icons.save),
            label: const Text('حفظ الجدول الزمني'),
            style: ElevatedButton.styleFrom(
              backgroundColor: BmsDesign.primaryOf(context),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}



