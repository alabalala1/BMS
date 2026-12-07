import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../clients/providers/clients_provider.dart';
import '../providers/projects_provider.dart';
import '../../clients/screens/add_client_screen.dart';

Future<void> showProjectCreateSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
  builder: (_) => Theme(data: BmsDesign.theme(Theme.of(context).brightness == Brightness.dark, brand: BmsDesign.primaryOf(context)), child: const _ProjectCreateSheet()));

class _ProjectCreateSheet extends StatefulWidget {
  const _ProjectCreateSheet();
  @override
  State<_ProjectCreateSheet> createState() => _ProjectCreateSheetState();
}
class _ProjectCreateSheetState extends State<_ProjectCreateSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _budget = TextEditingController();
  String? _client;
  DateTime? _start, _end;
  bool _saving = false;
  @override
  void dispose() { _name.dispose(); _budget.dispose(); super.dispose(); }
  Future<void> _date(bool start) async {
    final date = await showDatePicker(context: context, initialDate: (start ? _start : _end) ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (date != null && mounted) setState(() { if (start) { _start = date; } else { _end = date; } });
  }
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_start != null && _end != null && _end!.isBefore(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاريخ التسليم يجب ألا يسبق تاريخ البدء'))); return;
    }
    setState(() => _saving = true);
    try {
      await context.read<ProjectsProvider>().addProject(_client!, _name.text.trim(), null,
        budget: _budget.text.trim().isEmpty ? null : double.parse(_budget.text.trim()), startDate: _start?.toIso8601String(), endDate: _end?.toIso8601String());
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ المشروع، حاول مجدداً')));
    } finally { if (mounted) setState(() => _saving = false); }
  }
  @override
  Widget build(BuildContext context) {
    final clients = context.watch<ClientsProvider>().clients;
    return Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom), child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24), child: Form(key: _form, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('مشروع جديد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 16),
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'اسم المشروع'), validator: (v) => v == null || v.trim().isEmpty ? 'أدخل اسم المشروع' : null),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: _client, isExpanded: true, decoration: const InputDecoration(labelText: 'العميل'),
          items: clients.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(), onChanged: _saving ? null : (v) => setState(() => _client = v), validator: (v) => v == null ? 'اختر العميل' : null),
        TextButton.icon(onPressed: _saving ? null : () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddClientScreen()));
          if (context.mounted) await context.read<ClientsProvider>().fetchClients();
        }, icon: const Icon(Icons.person_add_alt), label: const Text('إضافة عميل')),
        TextFormField(controller: _budget, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الميزانية التقديرية (اختياري)'),
          validator: (v) { if (v == null || v.trim().isEmpty) return null; final n = double.tryParse(v.trim()); return n == null || !n.isFinite || n < 0 ? 'أدخل مبلغاً صحيحاً' : null; }),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _saving ? null : () => _date(true), icon: const Icon(Icons.calendar_today), label: Text('تاريخ البدء: ${_start?.toIso8601String().split('T').first ?? 'اختياري'}')),
        OutlinedButton.icon(onPressed: _saving ? null : () => _date(false), icon: const Icon(Icons.event), label: Text('تاريخ التسليم: ${_end?.toIso8601String().split('T').first ?? 'اختياري'}')),
        const SizedBox(height: 16),
        FilledButton(onPressed: _saving ? null : _save, style: FilledButton.styleFrom(backgroundColor: BmsDesign.primaryOf(context), minimumSize: const Size.fromHeight(50)),
          child: Text(_saving ? 'جارٍ الحفظ...' : 'إنشاء المشروع')),
      ]))));
  }
}

