import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/client_model.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../projects/providers/projects_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../settings/providers/settings_provider.dart';

class ClientDetailsScreen extends StatelessWidget {
  final ClientModel client;

  const ClientDetailsScreen({super.key, required this.client});

  void _launchWhatsApp(BuildContext context, String phone, String msgText) async {
    // Remove any character that is not a digit or '+'
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final msg = Uri.encodeComponent(msgText);
    final url = Uri.parse("https://wa.me/$cleanPhone?text=$msg");
    
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("لا يمكن فتح تطبيق واتساب. تأكد من تثبيته.")));
        }
      }
    } catch (e) {
      if (context.mounted) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("حدث خطأ أثناء فتح الواتساب.")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<ProjectsProvider, InvoicesProvider, SettingsProvider>(
        builder: (context, projectsProv, invoicesProv, settingsProv, child) {
          final currency = settingsProv.getSetting('currency', 'USD');
          final clientProjects = projectsProv.projects.where((p) => p.clientId == client.id).toList();

          double totalDue = 0;
          List<String> unpaidInvoiceIds = [];
          for (var p in clientProjects) {
             var invs = invoicesProv.invoices.where((i) => i.projectId == p.id && i.status != 'paid');
             for (var inv in invs) {
                totalDue += (inv.totalAmount - inv.paidAmount);
                String shortId = inv.id.length > 6 ? inv.id.substring(0, 6).toUpperCase() : inv.id.toUpperCase();
                unpaidInvoiceIds.add('INV-$shortId');
             }
          }

          String msgText;
          if (totalDue > 0) {
             String invList = unpaidInvoiceIds.join('، ');
             msgText = "مرحباً ${client.name}، نود تذكيركم بمراجعة حساباتكم.\nإجمالي المبلغ المتبقي: ${totalDue.toStringAsFixed(2)} $currency\nالفواتير المستحقة: $invList\nشكراً لتعاملكم معنا.";
          } else {
             msgText = "مرحباً ${client.name}، نود شكركم على تعاملكم معنا. ليس عليكم أي مبالغ مستحقة حالياً.";
          }

          return Scaffold(
            backgroundColor: Colors.grey.shade50,
            appBar: AppBar(
              title: Text('تفاصيل العميل: ${client.name}'),
              centerTitle: true,
              actions: [
                if (client.phone != null && client.phone!.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.wechat, color: Colors.green, size: 30),
                    onPressed: () => _launchWhatsApp(context, client.phone!, msgText),
                    tooltip: 'مراسلة عبر واتساب',
                  ),
              ],
            ),
            body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // معلومات العميل
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade300)
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.blue.shade100,
                              child: const Icon(Icons.person, color: Colors.blue, size: 28),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(client.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                  Text(client.company ?? 'بدون شركة', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                                ],
                              ),
                            )
                          ],
                        ),
                        const Divider(height: 32),
                        _buildInfoRow(Icons.phone, 'الهاتف', client.phone ?? "غير محدد"),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'المشاريع والعمليات المالية', 
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo)
                ),
                const SizedBox(height: 12),
                if (clientProjects.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text('لا توجد مشاريع مسجلة لهذا العميل.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                    )
                  )
                else
                  ...clientProjects.map((project) {
                    final projectInvoices = invoicesProv.invoices.where((i) => i.projectId == project.id).toList();
                    double totalAmount = 0;
                    double paidAmount = 0;
                    
                    for (var inv in projectInvoices) {
                      totalAmount += inv.totalAmount;
                      paidAmount += inv.paidAmount;
                    }
                    double remaining = totalAmount - paidAmount;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.blue.shade100)
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.folder_open, color: Colors.blue, size: 28),
                                const SizedBox(width: 8),
                                Expanded(child: Text(project.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: project.status == 'completed' ? Colors.green.shade100 : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    project.status == 'completed' ? 'مكتمل' : project.status,
                                    style: TextStyle(
                                      color: project.status == 'completed' ? Colors.green.shade800 : Colors.orange.shade800,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildFinanceInfo('المستحقات', totalAmount, Colors.blue.shade800, currency),
                                _buildFinanceInfo('المدفوعات', paidAmount, Colors.green.shade700, currency),
                                _buildFinanceInfo('المتبقي', remaining, remaining > 0 ? Colors.red.shade700 : Colors.green.shade700, currency),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
      );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.blueGrey, size: 20),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        Expanded(child: Text(value, style: TextStyle(color: Colors.grey.shade800, fontSize: 15))),
      ],
    );
  }

  Widget _buildFinanceInfo(String title, double amount, Color color, String currency) {
    return Expanded(
      child: Column(
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            amount.toStringAsFixed(2), 
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)
          ),
          Text(
            currency,
            style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 12)
          )
        ],
      ),
    );
  }
}
