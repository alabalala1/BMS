import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../clients/models/client_model.dart';
import '../../clients/screens/add_client_screen.dart';

import '../models/project_model.dart';

class CreateProjectScreen extends StatefulWidget {
  final ProjectModel? existingProject;

  const CreateProjectScreen({super.key, this.existingProject});

  @override
  State<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends State<CreateProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedClientId;
  final _clientNameController = TextEditingController();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  Key _autocompleteKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    if (widget.existingProject != null) {
      _selectedClientId = widget.existingProject!.clientId;
      _nameController.text = widget.existingProject!.name;
      _notesController.text = widget.existingProject!.notes ?? '';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ClientsProvider>(context, listen: false).fetchClients().then((_) {
        if (!mounted) return;
        if (widget.existingProject != null) {
          final clientsProvider = Provider.of<ClientsProvider>(context, listen: false);
          final client = clientsProvider.clients.cast<ClientModel?>().firstWhere(
            (c) => c?.id == _selectedClientId,
            orElse: () => null,
          );
          if (client != null) {
            setState(() {
              _clientNameController.text = client.name;
              _autocompleteKey = UniqueKey();
            });
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveProject() async {
    if (_formKey.currentState!.validate()) {
      String? clientId = _selectedClientId;
      
      // Auto-create client if typed but not selected
      if (clientId == null && _clientNameController.text.trim().isNotEmpty) {
        final clientsProvider = Provider.of<ClientsProvider>(context, listen: false);
        clientId = await clientsProvider.addClient(
          _clientNameController.text.trim(),
          '',
          '',
        );
      }

      if (!mounted) return;

      if (clientId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الرجاء اختيار العميل أو كتابة اسم عميل جديد')),
        );
        return;
      }

      final projectsProvider = Provider.of<ProjectsProvider>(context, listen: false);
      if (widget.existingProject != null) {
        await projectsProvider.updateProject(
          widget.existingProject!.id,
          clientId,
          _nameController.text.trim(),
          _notesController.text.trim(),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعديل المشروع بنجاح')),
        );
      } else {
        projectsProvider.addProject(
          clientId,
          _nameController.text.trim(),
          _notesController.text.trim(),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إنشاء المشروع بنجاح')),
        );
      }

      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingProject != null ? 'تعديل المشروع' : 'إضافة مشروع جديد'),
        centerTitle: true,
      ),
      body: Consumer<ClientsProvider>(
        builder: (context, clientsProvider, child) {
          if (clientsProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Autocomplete<ClientModel>(
                          key: _autocompleteKey,
                          initialValue: TextEditingValue(text: _clientNameController.text),
                          optionsBuilder: (TextEditingValue textEditingValue) {
                            if (textEditingValue.text.isEmpty) {
                              return const Iterable<ClientModel>.empty();
                            }
                            return clientsProvider.clients.where((client) {
                              return client.name.toLowerCase().contains(textEditingValue.text.toLowerCase());
                            });
                          },
                          displayStringForOption: (ClientModel option) => option.name,
                          onSelected: (ClientModel selection) {
                            setState(() {
                              _selectedClientId = selection.id;
                            });
                          },
                          fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                            // Sync local controller with autocomplete controller
                            if (_clientNameController.text.isEmpty && controller.text.isNotEmpty) {
                              _clientNameController.text = controller.text;
                            }
                            controller.addListener(() {
                              _clientNameController.text = controller.text;
                              if (controller.text.isEmpty) {
                                _selectedClientId = null;
                              }
                            });
                            
                            return TextFormField(
                              controller: controller,
                              focusNode: focusNode,
                              onEditingComplete: onEditingComplete,
                              decoration: InputDecoration(
                                labelText: 'العميل (ابحث أو أضف جديد)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.business),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'مطلوب';
                                }
                                return null;
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 56, // Match the height of the dropdown
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.person_add, color: Colors.blue),
                          tooltip: 'إضافة عميل جديد بالتفصيل',
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AddClientScreen()),
                            );
                            if (result != null && result is Map) {
                              setState(() {
                                _selectedClientId = result['id'];
                                _clientNameController.text = result['name'];
                                _autocompleteKey = UniqueKey();
                              });
                            } else if (result == true) {
                              setState(() {});
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'اسم المشروع',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.folder),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'الرجاء إدخال اسم المشروع';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: 'ملاحظات (اختياري)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.notes),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _saveProject,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(widget.existingProject != null ? 'حفظ التعديلات' : 'حفظ المشروع', style: const TextStyle(fontSize: 18)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
