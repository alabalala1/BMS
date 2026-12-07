import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../../../core/widgets/document_preview_screen.dart';
import '../../../core/utils/pdf_helper.dart';
import '../../../core/utils/sales_document.dart';
import '../../clients/providers/clients_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../treasury/providers/treasury_provider.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';
import '../providers/invoices_provider.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final InvoiceModel invoice;
  final bool initialPreview, initialPayment;
  const InvoiceDetailsScreen({super.key,required this.invoice,this.initialPreview=false,this.initialPayment=false});
  @override
  State<InvoiceDetailsScreen> createState()=>_InvoiceDetailsScreenState();
}
class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  List<InvoiceItemModel> _items=[];
  List<PaymentModel> _payments=[];
  bool _loading=true;
  String? _error;
  InvoiceModel get _invoice=>context.read<InvoicesProvider>().invoices.firstWhere((i)=>i.id==widget.invoice.id,orElse:()=>widget.invoice);
  String get _currency=>_invoice.currency.isEmpty ? context.read<SettingsProvider>().getSetting('currency','USD') : _invoice.currency;
  double get _paid=>_payments.fold(0,(s,p)=>s+p.amount);
  double get _remaining=>(_invoice.totalAmount-_paid).clamp(0,double.infinity).toDouble();
  String get _status=>_remaining<=.005 ? 'مدفوعة بالكامل' : _paid>0 ? 'مدفوعة جزئياً' : 'غير مدفوعة';
  Color get _statusColor=>_remaining<=.005 ? BmsDesign.primaryOf(context) : _paid>0 ? const Color(0xFFF59E0B) : const Color(0xFFF43F5E);
  String get _ref=>'INV-${_invoice.id.length>8 ? _invoice.id.substring(0,8).toUpperCase() : _invoice.id}';
  String get _client {
    for(final p in context.read<ProjectsProvider>().projects){if(p.id==_invoice.projectId){for(final c in context.read<ClientsProvider>().clients){if(c.id==p.clientId)return c.name;}}}return 'عميل غير متاح';
  }
  String get _project { for(final p in context.read<ProjectsProvider>().projects){if(p.id==_invoice.projectId)return p.name;}return 'مشروع غير متاح'; }
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_)async{await _load();if(!mounted||_error!=null)return;if(widget.initialPreview)_preview();else if(widget.initialPayment)_payment();});}
  Future<void> _load()async{
    try{
      final p=context.read<InvoicesProvider>(), projects=context.read<ProjectsProvider>(),clients=context.read<ClientsProvider>();
      await Future.wait([p.fetchInvoices(),projects.fetchProjects(),clients.fetchClients()]);
      final items=await p.getInvoiceItems(widget.invoice.id), payments=await p.getPayments(widget.invoice.id);
      if(mounted)setState((){_items=items;_payments=payments;_loading=false;_error=null;});
    }catch(_){if(mounted)setState((){_loading=false;_error='تعذر تحميل الفاتورة';});}
  }
  Future<File> _pdf()=>SalesDocument.generate(ref:_ref,title:'فاتورة مبيعات',client:_client,date:(_invoice.createdAt??'').split('T').first,currency:_currency,
    rows:_items.map((i)=>[i.itemName,'${i.qty}',i.unitPrice.toStringAsFixed(2),i.total.toStringAsFixed(2)]).toList(),total:_invoice.totalAmount,discount:_invoice.discount,paid:_paid,status:_status,notes:_invoice.notes??'',settings:context.read<SettingsProvider>().settings);
  void _preview()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>DocumentPreviewScreen(generate:_pdf,filename:'$_ref.pdf',qrData:jsonEncode({'ref':_ref,'total':_invoice.totalAmount,'currency':_currency}))));
  Future<void> _share()async{try{await PdfHelper.shareFile(await _pdf(),_ref);}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر مشاركة المستند')));}}
  Future<void> _payment()async{
    if(_remaining<=.005)return;
    final result=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,
      shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(32))),
      builder:(_)=>_PaymentSheet(invoice:_invoice,remaining:_remaining,currency:_currency));
    if(result==true&&mounted)await _load();
  }
  Future<void> _delete()async{
    if(_paid>0)return;
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف الفاتورة؟'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));
    if(yes!=true||!mounted)return;
    try{await context.read<InvoicesProvider>().deleteInvoice(_invoice.id);if(mounted)Navigator.pop(context);}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف الفاتورة')));}
  }
  @override
  Widget build(BuildContext context){
    context.watch<InvoicesProvider>();
    String money(double n)=>'${n.toStringAsFixed(2)} $_currency';
    return Scaffold(appBar:AppBar(title:const Text('تفاصيل الفاتورة',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),actions:[
      if(!_loading&&_paid==0)IconButton(tooltip:'حذف',onPressed:_delete,icon:const Icon(Icons.delete_outline,color:Color(0xFFF43F5E))),
      IconButton(tooltip:'معاينة A4',onPressed:_loading?null:_preview,icon:Icon(Icons.description_outlined,color:BmsDesign.primaryOf(context))),
      IconButton(tooltip:'رمز مرجع الفاتورة',onPressed:_loading?null:()=>SalesDocument.showQr(context,jsonEncode({'ref':_ref,'currency':_currency,'total':_invoice.totalAmount})),icon:const Icon(Icons.qr_code)),
      IconButton(tooltip:'مشاركة',onPressed:_loading?null:_share,icon:const Icon(Icons.share_outlined)),
    ]),body:_loading?const Center(child:CircularProgressIndicator()):_error!=null?Center(child:TextButton(onPressed:_load,child:Text(_error!))):RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
      BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Wrap(spacing:12,runSpacing:8,alignment:WrapAlignment.spaceBetween,children:[Text(_ref,textDirection:TextDirection.ltr,style:TextStyle(color:BmsDesign.primaryOf(context),fontWeight:FontWeight.w800,fontSize:18)),BmsBadge(_status,color:_statusColor)]),
        const Divider(height:28),Text('العميل: $_client'),Text('المشروع: $_project'),const SizedBox(height:12),Text('تاريخ الإصدار: ${(_invoice.createdAt??'').split('T').first}'),
      ])),
      BmsCard(child:Column(children:[bmsAmountRow('إجمالي الفاتورة',money(_invoice.totalAmount)),bmsAmountRow('المدفوع',money(_paid),color:BmsDesign.primaryOf(context)),const SizedBox(height:12),
        ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(minHeight:8,value:_invoice.totalAmount>0?(_paid/_invoice.totalAmount).clamp(0,1):1,color:BmsDesign.primaryOf(context))),
        const Divider(height:28),bmsAmountRow('المتبقي للتحصيل',money(_remaining),color:_remaining<=.005?BmsDesign.primaryOf(context):const Color(0xFFF43F5E)),
      ])),
      const Text('البنود',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:12),
      ..._items.map((i)=>BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(i.itemName,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:8),Text('${i.qty} × ${i.unitPrice.toStringAsFixed(2)} $_currency'),Align(alignment:AlignmentDirectional.centerEnd,child:BmsBadge(money(i.total)))]))),
      if(_payments.isNotEmpty)...[
        const Text('سجل الدفعات المحصلة',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:12),
        ..._payments.map((p)=>BmsCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[bmsAmountRow((p.paymentDate??'').split('T').first,money(p.amount),color:BmsDesign.primaryOf(context)),Text({'cash':'نقدي','transfer':'حوالة','deposit':'إيداع','check':'شيك'}[p.paymentMethod]??p.paymentMethod),if((p.transactionId??'').isNotEmpty)Text('المرجع: ${p.transactionId}'),if((p.notes??'').isNotEmpty)Text(p.notes!)]))),
      ],
    ])),bottomNavigationBar:_loading||_remaining<=.005?null:SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:FilledButton.icon(style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(50)),onPressed:_payment,icon:const Icon(Icons.add_card_outlined),label:const Text('تسجيل دفعة (تحصيل)')))));
  }
}
class _PaymentSheet extends StatefulWidget{
  final InvoiceModel invoice;
  final double remaining;
  final String currency;
  const _PaymentSheet({required this.invoice,required this.remaining,required this.currency});
  @override
  State<_PaymentSheet> createState()=>_PaymentSheetState();
}
class _PaymentSheetState extends State<_PaymentSheet>{
  final _form=GlobalKey<FormState>();
  late final TextEditingController _amount;
  final _cash=TextEditingController(),_reference=TextEditingController(),_notes=TextEditingController();
  String _method='cash';bool _saving=false;
  @override
  void initState(){super.initState();_amount=TextEditingController(text:widget.remaining.toStringAsFixed(2));}
  @override
  void dispose(){for(final c in [_amount,_cash,_reference,_notes]){c.dispose();}super.dispose();}
  @override
  Widget build(BuildContext context){
    final primary=context.read<SettingsProvider>().getSetting('currency','USD'),foreign=widget.currency!=primary;
    return SingleChildScrollView(padding:EdgeInsets.fromLTRB(24,0,24,MediaQuery.viewInsetsOf(context).bottom+24),child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('تسجيل دفعة (تحصيل)',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:16),
      TextFormField(controller:_amount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'المبلغ',suffixText:widget.currency),validator:(v){final n=double.tryParse(v??'');return n==null||!n.isFinite||n<=0||n-widget.remaining>.005?'أدخل مبلغاً بين صفر والمتبقي ${widget.remaining.toStringAsFixed(2)}':null;}),
      if(foreign)...[const SizedBox(height:16),TextFormField(controller:_cash,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'المقابل بعملة الخزينة',suffixText:primary),validator:(v){final n=double.tryParse(v??'');return n==null||!n.isFinite||n<=0?'أدخل القيمة المقابلة المستلمة فعلياً':null;})],
      const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_method,decoration:const InputDecoration(labelText:'طريقة الدفع'),items:const [DropdownMenuItem(value:'cash',child:Text('نقدي')),DropdownMenuItem(value:'transfer',child:Text('حوالة بنكية')),DropdownMenuItem(value:'deposit',child:Text('إيداع')),DropdownMenuItem(value:'check',child:Text('شيك'))],onChanged:_saving?null:(v)=>setState(()=>_method=v!)),
      const SizedBox(height:16),TextField(controller:_reference,decoration:const InputDecoration(labelText:'رقم المرجع (اختياري)')),
      const SizedBox(height:16),TextField(controller:_notes,decoration:const InputDecoration(labelText:'ملاحظات'),maxLines:2),const SizedBox(height:24),
      FilledButton(onPressed:_saving?null:()async{
        if(!_form.currentState!.validate())return;setState(()=>_saving=true);
        final invoices=context.read<InvoicesProvider>(),treasury=context.read<TreasuryProvider>();
        try{
          await invoices.addPayment(widget.invoice.id,double.parse(_amount.text),_method,_reference.text.trim(),_notes.text.trim(),treasuryAmount:foreign?double.parse(_cash.text):null);
          // Payment is already committed. A refresh failure must not enable a second submission.
          if(mounted)Navigator.pop(context,true);
          await treasury.fetchTransactions();
        }catch(e){if(mounted){setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('تعذر حفظ الدفعة: $e')));}}
      },child:Text(_saving?'جارٍ الحفظ...':'حفظ الدفعة')),
    ])));
  }
}

