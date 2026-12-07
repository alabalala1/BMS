import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../../../core/theme/bms_design.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/quotation_model.dart';
import '../providers/quotations_provider.dart';

class CreateQuotationScreen extends StatefulWidget {
  final String? initialProjectId;
  final QuotationModel? existingQuotation;
  final List<QuotationItemModel>? existingItems;
  final bool cloneAsNew;
  const CreateQuotationScreen({super.key, this.initialProjectId, this.existingQuotation, this.existingItems, this.cloneAsNew = false});
  @override
  State<CreateQuotationScreen> createState() => _CreateQuotationScreenState();
}
class _CreateQuotationScreenState extends State<CreateQuotationScreen> {
  int _step = 0;
  String? _projectId;
  String _currency = 'USD';
  DateTime _date = DateTime.now();
  final _discount = TextEditingController(text: '0'), _notes = TextEditingController();
  List<QuotationItemModel> _items = [];
  bool _loading = true, _saving = false;
  String? _error;
  bool get _edit => widget.existingQuotation != null && !widget.cloneAsNew;
  double get _subtotal => _items.fold(0, (sum, i) => sum + i.total);
  double get _discountAmount => double.tryParse(_discount.text) ?? 0;
  double get _total => (_subtotal - _discountAmount).clamp(0, double.infinity).toDouble();
  @override
  void initState() {
    super.initState();
    _discount.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }
  void _changed() { if (mounted) setState(() {}); }
  Future<void> _load() async {
    try {
      final projects = context.read<ProjectsProvider>(), clients = context.read<ClientsProvider>(), quotes = context.read<QuotationsProvider>();
      _currency = context.read<SettingsProvider>().getSetting('currency', 'USD');
      await Future.wait([projects.fetchProjects(), clients.fetchClients()]);
      final q = widget.existingQuotation;
      if (q != null) {
        _items = widget.existingItems ?? await quotes.getQuotationItems(q.id);
        _discount.text = '${q.discount}'; _notes.text = q.notes ?? '';
        _currency = q.currency.isEmpty ? _currency : q.currency;
        _date = widget.cloneAsNew ? DateTime.now() : DateTime.tryParse(q.quoteDate ?? q.createdAt ?? '') ?? DateTime.now();
      }
      _projectId = q?.projectId ?? widget.initialProjectId;
      if (mounted) setState(() => _loading = false);
    } catch (_) { if (mounted) setState(() { _loading = false; _error = 'تعذر تحميل البيانات'; }); }
  }
  @override
  void dispose() { _discount.dispose(); _notes.dispose(); super.dispose(); }
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _next() async {
    if (_projectId == null) { _message('اختر المشروع والعميل'); return; }
    if (_step == 1 && _items.isEmpty) { _message('أضف بنداً واحداً على الأقل'); return; }
    if (_step < 2) { setState(() => _step++); return; }
    final discount = double.tryParse(_discount.text);
    if (discount == null || !discount.isFinite || discount < 0 || discount > _subtotal) { _message('أدخل خصماً بين صفر وإجمالي البنود'); return; }
    setState(() => _saving = true);
    try {
      final provider = context.read<QuotationsProvider>();
      if (_edit) {
        await provider.updateQuotation(widget.existingQuotation!.id, _projectId!, _total, discount, 'draft', _notes.text.trim(), _items, currency: _currency, quoteDate: _date.toIso8601String());
      } else {
        await provider.addQuotation(_projectId!, _total, discount, 'draft', _notes.text.trim(), _items, currency: _currency, quoteDate: _date.toIso8601String());
      }
      if (mounted) { _message('تم حفظ العرض'); Navigator.pop(context); }
    } catch (_) { if (mounted) _message('تعذر حفظ العرض، حاول مجدداً'); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  Future<void> _item([int? index]) async {
    final result = await showModalBottomSheet<QuotationItemModel>(context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => QuotationItemSheet(item: index == null ? null : _items[index]));
    if (result != null && mounted) setState(() { if (index == null) { _items.add(result); } else { _items[index] = result; } });
  }
  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsProvider>().projects;
    final clients = context.watch<ClientsProvider>().clients;
    String clientName(String id) { for (final c in clients) { if (c.id == id) return c.name; } return 'عميل غير متاح'; }
    return Scaffold(
      appBar: AppBar(title: Text(widget.cloneAsNew ? 'نسخ عرض سعر' : _edit ? 'تعديل عرض سعر' : 'إنشاء عرض سعر'), actions: [Padding(padding: const EdgeInsets.all(12), child: BmsBadge('خطوة ${_step+1} من 3'))]),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: TextButton(onPressed: _load, child: Text(_error!))) : Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Row(children: List.generate(3, (i) => Expanded(child: InkWell(onTap: _saving ? null : () { if (i <= _step) setState(() => _step = i); }, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircleAvatar(radius: 14, backgroundColor: i <= _step ? BmsDesign.primaryOf(context) : Theme.of(context).colorScheme.surfaceContainerHighest,
            child: i < _step ? const Icon(Icons.check, color: Colors.white, size: 16) : Text('${i+1}', style: TextStyle(color: i == _step ? Colors.white : null, fontSize: 12))),
          const SizedBox(width: 6), Flexible(child: Text(['البيانات','البنود','التفاصيل'][i], style: const TextStyle(fontSize: 12))),
        ])))))),
        Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_step == 0) BmsCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(initialValue: projects.any((p) => p.id == _projectId) ? _projectId : null, isExpanded: true,
              decoration: const InputDecoration(labelText: 'المشروع / العميل'), items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} • ${clientName(p.clientId)}', overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) => setState(() => _projectId = v)),
            if (projects.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('أضف مشروعاً وعميلاً قبل إنشاء العرض')),
            const SizedBox(height: 16), OutlinedButton.icon(icon: const Icon(Icons.event), label: Text('تاريخ العرض: ${_date.toIso8601String().split('T').first}'), onPressed: () async {
              final date = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (date != null && mounted) setState(() => _date = date);
            }), const SizedBox(height: 16),
            DropdownButtonFormField<String>(initialValue: _currency, decoration: const InputDecoration(labelText: 'العملة'), items: {...['USD','SAR','YER'], _currency}.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setState(() => _currency = v!)),
            const SizedBox(height: 8), const Text('اختيار عملة التسعير لا يحوّل مبالغ البنود تلقائياً.', style: TextStyle(fontSize: 11, color: Colors.grey)),
          ])),
          if (_step == 1) ...[
            Row(children: [const Expanded(child: Text('بنود العرض', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18))), TextButton.icon(onPressed: () => _item(), icon: const Icon(Icons.add), label: const Text('إضافة بند'))]),
            if (_items.isEmpty) const BmsCard(child: Padding(padding: EdgeInsets.all(32), child: Center(child: Text('لم يتم إضافة بنود بعد')))),
            ..._items.asMap().entries.map((e) => BmsCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(e.value.itemName, style: const TextStyle(fontWeight: FontWeight.w800))), IconButton(tooltip: 'تعديل', onPressed: () => _item(e.key), icon: const Icon(Icons.edit_outlined)), IconButton(tooltip: 'حذف', onPressed: () => setState(() => _items.removeAt(e.key)), icon: const Icon(Icons.delete_outline, color: Color(0xFFF43F5E)))]),
              Text('${e.value.qty} ${e.value.unit} × ${e.value.unitPrice.toStringAsFixed(2)} $_currency'),
              if (e.value.itemDiscount > 0) Text('خصم البند: ${e.value.itemDiscount.toStringAsFixed(2)} $_currency'),
              Align(alignment: AlignmentDirectional.centerEnd, child: BmsBadge('${e.value.total.toStringAsFixed(2)} $_currency')),
            ]))),
          ],
          if (_step == 2) ...[
            BmsCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الخصم والملاحظات', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)), const SizedBox(height: 16),
              TextField(controller: _discount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'الخصم الإضافي', suffixText: _currency)),
              const SizedBox(height: 16), TextField(controller: _notes, maxLines: 4, decoration: const InputDecoration(labelText: 'شروط وملاحظات العرض')),
            ])),
            BmsCard(child: Column(children: [bmsAmountRow('المجموع', '${_subtotal.toStringAsFixed(2)} $_currency'), bmsAmountRow('الخصم', '${_discountAmount.toStringAsFixed(2)} $_currency', color: const Color(0xFFF43F5E)), const Divider(), bmsAmountRow('الإجمالي النهائي', '${_total.toStringAsFixed(2)} $_currency', color: BmsDesign.primaryOf(context))])),
          ],
        ])),
      ]),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        Expanded(child: OutlinedButton(onPressed: _step == 0 || _saving ? null : () => setState(() => _step--), child: const Text('السابق'))), const SizedBox(width: 12),
        Expanded(child: FilledButton(onPressed: _saving || _loading ? null : _next, child: Text(_saving ? 'جارٍ الحفظ...' : _step == 2 ? 'حفظ العرض' : 'التالي'))),
      ]))),
    );
  }
}

