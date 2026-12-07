import 'package:my_erp_andriod/features/settings/providers/settings_provider.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:my_erp_andriod/core/database/database_helper.dart';
import 'package:my_erp_andriod/features/quotations/models/quotation_model.dart';
import 'package:my_erp_andriod/features/quotations/providers/quotations_provider.dart';
import 'package:my_erp_andriod/features/invoices/models/invoice_model.dart';
import 'package:my_erp_andriod/features/invoices/providers/invoices_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUpAll(() async {
    sqfliteFfiInit(); databaseFactory = databaseFactoryFfi;
    directory = await Directory.systemTemp.createTemp('bms-v2-tests');
    await databaseFactory.setDatabasesPath(directory.path);
  });
  tearDownAll(() async { await DatabaseHelper.instance.resetDatabase(); await directory.delete(recursive: true); });
  test('Upgrade v6 preserves existing rows and enables workspace entries', () async {
    final old = await openDatabase('${directory.path}/my_bms_local_v3.db', version: 6, onCreate: (db, _) async {
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
      await db.execute('CREATE TABLE projects (id TEXT PRIMARY KEY, budget REAL)');
      await db.execute('CREATE TABLE quotes (id TEXT PRIMARY KEY)');
      await db.execute('CREATE TABLE quote_items (id TEXT PRIMARY KEY)');
      await db.execute('CREATE TABLE invoices (id TEXT PRIMARY KEY)');
      await db.execute('CREATE TABLE network_devices (id TEXT PRIMARY KEY, password TEXT)');
      await db.insert('projects', {'id':'old-project','budget':12500.5});
    });
    await old.close();
    final db = await DatabaseHelper.instance.database;
    expect(await db.getVersion(), 7);
    expect((await db.query('projects')).single['budget'], 12500.5);
    expect((await db.rawQuery('PRAGMA table_info(quote_items)')).any((c) => c['name']=='item_discount'), isTrue);
    await db.insert('project_workspace_entries', {'project_id':'old-project','kind':'tasks','payload':'{"title":"Test","done":false}','updated_at':'2026-12-01'});
    expect((await db.query('project_workspace_entries')).length, 1);
    await DatabaseHelper.instance.resetDatabase();
  });
  test('Fresh database and persisted quotation totals preserve line and document discounts', () async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('clients',{'id':'client','name':'Test'});
    await db.insert('projects',{'id':'project','client_id':'client','name':'Test'});
    final quotes=QuotationsProvider();
    final item=QuotationItemModel(id:'',quoteId:'',customName:'Camera',qty:2,unitCost:100,unitPrice:150,itemDiscount:20,unit:'حبة');
    expect(item.total,280);
    await quotes.addQuotation('project',250,30,'draft','Notes',[item],currency:'SAR',quoteDate:'2026-12-01');
    await quotes.fetchQuotations();
    final q=quotes.quotations.single;
    expect(q.calculatedTotal,250); expect(q.currency,'SAR'); expect(q.quoteDate,'2026-12-01');
    final items=await quotes.getQuotationItems(q.id);
    expect(items.single.itemDiscount,20); expect(items.single.total,280);
    await quotes.updateQuotationStatus(q.id,'sent');
    expect(quotes.quotations.single.currency,'SAR');
    await quotes.updateQuotation(q.id,'project',250,30,'draft','Updated',items,currency:'SAR',quoteDate:'2026-12-02');
    expect(quotes.quotations.single.currency,'SAR');
    expect(quotes.quotations.single.quoteDate,'2026-12-02');
    final invoices=InvoicesProvider();
    await invoices.addInvoice('project',q.calculatedTotal,'2026-12-31',[InvoiceItemModel(id:'',invoiceId:'',qty:2,unitPrice:140)],quoteId:q.id,currency:q.currency,discount:q.discount);
    await db.insert('settings',{'key':'currency','value':'USD'});
    final inv=invoices.invoices.single;
    await expectLater(invoices.addPayment(inv.id,100,'cash',null,null),throwsArgumentError);
    expect(await db.query('payments'),isEmpty);
    await invoices.addPayment(inv.id,100,'cash',null,null,treasuryAmount:26.67);
    expect((await db.query('capital_log')).single['amount'],26.67);
    expect(invoices.invoices.single.paidAmount,100);
    await expectLater(invoices.addPayment(inv.id,151,'cash',null,null,treasuryAmount:40),throwsStateError);
    expect((await db.query('payments')).length,1);
    expect((await db.query('capital_log')).length,1);
  });
  test('Identity and shared template persist across settings reloads', () async {
    final settings = SettingsProvider();
    await settings.loadSettings();
    await settings.updateMultipleSettings({'brand_color':'3498DB','document_template':'classic'});
    final reloaded = SettingsProvider();
    await reloaded.loadSettings();
    expect(reloaded.getSetting('brand_color', ''), '3498DB');
    expect(reloaded.getSetting('document_template', ''), 'classic');
    expect(reloaded.brandColor.toARGB32(), 0xFF3498DB);
    settings.dispose(); reloaded.dispose();
  });
}

