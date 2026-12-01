import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class SalesDocument {
  static const _brand = PdfColor(13/255,148/255,136/255);
  static Future<File> generate({required String ref, required String title, required String client, required String date,
    required String currency, required List<List<String>> rows, required double total, required double discount,
    required Map<String,String> settings, String notes = '', double? paid, String status = '', bool signature = true}) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Bold.ttf'));
    final pdf = pw.Document();
    pw.MemoryImage? logo, sign;
    final logoPath = settings['logo_path'] ?? '', signPath = settings['signature_path'] ?? '';
    if (logoPath.isNotEmpty && File(logoPath).existsSync()) logo = pw.MemoryImage(await File(logoPath).readAsBytes());
    if (signature && signPath.isNotEmpty && File(signPath).existsSync()) sign = pw.MemoryImage(await File(signPath).readAsBytes());
    final qrData = jsonEncode({'reference': ref, 'date': date, 'currency': currency, 'total': total, 'client': client});
    pw.Widget amount(String label, double value, {bool strong = false}) => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 4), child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(label, style: pw.TextStyle(fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal)), pw.Text('${value.toStringAsFixed(2)} $currency', style: pw.TextStyle(color: strong ? _brand : PdfColors.black, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal)),
    ]));
    pdf.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(base: regular, bold: bold), textDirection: pw.TextDirection.rtl,
      header: (_) => pw.Column(children: [pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text(settings['company_name'] ?? 'BMS', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _brand)),
          pw.Text(settings['header_right'] ?? '', style: const pw.TextStyle(fontSize: 9))]),
        if (logo != null) pw.Image(logo, width: 70, height: 60),
      ]), pw.Divider(color: _brand), pw.SizedBox(height: 12)]),
      footer: (c) => pw.Column(children: [pw.Divider(), pw.Text(settings['invoice_footer_text'] ?? 'نظام إدارة الأعمال • BMS', style: const pw.TextStyle(fontSize: 9)), pw.Text('${c.pageNumber} / ${c.pagesCount}', style: const pw.TextStyle(fontSize: 9))]),
      build: (_) => [
        pw.Text(title, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _brand)), pw.SizedBox(height: 12),
        pw.Text(ref, textDirection: pw.TextDirection.ltr), pw.Text('التاريخ: $date'), pw.SizedBox(height: 12),
        pw.Container(width: double.infinity, padding: const pw.EdgeInsets.all(12), color: PdfColors.grey100, child: pw.Text('العميل: $client')),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(headers: ['الإجمالي','سعر الوحدة','الكمية / الوحدة','البند'], data: rows.map((r) => r.reversed.toList()).toList(),
          headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold), headerDecoration: const pw.BoxDecoration(color: _brand),
          cellStyle: const pw.TextStyle(fontSize: 10), cellAlignment: pw.Alignment.centerRight, border: pw.TableBorder.all(color: PdfColors.grey300), cellPadding: const pw.EdgeInsets.all(8)),
        pw.SizedBox(height: 16),
        pw.Align(alignment: pw.Alignment.centerLeft, child: pw.SizedBox(width: 260, child: pw.Column(children: [
          amount('مجموع البنود', rows.fold<double>(0, (s,r) => s + (double.tryParse(r.last) ?? 0))),
          if (discount > 0) amount('الخصم الإضافي', discount),
          if ((total + discount - rows.fold<double>(0,(s,r)=>s+(double.tryParse(r.last)??0))).abs() > .005)
            amount('فرق الإجمالي المسجل عن البنود', total + discount - rows.fold<double>(0,(s,r)=>s+(double.tryParse(r.last)??0))),
          pw.Divider(), amount('الإجمالي النهائي', total, strong: true),
          if (paid != null) ...[amount('المدفوع', paid), amount('المتبقي للتحصيل', (total-paid).clamp(0,double.infinity).toDouble(), strong: true)],
        ]))),
        if (notes.isNotEmpty) ...[pw.SizedBox(height: 16), pw.Text('الشروط والملاحظات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)), pw.Text(notes)],
        pw.SizedBox(height: 24), pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Column(children: [pw.Text('التوقيع'), if (sign != null) pw.Image(sign, width: 100, height: 50) else pw.SizedBox(height: 30)]),
          if (status.isNotEmpty) pw.Transform.rotate(angle: -.12, child: pw.Container(padding: const pw.EdgeInsets.all(10), decoration: pw.BoxDecoration(border: pw.Border.all(color: _brand, width: 2)), child: pw.Text(status, style: pw.TextStyle(color: _brand, fontWeight: pw.FontWeight.bold)))),
          pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData, width: 65, height: 65),
        ]),
      ]));
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/${ref.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_')}.pdf');
    await file.writeAsBytes(await pdf.save()); return file;
  }
  static Future<void> showQr(BuildContext context, String data) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(pageFormat: const PdfPageFormat(240,240), build: (_) => pw.Center(child: pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: data, width: 180,height: 180))));
    final bytes = await doc.save();
    if (!context.mounted) return;
    Future<Uint8List> image() async => (await Printing.raster(bytes, pages: [0], dpi: 100).first).toPng();
    await showDialog<void>(context: context, builder: (c) => AlertDialog(title: const Text('رمز مرجع المستند'), content: SizedBox(width: 240,height: 240,
      child: FutureBuilder<Uint8List>(future: image(), builder: (_, s) => s.hasData ? Image.memory(s.data!) : s.hasError ? const Text('تعذر إنشاء الرمز') : const Center(child: CircularProgressIndicator()))), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('إغلاق'))]));
  }
}

