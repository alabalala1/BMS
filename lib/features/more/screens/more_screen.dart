import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../../../core/widgets/bms_list_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../clients/screens/clients_screen.dart';
import '../../inventory/screens/catalog_screen.dart';
import '../../treasury/screens/treasury_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../memos/screens/memos_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context)=>BmsPage(builder:(c)=>Scaffold(appBar:AppBar(centerTitle:true,title:const Text('المزيد',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800))),
    body:ListView(padding:const EdgeInsets.fromLTRB(16,16,16,32),children:[
      _tile(c,'العملاء',Icons.people_outline,const Color(0xFF0EA5E9),()=>_open(c,const ClientsScreen())),
      _tile(c,'الكتالوج',Icons.inventory_2_outlined,BmsDesign.primaryOf(context),()=>_open(c,const CatalogScreen())),
      _tile(c,'الخزينة ورأس المال',Icons.account_balance_wallet_outlined,BmsDesign.primaryOf(context),()=>_open(c,const TreasuryScreen())),
      _tile(c,'المذكرات العامة',Icons.note_alt_outlined,const Color(0xFFA855F7),()=>_open(c,const MemosScreen())),
      const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Divider()),
      _tile(c,'الإعدادات',Icons.settings_outlined,const Color(0xFF64748B),()=>_open(c,const SettingsScreen())),
      _tile(c,'تسجيل الخروج',Icons.logout_rounded,const Color(0xFFF43F5E),()=>context.read<AuthProvider>().logout()),
    ])));
  void _open(BuildContext c,Widget page)=>Navigator.push(c,MaterialPageRoute(builder:(_)=>page));
  Widget _tile(BuildContext c,String title,IconData icon,Color color,VoidCallback onTap)=>Padding(padding:const EdgeInsets.only(bottom:12),child:BmsSurface(radius:20,onTap:onTap,
    child:Row(children:[Container(width:40,height:40,decoration:BoxDecoration(color:color.withValues(alpha:.10),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:color,size:22)),
      const SizedBox(width:12),Expanded(child:Text(title,style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:title=='تسجيل الخروج'?color:null))),const Icon(Icons.chevron_left_rounded,size:22,color:Colors.grey)])));
}
