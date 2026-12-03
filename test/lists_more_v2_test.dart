import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:my_erp_andriod/core/layout/main_layout.dart';
import 'package:my_erp_andriod/core/layout/navigation_state.dart';
import 'package:my_erp_andriod/core/theme/theme_provider.dart';
import 'package:my_erp_andriod/core/widgets/bms_list_widgets.dart';
import 'package:my_erp_andriod/features/auth/providers/auth_provider.dart';
import 'package:my_erp_andriod/features/clients/models/client_model.dart';
import 'package:my_erp_andriod/features/clients/providers/clients_provider.dart';
import 'package:my_erp_andriod/features/clients/screens/clients_screen.dart';
import 'package:my_erp_andriod/features/projects/models/project_model.dart';
import 'package:my_erp_andriod/features/projects/providers/projects_provider.dart';
import 'package:my_erp_andriod/features/quotations/models/quotation_model.dart';
import 'package:my_erp_andriod/features/quotations/providers/quotations_provider.dart';
import 'package:my_erp_andriod/features/quotations/screens/quotations_screen.dart';
import 'package:my_erp_andriod/features/invoices/models/invoice_model.dart';
import 'package:my_erp_andriod/features/invoices/models/payment_model.dart';
import 'package:my_erp_andriod/features/invoices/providers/invoices_provider.dart';
import 'package:my_erp_andriod/features/invoices/screens/invoices_screen.dart';
import 'package:my_erp_andriod/features/invoices/screens/invoice_details_screen.dart';
import 'package:my_erp_andriod/features/inventory/providers/catalog_provider.dart';
import 'package:my_erp_andriod/features/inventory/screens/catalog_screen.dart';
import 'package:my_erp_andriod/features/treasury/providers/treasury_provider.dart';
import 'package:my_erp_andriod/features/treasury/models/treasury_transaction_model.dart';
import 'package:my_erp_andriod/features/treasury/screens/treasury_screen.dart';
import 'package:my_erp_andriod/features/memos/providers/memos_provider.dart';
import 'package:my_erp_andriod/features/memos/models/memo_model.dart';
import 'package:my_erp_andriod/features/memos/screens/memos_screen.dart';
import 'package:my_erp_andriod/features/more/screens/more_screen.dart';
import 'package:my_erp_andriod/features/settings/providers/settings_provider.dart';

