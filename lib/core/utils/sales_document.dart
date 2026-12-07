import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Both sales documents share the same saved template and identity.
class SalesDocument {
  static const templates = {'classic': 'النموذج الأول — الكلاسيكي', 'modern': 'النموذج الثاني — الحديث'};
  static String resolveTemplate(Map<String, String> settings) =>
      templates.containsKey(settings['document_template']) ? settings['document_template']! : 'modern';
  static String resolveBrandHex(Map<String, String> settings) {
    final hex = (settings['brand_color'] ?? '0D9488').trim().replaceFirst('#', '').toUpperCase();
    return RegExp(r'^[0-9A-F]{6}$').hasMatch(hex) ? hex : '0D9488';
  }

  static Future<File> generate({required String ref, required String title, required String client, required String date,
    required String currency, required List<List<String>> rows, required double total, required double discount,
    required Map<String,String> settings, String notes = '', double? paid, String status = '', bool signature = true}) async {
    final bytes = await buildBytes(ref: ref, title: title, client: client, date: date, currency: currency,
      rows: rows, total: total, discount: discount, settings: settings, notes: notes, paid: paid, signature: signature);
    final directory = await getTemporaryDirectory();
    final file = File(directory.path + '/' + ref.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '_') + '.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  static Future<Uint8List> buildBytes({required String ref, required String title, required String client, required String date,
    required String currency, required List<List<String>> rows, required double total, required double discount,
    required Map<String,String> settings, String notes = '', double? paid, bool signature = true}) async {
    final classic = resolveTemplate(settings) == 'classic';
    final hex = resolveBrandHex(settings);
    final brand = PdfColor.fromHex('#' + hex);
    final luminance = Color(0xFF000000 | int.parse(hex, radix: 16)).computeLuminance();
    final ink = luminance > .45 ? PdfColors.black : PdfColors.white;
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Tajawal-Bold.ttf'));
    final pdf = pw.Document();
    Future<pw.MemoryImage?> image(String key) async {
      final path = settings[key] ?? '';
      if (path.isEmpty || !await File(path).exists()) return null;
      return pw.MemoryImage(await File(path).readAsBytes());
    }
    final logo = await image('logo_path');
    final sign = signature ? await image('signature_path') : null;
    final isQuote = title.contains('عرض');
    final footer = settings[isQuote ? 'quote_footer_text' : 'invoice_footer_text'] ?? 'نشكر لكم ثقتكم';
    final clientPrefix = settings[isQuote ? 'quote_client_prefix' : 'invoice_client_prefix'] ?? (isQuote ? 'مقدم إلى السادة:' : 'مطلوب من السادة:');
    final headerRight = settings['header_right'] ?? settings['company_name'] ?? 'BMS';
    final headerLeft = settings['header_left'] ?? '';
    final rawSize = double.tryParse(settings['logo_size'] ?? '');
    final logoSize = rawSize != null && rawSize.isFinite ? rawSize.clamp(40, 120).toDouble() : 85.0;
    final qrData = jsonEncode({'reference': ref, 'date': date, 'currency': currency, 'total': total, 'client': client});
    pw.Widget qr({double size = 52}) => pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData, width: size, height: size);
    pw.Widget money(double value, {bool strong = false}) => pw.Text(currency + ' ' + value.toStringAsFixed(2),
      textDirection: pw.TextDirection.ltr,
      style: pw.TextStyle(color: strong ? brand : PdfColors.black, fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal));
    pw.Widget amount(String label, double value, {bool strong = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Text(label, style: pw.TextStyle(fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal)),
        money(value, strong: strong),
      ]));
    final subtotal = rows.fold<double>(0, (sum, row) => sum + (double.tryParse(row.last) ?? 0));
    final adjustment = total + discount - subtotal;
    final totals = pw.SizedBox(width: 260, child: pw.Column(children: [
      amount('الإجمالي قبل الخصم', subtotal),
      if (discount > 0) amount('الخصم', discount),
      if (adjustment.abs() > .005) amount('فرق الإجمالي المسجل عن البنود', adjustment),
      pw.Divider(color: brand), amount('الإجمالي المستحق', total, strong: true),
      if (paid != null) ...[amount('المدفوع', paid), amount('المتبقي للتحصيل', (total-paid).clamp(0, double.infinity).toDouble(), strong: true)],
    ]));
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(base: regular, bold: bold), textDirection: pw.TextDirection.rtl,
      header: (_) => pw.Column(children: [
        if (classic)
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
            pw.Expanded(child: pw.Text(headerRight, textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 9))),
            pw.SizedBox(width: 12),
            pw.SizedBox(width: logoSize, height: logoSize, child: logo != null ? pw.Image(logo, fit: pw.BoxFit.contain) : pw.Center(child: pw.Text(settings['company_name'] ?? 'BMS', style: pw.TextStyle(color: brand, fontWeight: pw.FontWeight.bold)))),
            pw.SizedBox(width: 12),
            pw.Expanded(child: pw.Text(headerLeft, textDirection: pw.TextDirection.ltr, textAlign: pw.TextAlign.left, style: const pw.TextStyle(fontSize: 9))),
          ])
        else
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(settings['company_name'] ?? 'BMS', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: brand)),
              pw.Text(headerRight, style: const pw.TextStyle(fontSize: 9)),
              if (headerLeft.isNotEmpty) pw.Text(headerLeft, textDirection: pw.TextDirection.ltr, style: const pw.TextStyle(fontSize: 8)),
            ])),
            if (logo != null) pw.Image(logo, width: 70, height: 60),
          ]),
        pw.Divider(color: brand), pw.SizedBox(height: 10),
      ]),
      // Repeat the reference QR on every page, including continuation pages.
      footer: (c) => pw.Column(children: [
        pw.Divider(color: brand),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          qr(size: 42), pw.SizedBox(width: 12),
          pw.Expanded(child: pw.Column(children: [
            pw.Text(footer, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 9)),
            pw.Text(c.pageNumber.toString() + ' / ' + c.pagesCount.toString(), style: const pw.TextStyle(fontSize: 9)),
          ])),
        ]),
      ]),
      build: (_) => [
        pw.Align(alignment: classic ? pw.Alignment.center : pw.Alignment.centerRight,
          child: pw.Text(title, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: brand))),
        pw.SizedBox(height: 12),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text((isQuote ? 'رقم العرض: ' : 'رقم الفاتورة: ') + ref),
          pw.Text('التاريخ: ' + date),
        ]),
        pw.SizedBox(height: 12),
        pw.Container(width: double.infinity, padding: const pw.EdgeInsets.all(12), color: PdfColors.grey100, child: pw.Text(clientPrefix + ' ' + client)),
        pw.SizedBox(height: 16),
        pw.TableHelper.fromTextArray(
          headers: classic ? ['الإجمالي','سعر الوحدة','الكمية / الوحدة','البيان / البند','#'] : ['الإجمالي','سعر الوحدة','الكمية / الوحدة','البند'],
          data: rows.asMap().entries.map((e) => [...e.value.reversed, if (classic) (e.key+1).toString()]).toList(),
          headerStyle: pw.TextStyle(color: ink, fontWeight: pw.FontWeight.bold),
          headerDecoration: pw.BoxDecoration(color: brand),
          cellStyle: const pw.TextStyle(fontSize: 10), cellAlignment: pw.Alignment.centerRight,
          border: classic ? const pw.TableBorder(horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: .4)) : pw.TableBorder.all(color: PdfColors.grey300),
          cellPadding: pw.EdgeInsets.all(classic ? 5 : 8)),
        pw.SizedBox(height: 16),
        if (classic)
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [qr(size: 65), totals])
        else
          pw.Align(alignment: pw.Alignment.centerLeft, child: totals),
        if (notes.isNotEmpty) ...[
          pw.SizedBox(height: 16), pw.Text('الشروط والملاحظات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)), pw.Text(notes),
        ],
        if (sign != null) ...[
          pw.SizedBox(height: 20), pw.Text('التوقيع الإلكتروني'),
          pw.Image(sign, width: 110, height: 55, alignment: pw.Alignment.centerRight),
        ],
      ]));
    return pdf.save();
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

