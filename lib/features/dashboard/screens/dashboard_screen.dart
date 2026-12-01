import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../treasury/providers/treasury_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../projects/providers/project_purchases_provider.dart';
import '../../projects/providers/project_expenses_provider.dart';
import '../../projects/providers/project_funds_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../invoices/screens/invoices_screen.dart';
import '../../projects/screens/project_workspace_screen.dart';
import '../../clients/screens/client_details_screen.dart';

import 'activity_log_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProjectsProvider>(context, listen: false).fetchProjects();
      Provider.of<ClientsProvider>(context, listen: false).fetchClients();
      Provider.of<TreasuryProvider>(context, listen: false).fetchTransactions();
      Provider.of<InvoicesProvider>(context, listen: false).fetchInvoices();
      Provider.of<ProjectPurchasesProvider>(context, listen: false).fetchAllPurchases();
      Provider.of<ProjectExpensesProvider>(context, listen: false).fetchAllExpenses();
      Provider.of<ProjectFundsProvider>(context, listen: false).fetchAllFunds();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final currency = Provider.of<SettingsProvider>(context).getSetting('currency', 'USD');
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My BMS', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode),
            onPressed: () {
              themeProvider.toggleDarkMode();
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ActivityLogScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Refresh logic
          },
          child: ListView(
            padding: const EdgeInsets.all(16.0),
          children: [
            _buildWelcomeCard(currency),
            const SizedBox(height: 20),
            _buildFinancialSummary(currency),
            const SizedBox(height: 20),
            _buildSectionTitle('تنبيهات اليوم'),
            _buildAlertsSection(),
            const SizedBox(height: 20),
            _buildSectionTitle('المشاريع النشطة'),
            _buildActiveProjects(),
            const SizedBox(height: 20),
            _buildSectionTitle('أحدث العملاء'),
            _buildRecentClients(),
            const SizedBox(height: 20),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildWelcomeCard(String currency) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade800, Colors.blue.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'مرحباً، مدير النظام',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                currency,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialSummary(String currency) {
    return Consumer4<TreasuryProvider, InvoicesProvider, ProjectPurchasesProvider, ProjectExpensesProvider>(
      builder: (context, treasury, invoicesProv, purchasesProv, expensesProv, child) {
        
        final totalInvoices = invoicesProv.invoices.where((inv) => inv.currency.isEmpty || inv.currency == currency).fold(0.0, (sum, inv) => sum + inv.totalAmount);
        final totalPurchases = purchasesProv.purchases.fold(0.0, (sum, pur) => sum + pur.totalCost);
        final totalExpenses = expensesProv.expenses.fold(0.0, (sum, exp) => sum + exp.amount);
        
        final netProfit = totalInvoices - totalPurchases - totalExpenses;

        return GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.4,
          children: [
            _buildFinanceCard('رصيد الخزينة ($currency)', treasury.currentBalance.toStringAsFixed(2), Icons.account_balance_wallet, Colors.green),
            _buildFinanceCard('إجمالي الفواتير ($currency)', totalInvoices.toStringAsFixed(2), Icons.receipt_long, Colors.blue),
            _buildFinanceCard('التكاليف والمصروفات', (totalPurchases + totalExpenses).toStringAsFixed(2), Icons.trending_down, Colors.red),
            _buildFinanceCard('صافي الربح المتوقع', netProfit.toStringAsFixed(2), Icons.attach_money, Colors.purple),
          ],
        );
      },
    );
  }

  Widget _buildFinanceCard(String title, String amount, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildAlertsSection() {
    return Consumer2<InvoicesProvider, ProjectFundsProvider>(
      builder: (context, invoicesProv, fundsProv, child) {
        
        int overdueInvoices = 0;
        final now = DateTime.now();
        for (var inv in invoicesProv.invoices) {
          if (inv.status != 'paid' && inv.dueDate != null) {
            try {
              final dueDate = DateTime.parse(inv.dueDate!);
              if (dueDate.isBefore(now)) overdueInvoices++;
            } catch (_) {}
          }
        }

        return FutureBuilder<double>(
          future: fundsProv.getRemainingAdvances(),
          builder: (context, snapshot) {
            double totalLoans = snapshot.data ?? 0.0;
            List<Widget> alerts = [];

            if (overdueInvoices > 0) {
              alerts.add(
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  color: Colors.red.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: const Icon(Icons.warning_amber_rounded, color: Colors.red),
                    title: Text('$overdueInvoices فواتير غير مدفوعة متأخرة', style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const InvoicesScreen(filterUnpaid: true)));
                    },
                  ),
                )
              );
            }

            if (totalLoans > 0) {
              alerts.add(
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  color: Colors.orange.shade50,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: const Icon(Icons.monetization_on, color: Colors.orange),
                    title: Text('يوجد سلف متبقية مسجلة بقيمة ${totalLoans.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      _showRepayFundDialog(context);
                    },
                  ),
                )
              );
            }

            if (alerts.isEmpty) {
              return const Center(child: Text('لا توجد تنبيهات حالياً', style: TextStyle(color: Colors.grey)));
            }

            return Column(children: alerts);
          },
        );
      },
    );
  }

  Widget _buildActiveProjects() {
    return Consumer2<ProjectsProvider, ClientsProvider>(
      builder: (context, projectsProv, clientsProv, child) {
        final activeProjects = projectsProv.projects.where((p) => p.status != 'completed').take(3).toList();
        
        if (activeProjects.isEmpty) {
          return const Center(child: Text('لا توجد مشاريع نشطة.'));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: activeProjects.length,
          itemBuilder: (context, index) {
            final project = activeProjects[index];
            final clientName = clientsProv.clients.firstWhere(
              (c) => c.id == project.clientId,
              orElse: () => throw Exception(),
            ).name;

            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProjectWorkspaceScreen(
                        projectId: project.id,
                        projectName: project.name,
                        clientName: clientName,
                      ),
                    ),
                  );
                },
                contentPadding: const EdgeInsets.all(12),
                title: Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('العميل: $clientName'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    project.status == 'lead' ? 'فرصة بيعية' : project.status,
                    style: const TextStyle(color: Colors.blue, fontSize: 12),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRecentClients() {
    return Consumer<ClientsProvider>(
      builder: (context, clientsProv, child) {
        final recentClients = clientsProv.clients.take(3).toList();
        
        if (recentClients.isEmpty) {
          return const Center(child: Text('لا يوجد عملاء حتى الآن.'));
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: recentClients.length,
          itemBuilder: (context, index) {
            final client = recentClients[index];
            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ClientDetailsScreen(client: client),
                    ),
                  );
                },
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.shade100,
                  child: const Icon(Icons.business, color: Colors.blue),
                ),
                title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(client.company ?? 'بدون شركة'),
              ),
            );
          },
        );
      },
    );
  }

  void _showRepayFundDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return const AlertDialog(
          title: Text('سداد السلف غير متوفر هنا', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('الرجاء التوجه لمساحة عمل المشروع لسداد السلف الخاصة به بشكل دقيق، حيث يرتبط السداد برقم السلفة الخاصة بالمشروع.'),
        );
      },
    );
  }
}

