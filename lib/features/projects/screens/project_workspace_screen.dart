import 'package:flutter/material.dart';
import 'dart:convert';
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

  String get currency => Provider.of<SettingsProvider>(context, listen: false)
      .getSetting('currency', 'USD');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 9, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
      appBar: AppBar(
        title: const Text('مساحة عمل المشروع',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'تعديل المشروع',
            onPressed: () {
              final project = Provider.of<ProjectsProvider>(context, listen: false)
                  .projects.firstWhere((p) => p.id == widget.projectId);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CreateProjectScreen(existingProject: project),
                ),
              );
            },
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildProjectHeader(),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: Colors.blue,
              labelColor: Colors.blue,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(text: 'نظرة عامة'),
                Tab(text: 'الجدول الزمني'),
                Tab(text: 'التمويل'),
                Tab(text: 'المشتريات'),
                Tab(text: 'المصاريف'),
                Tab(text: 'العروض'),
                Tab(text: 'الفواتير'),
                Tab(text: 'الوثائق'),
                Tab(text: 'الشبكة'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildTimelineTab(),
                  _buildFinanceTab(),
                  _buildPurchasesTab(),
                  _buildExpensesTab(),
                  _buildQuotationsTab(),
                  _buildInvoicesTab(),
                  _buildDocumentsTab(),
                  NetworkTab(projectId: widget.projectId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectHeader() {
    return Consumer2<ProjectsProvider, ClientsProvider>(
      builder: (context, projectsProv, clientsProv, child) {
        final project = projectsProv.projects.firstWhere(
          (p) => p.id == widget.projectId,
          orElse: () => throw Exception('Project not found'),
        );
        final client = clientsProv.clients.firstWhere(
          (c) => c.id == project.clientId,
          orElse: () => throw Exception('Client not found'),
        );

        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(16),
          color: isDark ? Colors.grey.shade900 : Colors.blue.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (newStatus) {
                      Provider.of<ProjectsProvider>(context, listen: false)
                          .updateProjectStatus(project.id, newStatus);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'lead', child: Text('فرصة بيعية')),
                      PopupMenuItem(value: 'won', child: Text('مشروع معتمد')),
                      PopupMenuItem(value: 'lost', child: Text('مرفوض')),
                      PopupMenuItem(
                          value: 'in_progress', child: Text('قيد التنفيذ')),
                      PopupMenuItem(value: 'completed', child: Text('مكتمل')),
                      PopupMenuItem(value: 'cancelled', child: Text('ملغي')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.grey.shade800
                            : Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _getLocalizedStatus(project.status),
                            style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_drop_down,
                              color: Colors.blue, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(client.name,
                      style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  const SizedBox(width: 16),
                  if (client.phone != null && client.phone!.isNotEmpty) ...[
                    const Icon(Icons.phone, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(client.phone!,
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 14)),
                  ]
                ],
              ),
              const SizedBox(height: 16),
              _buildTimelineProgressBar(project),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            CreateQuotationScreen(initialProjectId: project.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.request_quote),
                  label: const Text('إنشاء عرض سعر'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Consumer5<
        ProjectsProvider,
        InvoicesProvider,
        ProjectExpensesProvider,
        ProjectPurchasesProvider,
        ProjectFundsProvider>(
      builder: (context, projectsProv, invoicesProv, expensesProv,
          purchasesProv, fundsProv, child) {
        final project = projectsProv.projects.firstWhere(
          (p) => p.id == widget.projectId,
          orElse: () => throw Exception(),
        );

        final projectInvoices = invoicesProv.invoices
            .where((inv) => inv.projectId == widget.projectId);

        final totalInvoicesAmount =
            projectInvoices.fold(0.0, (sum, item) => sum + item.totalAmount);
        final totalCollected =
            projectInvoices.fold(0.0, (sum, item) => sum + item.paidAmount);

        final expenses =
            expensesProv.expenses.fold(0.0, (sum, item) => sum + item.amount);
        final purchases = purchasesProv.purchases
            .fold(0.0, (sum, item) => sum + item.totalCost);
        final totalCosts = expenses + purchases;

        final externalLoans = fundsProv.funds
            .where((f) => f.fundType == 'external_loan')
            .fold(0.0, (sum, item) => sum + item.amount) - _totalRepayments;

        final netProfit = totalInvoicesAmount - totalCosts;
        final profitMargin = totalInvoicesAmount > 0
            ? ((netProfit / totalInvoicesAmount) * 100).toStringAsFixed(1)
            : '0.0';

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.5,
              children: [
                _buildStatCard('إجمالي الفواتير',
                    totalInvoicesAmount.toStringAsFixed(2), Colors.blue),
                _buildStatCard('إجمالي المحصل',
                    totalCollected.toStringAsFixed(2), Colors.green),
                _buildStatCard('التكاليف والمشتريات',
                    totalCosts.toStringAsFixed(2), Colors.red),
                _buildStatCard('الربح المتوقع', netProfit.toStringAsFixed(2),
                    Colors.purple),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('هامش الربح المتوقع',
                    style: TextStyle(color: Colors.grey, fontSize: 14)),
                trailing: Text('$profitMargin%',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.purple)),
              ),
            ),
            if (externalLoans > 0) ...[
              const SizedBox(height: 16),
              Card(
                color: isDark
                    ? Colors.orange.shade900.withValues(alpha: 0.3)
                    : Colors.orange.shade50,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _showRepayProjectLoanDialog(context, fundsProv);
                  },
                  child: ListTile(
                  leading:
                      const Icon(Icons.monetization_on, color: Colors.orange),
                  title: Text('سلف خارجية (التزامات)',
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold)),
                  trailing: Text(
                      '${externalLoans.toStringAsFixed(2)} $currency',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.orange)),
                ),
              ),
              ),
            ],
            const SizedBox(height: 16),
            const Text('ملاحظات المشروع',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color:
                        isDark ? Colors.grey.shade700 : Colors.grey.shade300),
              ),
              child: Text(
                project.notes != null && project.notes!.isNotEmpty
                    ? project.notes!
                    : 'لا توجد ملاحظات للمشروع.',
              ),
            ),
            const SizedBox(height: 24),
            const Text('إجراءات سريعة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('إضافة مشتريات'),
                  avatar: const Icon(Icons.shopping_cart, size: 16),
                  onPressed: () {
                    _tabController.animateTo(2); // Switch to Purchases tab
                  },
                ),
                ActionChip(
                  label: const Text('تسجيل مصروف'),
                  avatar: const Icon(Icons.money_off, size: 16),
                  onPressed: () {
                    _tabController.animateTo(3); // Switch to expenses tab
                  },
                ),
                ActionChip(
                  label: const Text('إنشاء وثيقة'),
                  avatar: const Icon(Icons.description, size: 16),
                  onPressed: () {
                    _tabController.animateTo(6);
                  },
                ),
              ],
            )
          ],
        );
      },
    );
  }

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
                                        ? Colors.blue.shade900
                                        : Colors.blue.shade50)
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
                                    ? Colors.blue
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
                    backgroundColor: Colors.blue,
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
    return Consumer<QuotationsProvider>(
      builder: (context, provider, child) {
        final projectQuotes = provider.quotations
            .where((q) => q.projectId == widget.projectId)
            .toList();

        if (projectQuotes.isEmpty) {
          return _buildEmptyState(
            icon: Icons.request_quote_outlined,
            title: 'لا توجد عروض أسعار',
            subtitle: 'لم تقم بإنشاء أي عروض أسعار لهذا المشروع بعد.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: projectQuotes.length,
          itemBuilder: (context, index) {
            final q = projectQuotes[index];
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.orange.shade50,
                  child: const Icon(Icons.request_quote, color: Colors.orange),
                ),
                title: Text('عرض سعر #${q.id.substring(0, 6)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'التاريخ: ${q.createdAt?.split('T')[0] ?? ''} • الحالة: ${q.status}'),
                trailing: Text(
                    '${q.calculatedTotal.toStringAsFixed(2)} $currency',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        fontSize: 16)),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          QuotationDetailsScreen(quotation: q),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInvoicesTab() {
    return Consumer<InvoicesProvider>(
      builder: (context, provider, child) {
        final projectInvoices = provider.invoices
            .where((inv) => inv.projectId == widget.projectId)
            .toList();

        if (projectInvoices.isEmpty) {
          return _buildEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'لا توجد فواتير',
            subtitle: 'لم تقم بإنشاء أو استيراد أي فواتير لهذا المشروع بعد.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: projectInvoices.length,
          itemBuilder: (context, index) {
            final inv = projectInvoices[index];
            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.shade50,
                  child: const Icon(Icons.receipt_long, color: Colors.blue),
                ),
                title: Text('فاتورة #${inv.id.substring(0, 6)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'تاريخ الإصدار: ${inv.createdAt?.split('T')[0] ?? ''} • الحالة: ${inv.status}'),
                trailing: Text(
                    '${inv.totalAmount.toStringAsFixed(2)} $currency',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        fontSize: 16)),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => InvoiceDetailsScreen(invoice: inv),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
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
            Text('المنصرم: $elapsedDays يوم', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade700)),
            Text('المتبقي: $remainingDays يوم', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.orange.shade100,
            color: Colors.blue.shade700,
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
              backgroundColor: Colors.blue,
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

