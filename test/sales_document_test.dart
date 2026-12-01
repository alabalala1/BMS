import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:my_erp_andriod/core/utils/sales_document.dart';

class _TestPaths extends PathProviderPlatform {
  final String directory;
  _TestPaths(this.directory);
  @override
  Future<String?> getTemporaryPath() async => directory;
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('A4 sales PDF supports Arabic, long item lists and payment totals', () async {
    final directory=await Directory.systemTemp.createTemp('bms-pdf-test');
    final original=PathProviderPlatform.instance;
    PathProviderPlatform.instance=_TestPaths(directory.path);
    try {
      final file=await SalesDocument.generate(ref:'INV-TEST',title:'فاتورة مبيعات',client:'عميل تجريبي',date:'2026-12-01',currency:'SAR',
        rows:List.generate(60,(i)=>['بند ${i+1}','2','100.00','200.00']),total:11900,discount:100,paid:5000,status:'مدفوعة جزئياً',notes:'اختبار مستند متعدد الصفحات',settings:{'company_name':'نظام إدارة الأعمال'});
      final bytes=await file.readAsBytes();
      expect(String.fromCharCodes(bytes.take(5)),'%PDF-');
      expect(bytes.length,greaterThan(1000));
    } finally {
      PathProviderPlatform.instance=original;
      await directory.delete(recursive:true);
    }
  });
}
