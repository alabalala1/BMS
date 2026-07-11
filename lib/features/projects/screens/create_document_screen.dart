import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/project_documents_provider.dart';
import '../models/project_document_model.dart';
import '../../../core/utils/pdf_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';

class CreateDocumentScreen extends StatefulWidget {
  final String projectId;
  final ProjectDocumentModel? document;

  const CreateDocumentScreen({super.key, required this.projectId, this.document});

  @override
  State<CreateDocumentScreen> createState() => _CreateDocumentScreenState();
}

class _CreateDocumentScreenState extends State<CreateDocumentScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _dateController = TextEditingController();
  final _addressedToController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.document != null) {
      _isEditing = true;
      _titleController.text = widget.document!.title;
      _contentController.text = widget.document!.content;
      _dateController.text = widget.document!.documentDate ?? '';
      _addressedToController.text = widget.document!.addressedTo ?? '';
    }
  }

  void _saveDocument() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إدخال عنوان الوثيقة')));
      return;
    }

    final provider = Provider.of<ProjectDocumentsProvider>(context, listen: false);

    try {
      if (_isEditing) {
        await provider.updateDocument(
          id: widget.document!.id,
          title: title,
          content: content,
          documentDate: _dateController.text.trim().isEmpty ? null : _dateController.text.trim(),
          addressedTo: _addressedToController.text.trim().isEmpty ? null : _addressedToController.text.trim(),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث الوثيقة بنجاح')));
      } else {
        await provider.addDocument(
          projectId: widget.projectId,
          title: title,
          content: content,
          documentDate: _dateController.text.trim().isEmpty ? null : _dateController.text.trim(),
          addressedTo: _addressedToController.text.trim().isEmpty ? null : _addressedToController.text.trim(),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إنشاء الوثيقة بنجاح')));
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حدث خطأ: $e')));
    }
  }

  String _getClientName(String projectId) {
    try {
      final projectsProvider = Provider.of<ProjectsProvider>(context, listen: false);
      final project = projectsProvider.projects.firstWhere((p) => p.id == projectId);
      
      final clientsProvider = Provider.of<ClientsProvider>(context, listen: false);
      final client = clientsProvider.clients.firstWhere((c) => c.id == project.clientId);
      return client.name;
    } catch (e) {
      return projectId;
    }
  }

  void _showShareOptions() {
    if (!_isEditing || widget.document == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء حفظ الوثيقة أولاً قبل مشاركتها')));
      return;
    }
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        bool includeSignature = true;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('خيارات المشاركة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  SwitchListTile(
                    title: const Text('إرفاق التوقيع الإلكتروني'),
                    value: includeSignature,
                    onChanged: (val) {
                      setModalState(() {
                        includeSignature = val;
                      });
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    title: const Text('مشاركة كملف PDF'),
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final settings = Provider.of<SettingsProvider>(context, listen: false).settings;
                      navigator.pop();
                      try {
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('جاري إنشاء ملف PDF...')));
                        final clientName = _getClientName(widget.projectId);
                        final file = await PdfHelper.generateDocumentPdf(widget.document!, settings, clientName: clientName, includeSignature: includeSignature);
                        await PdfHelper.shareFile(file, 'مرفق لكم ${widget.document!.title}');
                      } catch (e) {
                        debugPrint('Error generating PDF: $e');
                        if (mounted) {
                          scaffoldMessenger.showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء إنشاء الملف')));
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل الوثيقة' : 'إنشاء وثيقة', style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'تصدير ومشاركة',
              onPressed: _showShareOptions,
            ),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _saveDocument,
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'عنوان الوثيقة',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dateController,
                    readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2101),
                      );
                      if (picked != null) {
                        _dateController.text = picked.toIso8601String().split('T')[0];
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'التاريخ',
                      suffixIcon: const Icon(Icons.calendar_today),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _addressedToController,
                    decoration: InputDecoration(
                      labelText: 'التوجيه (إلى السادة)',
                      hintText: 'اختياري',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  labelText: 'محتوى الوثيقة',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveDocument,
                icon: const Icon(Icons.save),
                label: const Text('حفظ الوثيقة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            )
          ],
        ),
        ),
      ),
    );
  }
}