class QuotationItemSheet extends StatefulWidget {
  final QuotationItemModel? item;
  const QuotationItemSheet({super.key, this.item});
  @override
  State<QuotationItemSheet> createState() => _QuotationItemSheetState();
}
class _QuotationItemSheetState extends State<QuotationItemSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _qty, _price, _cost, _unit, _discount;
  List<Map<String,dynamic>> _catalog = [];
  String? _catalogId;
  @override
  void initState() {
    super.initState(); final i = widget.item;
    _name = TextEditingController(text: i?.itemName ?? ''); _qty = TextEditingController(text: '${i?.qty ?? 1}'); _price = TextEditingController(text: '${i?.unitPrice ?? 0}');
    _cost = TextEditingController(text: '${i?.unitCost ?? 0}'); _unit = TextEditingController(text: i?.unit ?? 'حبة'); _discount = TextEditingController(text: '${i?.itemDiscount ?? 0}'); _catalogId = i?.catalogItemId;
    _loadCatalog();
  }
  Future<void> _loadCatalog() async { try { final db = await DatabaseHelper.instance.database; final rows = await db.query('catalog_items'); if (mounted) setState(() => _catalog = rows); } catch (_) {} }
  @override
  void dispose() { for (final c in [_name,_qty,_price,_cost,_unit,_discount]) { c.dispose(); } super.dispose(); }
  Widget _number(TextEditingController c, String label, {bool positive = false}) => TextFormField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: label), validator: (v) { final n = double.tryParse(v ?? ''); return n == null || !n.isFinite || n < 0 || (positive && n == 0) ? 'قيمة غير صحيحة' : null; });
  @override
  Widget build(BuildContext context) => SingleChildScrollView(padding: EdgeInsets.fromLTRB(24,0,24,MediaQuery.viewInsetsOf(context).bottom+24), child: Form(key: _form, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Text(widget.item == null ? 'إضافة بند' : 'تعديل البند', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 16),
    Autocomplete<Map<String,dynamic>>(initialValue: TextEditingValue(text: _name.text), optionsBuilder: (v) => v.text.trim().isEmpty ? const Iterable<Map<String,dynamic>>.empty() : _catalog.where((r) => (r['name'] as String).toLowerCase().contains(v.text.toLowerCase())),
      displayStringForOption: (r) => r['name'] as String, onSelected: (r) { _name.text = r['name'] as String; _catalogId = r['id'] as String; _cost.text = '${r['current_price'] ?? 0}'; _unit.text = r['unit'] as String? ?? 'حبة'; },
      fieldViewBuilder: (context, controller, focus, submit) => TextFormField(controller: controller, focusNode: focus, onChanged: (v) { _name.text = v; _catalogId = null; }, decoration: const InputDecoration(labelText: 'اسم الصنف أو ابحث في المخزن', prefixIcon: Icon(Icons.search)), validator: (v) => v == null || v.trim().isEmpty ? 'أدخل اسم الصنف' : null)),
    const SizedBox(height: 16), Row(children: [Expanded(child: _number(_qty,'الكمية',positive:true)), const SizedBox(width:12), Expanded(child: _number(_price,'سعر الوحدة'))]),
    const SizedBox(height: 16), Row(children: [Expanded(child: TextFormField(controller: _unit, decoration: const InputDecoration(labelText: 'الوحدة'))), const SizedBox(width:12), Expanded(child: _number(_discount,'خصم الصنف (مبلغ)'))]),
    const SizedBox(height:16), _number(_cost,'التكلفة الداخلية للوحدة'), const SizedBox(height:20),
    FilledButton(onPressed: () {
      if (!_form.currentState!.validate()) return;
      final qty = double.parse(_qty.text), price = double.parse(_price.text), cost = double.parse(_cost.text), discount = double.parse(_discount.text);
      if (discount > qty * price) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('خصم الصنف يتجاوز قيمته'))); return; }
      Navigator.pop(context, QuotationItemModel(id: widget.item?.id ?? '', quoteId: widget.item?.quoteId ?? '', customName: _name.text.trim(), catalogItemId: _catalogId, qty: qty, unitPrice: price, unitCost: cost, unit: _unit.text.trim(), itemDiscount: discount, markupPercent: cost > 0 ? (price/cost-1)*100 : 0));
    }, child: Text(widget.item == null ? 'إضافة' : 'حفظ التعديل')),
  ])));
}
