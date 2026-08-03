import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../../core/database/database_helper.dart';
import '../models/network_device.dart';

class NetworkReportService {
  static Future<void> generateAndPreviewReport({
    required List<NetworkDevice> devices,
    required bool includeProjectData,
    required String projectId,
  }) async {
    final pdf = pw.Document();

    // Load Arabic Font
    final fontData = await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final font = pw.Font.ttf(fontData);

    final fontBoldData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    final fontBold = pw.Font.ttf(fontBoldData);

    String? projectName;
    String? clientName;

    if (includeProjectData) {
      final db = await DatabaseHelper.instance.database;
      final projectMaps = await db.query('projects', where: 'id = ?', whereArgs: [projectId]);
      if (projectMaps.isNotEmpty) {
        projectName = projectMaps.first['name'] as String?;
        final clientId = projectMaps.first['client_id'] as String?;
        if (clientId != null) {
          final clientMaps = await db.query('clients', where: 'id = ?', whereArgs: [clientId]);
          if (clientMaps.isNotEmpty) {
            clientName = clientMaps.first['name'] as String?;
          }
        }
      }
    }

    final String dateString = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')} ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        header: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('تقرير أجهزة الشبكة', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                  pw.Text('تاريخ الإصدار: $dateString', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                ],
              ),
              if (includeProjectData) ...[
                pw.SizedBox(height: 10),
                if (projectName != null) pw.Text('المشروع: $projectName', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                if (clientName != null) pw.Text('العميل: $clientName', style: const pw.TextStyle(fontSize: 12)),
              ],
              pw.Divider(color: PdfColors.grey400),
              pw.SizedBox(height: 10),
            ],
          );
        },
        build: (context) {
          return [
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
              cellAlignment: pw.Alignment.centerRight,
              cellPadding: const pw.EdgeInsets.all(6),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(1.5),
                4: const pw.FlexColumnWidth(1.5),
                5: const pw.FlexColumnWidth(2),
              },
              headers: ['اسم الجهاز', 'عنوان IP', 'MAC Address', 'النوع', 'الحالة', 'الموقع'],
              data: devices.map((d) {
                return [
                  d.name ?? d.hostname ?? 'غير معروف',
                  d.ipAddress,
                  d.macAddress ?? '-',
                  d.type ?? '-',
                  d.state.toUpperCase() == 'UP' ? 'متصل' : 'غير متصل',
                  d.physicalLocation ?? '-',
                ];
              }).toList(),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
          ];
        },
        footer: (context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'صفحة ${context.pageNumber} من ${context.pagesCount}',
              style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 10),
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'تقرير_أجهزة_الشبكة_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }
}
