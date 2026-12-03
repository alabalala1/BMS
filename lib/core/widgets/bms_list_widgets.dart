import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/bms_design.dart';
import '../theme/theme_provider.dart';

class BmsPage extends StatelessWidget {
  final WidgetBuilder builder;
  const BmsPage({super.key,required this.builder});
  @override
  Widget build(BuildContext context) => Theme(data:BmsDesign.theme(context.watch<ThemeProvider>().isDarkMode),child:Builder(builder:builder));
}
class BmsSurface extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsets padding;
  const BmsSurface({super.key,required this.child,this.onTap,this.radius=22,this.padding=const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Material(color:Theme.of(context).colorScheme.surface,
    shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(radius),side:BorderSide(color:Theme.of(context).brightness==Brightness.dark?BmsDesign.darkBorder:BmsDesign.lightBorder)),
    clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Padding(padding:padding,child:child)));
}
class BmsSearch extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const BmsSearch({super.key,required this.hint,required this.onChanged});
  @override
  Widget build(BuildContext context) => SizedBox(height:44+(MediaQuery.textScalerOf(context).scale(12)-12).clamp(0,100).toDouble()*2,
    child:TextField(onChanged:onChanged,decoration:InputDecoration(hintText:hint,hintStyle:const TextStyle(fontSize:12),prefixIcon:const Icon(Icons.search,size:20),
      filled:true,fillColor:Theme.of(context).colorScheme.surface,isDense:true,contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
      border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide(color:Theme.of(context).brightness==Brightness.dark?BmsDesign.darkBorder:BmsDesign.lightBorder)))));
}
class BmsFilters extends StatelessWidget {
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;
  const BmsFilters({super.key,required this.labels,required this.selected,required this.onSelected});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:labels.map((label)=>Padding(padding:const EdgeInsetsDirectional.only(end:8),
    child:ChoiceChip(label:Text(label,style:TextStyle(fontSize:11,color:selected==label?BmsDesign.primary:null)),selected:selected==label,onSelected:(_)=>onSelected(label),
      selectedColor:Theme.of(context).brightness==Brightness.dark?const Color(0xFF123C3B):BmsDesign.primaryContainer,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))))).toList()));
}
Future<String?> bmsSortSheet(BuildContext context,String selected,Map<String,String> options) => showModalBottomSheet<String>(context:context,useSafeArea:true,showDragHandle:true,
  builder:(c)=>SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(16,0,16,16),child:Column(mainAxisSize:MainAxisSize.min,children:[
    const ListTile(title:Text('الترتيب والتصفية',style:TextStyle(fontWeight:FontWeight.w800))),
    ...options.entries.map((o)=>ListTile(title:Text(o.value),trailing:selected==o.key?const Icon(Icons.check_circle,color:BmsDesign.primary):const Icon(Icons.circle_outlined),onTap:()=>Navigator.pop(c,o.key))),
  ]))));
String bmsRef(String prefix,String id) => '#$prefix-${id.length>8?id.substring(0,8).toUpperCase():id.toUpperCase()}';
DateTime bmsDate(String? value) => DateTime.tryParse(value??'')??DateTime.fromMillisecondsSinceEpoch(0);
const bmsSortOptions={'newest':'الأحدث أولاً','oldest':'الأقدم أولاً','ref':'رقم المستند'};