class _Theme extends ChangeNotifier implements ThemeProvider {
  @override
  bool isDarkMode;
  _Theme(this.isDarkMode);
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Settings extends ChangeNotifier implements SettingsProvider {
  @override
  String getSetting(String key,String fallback)=>key=='currency'?'USD':fallback;
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Clients extends ChangeNotifier implements ClientsProvider {
  @override
  final clients=[ClientModel(id:'a',name:'عميل ألف',company:'شركة ألف',phone:'111'),ClientModel(id:'b',name:'عميل باء',company:'شركة باء',phone:'222')];
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchClients()async{}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Projects extends ChangeNotifier implements ProjectsProvider {
  @override
  final projects=[ProjectModel(id:'pa',clientId:'a',name:'مشروع ألف'),ProjectModel(id:'pb',clientId:'b',name:'مشروع باء')];
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchProjects()async{}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Quotes extends ChangeNotifier implements QuotationsProvider {
  @override
  final quotations=[QuotationModel(id:'00000001',projectId:'pa',status:'draft',createdAt:'2026-01-01',calculatedTotal:100,currency:'USD'),QuotationModel(id:'00000002',projectId:'pa',status:'sent',createdAt:'2026-02-01',calculatedTotal:200,currency:'USD'),QuotationModel(id:'00000003',projectId:'pb',status:'approved',createdAt:'2026-03-01',calculatedTotal:300,currency:'SAR')];
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchQuotations()async{}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Invoices extends ChangeNotifier implements InvoicesProvider {
  @override
  final invoices=[InvoiceModel(id:'partial',projectId:'pa',totalAmount:100,paidAmount:40,status:'partially_paid',currency:'USD',dueDate:'2099-01-01',createdAt:'2026-02-01'),InvoiceModel(id:'overdue',projectId:'pb',totalAmount:200,currency:'SAR',dueDate:'2020-01-01',createdAt:'2026-03-01'),InvoiceModel(id:'paid',projectId:'pa',totalAmount:50,paidAmount:50,status:'paid',dueDate:'2020-01-01',createdAt:'2026-01-01')];
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchInvoices()async{}
  @override
  Future<List<InvoiceItemModel>> getInvoiceItems(String id)async=>[];
  @override
  Future<List<PaymentModel>> getPayments(String id)async{final amount=invoices.firstWhere((i)=>i.id==id).paidAmount;return amount<=0?[]:[PaymentModel(id:'payment',invoiceId:id,amount:amount,paymentMethod:'cash')];}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Catalog extends ChangeNotifier implements CatalogProvider {
  @override
  final items=[CatalogItemModel(id:'camera',category:'عام',name:'كاميرا',unit:'حبة',currentPrice:25),CatalogItemModel(id:'service',category:'خدمات',name:'تركيب',unit:'خدمة',currentPrice:50)];
  int added=0;
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchItems()async{}
  @override
  Future<String> addItem(String category,String name,String unit,String? description,double price)async{added++;items.insert(0,CatalogItemModel(id:'new',category:category,name:name,unit:unit,description:description,currentPrice:price));notifyListeners();return 'new';}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Treasury extends ChangeNotifier implements TreasuryProvider {
  @override
  final transactions=[TreasuryTransactionModel(id:'deposit',type:'deposit',amount:300,description:'إيداع تجريبي',transactionDate:'2026-12-01'),TreasuryTransactionModel(id:'withdrawal',type:'withdrawal',amount:27,description:'سحب تجريبي',transactionDate:'2026-12-02')];
  @override
  double get currentBalance=>273;
  @override
  double get totalDeposits=>300;
  @override
  double get totalWithdrawals=>27;
  @override
  bool get isLoading=>false;
  @override
  Future<void> fetchTransactions()async{}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Memos extends ChangeNotifier implements MemosProvider {
  @override
  final memos=<MemoModel>[];
  @override
  bool get isLoading=>false;
  @override
  String? get error=>null;
  @override
  Future<void> fetchMemos()async{}
  @override
  Future<String> addMemo(String title,String toName,String content,String date)async{memos.add(MemoModel(id:'new',title:title,toName:toName,content:content,date:date));notifyListeners();return 'new';}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  void logout(){}
  @override
  dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
class _Fixture {
  final quotes=_Quotes(),invoices=_Invoices(),catalog=_Catalog(),treasury=_Treasury(),memos=_Memos();
  Widget app(Widget page,{bool dark=false,double scale=1})=>MultiProvider(providers:[
    ChangeNotifierProvider<ThemeProvider>(create:(_)=>_Theme(dark)),ChangeNotifierProvider<SettingsProvider>(create:(_)=>_Settings()),ChangeNotifierProvider<AuthProvider>(create:(_)=>_Auth()),
    ChangeNotifierProvider<ClientsProvider>(create:(_)=>_Clients()),ChangeNotifierProvider<ProjectsProvider>(create:(_)=>_Projects()),ChangeNotifierProvider<QuotationsProvider>.value(value:quotes),ChangeNotifierProvider<InvoicesProvider>.value(value:invoices),ChangeNotifierProvider<CatalogProvider>.value(value:catalog),ChangeNotifierProvider<TreasuryProvider>.value(value:treasury),ChangeNotifierProvider<MemosProvider>.value(value:memos),
  ],child:MaterialApp(builder:(c,child)=>MediaQuery(data:MediaQuery.of(c).copyWith(textScaler:TextScaler.linear(scale)),child:Directionality(textDirection:TextDirection.rtl,child:child!)),home:page));
}
Future<void> _chip(WidgetTester tester,String label)async{final finder=find.widgetWithText(ChoiceChip,label);await tester.ensureVisible(finder);await tester.tap(finder);await tester.pumpAndSettle();}
void main(){
  setUp(()=>bmsNavigationIndex.value=0);
  testWidgets('Quotation filters, search and sorting do not mutate provider order',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const QuotationsScreen()));await tester.pumpAndSettle();
    await _chip(tester,'نشط');expect(find.byKey(const ValueKey('quote-00000002')),findsOneWidget);expect(find.byKey(const ValueKey('quote-00000001')),findsNothing);
    await _chip(tester,'الكل');await tester.enterText(find.byType(TextField),'عميل باء');await tester.pumpAndSettle();expect(find.byKey(const ValueKey('quote-00000003')),findsOneWidget);expect(find.text('SAR 300.00'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'');await tester.tap(find.byTooltip('ترتيب العروض'));await tester.pumpAndSettle();await tester.tap(find.text('الأقدم أولاً'));await tester.pumpAndSettle();
    expect(tester.widget<BmsSurface>(find.byType(BmsSurface).first).key,const ValueKey('quote-00000001'));expect(f.quotes.quotations.first.id,'00000001');expect(tester.takeException(),isNull);
  });
  testWidgets('Invoice filters show actual partial collection and initial overdue route',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const InvoicesScreen(filterOverdue:true)));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('invoice-overdue')),findsOneWidget);expect(find.byKey(const ValueKey('invoice-paid')),findsNothing);
    await _chip(tester,'مدفوعة جزئياً');expect(find.byKey(const ValueKey('invoice-partial')),findsOneWidget);expect(find.text('40.00'),findsOneWidget);expect(find.text('60.00'),findsOneWidget);
    await _chip(tester,'مدفوعة');expect(find.byKey(const ValueKey('invoice-paid')),findsOneWidget);expect(find.byKey(const ValueKey('invoice-partial')),findsNothing);expect(tester.takeException(),isNull);
  });
  testWidgets('Document lists and More share the locked five navigation destinations',(tester)async{
    bmsNavigationIndex.value=2;final f=_Fixture();await tester.pumpWidget(f.app(const MainLayout()));await tester.pumpAndSettle();
    BottomNavigationBar nav()=>tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar));
    expect(nav().currentIndex,2);expect(nav().items.map((i)=>i.label),['الرئيسية','المشاريع','عروض الأسعار','الفواتير','المزيد']);
    await tester.tap(find.descendant(of:find.byType(BottomNavigationBar),matching:find.text('الفواتير')));await tester.pumpAndSettle();expect(nav().currentIndex,3);
    await tester.tap(find.descendant(of:find.byType(BottomNavigationBar),matching:find.text('المزيد')));await tester.pumpAndSettle();expect(nav().currentIndex,4);expect(find.byType(BmsSurface),findsNWidgets(6));expect(tester.takeException(),isNull);
  });
  testWidgets('Client search and settlement open the selected invoice payment form',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const ClientsScreen()));await tester.pumpAndSettle();await tester.enterText(find.byType(TextField),'شركة ألف');await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('client-a')),findsOneWidget);expect(find.byKey(const ValueKey('client-b')),findsNothing);
    await tester.ensureVisible(find.text('سداد'));await tester.tap(find.text('سداد'));await tester.pumpAndSettle();expect(tester.widget<InvoiceDetailsScreen>(find.byType(InvoiceDetailsScreen)).invoice.id,'partial');
    expect(find.widgetWithText(TextFormField,'60.00'),findsOneWidget);expect(tester.takeException(),isNull);
  });
  testWidgets('Treasury filtering leaves total balance and signed movement amounts intact',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const TreasuryScreen()));await tester.pumpAndSettle();await tester.tap(find.byTooltip('تصفية الحركات'));await tester.pumpAndSettle();await tester.tap(find.text('المسحوبات'));await tester.pumpAndSettle();
    expect(find.text('USD 273.00'),findsOneWidget);expect(find.byKey(const ValueKey('transaction-deposit')),findsNothing);expect(find.text('USD −27.00'),findsOneWidget);expect(tester.takeException(),isNull);
  });
  testWidgets('Catalog form validates the cost and saves through its provider',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const CatalogScreen()));await tester.pumpAndSettle();await tester.enterText(find.byType(TextField),'كاميرا');await tester.pumpAndSettle();expect(find.byKey(const ValueKey('catalog-service')),findsNothing);
    await tester.tap(find.byTooltip('إضافة بند'));await tester.pumpAndSettle();await tester.enterText(find.byType(TextFormField).at(0),'بند جديد');await tester.enterText(find.byType(TextFormField).at(3),'NaN');await tester.ensureVisible(find.text('حفظ البند'));await tester.tap(find.text('حفظ البند'));await tester.pumpAndSettle();expect(f.catalog.added,0);
    await tester.enterText(find.byType(TextFormField).at(3),'15');await tester.ensureVisible(find.text('حفظ البند'));await tester.tap(find.text('حفظ البند'));await tester.pumpAndSettle();expect(f.catalog.added,1);expect(f.catalog.items.first.currentPrice,15);expect(tester.takeException(),isNull);
  });
  testWidgets('New memo bottom sheet saves all fields and shows success feedback',(tester)async{
    final f=_Fixture();await tester.pumpWidget(f.app(const MemosScreen()));await tester.pumpAndSettle();await tester.tap(find.byTooltip('إضافة مذكرة جديدة'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'مذكرة اختبار');await tester.enterText(find.byType(TextFormField).at(1),'الإدارة');await tester.enterText(find.byType(TextFormField).at(2),'تفاصيل المذكرة');await tester.ensureVisible(find.text('حفظ المذكرة'));await tester.tap(find.text('حفظ المذكرة'));await tester.pumpAndSettle();
    expect(f.memos.memos.single.title,'مذكرة اختبار');expect(f.memos.memos.single.toName,'الإدارة');expect(f.memos.memos.single.content,'تفاصيل المذكرة');expect(find.text('تم حفظ المذكرة بنجاح'),findsOneWidget);expect(tester.takeException(),isNull);
  });
  for(final dark in [false,true]){
    for(final entry in <String,Widget>{'quotes':const QuotationsScreen(),'invoices':const InvoicesScreen(),'clients':const ClientsScreen(),'catalog':const CatalogScreen(),'treasury':const TreasuryScreen(),'memos':const MemosScreen(),'more':const MoreScreen()}.entries){
      testWidgets('${entry.key} fits a small RTL screen with large text; dark=$dark',(tester)async{
        tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
        final f=_Fixture();f.memos.memos.add(MemoModel(id:'memo',title:'مذكرة تجريبية',toName:'الإدارة',date:'2026-12-03'));
        await tester.pumpWidget(f.app(entry.value,dark:dark,scale:1.8));await tester.pumpAndSettle();expect(tester.takeException(),isNull);
        final scroll=find.byType(Scrollable);if(scroll.evaluate().isNotEmpty){await tester.drag(scroll.first,const Offset(0,-350));await tester.pumpAndSettle();expect(tester.takeException(),isNull);}
      });
    }
  }
}
