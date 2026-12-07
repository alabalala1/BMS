import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/utils/pdf_helper.dart';
import '../../../core/utils/sales_document.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../../../core/widgets/document_preview_screen.dart';
import '../../clients/providers/clients_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../invoices/models/invoice_model.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../invoices/screens/invoice_details_screen.dart';
import '../providers/quotations_provider.dart';
import '../models/quotation_model.dart';
import 'create_quotation_screen.dart';

class QuotationDetailsScreen extends StatefulWidget {
  final QuotationModel quotation;
  final bool initialPreview, initialConvert;
  const QuotationDetailsScreen({super.key, required this.quotation, this.initialPreview = false, this.initialConvert = false});
  @override
  State<QuotationDetailsScreen> createState() => _QuotationDetailsScreenState();
}
class _QuotationDetailsScreenState extends State<QuotationDetailsScreen> {
  List<QuotationItemModel> _items = [];
  bool _loading = true, _busy = false;
  String? _error;
  QuotationModel get _quote => context.read<QuotationsProvider>().quotations.firstWhere((q) => q.id == widget.quotation.id, orElse: () => widget.quotation);
  String get _currency => _quote.currency.isEmpty ? context.read<SettingsProvider>().getSetting('currency','USD') : _quote.currency;
  String get _ref => 'QUO-${_quote.id.length > 8 ? _quote.id.substring(0,8).toUpperCase() : _quote.id}';
  String get _status => switch(_quote.status) {'approved' => 'معتمد', 'sent' => 'بانتظار العميل', 'rejected' => 'مرفوض', _ => 'مسودة'};
  String get _client {
    final projects = context.read<ProjectsProvider>().projects;
    for (final p in projects) { if (p.id == _quote.projectId) { for (final c in context.read<ClientsProvider>().clients) { if (c.id == p.clientId) return c.name; } } }
    return 'عميل غير متاح';
  }
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) async { await _load(); if (!mounted || _error != null) return; if (widget.initialPreview) _preview(); else if (widget.initialConvert) _convert(); }); }
  Future<void> _load() async {
    try {
      final quotes = context.read<QuotationsProvider>(), projects = context.read<ProjectsProvider>(), clients = context.read<ClientsProvider>();
      await Future.wait([quotes.fetchQuotations(), projects.fetchProjects(), clients.fetchClients()]);
      final items = await quotes.getQuotationItems(widget.quotation.id);
      if (mounted) setState(() { _items = items; _loading = false; _error = null; });
    } catch (_) { if (mounted) setState(() { _loading = false; _error = 'تعذر تحميل العرض'; }); }
  }
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<File> _pdf() => SalesDocument.generate(ref: _ref, title: 'عرض سعر', client: _client,
    date: (_quote.quoteDate ?? _quote.createdAt ?? '').split('T').first, currency: _currency,
    rows: _items.map((i) => ['${i.itemName}${i.itemDiscount > 0 ? ' (خصم ${i.itemDiscount})' : ''}', '${i.qty} ${i.unit}', i.unitPrice.toStringAsFixed(2), i.total.toStringAsFixed(2)]).toList(),
    total: _quote.calculatedTotal, discount: _quote.discount, notes: _quote.notes ?? '', status: _status, settings: context.read<SettingsProvider>().settings);
  void _preview() => Navigator.push(context, MaterialPageRoute(builder: (_) => DocumentPreviewScreen(generate: _pdf, filename: '$_ref.pdf')));
  Future<void> _share() async { try { await PdfHelper.shareFile(await _pdf(), _ref); } catch (_) { if (mounted) _message('تعذر مشاركة المستند'); } }
  Future<void> _setStatus(String status) async {
    if (_busy) return; setState(() => _busy = true);
    try { await context.read<QuotationsProvider>().updateQuotationStatus(_quote.id, status); if (mounted) _message('تم تحديث حالة العرض'); }
    catch (_) { if (mounted) _message('تعذر تحديث الحالة'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _delete() async {
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('حذف العرض؟'), content: const Text('سيتم حذف بنود العرض أيضاً.'), actions: [TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('إلغاء')), TextButton(onPressed: () => Navigator.pop(c,true), child: const Text('حذف'))]));
    if (yes != true || !mounted) return;
    try {
      await context.read<QuotationsProvider>().deleteQuotation(_quote.id);
      if (mounted) Navigator.pop(context);
    } catch (_) { if(mounted) _message('تعذر حذف العرض'); }
  }
  Future<void> _edit({bool clone = false}) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CreateQuotationScreen(existingQuotation: _quote, existingItems: _items, cloneAsNew: clone)));
    if (mounted) await _load();
  }
  Future<void> _convert() async {
    if (_busy || _items.isEmpty) return;
    final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('تحويل العرض إلى فاتورة؟'), content: Text('الإجمالي ${_quote.calculatedTotal.toStringAsFixed(2)} $_currency'), actions: [TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(c,true), child: const Text('تحويل'))]));
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final invoices = context.read<InvoicesProvider>();
      await invoices.fetchInvoices();
      if (invoices.invoices.any((i) => i.quoteId == _quote.id)) { if (mounted) _message('هذا العرض مرتبط بفاتورة موجودة بالفعل'); return; }
      await invoices.addInvoice(_quote.projectId, _quote.calculatedTotal, DateTime.now().add(const Duration(days:7)).toIso8601String(),
        _items.map((i) => InvoiceItemModel(id:'', invoiceId:'', customName:i.itemName, catalogItemId:i.catalogItemId, qty:i.qty, unitCost:i.unitCost, unitPrice:i.qty > 0 ? i.total/i.qty : 0)).toList(), quoteId: _quote.id, currency: _currency, discount: _quote.discount);
      if (!mounted) return;
      await context.read<QuotationsProvider>().updateQuotationStatus(_quote.id, 'approved');
      final invoice = invoices.invoices.firstWhere((i) => i.quoteId == _quote.id);
      if (mounted) { _message('تم إنشاء الفاتورة بنفس الإجمالي والعملة'); await Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailsScreen(invoice: invoice))); }
    } catch (_) { if (mounted) _message('تعذر التحويل، تحقق من قائمة الفواتير قبل إعادة المحاولة'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    context.watch<QuotationsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('تفاصيل العرض'), actions: [
        if (_quote.status != 'approved') IconButton(tooltip:'حذف', onPressed: _busy ? null : _delete, icon: const Icon(Icons.delete_outline,color:Color(0xFFF43F5E))),
        IconButton(tooltip:'معاينة A4', onPressed: _loading ? null : _preview, icon: Icon(Icons.description_outlined,color:BmsDesign.primaryOf(context))),
        if (_quote.status != 'approved') IconButton(tooltip:'تعديل', onPressed: _busy ? null : () => _edit(), icon: const Icon(Icons.edit_outlined)),
        IconButton(tooltip:'مشاركة', onPressed: _loading ? null : _share, icon: const Icon(Icons.share_outlined)),
      ]),
      body: _loading ? const Center(child:CircularProgressIndicator()) : _error != null ? Center(child:TextButton(onPressed:_load,child:Text(_error!))) : ListView(padding:const EdgeInsets.all(16),children:[
        BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Text(_ref,textDirection:TextDirection.ltr,style:TextStyle(color:BmsDesign.primaryOf(context),fontWeight:FontWeight.w800,fontSize:17))),BmsBadge(_status)]),
          const Divider(height:28), Text('العميل: $_client'),const SizedBox(height:10),Text('التاريخ: ${(_quote.quoteDate ?? _quote.createdAt ?? '').split('T').first}'),
        ])),
        const Text('البنود',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:12),
        ..._items.map((i)=>BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(i.itemName,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:8),Text('${i.qty} ${i.unit} × ${i.unitPrice.toStringAsFixed(2)} $_currency'),if(i.itemDiscount>0) Text('خصم البند: ${i.itemDiscount.toStringAsFixed(2)}'),Align(alignment:AlignmentDirectional.centerEnd,child:BmsBadge('${i.total.toStringAsFixed(2)} $_currency'))]))),
        Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(gradient:LinearGradient(colors:[BmsDesign.primaryOf(context),BmsDesign.deepOf(context)]),borderRadius:BorderRadius.circular(24)),child:DefaultTextStyle(style:const TextStyle(color:Colors.white,fontFamily:'Cairo'),child:Column(children:[
          bmsAmountRow('المجموع','${_items.fold(0.0,(s,i)=>s+i.total).toStringAsFixed(2)} $_currency'),bmsAmountRow('الخصم','${_quote.discount.toStringAsFixed(2)} $_currency'),const Divider(color:Colors.white24),bmsAmountRow('الإجمالي النهائي','${_quote.calculatedTotal.toStringAsFixed(2)} $_currency'),
        ]))),
        if ((_quote.notes ?? '').isNotEmpty) Padding(padding:const EdgeInsets.symmetric(vertical:16),child:Text(_quote.notes!)),
        TextButton.icon(onPressed:() => _edit(clone:true),icon:const Icon(Icons.copy_outlined),label:const Text('نسخ كعرض جديد')),
      ]),
      bottomNavigationBar: _loading ? null : SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Row(children:[Expanded(child:OutlinedButton(onPressed:_busy || _quote.status=='approved' ? null : () => _setStatus('approved'),child:const Text('اعتماد العرض'))),const SizedBox(width:12),Expanded(child:OutlinedButton(onPressed:_busy ? null : () async { if(_quote.status!='approved') await _setStatus('sent'); if(mounted) await _share(); },child:const Text('إرسال للعميل')))]),
        const SizedBox(height:8),SizedBox(width:double.infinity,child:FilledButton(onPressed:_busy ? null : _convert,child:Text(_busy ? 'جارٍ التنفيذ...' : 'تحويل إلى فاتورة'))),
      ]))),
    );
  }
}

