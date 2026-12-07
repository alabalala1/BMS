import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../providers/treasury_provider.dart';
import '../../settings/providers/settings_provider.dart';

class TreasuryScreen extends StatefulWidget {
  const TreasuryScreen({super.key});
  @override
  State<TreasuryScreen> createState()=>_TreasuryScreenState();
}
class _TreasuryScreenState extends State<TreasuryScreen> {
  final _amountController=TextEditingController(),_descController=TextEditingController();
  String _selectedType='deposit',_filter='all';
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)context.read<TreasuryProvider>().fetchTransactions();});}
  @override
  void dispose(){_amountController.dispose();_descController.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final provider=context.watch<TreasuryProvider>(),currency=context.watch<SettingsProvider>().getSetting('currency','USD');
    final rows=provider.transactions.where((t)=>_filter=='all'||t.type==_filter).toList();
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('الخزينة ورأس المال',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),actions:[IconButton(tooltip:'تصفية الحركات',onPressed:()async{final filter=await bmsSortSheet(c,_filter,{'all':'كل الحركات','deposit':'الإيداعات','withdrawal':'المسحوبات'});if(filter!=null&&mounted)setState(()=>_filter=filter);},icon:const Icon(Icons.filter_list_rounded))]),
      body:provider.isLoading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:provider.fetchTransactions,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(16,16,16,96),children:[
        Container(key:const ValueKey('treasury-balance'),padding:const EdgeInsets.all(24),decoration:BoxDecoration(gradient:LinearGradient(colors:[BmsDesign.primaryOf(context),BmsDesign.deepOf(context)],begin:Alignment.topRight,end:Alignment.bottomLeft),borderRadius:BorderRadius.circular(26),boxShadow:[BoxShadow(color:BmsDesign.primaryOf(context).withValues(alpha:.15),blurRadius:20,offset:const Offset(0,8))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('الرصيد الحالي',style:TextStyle(color:Colors.white70,fontSize:13,fontWeight:FontWeight.w600)),const SizedBox(height:12),FittedBox(fit:BoxFit.scaleDown,child:Text('$currency ${provider.currentBalance.toStringAsFixed(2)}',textDirection:TextDirection.ltr,style:const TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.w800))),
          const Divider(height:32,color:Colors.white24),Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:_heroAmount('إجمالي الإيداعات ↓',provider.totalDeposits,currency)),const SizedBox(width:12),Expanded(child:_heroAmount('إجمالي المسحوبات ↑',provider.totalWithdrawals,currency))]),
        ])),const SizedBox(height:24),const Text('حركات الخزينة',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:14),
        if(rows.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('لا توجد حركات مطابقة'))),
        ...rows.map((t){final deposit=t.type=='deposit',color=deposit?BmsDesign.primaryOf(context):const Color(0xFFF43F5E);return Padding(padding:const EdgeInsets.only(bottom:12),child:BmsSurface(key:ValueKey('transaction-${t.id}'),radius:20,child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
          Container(width:38,height:38,decoration:BoxDecoration(color:color.withValues(alpha:.10),borderRadius:BorderRadius.circular(12)),child:Icon(deposit?Icons.arrow_downward_rounded:Icons.arrow_upward_rounded,color:color,size:22)),const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t.description?.isNotEmpty==true?t.description!:deposit?'إيداع':'سحب',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(t.transactionDate?.split('T').first??'غير محدد',textDirection:TextDirection.ltr,style:const TextStyle(fontSize:10,color:Colors.grey))])),const SizedBox(width:8),Flexible(child:Text('$currency ${deposit?'+':'−'}${t.amount.toStringAsFixed(2)}',textDirection:TextDirection.ltr,style:TextStyle(color:color,fontWeight:FontWeight.w800,fontSize:13))),
        ])));
        }),
      ])),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton.extended(onPressed:()=>_showAddTransactionModal(currency),icon:const Icon(Icons.add),label:const Text('إضافة حركة'))));
  }
  Widget _heroAmount(String label,double value,String currency)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white70,fontSize:10)),const SizedBox(height:6),FittedBox(fit:BoxFit.scaleDown,child:Text('$currency ${value.toStringAsFixed(2)}',textDirection:TextDirection.ltr,style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w800)))]);
  Future<void> _showAddTransactionModal(String currency)async{
    _amountController.clear();_descController.clear();_selectedType='deposit';final form=GlobalKey<FormState>();bool saving=false;
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,builder:(sheet)=>StatefulBuilder(builder:(sheet,update)=>BmsPage(builder:(c)=>SingleChildScrollView(padding:EdgeInsets.fromLTRB(24,0,24,MediaQuery.viewInsetsOf(c).bottom+24),child:Form(key:form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('إضافة حركة خزينة جديدة',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:16),DropdownButtonFormField<String>(initialValue:_selectedType,decoration:const InputDecoration(labelText:'نوع العملية'),items:const[DropdownMenuItem(value:'deposit',child:Text('إيداع')),DropdownMenuItem(value:'withdrawal',child:Text('سحب'))],onChanged:saving?null:(v)=>update(()=>_selectedType=v!)),const SizedBox(height:16),
      TextFormField(controller:_amountController,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'المبلغ',suffixText:currency),validator:(v){final n=double.tryParse(v??'');return n==null||!n.isFinite||n<=0?'أدخل مبلغاً صحيحاً أكبر من صفر':null;}),const SizedBox(height:16),
      TextFormField(controller:_descController,maxLines:2,decoration:const InputDecoration(labelText:'البيان (سبب الحركة)')),const SizedBox(height:24),FilledButton(onPressed:saving?null:()async{
        if(!form.currentState!.validate())return;update(()=>saving=true);
        try{await context.read<TreasuryProvider>().addTransaction(_selectedType,double.parse(_amountController.text),_descController.text.trim());if(sheet.mounted)Navigator.pop(sheet);if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ الحركة بنجاح')));}
        catch(_){if(sheet.mounted){update(()=>saving=false);ScaffoldMessenger.of(sheet).showSnackBar(const SnackBar(content:Text('تعذر حفظ الحركة، حاول مجدداً')));}}
      },child:Text(saving?'جارٍ الحفظ...':'حفظ الحركة')),
    ]))))));
  }
}

