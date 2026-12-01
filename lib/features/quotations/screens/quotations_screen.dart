import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/quotations_provider.dart';
import '../models/quotation_model.dart';
import 'create_quotation_screen.dart';
import 'quotation_details_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';

class QuotationsScreen extends StatefulWidget {
  const QuotationsScreen({super.key});

  @override
  State<QuotationsScreen> createState() => _QuotationsScreenState();
}

class _QuotationsScreenState extends State<QuotationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<QuotationsProvider>(context, listen: false).fetchQuotations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currency = Provider.of<SettingsProvider>(context).getSetting('currency', 'USD');

    return Scaffold(
      appBar: AppBar(
        title: const Text('عروض الأسعار', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'بحث برقم العرض، العميل، أو المشروع...',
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
            child: Consumer<QuotationsProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (provider.quotations.isEmpty) {
                  return const Center(child: Text('لا توجد عروض أسعار، أضف عرض جديد'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: provider.quotations.length,
                  itemBuilder: (context, index) {
                    final quotation = provider.quotations[index];
                    return _buildQuotationCard(context, quotation, currency);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateQuotationScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('إنشاء عرض'),
      ),
    );
  }

  Widget _buildQuotationCard(BuildContext context, QuotationModel quotation, String currency) {
    currency = quotation.currency.isEmpty ? currency : quotation.currency;
    String shortId = quotation.id.length > 8 ? quotation.id.substring(0, 8).toUpperCase() : quotation.id.toUpperCase();
    String formattedDate = (quotation.quoteDate ?? quotation.createdAt ?? '').split('T').first;
    
    // Fetch Project and Client Names
    final projectsProv = Provider.of<ProjectsProvider>(context, listen: false);
    final clientsProv = Provider.of<ClientsProvider>(context, listen: false);
    
    String projectName = quotation.projectId;
    String clientName = 'غير محدد';
    try {
      final project = projectsProv.projects.firstWhere((p) => p.id == quotation.projectId);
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
            MaterialPageRoute(builder: (context) => QuotationDetailsScreen(quotation: quotation)),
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
                Text('#QUO-$shortId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: quotation.status == 'draft' ? Colors.orange.shade50 : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    quotation.status == 'draft' ? 'مسودة' : 'نشط', 
                    style: TextStyle(color: quotation.status == 'draft' ? Colors.orange : Colors.green, fontSize: 12, fontWeight: FontWeight.bold)
                  ),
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
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تاريخ العرض', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(formattedDate, style: TextStyle(fontSize: 14, color: Colors.grey.shade800)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('الإجمالي', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text('${quotation.calculatedTotal.toStringAsFixed(2)} $currency', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
                  ],
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

