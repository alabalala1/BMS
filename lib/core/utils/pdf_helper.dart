import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/invoices/models/invoice_model.dart';
import '../../features/quotations/models/quotation_model.dart';
import '../../features/projects/models/project_document_model.dart';

class PdfHelper {
  static Future<pw.Font> _getFont() async {
    final fontData = await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    return pw.Font.ttf(fontData);
  }

  static Future<pw.Font> _getBoldFont() async {
    final fontData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    return pw.Font.ttf(fontData);
  }

  static Future<File> generateInvoicePdf(InvoiceModel invoice, List<InvoiceItemModel> items, Map<String, String> settings, {String? clientName, bool includeSignature = true}) async {
    final pdf = pw.Document();
    final ttf = await _getFont();
    final ttfBold = await _getBoldFont();

    String prefix = settings['invoice_prefix'] ?? 'INV-';
    String clientPrefix = settings['invoice_client_prefix'] ?? 'مطلوب من السادة:';
    String footerText = settings['invoice_footer_text'] ?? 'هذه فاتورة نهائية معتمدة. نشكر لكم تعاملكم معنا.';
    String additionalNotes = settings['invoice_additional_notes'] ?? 'الفاتورة صالحة الدفع. نشكر لكم تعاملكم معنا.';
    String currency = settings['currency'] ?? 'SAR';
    String companyName = settings['company_name'] ?? 'شعار المنشأة';
    String taxNumber = settings['tax_number'] ?? '';
    String logoPath = settings['logo_path'] ?? '';
    double logoSize = double.tryParse(settings['logo_size'] ?? '100') ?? 100.0;
    
    String headerRight = settings['header_right'] ?? 'مستشارك التقني\nعدن المنصورة عمارة شقوق\nهاتف : 781492753';
    String headerLeft = settings['header_left'] ?? 'Technical advisor\nAden Mansura -Shigog Building\nPhone :781492753';

    prefix = prefix.isEmpty ? ' ' : prefix;
    clientPrefix = clientPrefix.isEmpty ? ' ' : clientPrefix;
    footerText = footerText.isEmpty ? ' ' : footerText;
    additionalNotes = additionalNotes.trim();
    companyName = companyName.isEmpty ? ' ' : companyName;
    headerRight = headerRight.trim().isEmpty ? ' ' : headerRight;
    headerLeft = headerLeft.trim().isEmpty ? ' ' : headerLeft;
    String safeClientName = (clientName ?? invoice.projectId).isEmpty ? ' ' : (clientName ?? invoice.projectId);

    pw.MemoryImage? logoImage;
    if (logoPath.isNotEmpty && File(logoPath).existsSync()) {
      logoImage = pw.MemoryImage(File(logoPath).readAsBytesSync());
    }

    String signaturePath = includeSignature ? (settings['signature_path'] ?? '') : '';
    pw.MemoryImage? signatureImage;
    if (signaturePath.isNotEmpty && File(signaturePath).existsSync()) {
      signatureImage = pw.MemoryImage(File(signaturePath).readAsBytesSync());
    }

    String shortId = invoice.id.length > 8 ? invoice.id.substring(0, 8).toUpperCase() : invoice.id.toUpperCase();
    String formattedDate = invoice.createdAt != null ? invoice.createdAt!.split('T')[0] : 'N/A';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(headerRight, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.right),
                  ),
                  pw.Expanded(
                    child: pw.Center(
                      child: logoImage != null
                          ? pw.Image(logoImage, width: logoSize, height: logoSize, fit: pw.BoxFit.contain)
                          : pw.Text(companyName, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey)),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(headerLeft, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.left),
                  ),
                ],
              ),
              if (taxNumber.isNotEmpty) 
                pw.Center(child: pw.Text('الرقم الضريبي: $taxNumber', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey))),
              pw.SizedBox(height: 10),
              pw.Divider(color: PdfColors.blue, thickness: 1.5),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'فاتورة',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue,
                    decoration: pw.TextDecoration.underline,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('رقم الفاتورة: $prefix$shortId', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                  pw.Text('التاريخ: $formattedDate', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800)),
                ],
              ),
              pw.SizedBox(height: 5),
              pw.Divider(color: PdfColors.blue, thickness: 1.5),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border(right: pw.BorderSide(color: PdfColors.blue, width: 3)),
                ),
                child: pw.Text('$clientPrefix $safeClientName', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold, fontSize: 14)),
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                context: context,
                border: const pw.TableBorder(
                  horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 1),
                  bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                ),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueAccent),
                headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                headerAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.center,
                },
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.center,
                },
                headers: ['الإجمالي', 'سعر الوحدة', 'الكمية', 'البيان / البند', '#'],
                data: items.asMap().entries.map((entry) {
                  int index = entry.key + 1;
                  var item = entry.value;
                  return [
                    '$currency ${item.total.toStringAsFixed(2)}',
                    '$currency ${item.unitPrice.toStringAsFixed(2)}',
                    '${(item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity)} قطعة',
                    item.itemName,
                    index.toString(),
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 30),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 250,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (invoice.discount > 0) ...[
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('الإجمالي قبل الخصم:', style: const pw.TextStyle(color: PdfColors.grey800)),
                              pw.Text('$currency ${(invoice.totalAmount + invoice.discount).toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                            ]
                          ),
                          pw.SizedBox(height: 5),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('الخصم:', style: const pw.TextStyle(color: PdfColors.red800)),
                              pw.Text('$currency ${invoice.discount.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.red800)),
                            ]
                          ),
                        ] else ...[
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('المجموع:', style: const pw.TextStyle(color: PdfColors.grey800)),
                              pw.Text('$currency ${invoice.totalAmount.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                            ]
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('الإجمالي المستحق:', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                            pw.Text('$currency ${invoice.totalAmount.toStringAsFixed(2)}', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                          ]
                        ),
                      ]
                    )
                  )
                ]
              ),
              pw.Spacer(),
              if (additionalNotes.isNotEmpty) ...[
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('ملاحظات وشروط:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey50,
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Text(additionalNotes),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
              ] else ...[
                pw.SizedBox(height: 10),
              ],
              if (signatureImage != null) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text('التوقيع المعتمد', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                        pw.SizedBox(height: 5),
                        pw.Image(signatureImage, width: 100, height: 50, fit: pw.BoxFit.contain),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
              ],
              if (footerText.isNotEmpty)
                pw.Center(
                  child: pw.Text(footerText, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                )
            ],
          );
        },
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/invoice_$shortId.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<File> generateQuotationPdf(QuotationModel quotation, List<QuotationItemModel> items, Map<String, String> settings, {String? clientName, bool includeSignature = true}) async {
    final pdf = pw.Document();
    final ttf = await _getFont();
    final ttfBold = await _getBoldFont();

    String prefix = settings['quote_prefix'] ?? 'QUO-';
    String clientPrefix = settings['quote_client_prefix'] ?? 'مقدم إلى السادة:';
    String footerText = settings['quote_footer_text'] ?? 'جميع الأسعار المذكورة أعلاه قابلة للتغيير. نشكر لكم ثقتكم.';
    String additionalNotes = quotation.notes?.trim() ?? '';
    String currency = settings['currency'] ?? 'SAR';
    String companyName = settings['company_name'] ?? 'شعار المنشأة';
    String taxNumber = settings['tax_number'] ?? '';
    String logoPath = settings['logo_path'] ?? '';
    double logoSize = double.tryParse(settings['logo_size'] ?? '100') ?? 100.0;

    String headerRight = settings['header_right'] ?? 'مستشارك التقني\nعدن المنصورة عمارة شقوق\nهاتف : 781492753';
    String headerLeft = settings['header_left'] ?? 'Technical advisor\nAden Mansura -Shigog Building\nPhone :781492753';

    prefix = prefix.isEmpty ? ' ' : prefix;
    clientPrefix = clientPrefix.isEmpty ? ' ' : clientPrefix;
    footerText = footerText.isEmpty ? ' ' : footerText;
    companyName = companyName.isEmpty ? ' ' : companyName;
    headerRight = headerRight.trim().isEmpty ? ' ' : headerRight;
    headerLeft = headerLeft.trim().isEmpty ? ' ' : headerLeft;
    String safeClientName = (clientName ?? quotation.projectId).isEmpty ? ' ' : (clientName ?? quotation.projectId);

    pw.MemoryImage? logoImage;
    if (logoPath.isNotEmpty && File(logoPath).existsSync()) {
      logoImage = pw.MemoryImage(File(logoPath).readAsBytesSync());
    }

    String signaturePath = includeSignature ? (settings['signature_path'] ?? '') : '';
    pw.MemoryImage? signatureImage;
    if (signaturePath.isNotEmpty && File(signaturePath).existsSync()) {
      signatureImage = pw.MemoryImage(File(signaturePath).readAsBytesSync());
    }

    String shortId = quotation.id.length > 8 ? quotation.id.substring(0, 8).toUpperCase() : quotation.id.toUpperCase();
    String formattedDate = quotation.createdAt != null ? quotation.createdAt!.split('T')[0] : 'N/A';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(headerRight, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.right),
                  ),
                  pw.Expanded(
                    child: pw.Center(
                      child: logoImage != null
                          ? pw.Image(logoImage, width: logoSize, height: logoSize, fit: pw.BoxFit.contain)
                          : pw.Text(companyName, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey)),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(headerLeft, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.left),
                  ),
                ],
              ),
              if (taxNumber.isNotEmpty) 
                pw.Center(child: pw.Text('الرقم الضريبي: $taxNumber', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey))),
              pw.SizedBox(height: 10),
              pw.Divider(color: PdfColors.blue, thickness: 1.5),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Text(
                  'عرض سعر',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue,
                    decoration: pw.TextDecoration.underline,
                  ),
                ),
              ),
              pw.SizedBox(height: 15),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('رقم العرض: $prefix$shortId', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
                  pw.Text('التاريخ: $formattedDate', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800)),
                ],
              ),
              pw.SizedBox(height: 5),
              pw.Divider(color: PdfColors.blue, thickness: 1.5),
              pw.SizedBox(height: 10),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border(right: pw.BorderSide(color: PdfColors.blue, width: 3)),
                ),
                child: pw.Text('$clientPrefix $safeClientName', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold, fontSize: 14)),
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                context: context,
                border: const pw.TableBorder(
                  horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 1),
                  bottom: pw.BorderSide(color: PdfColors.grey200, width: 1),
                ),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blueAccent),
                headerStyle: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                headerAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.center,
                },
                cellAlignments: {
                  0: pw.Alignment.center,
                  1: pw.Alignment.center,
                  2: pw.Alignment.center,
                  3: pw.Alignment.centerRight,
                  4: pw.Alignment.center,
                },
                headers: ['الإجمالي', 'سعر الوحدة', 'الكمية', 'البيان / البند', '#'],
                data: items.asMap().entries.map((entry) {
                  int index = entry.key + 1;
                  var item = entry.value;
                  return [
                    '$currency ${item.total.toStringAsFixed(2)}',
                    '$currency ${item.unitPrice.toStringAsFixed(2)}',
                    '${(item.quantity % 1 == 0 ? item.quantity.toInt() : item.quantity)} قطعة',
                    item.itemName,
                    index.toString(),
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 30),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 250,
                    padding: const pw.EdgeInsets.all(10),
                    decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (quotation.discount > 0) ...[
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('الإجمالي قبل الخصم:', style: const pw.TextStyle(color: PdfColors.grey800)),
                              pw.Text('$currency ${(quotation.calculatedTotal + quotation.discount).toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                            ]
                          ),
                          pw.SizedBox(height: 5),
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('الخصم:', style: const pw.TextStyle(color: PdfColors.red800)),
                              pw.Text('$currency ${quotation.discount.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.red800)),
                            ]
                          ),
                        ] else ...[
                          pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('المجموع:', style: const pw.TextStyle(color: PdfColors.grey800)),
                              pw.Text('$currency ${quotation.calculatedTotal.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                            ]
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey400),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('الإجمالي المستحق:', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                            pw.Text('$currency ${quotation.calculatedTotal.toStringAsFixed(2)}', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                          ]
                        ),
                      ]
                    )
                  )
                ]
              ),
              pw.Spacer(),
              if (additionalNotes.isNotEmpty) ...[
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('ملاحظات وشروط:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey50,
                        border: pw.Border.all(color: PdfColors.grey300),
                      ),
                      child: pw.Text(additionalNotes),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
              ] else ...[
                pw.SizedBox(height: 10),
              ],
              if (signatureImage != null) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text('التوقيع المعتمد', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                        pw.SizedBox(height: 5),
                        pw.Image(signatureImage, width: 100, height: 50, fit: pw.BoxFit.contain),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
              ],
              if (footerText.isNotEmpty)
                pw.Center(
                  child: pw.Text(footerText, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                )
            ],
          );
        },
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/quotation_$shortId.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<void> shareFile(File file, String text) async {
    final xFile = XFile(file.path);
    await SharePlus.instance.share(ShareParams(files: [xFile], text: text));
  }

  static Future<File> generateDocumentPdf(ProjectDocumentModel document, Map<String, String> settings, {String? clientName, bool includeSignature = true}) async {
    final pdf = pw.Document();
    final ttf = await _getFont();
    final ttfBold = await _getBoldFont();

    String companyName = settings['company_name'] ?? 'شعار المنشأة';
    String logoPath = settings['logo_path'] ?? '';
    double logoSize = double.tryParse(settings['logo_size'] ?? '100') ?? 100.0;
    
    String headerRight = settings['header_right'] ?? 'مستشارك التقني\nعدن المنصورة عمارة شقوق\nهاتف : 781492753';
    String headerLeft = settings['header_left'] ?? 'Technical advisor\nAden Mansura -Shigog Building\nPhone :781492753';

    companyName = companyName.isEmpty ? ' ' : companyName;
    headerRight = headerRight.trim().isEmpty ? ' ' : headerRight;
    headerLeft = headerLeft.trim().isEmpty ? ' ' : headerLeft;
    String safeTitle = document.title.isEmpty ? ' ' : document.title;
    String safeContent = document.content.isEmpty ? ' ' : document.content;

    pw.MemoryImage? logoImage;
    if (logoPath.isNotEmpty && File(logoPath).existsSync()) {
      logoImage = pw.MemoryImage(File(logoPath).readAsBytesSync());
    }

    String signaturePath = includeSignature ? (settings['signature_path'] ?? '') : '';
    pw.MemoryImage? signatureImage;
    if (signaturePath.isNotEmpty && File(signaturePath).existsSync()) {
      signatureImage = pw.MemoryImage(File(signaturePath).readAsBytesSync());
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(
          base: ttf,
          bold: ttfBold,
        ),
        header: (pw.Context context) {
          return pw.Column(
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(headerRight, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.right),
                  ),
                  pw.Expanded(
                    child: pw.Center(
                      child: logoImage != null
                          ? pw.Image(logoImage, width: logoSize, height: logoSize, fit: pw.BoxFit.contain)
                          : pw.Text(companyName, style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey)),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(headerLeft, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700), textAlign: pw.TextAlign.left),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(color: PdfColors.blue, thickness: 1.5),
              pw.SizedBox(height: 10),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            pw.SizedBox(height: 10), // Move date down 1 step
            // Date (Top Left)
            if (document.documentDate != null && document.documentDate!.isNotEmpty)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text('التاريخ: ${document.documentDate}', style: pw.TextStyle(font: ttf, fontSize: 12)),
                ]
              ),
            pw.SizedBox(height: 20),

            // Addressed To
            if (document.addressedTo != null && document.addressedTo!.isNotEmpty) ...[
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.start,
                children: [
                  pw.Text('إلى السادة: ', style: pw.TextStyle(font: ttfBold, fontSize: 14)),
                  pw.Text(document.addressedTo!, style: pw.TextStyle(font: ttfBold, fontSize: 14)),
                ]
              ),
              pw.SizedBox(height: 30), // Move greeting down 2 steps
              pw.Text('تحية طيبة وبعد،،،', style: pw.TextStyle(font: ttf, fontSize: 14)),
              pw.SizedBox(height: 20),
            ],

            pw.SizedBox(height: 50), // Title down 2 steps
            pw.Center(
              child: pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 4),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1.5)),
                ),
                child: pw.Text(
                  safeTitle,
                  style: pw.TextStyle(
                    font: ttfBold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            pw.SizedBox(height: 40), // Content down 1 step

            // Content
            pw.Text(
              safeContent,
              style: pw.TextStyle(font: ttf, fontSize: 14, lineSpacing: 5),
              textAlign: pw.TextAlign.justify,
            ),
            
            pw.SizedBox(height: 50),

            // Signature
            if (signatureImage != null)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('التوقيع والختم', style: pw.TextStyle(font: ttfBold, fontSize: 14)),
                      pw.SizedBox(height: 10),
                      pw.Container(
                        height: 60,
                        width: 120,
                        child: pw.Image(signatureImage),
                      ),
                    ],
                  ),
                ],
              ),
          ];
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File('${output.path}/document_${document.id}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}
