import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/pdf_helper.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/models/project_document_model.dart';
import '../providers/memos_provider.dart';
import '../models/memo_model.dart';

class CreateMemoScreen extends StatefulWidget {
  final MemoModel? memo;

  const CreateMemoScreen({super.key, this.memo});

  @override
  State<CreateMemoScreen> createState() => _CreateMemoScreenState();
}

class _CreateMemoScreenState extends State<CreateMemoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _toNameController = TextEditingController();
  final _contentController = TextEditingController();
  final _dateController = TextEditingController();
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.memo != null) {
      _titleController.text = widget.memo!.title;
      _toNameController.text = widget.memo!.toName ?? '';
      _contentController.text = widget.memo!.content ?? '';
      _dateController.text = widget.memo!.date ?? '';
    } else {
      _dateController.text = DateTime.now().toIso8601String().split('T')[0];
    }
  }

  Future<void> _saveMemo() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final memosProv = Provider.of<MemosProvider>(context, listen: false);
      
      if (widget.memo == null) {
        await memosProv.addMemo(
          _titleController.text.trim(),
          _toNameController.text.trim(),
          _contentController.text.trim(),
          _dateController.text.trim(),
        );
      } else {
        await memosProv.updateMemo(
          widget.memo!.id,
          _titleController.text.trim(),
          _toNameController.text.trim(),
          _contentController.text.trim(),
          _dateController.text.trim(),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ المذكرة بنجاح')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحفظ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generatePdf() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    
    try {
      final settingsProv = Provider.of<SettingsProvider>(context, listen: false);
      
      // Temporary model just for PDF generator since it expects a ProjectDocumentModel
      final docModel = ProjectDocumentModel(
        id: widget.memo?.id ?? 'temp_${DateTime.now().millisecondsSinceEpoch}',
        projectId: 'general',
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        documentDate: _dateController.text.trim(),
        addressedTo: _toNameController.text.trim(),
      );

      final file = await PdfHelper.generateDocumentPdf(
        docModel,
        settingsProv.settings,
        clientName: _toNameController.text.trim(),
      );

      await PdfHelper.shareFile(file, 'مذكرة عامة - ${_titleController.text.trim()}');

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في إنشاء المستند: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.memo == null ? 'إنشاء مذكرة' : 'تعديل مذكرة'),
        centerTitle: true,
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _toNameController,
                        decoration: const InputDecoration(
                          labelText: 'إلى السادة / الأخوة',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _dateController,
                        decoration: const InputDecoration(
                          labelText: 'التاريخ',
                          border: OutlineInputBorder(),
                        ),
                        readOnly: true,
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (date != null) {
                            _dateController.text = date.toIso8601String().split('T')[0];
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'العنوان / الموضوع',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'يرجى إدخال العنوان' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contentController,
                  maxLines: 15,
                  decoration: const InputDecoration(
                    labelText: 'المحتوى',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'يرجى إدخال المحتوى' : null,
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saveMemo,
                        icon: const Icon(Icons.save),
                        label: const Text('حفظ'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _generatePdf,
                        icon: const Icon(Icons.print),
                        label: const Text('معاينة وطباعة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _toNameController.dispose();
    _contentController.dispose();
    _dateController.dispose();
    super.dispose();
  }
}
