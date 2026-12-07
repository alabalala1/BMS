import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../providers/catalog_provider.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});
  @override
  State<CatalogScreen> createState()=>_CatalogScreenState();
}
class _CatalogScreenState extends State<CatalogScreen> {
  String _searchQuery='';
  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)context.read<CatalogProvider>().fetchItems();});}
  Future<void> _edit([CatalogItemModel? item])async{await showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,builder:(_)=>_CatalogSheet(item:item));}
  Future<void> _delete(CatalogItemModel item)async{
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('حذف البند؟'),content:Text(item.name),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حذف'))]));
    if(yes!=true||!mounted)return;
    try{await context.read<CatalogProvider>().deleteItem(item.id);}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف البند')));}
  }
  @override
  Widget build(BuildContext context){
    final provider=context.watch<CatalogProvider>(),query=_searchQuery.trim().toLowerCase();
    final items=provider.items.where((i)=>i.name.toLowerCase().contains(query)).toList();
    return BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('الكتالوج',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800))),body:Column(children:[
      Padding(padding:const EdgeInsets.all(16),child:BmsSearch(hint:'بحث باسم البند...',onChanged:(v)=>setState(()=>_searchQuery=v))),
      Expanded(child:provider.isLoading?const Center(child:CircularProgressIndicator()):RefreshIndicator(onRefresh:provider.fetchItems,child:items.isEmpty?ListView(physics:const AlwaysScrollableScrollPhysics(),children:const[Padding(padding:EdgeInsets.all(32),child:Center(child:Text('لا توجد بنود مطابقة')))]):ListView.separated(padding:const EdgeInsets.fromLTRB(16,0,16,96),itemCount:items.length,separatorBuilder:(_,i)=>const SizedBox(height:12),itemBuilder:(c,index){final item=items[index];
        return BmsSurface(key:ValueKey('catalog-${item.id}'),radius:20,child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
          CircleAvatar(radius:20,backgroundColor:BmsDesign.primaryOf(context).withValues(alpha:.10),child:Padding(padding:const EdgeInsets.all(4),child:Text(item.category.contains('خدم')||item.unit.contains('خدم')?'خدمة':item.unit,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,color:BmsDesign.primaryOf(context),fontWeight:FontWeight.w800)))),
          const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(item.name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text('${item.category} | التكلفة: ${item.currentPrice.toStringAsFixed(2)}',style:TextStyle(fontSize:11,color:Theme.of(c).colorScheme.onSurfaceVariant))])),
          IconButton(tooltip:'تعديل البند',onPressed:()=>_edit(item),constraints:const BoxConstraints(minWidth:40,minHeight:44),padding:const EdgeInsets.all(8),icon:const Icon(Icons.edit_outlined,color:Color(0xFF0EA5E9),size:20)),
          IconButton(tooltip:'حذف البند',onPressed:()=>_delete(item),constraints:const BoxConstraints(minWidth:40,minHeight:44),padding:const EdgeInsets.all(8),icon:const Icon(Icons.delete_outline,color:Color(0xFFF43F5E),size:20)),
        ]));
      }))),
    ]),floatingActionButtonLocation:FloatingActionButtonLocation.endFloat,floatingActionButton:FloatingActionButton(tooltip:'إضافة بند',onPressed:()=>_edit(),child:const Icon(Icons.add))));
  }
}
class _CatalogSheet extends StatefulWidget {
  final CatalogItemModel? item;
  const _CatalogSheet({this.item});
  @override
  State<_CatalogSheet> createState()=>_CatalogSheetState();
}
class _CatalogSheetState extends State<_CatalogSheet> {
  final _form=GlobalKey<FormState>();
  late final TextEditingController _name,_category,_unit,_description,_price;
  bool _saving=false;
  @override
  void initState(){super.initState();final i=widget.item;_name=TextEditingController(text:i?.name??'');_category=TextEditingController(text:i?.category??'عام');_unit=TextEditingController(text:i?.unit??'حبة');_description=TextEditingController(text:i?.description??'');_price=TextEditingController(text:'${i?.currentPrice??0}');}
  @override
  void dispose(){for(final c in [_name,_category,_unit,_description,_price]){c.dispose();}super.dispose();}
  String? _required(String? s)=>s==null||s.trim().isEmpty?'هذا الحقل مطلوب':null;
  Future<void> _save()async{
    if(!_form.currentState!.validate())return;setState(()=>_saving=true);
    try{final p=context.read<CatalogProvider>();if(widget.item==null){await p.addItem(_category.text.trim(),_name.text.trim(),_unit.text.trim(),_description.text.trim(),double.parse(_price.text));}else{await p.updateItem(widget.item!.id,_category.text.trim(),_name.text.trim(),_unit.text.trim(),_description.text.trim(),double.parse(_price.text));}if(mounted)Navigator.pop(context);}
    catch(_){if(mounted){setState(()=>_saving=false);ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حفظ البند، حاول مجدداً')));}}
  }
  @override
  Widget build(BuildContext context)=>BmsPage(builder:(c)=>SingleChildScrollView(padding:EdgeInsets.fromLTRB(24,0,24,MediaQuery.viewInsetsOf(c).bottom+24),child:Form(key:_form,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(widget.item==null?'إضافة بند جديد':'تعديل البند',style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800)),const SizedBox(height:16),
    TextFormField(controller:_name,validator:_required,decoration:const InputDecoration(labelText:'اسم البند')),const SizedBox(height:12),TextFormField(controller:_category,validator:_required,decoration:const InputDecoration(labelText:'الفئة')),
    const SizedBox(height:12),TextFormField(controller:_unit,validator:_required,decoration:const InputDecoration(labelText:'الوحدة')),const SizedBox(height:12),
    TextFormField(controller:_price,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'التكلفة الحالية'),validator:(v){final n=double.tryParse(v??'');return n==null||!n.isFinite||n<0?'أدخل تكلفة صحيحة':null;}),
    const SizedBox(height:12),TextFormField(controller:_description,maxLines:2,decoration:const InputDecoration(labelText:'الوصف (اختياري)')),const SizedBox(height:20),FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'جارٍ الحفظ...':'حفظ البند')),
  ]))));
}

