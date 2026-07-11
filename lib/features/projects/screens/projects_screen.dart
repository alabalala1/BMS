import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'project_workspace_screen.dart';
import '../providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../models/project_model.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProjectsProvider>(context, listen: false).fetchProjects();
      Provider.of<ClientsProvider>(context, listen: false).fetchClients();
      Provider.of<InvoicesProvider>(context, listen: false).fetchInvoices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المشاريع',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // Show filter bottom sheet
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
                hintText: 'بحث باسم المشروع أو العميل...',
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
            child:
                Consumer3<ProjectsProvider, ClientsProvider, InvoicesProvider>(
              builder:
                  (context, projectsProv, clientsProv, invoicesProv, child) {
                if (projectsProv.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                final projects = projectsProv.projects;
                if (projects.isEmpty) {
                  return const Center(child: Text('لا توجد مشاريع حتى الآن.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: projects.length,
                  itemBuilder: (context, index) {
                    final project = projects[index];
                    final client = clientsProv.clients
                        .firstWhere(
                          (c) => c.id == project.clientId,
                          orElse: () => throw Exception('Client not found'),
                        )
                        .name;

                    final projectInvoices = invoicesProv.invoices
                        .where((inv) => inv.projectId == project.id);
                    final totalInvoicesAmount = projectInvoices.fold(
                        0.0, (sum, item) => sum + item.totalAmount);
                    final totalCollected = projectInvoices.fold(
                        0.0, (sum, item) => sum + item.paidAmount);
                    const expenses = 0.0;

                    return _buildProjectCard(project, client,
                        totalInvoicesAmount, totalCollected, expenses);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectCard(ProjectModel project, String clientName,
      double totalInvoices, double totalCollected, double expenses) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#${project.id.substring(0, 8)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    project.status == 'lead' ? 'فرصة بيعية' : project.status,
                    style: const TextStyle(
                        color: Colors.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(project.name,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.business, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    clientName,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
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
                Expanded(
                    child: _buildMiniStat(
                        'الفواتير', totalInvoices.toStringAsFixed(2))),
                Expanded(
                    child: _buildMiniStat(
                        'المحصل', totalCollected.toStringAsFixed(2),
                        color: Colors.green)),
                Expanded(
                    child: _buildMiniStat(
                        'التكاليف', expenses.toStringAsFixed(2),
                        color: Colors.red)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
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
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  backgroundColor: Colors.blue.shade50,
                  foregroundColor: Colors.blue,
                  elevation: 0,
                ),
                child: const Text('فتح مساحة العمل'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, {Color? color}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color ?? Colors.black87)),
      ],
    );
  }
}
