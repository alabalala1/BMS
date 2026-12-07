import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../providers/quotations_provider.dart';
import '../models/quotation_model.dart';
import 'create_quotation_screen.dart';
import 'quotation_details_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';

class QuotationsScreen extends StatefulWidget {
  const QuotationsScreen({super.key});
  @override
  State<QuotationsScreen> createState()=>_QuotationsScreenState();
}
class _QuotationsScreenState extends State<QuotationsScreen> {
  String _searchQuery='',_filter='الكل',_sortCriteria='newest';
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_refresh();});}
  Future<void> _refresh()async{await Future.wait([context.read<QuotationsProvider>().fetchQuotations(),context.read<ProjectsProvider>().fetchProjects(),context.read<ClientsProvider>().fetchClients()]);}
  String _status(QuotationModel q)=>switch(q.status){'draft'=>'مسودة','approved'=>'معتمد','rejected'=>'مرفوض',_=>q.isActive==1?'نشط':'غير نشط'};
  String _project(String id){for(final p in context.read<ProjectsProvider>().projects){if(p.id==id)return p.name;}return 'مشروع غير متاح';}
  String _client(String id){for(final p in context.read<ProjectsProvider>().projects){if(p.id==id){for(final c in context.read<ClientsProvider>().clients){if(c.id==p.clientId)return c.name;}}}return 'عميل غير متاح';}
  Future<void> _open(Widget page)async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>page));if(mounted)await _refresh();}
  @override
  Widget build(BuildContext context){
    final provider=context.watch<QuotationsProvider>();context.watch<ProjectsProvider>();context.watch<ClientsProvider>();
    final currency=context.watch<SettingsProvider>().getSetting('currency','USD');
    final query=_searchQuery.trim().replaceAll('#','').toLowerCase();
    final quotes=provider.quotations.where((q)=>(_filter=='الكل'||_status(q)==_filter)&&'${bmsRef('QUO',q.id)} ${q.id} ${_project(q.projectId)} ${_client(q.projectId)}'.toLowerCase().contains(query)).toList();
    quotes.sort((a,b){final dates=bmsDate(a.quoteDate??a.createdAt).compareTo(bmsDate(b.quoteDate??b.createdAt));return _sortCriteria=='ref'?a.id.compareTo(b.id):(_sortCriteria=='oldest'?dates:-dates);});
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('عروض الأسعار',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:'ترتيب العروض',icon:const Icon(Icons.sort_rounded),onPressed:()async{final sort=await bmsSortSheet(c,_sortCriteria,bmsSortOptions);if(sort!=null&&mounted)setState(()=>_sortCriteria=sort);})]),
      body:Column(children:[Padding(padding:const EdgeInsets.all(16),child:Column(children:[BmsSearch(hint:'بحث برقم العرض، العميل، أو المشروع...',onChanged:(v)=>setState(()=>_searchQuery=v)),const SizedBox(height:10),BmsFilters(labels:const ['الكل','نشط','معتمد','مسودة'],selected:_filter,onSelected:(v)=>setState(()=>_filter=v))])),
        Expanded(child:provider.isLoading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:_refresh,child:quotes.isEmpty?ListView(physics:const AlwaysScrollableScrollPhysics(),children:const [Padding(padding:EdgeInsets.all(32),child:Center(child:Text('لا توجد عروض مطابقة')))]):ListView.separated(
          padding:const EdgeInsets.fromLTRB(16,0,16,96),itemCount:quotes.length,separatorBuilder:(_,i)=>const SizedBox(height:12),itemBuilder:(c,i){final q=quotes[i];final code=q.currency.isEmpty?currency:q.currency;
            return BmsSurface(key:ValueKey('quote-${q.id}'),onTap:()=>_open(QuotationDetailsScreen(quotation:q)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[Expanded(child:Text(bmsRef('QUO',q.id),textDirection:TextDirection.ltr,textAlign:TextAlign.right,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:14))),const SizedBox(width:8),BmsBadge(_status(q),color:q.status=='draft'?const Color(0xFFF59E0B):q.status=='rejected'?const Color(0xFFF43F5E):BmsDesign.primaryOf(context))]),
              const SizedBox(height:14),Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.folder_open_outlined,size:18,color:BmsDesign.primaryOf(context)),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_project(q.projectId),style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),const SizedBox(height:4),Text('العميل: ${_client(q.projectId)}',style:TextStyle(fontSize:11,color:Theme.of(c).colorScheme.onSurfaceVariant))]))]),
              const Divider(height:28),Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('تاريخ العرض',style:TextStyle(fontSize:10,color:Colors.grey)),const SizedBox(height:5),Text((q.quoteDate??q.createdAt??'').split('T').first,textDirection:TextDirection.ltr,style:const TextStyle(fontSize:12))])),
                const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[const Text('الإجمالي',style:TextStyle(fontSize:10,color:Colors.grey)),const SizedBox(height:5),FittedBox(fit:BoxFit.scaleDown,child:Text('$code ${q.calculatedTotal.toStringAsFixed(2)}',textDirection:TextDirection.ltr,style:TextStyle(fontWeight:FontWeight.w800,fontSize:16,color:BmsDesign.primaryOf(context))))])),
              ]),
            ]));
          }))),
      ]),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton.extended(onPressed:()=>_open(const CreateQuotationScreen()),icon:const Icon(Icons.add),label:const Text('إنشاء عرض'))));
  }
}

