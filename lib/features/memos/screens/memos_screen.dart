import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../providers/memos_provider.dart';
import '../models/memo_model.dart';
import 'create_memo_screen.dart';

class MemosScreen extends StatefulWidget {
  const MemosScreen({super.key});
  @override
  State<MemosScreen> createState()=>_MemosScreenState();
}
class _MemosScreenState extends State<MemosScreen> {
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)context.read<MemosProvider>().fetchMemos();});}
  Future<void> _create()async{
    final saved=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,builder:(_)=>const _MemoSheet());
    if(saved==true&&mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ المذكرة بنجاح')));
  }
  Future<void> _delete(MemoModel memo)async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف المذكرة؟'),content:Text(memo.title),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));
    if(yes!=true||!mounted)return;try{await context.read<MemosProvider>().deleteMemo(memo.id);}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف المذكرة')));}
  }
  @override
  Widget build(BuildContext context){
    final provider=context.watch<MemosProvider>();
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('المذكرات العامة',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800))),
      body:provider.isLoading?const Center(child:CircularProgressIndicator()):provider.error!=null?Center(child:TextButton(onPressed:provider.fetchMemos,child:const Text('تعذر تحميل المذكرات، أعد المحاولة'))):RefreshIndicator(onRefresh:provider.fetchMemos,child:provider.memos.isEmpty?ListView(physics:const AlwaysScrollableScrollPhysics(),children:const[Padding(padding:EdgeInsets.all(32),child:Center(child:Text('لا توجد مذكرات محفوظة')))]):ListView.separated(
        padding:const EdgeInsets.fromLTRB(16,16,16,96),itemCount:provider.memos.length,separatorBuilder:(_,i)=>const SizedBox(height:12),itemBuilder:(c,index){final memo=provider.memos[index];return BmsSurface(key:ValueKey('memo-${memo.id}'),radius:20,
          onTap:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>CreateMemoScreen(memo:memo)));if(mounted)await provider.fetchMemos();},
          child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(memo.title,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),const SizedBox(height:10),Text('إلى: ${memo.toName?.isNotEmpty==true?memo.toName:'غير محدد'}',style:const TextStyle(fontSize:11,color:Colors.grey)),const SizedBox(height:4),Text('التاريخ: ${memo.date??''}',style:const TextStyle(fontSize:11,color:Colors.grey))])),
            IconButton(tooltip:'حذف المذكرة',onPressed:()=>_delete(memo),icon:const Icon(Icons.delete_outline,color:Color(0xFFF43F5E))),
          ]));
        })),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton(tooltip:'إضافة مذكرة جديدة',onPressed:_create,child:const Icon(Icons.add))));
  }
}
class _MemoSheet extends StatefulWidget {
  const _MemoSheet();
  @override
  State<_MemoSheet> createState()=>_MemoSheetState();
}
class _MemoSheetState extends State<_MemoSheet> {
  final _form=GlobalKey<FormState>(),_title=TextEditingController(),_to=TextEditingController(),_content=TextEditingController();
  DateTime _date=DateTime.now();bool _saving=false;
  @override
  void dispose(){_title.dispose();_to.dispose();_content.dispose();super.dispose();}
  String? _required(String? v)=>v==null||v.trim().isEmpty?'هذا الحقل مطلوب':null;
  Future<void> _save()async{
    if(!_form.currentState!.validate())return;setState(()=>_saving=true);
    try{await context.read<MemosProvider>().addMemo(_title.text.trim(),_to.text.trim(),_content.text.trim(),_date.toIso8601String().split('T').first);if(mounted)Navigator.pop(context,true);}
    catch(_){if(mounted){setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حفظ المذكرة، حاول مجدداً')));}}
  }
  @override
  Widget build(BuildContext context)=>BmsPage(builder:(c)=>SingleChildScrollView(padding:EdgeInsets.fromLTRB(24,0,24,MediaQuery.viewInsetsOf(c).bottom+24),child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('مذكرة جديدة',style:TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:16),
    TextFormField(controller:_title,validator:_required,decoration:const InputDecoration(labelText:'العنوان / الموضوع')),const SizedBox(height:12),TextFormField(controller:_to,decoration:const InputDecoration(labelText:'إلى')),
    const SizedBox(height:12),OutlinedButton.icon(onPressed:_saving?null:()async{final date=await showDatePicker(context:c,initialDate:_date,firstDate:DateTime(2000),lastDate:DateTime(2100));if(date!=null&&mounted)setState(()=>_date=date);},icon:const Icon(Icons.event_outlined),label:Text('التاريخ: ${_date.toIso8601String().split('T').first}')),
    const SizedBox(height:12),TextFormField(controller:_content,validator:_required,minLines:3,maxLines:6,decoration:const InputDecoration(labelText:'المحتوى',alignLabelWithHint:true)),const SizedBox(height:20),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'جارٍ الحفظ...':'حفظ المذكرة')),
  ]))));
}

