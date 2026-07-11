import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/clients_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../invoices/screens/invoice_details_screen.dart';
import '../../invoices/models/invoice_model.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../projects/models/project_model.dart';
import '../models/client_model.dart';
import 'client_details_screen.dart';
import 'add_client_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  String _sortCriteria = 'name';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ClientsProvider>(context, listen: false).fetchClients();
      Provider.of<ProjectsProvider>(context, listen: false).fetchProjects();
      Provider.of<InvoicesProvider>(context, listen: false).fetchInvoices();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? null : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('متابعة العملاء والمشاريع', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'ترتيب',
            onSelected: (val) {
              setState(() {
                _sortCriteria = val;
              });
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'name', child: Text('الاسم أبجدياً')),
              const PopupMenuItem(value: 'highest_dues', child: Text('الأعلى مديونية')),
              const PopupMenuItem(value: 'projects_count', child: Text('الأكثر مشاريع')),
            ],
          )
        ],
      ),
      body: Consumer3<ClientsProvider, ProjectsProvider, InvoicesProvider>(
        builder: (context, clientsProv, projectsProv, invoicesProv, child) {
          if (clientsProv.isLoading || projectsProv.isLoading || invoicesProv.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (clientsProv.clients.isEmpty) {
            return const Center(child: Text('لا يوجد عملاء حالياً.'));
          }

          final currency = Provider.of<SettingsProvider>(context, listen: false).getSetting('currency', 'USD');

          var sortedClients = List<ClientModel>.from(clientsProv.clients);
          
          if (_searchQuery.isNotEmpty) {
            sortedClients = sortedClients.where((c) {
              final q = _searchQuery.toLowerCase();
              return c.name.toLowerCase().contains(q) || 
                     (c.company != null && c.company!.toLowerCase().contains(q)) ||
                     (c.phone != null && c.phone!.contains(q));
            }).toList();
          }

          if (_sortCriteria == 'name') {
            sortedClients.sort((a, b) => a.name.compareTo(b.name));
          } else if (_sortCriteria == 'projects_count') {
            sortedClients.sort((a, b) {
              int countA = projectsProv.projects.where((p) => p.clientId == a.id).length;
              int countB = projectsProv.projects.where((p) => p.clientId == b.id).length;
              return countB.compareTo(countA);
            });
          } else if (_sortCriteria == 'highest_dues') {
            sortedClients.sort((a, b) {
              double getDues(ClientModel c) {
                var cProjs = projectsProv.projects.where((p) => p.clientId == c.id);
                double sum = 0;
                for (var p in cProjs) {
                  var invs = invoicesProv.invoices.where((i) => i.projectId == p.id);
                  for (var i in invs) {
                    sum += (i.totalAmount - i.paidAmount);
                  }
                }
                return sum;
              }
              return getDues(b).compareTo(getDues(a));
            });
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'بحث باسم العميل، الشركة، أو الهاتف...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey.shade800 : Colors.white,
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: sortedClients.length,
                  itemBuilder: (context, index) {
              final client = sortedClients[index];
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

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ClientDetailsScreen(client: client)),
                  );
                },
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.blue.withValues(alpha: 0.1),
                              child: const Icon(Icons.person, color: Colors.blue),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(client.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  Text(client.phone ?? 'لا يوجد هاتف', style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ),
                              if (client.phone != null && client.phone!.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.wechat, color: Colors.green, size: 30),
                                  tooltip: 'مراسلة عبر واتساب',
                                  onPressed: () async {
                                    String cleanPhone = client.phone!.replaceAll(RegExp(r'[^\d+]'), '');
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
                                  },
                                ),
                          ],
                        ),
                      if (clientProjects.isEmpty) ...[
                         const Padding(
                           padding: EdgeInsets.only(top: 16.0),
                           child: Text('لا توجد مشاريع مسجلة لهذا العميل.', style: TextStyle(color: Colors.grey)),
                         )
                      ] else ...[
                        const SizedBox(height: 16),
                        ...clientProjects.map((project) => _buildProjectCard(context, project, invoicesProv.invoices, currency)),
                      ]
                    ],
                  ),
                ),
              ),
            );
          },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddClientScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('عميل جديد'),
      ),
    );
  }

  Widget _buildProjectCard(BuildContext context, ProjectModel project, List<InvoiceModel> allInvoices, String currency) {
    final projectInvoices = allInvoices.where((i) => i.projectId == project.id).toList();
    
    // We don't have exact paid amount per invoice loaded in this provider easily without payments,
    // wait, we do not fetch payments per invoice globally in InvoicesProvider. 
    // We only fetch payments inside InvoiceDetailsScreen.
    // However, the InvoiceModel has a status ('paid', 'partially_paid', 'unpaid') and totalAmount.
    // To be accurate about "paid amount" we might just list the unpaid invoices and total amount.
    // Let's filter unpaid/partially paid invoices.
    
    final unpaidInvoices = projectInvoices.where((i) => i.status != 'paid').toList();
    
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade800 : Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade700 : Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.folder_open, size: 20, color: Colors.blue),
              const SizedBox(width: 8),
              Expanded(child: Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: project.status == 'completed' ? Colors.green.shade100 : Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  project.status,
                  style: TextStyle(
                    fontSize: 12,
                    color: project.status == 'completed' ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('عدد الفواتير: ${projectInvoices.length}', style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.blue.shade300 : Colors.blue.shade800)),
          if (unpaidInvoices.isEmpty && projectInvoices.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8.0),
              child: Text('جميع الفواتير مسددة بالكامل ✔️', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            ),
          if (unpaidInvoices.isNotEmpty) ...[
            const Divider(),
            const Text('الفواتير المستحقة (المتأخرات):', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            const SizedBox(height: 8),
            ...unpaidInvoices.map((inv) {
              String shortId = inv.id.length > 6 ? inv.id.substring(0, 6).toUpperCase() : inv.id.toUpperCase();
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('INV-$shortId | الإجمالي: ${inv.totalAmount.toStringAsFixed(2)} $currency', style: const TextStyle(fontSize: 13)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => InvoiceDetailsScreen(invoice: inv)),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      minimumSize: const Size(0, 32),
                    ),
                    child: const Text('سداد', style: TextStyle(fontSize: 12)),
                  ),
                ],
              );
            }),
          ]
        ],
      ),
    );
  }
}
