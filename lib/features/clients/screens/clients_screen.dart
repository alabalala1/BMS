import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../../../core/widgets/bms_widgets.dart';
import '../providers/clients_provider.dart';
import '../models/client_model.dart';
import '../../projects/providers/projects_provider.dart';
import '../../projects/models/project_model.dart';
import '../../projects/screens/project_workspace_screen.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../invoices/models/invoice_model.dart';
import '../../invoices/screens/invoice_details_screen.dart';
import '../../settings/providers/settings_provider.dart';
import 'client_details_screen.dart';
import 'add_client_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});
  @override
  State<ClientsScreen> createState()=>_ClientsScreenState();
}
class _ClientsScreenState extends State<ClientsScreen> {
  String _sortCriteria='name',_searchQuery='';
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_refresh();});}
  Future<void> _refresh()async{await Future.wait([context.read<ClientsProvider>().fetchClients(),context.read<ProjectsProvider>().fetchProjects(),context.read<InvoicesProvider>().fetchInvoices()]);}
  Future<void> _open(Widget page)async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>page));if(mounted)await _refresh();}
  double _remaining(InvoiceModel i)=>(i.totalAmount-i.paidAmount).clamp(0,double.infinity).toDouble();
  Future<void> _contact(ClientModel client,List<ProjectModel> projects,List<InvoiceModel> invoices,String primary)async{
    final ids=projects.map((p)=>p.id).toSet(),totals=<String,double>{};final refs=<String>[];
    for(final i in invoices.where((i)=>ids.contains(i.projectId)&&_remaining(i)>.005)){
      final currency=i.currency.isEmpty?primary:i.currency;totals[currency]=(totals[currency]??0)+_remaining(i);refs.add(bmsRef('INV',i.id));
    }
    final message=totals.isEmpty?'مرحباً ${client.name}، نشكركم على تعاملكم معنا. لا توجد مبالغ مستحقة حالياً.':'مرحباً ${client.name}، نود تذكيركم بمراجعة حساباتكم.\nالمبالغ المتبقية: ${totals.entries.map((e)=>'${e.value.toStringAsFixed(2)} ${e.key}').join('، ')}\nالفواتير: ${refs.join('، ')}';
    final phone=(client.phone??'').replaceAll(RegExp(r'[^0-9]'),'');
    try{if(!await launchUrl(Uri.https('wa.me','/$phone',{'text':message}),mode:LaunchMode.externalApplication)&&mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح واتساب')));}}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر فتح واتساب')));}
  }
  @override
  Widget build(BuildContext context){
    final clients=context.watch<ClientsProvider>(),projects=context.watch<ProjectsProvider>(),invoices=context.watch<InvoicesProvider>();
    final currency=context.watch<SettingsProvider>().getSetting('currency','USD'),query=_searchQuery.trim().toLowerCase();
    final list=clients.clients.where((c)=>'${c.name} ${c.company??''} ${c.phone??''}'.toLowerCase().contains(query)).toList();
    double dues(ClientModel c){final ids=projects.projects.where((p)=>p.clientId==c.id).map((p)=>p.id).toSet();return invoices.invoices.where((i)=>ids.contains(i.projectId)&&(i.currency.isEmpty||i.currency==currency)).fold(0.0,(sum,i)=>sum+_remaining(i));}
    list.sort((a,b)=>_sortCriteria=='projects_count'?projects.projects.where((p)=>p.clientId==b.id).length.compareTo(projects.projects.where((p)=>p.clientId==a.id).length):_sortCriteria=='highest_dues'?dues(b).compareTo(dues(a)):a.name.compareTo(b.name));
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('متابعة العملاء والمشاريع',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:'ترتيب العملاء',icon:const Icon(Icons.filter_list_rounded),onPressed:()async{
      final sort=await bmsSortSheet(c,_sortCriteria,{'name':'الاسم أبجدياً','highest_dues':'الأعلى مديونية ($currency)','projects_count':'الأكثر مشاريع'});if(sort!=null&&mounted)setState(()=>_sortCriteria=sort);
    })]),body:Column(children:[Padding(padding:const EdgeInsets.all(16),child:BmsSearch(hint:'بحث باسم العميل، الشركة، أو الهاتف...',onChanged:(v)=>setState(()=>_searchQuery=v))),
      Expanded(child:clients.isLoading||projects.isLoading||invoices.isLoading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:_refresh,child:list.isEmpty?ListView(physics:const AlwaysScrollableScrollPhysics(),children:const[Padding(padding:EdgeInsets.all(32),child:Center(child:Text('لا يوجد عملاء مطابقون')))]):ListView.separated(
        padding:const EdgeInsets.fromLTRB(16,0,16,96),itemCount:list.length,separatorBuilder:(_,i)=>const SizedBox(height:12),itemBuilder:(c,index){final client=list[index],owned=projects.projects.where((p)=>p.clientId==client.id).toList();
          return BmsSurface(key:ValueKey('client-${client.id}'),onTap:()=>_open(ClientDetailsScreen(client:client)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[CircleAvatar(backgroundColor:BmsDesign.primaryOf(context).withValues(alpha:.10),child:Icon(Icons.person_outline,color:BmsDesign.primaryOf(context))),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(client.name,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),if((client.company??'').isNotEmpty)Text(client.company!,style:const TextStyle(fontSize:11,color:Colors.grey)),if((client.phone??'').isNotEmpty)Text(client.phone!,textDirection:TextDirection.ltr,style:const TextStyle(fontSize:11,color:Colors.grey))])),
              if((client.phone??'').isNotEmpty)IconButton(tooltip:'مراسلة عبر واتساب',onPressed:()=>_contact(client,owned,invoices.invoices,currency),icon:Icon(Icons.chat_outlined,color:BmsDesign.primaryOf(context)))]),
            if(owned.isEmpty)const Padding(padding:EdgeInsets.only(top:16),child:Text('لا توجد مشاريع مسجلة لهذا العميل.',style:TextStyle(fontSize:12,color:Colors.grey))),
            ...owned.map((p)=>_project(c,p,client.name,invoices.invoices,currency)),
          ]));
        }))),
    ]),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton.extended(onPressed:()=>_open(const AddClientScreen()),icon:const Icon(Icons.add),label:const Text('عميل جديد'))));
  }
  Widget _project(BuildContext c,ProjectModel p,String client,List<InvoiceModel> all,String primary){
    final invoices=all.where((i)=>i.projectId==p.id).toList(),unpaid=invoices.where((i)=>_remaining(i)>.005).toList();
    return Container(margin:const EdgeInsets.only(top:14),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:BmsDesign.primaryOf(context).withValues(alpha:.06),borderRadius:BorderRadius.circular(16),border:Border.all(color:BmsDesign.primaryOf(context).withValues(alpha:.12))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      InkWell(onTap:()=>_open(ProjectWorkspaceScreen(projectId:p.id,projectName:p.name,clientName:client)),child:Row(children:[Icon(Icons.folder_open_outlined,color:BmsDesign.primaryOf(context),size:18),const SizedBox(width:8),Expanded(child:Text(p.name,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800))),const SizedBox(width:6),Flexible(child:BmsBadge(p.status,color:p.status=='completed'?BmsDesign.primaryOf(context):const Color(0xFFF59E0B)))])),
      const SizedBox(height:10),Text('عدد الفواتير: ${invoices.length}',style:const TextStyle(fontSize:11)),
      if(unpaid.isEmpty&&invoices.isNotEmpty)Padding(padding:EdgeInsets.only(top:8),child:Text('جميع الفواتير مسددة بالكامل',style:TextStyle(fontSize:11,color:BmsDesign.primaryOf(context)))),
      if(unpaid.isNotEmpty)...[const Divider(height:24),const Text('الفواتير المستحقة (المتأخرات)',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800,color:Color(0xFFF43F5E))),
        ...unpaid.map((i){final code=i.currency.isEmpty?primary:i.currency;return Padding(padding:const EdgeInsets.only(top:8),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(bmsRef('INV',i.id),textDirection:TextDirection.ltr,style:const TextStyle(fontSize:11)),Text('المتبقي: ${_remaining(i).toStringAsFixed(2)} $code',style:const TextStyle(fontSize:11,color:Color(0xFFF43F5E)))])),const SizedBox(width:8),FilledButton(style:FilledButton.styleFrom(minimumSize:const Size(0,32),padding:const EdgeInsets.symmetric(horizontal:14),shape:const StadiumBorder()),onPressed:()=>_open(InvoiceDetailsScreen(invoice:i,initialPayment:true)),child:const Text('سداد',style:TextStyle(fontSize:11)))]));}),
      ],
    ]));
  }
}

