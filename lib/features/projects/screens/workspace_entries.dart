import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../../../core/theme/bms_design.dart';

class WorkspaceEntries extends StatefulWidget {
  final String projectId, kind, title, currency;
  final VoidCallback? onChanged;
  const WorkspaceEntries({super.key, required this.projectId, required this.kind, required this.title, required this.currency, this.onChanged});
  @override
  State<WorkspaceEntries> createState() => WorkspaceEntriesState();
}
class WorkspaceEntriesState extends State<WorkspaceEntries> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); reload(); }
  Future<void> reload() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('project_workspace_entries', where: 'project_id = ? AND kind = ?', whereArgs: [widget.projectId, widget.kind], orderBy: 'id DESC');
      if (mounted) setState(() { _rows = rows.map((r) => {'id': r['id'], ...Map<String, dynamic>.from(jsonDecode(r['payload'] as String))}).toList(); _loading = false; _error = null; });
    } catch (_) { if (mounted) setState(() { _error = 'تعذر تحميل السجلات'; _loading = false; }); }
  }
  double _n(Map<String, dynamic> row, String key) => (row[key] as num?)?.toDouble() ?? 0;
  Future<void> _persist(Map<String, dynamic> data, int? id) async {
    final db = await DatabaseHelper.instance.database;
    final row = {'project_id': widget.projectId, 'kind': widget.kind, 'payload': jsonEncode(data), 'updated_at': DateTime.now().toIso8601String()};
    if (id == null) { await db.insert('project_workspace_entries', row); }
    else { await db.update('project_workspace_entries', row, where: 'id = ? AND project_id = ?', whereArgs: [id, widget.projectId]); }
    await reload(); widget.onChanged?.call();
  }
  Future<void> addOrEdit([Map<String, dynamic>? row]) async {
    final form = GlobalKey<FormState>();
    final title = TextEditingController(text: row?['title'] as String? ?? '');
    final notes = TextEditingController(text: row?['notes'] as String? ?? '');
    final qty = TextEditingController(text: '${row?['qty'] ?? 1}');
    final cost = TextEditingController(text: '${row?['cost'] ?? 0}');
    final margin = TextEditingController(text: '${row?['margin'] ?? 0}');
    final person = TextEditingController(text: row?['person'] as String? ?? '');
    final unit = TextEditingController(text: row?['unit'] as String? ?? 'حبة');
    DateTime? date = DateTime.tryParse(row?['date'] as String? ?? '');
    bool saving = false;
    final boq = widget.kind == 'boq', stock = widget.kind == 'stock', custody = widget.kind == 'custody';
    String? number(String? value) { final n = double.tryParse(value ?? ''); return n == null || !n.isFinite || n < 0 ? 'أدخل قيمة صحيحة' : null; }
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => StatefulBuilder(builder: (context, update) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
        child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${row == null ? 'إضافة' : 'تعديل'} • ${widget.title}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextFormField(controller: title, decoration: const InputDecoration(labelText: 'العنوان / اسم البند'), validator: (v) => v == null || v.trim().isEmpty ? 'أدخل العنوان' : null),
          if (boq || stock) ...[
            const SizedBox(height: 12), Row(children: [Expanded(child: TextFormField(controller: qty, decoration: const InputDecoration(labelText: 'الكمية'), keyboardType: TextInputType.number, validator: (v) => number(v) ?? (boq && (double.tryParse(v!) ?? 0) <= 0 ? 'يجب أن تكون أكبر من صفر' : null))), const SizedBox(width: 12), Expanded(child: TextFormField(controller: unit, decoration: const InputDecoration(labelText: 'الوحدة')))]),
          ],
          if (boq || custody) ...[const SizedBox(height: 12), TextFormField(controller: cost, decoration: InputDecoration(labelText: boq ? 'تكلفة الوحدة' : 'قيمة العهدة', suffixText: widget.currency), keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: number)],
          if (boq) ...[const SizedBox(height: 12), TextFormField(controller: margin, decoration: const InputDecoration(labelText: 'هامش الإضافة %'), keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: number)],
          if (!boq) ...[const SizedBox(height: 12), TextFormField(controller: person, decoration: InputDecoration(labelText: custody ? 'المستلم' : widget.kind == 'meetings' ? 'المشاركون' : 'المسؤول / الموقع'))],
          if (!boq && !stock) OutlinedButton.icon(onPressed: saving ? null : () async {
            final selected = await showDatePicker(context: context, initialDate: date ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (selected == null || !context.mounted) return;
            if (widget.kind == 'meetings') {
              final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(date ?? DateTime.now()));
              if (time != null && context.mounted) update(() => date = DateTime(selected.year, selected.month, selected.day, time.hour, time.minute));
            } else { update(() => date = selected); }
          }, icon: const Icon(Icons.event), label: Text(date == null ? 'اختيار التاريخ' : date.toString().substring(0, 16))),
          const SizedBox(height: 12), TextFormField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'التفاصيل والملاحظات')),
          const SizedBox(height: 20), FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            update(() => saving = true);
            try {
              await _persist({'title': title.text.trim(), 'notes': notes.text.trim(), 'qty': double.tryParse(qty.text) ?? 1, 'cost': double.tryParse(cost.text) ?? 0, 'margin': double.tryParse(margin.text) ?? 0, 'unit': unit.text.trim(), 'person': person.text.trim(), 'date': date?.toIso8601String(), 'done': row?['done'] ?? false}, row?['id'] as int?);
              if (context.mounted) Navigator.pop(context);
            } catch (_) { if (context.mounted) { update(() => saving = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الحفظ، حاول مجدداً'))); } }
          }, child: Text(saving ? 'جارٍ الحفظ...' : 'حفظ')),
        ])))));
    for (final controller in [title, notes, qty, cost, margin, person, unit]) { controller.dispose(); }
  }
  Future<void> _delete(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('حذف السجل؟'), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف'))]));
    if (yes != true) return;
    try { final db = await DatabaseHelper.instance.database; await db.delete('project_workspace_entries', where: 'id = ? AND project_id = ?', whereArgs: [row['id'], widget.projectId]); await reload(); widget.onChanged?.call(); }
    catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الحذف'))); }
  }
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return Center(child: TextButton(onPressed: reload, child: Text(_error!)));
    final cost = _rows.fold(0.0, (s, r) => s + _n(r, 'qty') * _n(r, 'cost'));
    final price = _rows.fold(0.0, (s, r) => s + _n(r, 'qty') * _n(r, 'cost') * (1 + _n(r, 'margin') / 100));
    return RefreshIndicator(onRefresh: reload, child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), physics: const AlwaysScrollableScrollPhysics(), children: [
      if (widget.kind == 'boq') Container(padding: const EdgeInsets.all(20), margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: BmsDesign.primaryOf(context), borderRadius: BorderRadius.circular(22)),
        child: DefaultTextStyle(style: const TextStyle(color: Colors.white, fontFamily: 'Cairo'), child: Column(children: [
          bmsAmountRow('إجمالي التكلفة', '${cost.toStringAsFixed(2)} ${widget.currency}'),
          bmsAmountRow('صافي الهامش التقديري', '${(price-cost).toStringAsFixed(2)} ${widget.currency}'),
          bmsAmountRow('سعر العرض المقترح', '${price.toStringAsFixed(2)} ${widget.currency}'),
        ]))),
      Row(children: [Expanded(child: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))), TextButton.icon(onPressed: () => addOrEdit(), icon: const Icon(Icons.add), label: const Text('إضافة'))]),
      if (_rows.isEmpty) const BmsCard(child: Padding(padding: EdgeInsets.all(24), child: Text('لا توجد سجلات بعد. أضف أول سجل للبدء.'))),
      ..._rows.map((r) => BmsCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(r['title'] as String, style: const TextStyle(fontWeight: FontWeight.w800))),
          IconButton(tooltip: 'تعديل', onPressed: () => addOrEdit(r), icon: const Icon(Icons.edit_outlined, size: 20)), IconButton(tooltip: 'حذف', onPressed: () => _delete(r), icon: const Icon(Icons.delete_outline, size: 20, color: Color(0xFFF43F5E)))]),
        if (widget.kind == 'boq') Text('${_n(r, 'qty')} ${r['unit']} × ${_n(r, 'cost').toStringAsFixed(2)} ${widget.currency} • هامش ${_n(r, 'margin')}%'),
        if (widget.kind == 'stock') Text('الرصيد المسجل: ${_n(r, 'qty')} ${r['unit']}'),
        if (widget.kind == 'custody') Text('قيمة العهدة: ${_n(r, 'cost').toStringAsFixed(2)} ${widget.currency}'),
        if ((r['person'] as String? ?? '').isNotEmpty) Text(r['person'] as String),
        if (r['date'] != null) Text('التاريخ: ${(r['date'] as String).replaceFirst('T', ' ').substring(0, 16)}', style: const TextStyle(fontSize: 12)),
        if ((r['notes'] as String? ?? '').isNotEmpty) Text(r['notes'] as String),
        if (['tasks', 'custody', 'meetings'].contains(widget.kind)) CheckboxListTile(contentPadding: EdgeInsets.zero,
          title: Text(widget.kind == 'custody' ? 'تم استرداد العهدة' : 'مكتمل'), value: r['done'] == true,
          onChanged: (done) async { try { await _persist({...r, 'done': done}, r['id'] as int); } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تحديث الحالة'))); } }),
      ]))),
    ]));
  }
}

