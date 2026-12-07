import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../providers/invoices_provider.dart';
import '../models/invoice_model.dart';
import 'invoice_details_screen.dart';
import 'create_invoice_screen.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../settings/providers/settings_provider.dart';

class InvoicesScreen extends StatefulWidget {
  final bool filterUnpaid,filterOverdue;
  const InvoicesScreen({super.key,this.filterUnpaid=false,this.filterOverdue=false});
  @override
  State<InvoicesScreen> createState()=>_InvoicesScreenState();
}
class _InvoicesScreenState extends State<InvoicesScreen> {
  String _searchQuery='',_filter='الكل',_sortCriteria='newest';
  @override
  void initState(){super.initState();_filter=widget.filterOverdue?'متأخرة':widget.filterUnpaid?'غير مدفوعة':'الكل';WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_refresh();});}
  Future<void> _refresh()async{await Future.wait([context.read<InvoicesProvider>().fetchInvoices(),context.read<ProjectsProvider>().fetchProjects(),context.read<ClientsProvider>().fetchClients()]);}
  double _remaining(InvoiceModel i)=>(i.totalAmount-i.paidAmount).clamp(0,double.infinity).toDouble();
  bool _late(InvoiceModel i){final due=DateTime.tryParse(i.dueDate??'');return _remaining(i)>.005&&due!=null&&due.isBefore(DateTime.now());}
  String _status(InvoiceModel i)=>_remaining(i)<=.005?'مدفوعة':_late(i)?'متأخرة':i.paidAmount>0?'مدفوعة جزئياً':'غير مدفوعة';
  Color _color(InvoiceModel i)=>_remaining(i)<=.005?BmsDesign.primaryOf(context):_late(i)?const Color(0xFFBE123C):i.paidAmount>0?const Color(0xFFF59E0B):const Color(0xFFF43F5E);
  String _project(String id){for(final p in context.read<ProjectsProvider>().projects){if(p.id==id)return p.name;}return 'مشروع غير متاح';}
  String _client(String id){for(final p in context.read<ProjectsProvider>().projects){if(p.id==id){for(final c in context.read<ClientsProvider>().clients){if(c.id==p.clientId)return c.name;}}}return 'عميل غير متاح';}
  Future<void> _open(Widget page)async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>page));if(mounted)await _refresh();}
  bool _matches(InvoiceModel i)=>switch(_filter){'غير مدفوعة'=>_remaining(i)>.005,'متأخرة'=>_late(i),'مدفوعة جزئياً'=>i.paidAmount>0&&_remaining(i)>.005,'مدفوعة'=>_remaining(i)<=.005,_=>true};
  @override
  Widget build(BuildContext context){
    final provider=context.watch<InvoicesProvider>();context.watch<ProjectsProvider>();context.watch<ClientsProvider>();
    final currency=context.watch<SettingsProvider>().getSetting('currency','USD'),query=_searchQuery.trim().replaceAll('#','').toLowerCase();
    final invoices=provider.invoices.where((i)=>_matches(i)&&'${bmsRef('INV',i.id)} ${i.id} ${_project(i.projectId)} ${_client(i.projectId)}'.toLowerCase().contains(query)).toList();
    invoices.sort((a,b){final dates=bmsDate(a.createdAt).compareTo(bmsDate(b.createdAt));return _sortCriteria=='ref'?a.id.compareTo(b.id):(_sortCriteria=='oldest'?dates:-dates);});
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('الفواتير',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:'ترتيب الفواتير',icon:const Icon(Icons.sort_rounded),onPressed:()async{final sort=await bmsSortSheet(c,_sortCriteria,bmsSortOptions);if(sort!=null&&mounted)setState(()=>_sortCriteria=sort);})]),
      body:Column(children:[Padding(padding:const EdgeInsets.all(16),child:Column(children:[BmsSearch(hint:'بحث برقم الفاتورة أو العميل...',onChanged:(v)=>setState(()=>_searchQuery=v)),const SizedBox(height:10),BmsFilters(labels:const ['الكل','غير مدفوعة','متأخرة','مدفوعة جزئياً','مدفوعة'],selected:_filter,onSelected:(v)=>setState(()=>_filter=v))])),
        Expanded(child:provider.isLoading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:_refresh,child:invoices.isEmpty?ListView(physics:const AlwaysScrollableScrollPhysics(),children:const [Padding(padding:EdgeInsets.all(32),child:Center(child:Text('لا توجد فواتير مطابقة')))]):ListView.separated(
          padding:const EdgeInsets.fromLTRB(16,0,16,96),itemCount:invoices.length,separatorBuilder:(_,i)=>const SizedBox(height:12),itemBuilder:(c,index){final i=invoices[index];final code=i.currency.isEmpty?currency:i.currency,remaining=_remaining(i);
            return BmsSurface(key:ValueKey('invoice-${i.id}'),onTap:()=>_open(InvoiceDetailsScreen(invoice:i)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[Expanded(child:Text(bmsRef('INV',i.id),textDirection:TextDirection.ltr,textAlign:TextAlign.right,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:14))),const SizedBox(width:8),Flexible(child:BmsBadge(_status(i),color:_color(i)))]),
              const SizedBox(height:14),Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.folder_open_outlined,size:18,color:BmsDesign.primaryOf(context)),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_project(i.projectId),style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),const SizedBox(height:4),Text('العميل: ${_client(i.projectId)}',style:TextStyle(fontSize:11,color:Theme.of(c).colorScheme.onSurfaceVariant))]))]),
              const SizedBox(height:14),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(minHeight:4,color:BmsDesign.primaryOf(context),backgroundColor:Theme.of(c).colorScheme.surfaceContainerHighest,value:i.totalAmount>0?(i.paidAmount/i.totalAmount).clamp(0,1):1)),
              const SizedBox(height:16),IntrinsicHeight(child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                Expanded(child:_amount('الإجمالي',i.totalAmount,code,null)),const VerticalDivider(width:16,thickness:1),
                Expanded(child:_amount('المدفوع',i.paidAmount,code,BmsDesign.primaryOf(context))),const VerticalDivider(width:16,thickness:1),
                Expanded(child:_amount('المتبقي',remaining,code,remaining>.005?const Color(0xFFF43F5E):BmsDesign.primaryOf(context))),
              ])),
            ]));
          }))),
      ]),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton(tooltip:'فاتورة جديدة',onPressed:()=>_open(const CreateInvoiceScreen()),child:const Icon(Icons.add))));
  }
  Widget _amount(String label,double value,String currency,Color? color)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontSize:10,color:Colors.grey)),const SizedBox(height:6),FittedBox(fit:BoxFit.scaleDown,child:Text(value.toStringAsFixed(2),textDirection:TextDirection.ltr,style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:color))),Text(currency,textDirection:TextDirection.ltr,style:const TextStyle(fontSize:9,color:Colors.grey))]);
}

