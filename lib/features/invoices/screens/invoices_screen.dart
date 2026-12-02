import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invoices_provider.dart';
import '../models/invoice_model.dart';
import 'invoice_details_screen.dart';
import 'create_invoice_screen.dart';
import '../../settings/providers/settings_provider.dart';

import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';

class InvoicesScreen extends StatefulWidget {
  final bool filterUnpaid;
  final bool filterOverdue;
  const InvoicesScreen({super.key, this.filterUnpaid = false, this.filterOverdue = false});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<InvoicesProvider>(context, listen: false).fetchInvoices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الفواتير', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // Show filter
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'بحث برقم الفاتورة أو العميل...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
            ),
          ),
          Expanded(
            child: Consumer<InvoicesProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                var invoicesList = provider.invoices;
                if (widget.filterUnpaid) {
                  invoicesList = invoicesList.where((inv) => inv.status != 'paid').toList();
                }

                if (widget.filterOverdue) {
                  final now = DateTime.now();
                  invoicesList = invoicesList.where((invoice) {
                    final due = DateTime.tryParse(invoice.dueDate ?? '');
                    return invoice.status != 'paid' && due != null && due.isBefore(now);
                  }).toList();
                }
                if (invoicesList.isEmpty) {
                  return const Center(child: Text('لا توجد فواتير بعد'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: invoicesList.length,
                  itemBuilder: (context, index) {
                    final invoice = invoicesList[index];
                    return _buildInvoiceCard(context, invoice);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateInvoiceScreen()),
          );
        },
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildInvoiceCard(BuildContext context, InvoiceModel invoice) {
    final currency = invoice.currency.isEmpty ? context.read<SettingsProvider>().getSetting('currency','USD') : invoice.currency;
    String shortId = invoice.id.length > 8 ? invoice.id.substring(0, 8).toUpperCase() : invoice.id.toUpperCase();
    
    Color statusColor = Colors.red;
    String statusText = 'غير مدفوعة';
    if (invoice.status == 'paid') {
      statusColor = Colors.green;
      statusText = 'مدفوعة بالكامل';
    } else if (invoice.status == 'partially_paid') {
      statusColor = Colors.orange;
      statusText = 'دفعة جزئية';
    }

    // Fetch Project and Client Names
    final projectsProv = Provider.of<ProjectsProvider>(context, listen: false);
    final clientsProv = Provider.of<ClientsProvider>(context, listen: false);
    
    String projectName = invoice.projectId;
    String clientName = 'غير محدد';
    try {
      final project = projectsProv.projects.firstWhere((p) => p.id == invoice.projectId);
      projectName = project.name;
      final client = clientsProv.clients.firstWhere((c) => c.id == project.clientId);
      clientName = client.name;
    } catch (_) {}

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => InvoiceDetailsScreen(invoice: invoice)),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#INV-$shortId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(statusText, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.folder, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(projectName, style: TextStyle(color: Colors.grey.shade800, fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(clientName, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            Text(currency, style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMiniStat('الإجمالي', invoice.totalAmount.toStringAsFixed(2)),
                _buildMiniStat('المدفوع', invoice.paidAmount.toStringAsFixed(2), color: Colors.green),
                _buildMiniStat('المتبقي', (invoice.totalAmount-invoice.paidAmount).clamp(0,double.infinity).toStringAsFixed(2), color: Colors.red),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color ?? Colors.black87)),
      ],
    );
  }
}


