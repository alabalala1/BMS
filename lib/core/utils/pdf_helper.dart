import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/invoices/models/invoice_model.dart';
import '../../features/quotations/models/quotation_model.dart';
import '../../features/projects/models/project_document_model.dart';

/// إعدادات الأبعاد الثابتة المستخدمة في تخطيط صفحات الفاتورة وعرض السعر.
/// كل القيم بوحدة النقاط (points) المطابقة لوحدة PdfPageFormat.
class _DocMetrics {
  // هوامش الصفحة (متناسقة مع margin: EdgeInsets.all(32)).
  static const double pageMargin = 32;

  // المساحة الرأسية المتاحة للمحتوى داخل الصفحة (ارتفاع A4 ناقص الهامش العلوي والسفلي).
  // static final (وليس const) لأن PdfPageFormat.a4.height ليس ثابتاً وقت الترجمة.
  static final double pageContentHeight =
      PdfPageFormat.a4.height - 2 * pageMargin; // ≈ 733

  // ارتفاع الهيدر العلوي (شعار/عناوين/فاصل) الذي يتكرر على كل صفحة.
  static const double headerHeight = 130;

  // العناصر التي تظهر مرة واحدة في أعلى صفحة المحتوى الأولى (العنوان + رقم/تاريخ + العميل + مسافات).
  static const double topIntroHeight = 150;

  // ارتفاع سطر جدول البنود الواحد تقريباً (يشمل حدود الجدول والـ padding).
  static const double rowHeight = 26;

  // ارتفاع رأس الجدول (الصف الأزرق).
  static const double tableHeaderHeight = 26;
}

class PdfHelper {
  static Future<pw.Font> _getFont() async {
    final fontData = await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    return pw.Font.ttf(fontData);
  }

  static Future<pw.Font> _getBoldFont() async {
    final fontData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    return pw.Font.ttf(fontData);
  }

  // ---------------------------------------------------------------------------
  // بناة مشتركة للويدجتس (هيدر، جدول بنود جزئي، صندوق الإجمالي، كتلة الإغلاق)
  // ---------------------------------------------------------------------------

  /// الهيدر العلوي الذي يتكرر في كل صفحة (شعار + العناوين + الرقم الضريبي + فاصل أزرق).
  static pw.Widget _buildHeader({
    required String headerRight,
    required String headerLeft,
    required String companyName,
    required String taxNumber,
    required pw.MemoryImage? logoImage,
    required double logoSize,
  }) {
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
        if (taxNumber.isNotEmpty)
          pw.Center(child: pw.Text('الرقم الضريبي: $taxNumber', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey))),
        pw.SizedBox(height: 10),
        pw.Divider(color: PdfColors.blue, thickness: 1.5),
        pw.SizedBox(height: 10),
      ],
    );
  }

  /// مقدمة أول صفحة محتوى: العنوان (فاتورة/عرض سعر) + رقم + تاريخ + فاصل + صندوق العميل.
  static List<pw.Widget> _buildTopIntro({
    required String title,
    required String numberLabel,
    required String formattedDate,
    required String clientPrefix,
    required String safeClientName,
  }) {
    return [
      pw.Center(
        child: pw.Text(
          title,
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
          pw.Text(numberLabel, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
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
    ];
  }

  /// بناء جدول بنود لمجموعة جزئية من العناصر (يبدأ الترقيم من startIndex).
  static pw.Widget _buildItemsTable({
    required pw.Context context,
    required List<_PdfItemRow> rows,
    required String currency,
    required int startIndex,
  }) {
    return pw.TableHelper.fromTextArray(
      context: context,
      columnWidths: const {
        0: pw.FixedColumnWidth(80), // الإجمالي
        1: pw.FixedColumnWidth(80), // سعر الوحدة
        2: pw.FixedColumnWidth(65), // الكمية
        3: pw.FlexColumnWidth(), // البيان / البند (يأخذ باقي المساحة ويلف النص تلقائياً)
        4: pw.FixedColumnWidth(25), // #
      },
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
      data: rows.asMap().entries.map((entry) {
        int index = startIndex + entry.key;
        var row = entry.value;
        return [
          '$currency ${row.total.toStringAsFixed(2)}',
          '$currency ${row.unitPrice.toStringAsFixed(2)}',
          '${(row.quantity % 1 == 0 ? row.quantity.toInt() : row.quantity)} قطعة',
          row.name,
          index.toString(),
        ];
      }).toList(),
    );
  }

  /// صندوق الإجمالي (يستخدم القيمة النهائية المحسوبة من المُتصل لأن الفاتورة وعرض السعر يختلفان قليلاً).
  static pw.Widget _buildTotalsBox({
    required String currency,
    required double calculatedTotal,
    required double discount,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          width: 250,
          padding: const pw.EdgeInsets.all(10),
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (discount > 0) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('الإجمالي قبل الخصم:', style: const pw.TextStyle(color: PdfColors.grey800)),
                    pw.Text('$currency ${(calculatedTotal + discount).toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                  ]
                ),
                pw.SizedBox(height: 5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('الخصم:', style: const pw.TextStyle(color: PdfColors.red800)),
                    pw.Text('$currency ${discount.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.red800)),
                  ]
                ),
              ] else ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('المجموع:', style: const pw.TextStyle(color: PdfColors.grey800)),
                    pw.Text('$currency ${calculatedTotal.toStringAsFixed(2)}', style: const pw.TextStyle(color: PdfColors.grey800)),
                  ]
                ),
              ],
              pw.Divider(color: PdfColors.grey400),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('الإجمالي المستحق:', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                  pw.Text('$currency ${calculatedTotal.toStringAsFixed(2)}', style: pw.TextStyle(color: PdfColors.blue, fontWeight: pw.FontWeight.bold)),
                ]
              ),
            ]
          )
        )
      ]
    );
  }

  /// كتلة الإغلاق الكاملة (فاصل + إجمالي + ملاحظات + توقيع + فوتر). تُرسم فقط في الصفحة الأخيرة.
  static List<pw.Widget> _buildClosingBlock({
    required String currency,
    required double calculatedTotal,
    required double discount,
    required String additionalNotes,
    required pw.MemoryImage? signatureImage,
    required String footerText,
  }) {
    return [
      pw.SizedBox(height: 30),
      _buildTotalsBox(currency: currency, calculatedTotal: calculatedTotal, discount: discount),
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
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // منطق تقسيم البنود على الصفحات (حد أقصى ثابت لكل صفحة من الإعدادات)
  // ---------------------------------------------------------------------------

  /// يقرأ حد البنود الأقصى لكل صفحة من الإعدادات، مع قيمة افتراضية وحرّة آمنة.
  /// لو كان العدد المُدخل صغيراً جداً (أقل من 3) أو غير صالح يُرجع 14.
  static int _resolveMaxItemsPerPage(Map<String, String>? settings) {
    const int defaultMax = 14;
    const int minAllowed = 3;
    if (settings == null) return defaultMax;
    final raw = settings['max_items_per_page'];
    final parsed = int.tryParse(raw ?? '');
    if (parsed == null || parsed < minAllowed) return defaultMax;
    return parsed;
  }

  /// يقرّر عدد الصفحات ويوزّع البنود على دفعات بحجم [maxPerPage] لكل دفعة.
  /// الصفحة الأولى تأخذ [firstPageCapacity] (عادة أقل بسبب المقدمة).
  /// الصفحة الأخيرة تأخذ ما تبقّى + كتلة الإغلاق (إجمالي/توقيع/فوتر).
  static List<List<int>> _distributeItems({
    required int totalItems,
    required int maxPerPage,
    required int firstPageCapacity,
  }) {
    if (totalItems <= 0) return [[]];

    // الحد الفعلي للصفحة الأولى هو الأصغر بين: قدرة الصفحة المقدّرة وحد المستخدم.
    final firstCap = firstPageCapacity < 1 ? 1 : firstPageCapacity;
    final otherCap = maxPerPage < 1 ? 1 : maxPerPage;

    List<List<int>> result = [];
    int idx = 0;
    int pageIndex = 0;
    while (idx < totalItems) {
      final cap = pageIndex == 0 ? firstCap : otherCap;
      final List<int> pageItems = [];
      while (idx < totalItems && pageItems.length < cap) {
        pageItems.add(idx);
        idx++;
      }
      result.add(pageItems);
      pageIndex++;
    }

    // إزالة أي صفحات فارغة زائدة (احتياط).
    while (result.length > 1 && result.last.isEmpty) {
      result.removeLast();
    }
    return result;
  }

  /// يبني قائمة الصفحات (Page) للفاتورة/عرض السعر.
  /// كل صفحة تأخذ على الأكثر [maxPerPage] بند (الصفحة الأولى أقل بسبب المقدمة).
  /// الصفحة الأخيرة تحوي ما تبقّى من البنود + كتلة الإغلاق (إجمالي/توقيع/فوتر).
  static List<pw.Page> _buildPages({
    required pw.Font ttf,
    required pw.Font ttfBold,
    required String headerRight,
    required String headerLeft,
    required String companyName,
    required String taxNumber,
    required pw.MemoryImage? logoImage,
    required double logoSize,
    required String title,
    required String numberLabel,
    required String formattedDate,
    required String clientPrefix,
    required String safeClientName,
    required List<_PdfItemRow> rows,
    required String currency,
    required double calculatedTotal,
    required double discount,
    required String additionalNotes,
    required pw.MemoryImage? signatureImage,
    required String footerText,
    required int maxPerPage,
  }) {
    // قدرة الصفحة الأولى المقدّرة بناءً على المساحة المتاحة للمحتوى
    // (المقدمة تأخذ حوالي topIntroHeight + رأس الجدول).
    final double firstAvail = _DocMetrics.pageContentHeight -
        _DocMetrics.headerHeight -
        _DocMetrics.topIntroHeight -
        _DocMetrics.tableHeaderHeight;
    int firstCapacity = firstAvail <= 0
        ? 1
        : (firstAvail / _DocMetrics.rowHeight).floor();
    if (firstCapacity < 1) firstCapacity = 1;
    // لا نجعل الصفحة الأولى تتجاوز حد المستخدم.
    if (firstCapacity > maxPerPage) firstCapacity = maxPerPage;

    List<List<int>> distribution = _distributeItems(
      totalItems: rows.length,
      maxPerPage: maxPerPage,
      firstPageCapacity: firstCapacity,
    );
    int totalPages = distribution.length;

    List<pw.Page> pages = [];
    for (int p = 0; p < totalPages; p++) {
      final int pageIndex = p;
      final bool isFirst = p == 0;
      final bool isLast = p == totalPages - 1;

      pages.add(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(_DocMetrics.pageMargin),
          textDirection: pw.TextDirection.rtl,
          theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
          build: (pw.Context context) {
            List<pw.Widget> children = [];

            // الهيدر يتكرر في كل صفحة.
            children.add(_buildHeader(
              headerRight: headerRight,
              headerLeft: headerLeft,
              companyName: companyName,
              taxNumber: taxNumber,
              logoImage: logoImage,
              logoSize: logoSize,
            ));

            // المقدمة (العنوان/الرقم/العميل) في الصفحة الأولى فقط.
            if (isFirst) {
              children.addAll(_buildTopIntro(
                title: title,
                numberLabel: numberLabel,
                formattedDate: formattedDate,
                clientPrefix: clientPrefix,
                safeClientName: safeClientName,
              ));
            } else {
              // الصفحات اللاحقة: عنوان مختصر تذكيري + مسافة.
              children.add(pw.Text(
                '$title (تكميلي)',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
              ));
              children.add(pw.SizedBox(height: 10));
            }

            // بنود هذه الصفحة.
            List<int> itemIndices = distribution[pageIndex];
            if (itemIndices.isNotEmpty) {
              List<_PdfItemRow> pageRows = itemIndices.map((i) => rows[i]).toList();
              children.add(_buildItemsTable(
                context: context,
                rows: pageRows,
                currency: currency,
                startIndex: itemIndices.first + 1,
              ));
            }

            // كتلة الإغلاق في الصفحة الأخيرة فقط.
            if (isLast) {
              children.addAll(_buildClosingBlock(
                currency: currency,
                calculatedTotal: calculatedTotal,
                discount: discount,
                additionalNotes: additionalNotes,
                signatureImage: signatureImage,
                footerText: footerText,
              ));
            }

            // ترقيم الصفحات أسفل كل صفحة.
            children.add(pw.SizedBox(height: 8));
            children.add(pw.Center(
              child: pw.Text(
                'صفحة ${pageIndex + 1} من $totalPages',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
              ),
            ));

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: children,
            );
          },
        ),
      );
    }

    return pages;
  }

  // ---------------------------------------------------------------------------
  // الدوال الرئيسية العامة
  // ---------------------------------------------------------------------------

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

    final rows = items
        .map((item) => _PdfItemRow(
              name: item.itemName,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
              total: item.total,
            ))
        .toList();

    final pages = _buildPages(
      ttf: ttf,
      ttfBold: ttfBold,
      headerRight: headerRight,
      headerLeft: headerLeft,
      companyName: companyName,
      taxNumber: taxNumber,
      logoImage: logoImage,
      logoSize: logoSize,
      title: 'فاتورة',
      numberLabel: 'رقم الفاتورة: $prefix$shortId',
      formattedDate: formattedDate,
      clientPrefix: clientPrefix,
      safeClientName: safeClientName,
      rows: rows,
      currency: currency,
      calculatedTotal: invoice.totalAmount,
      discount: invoice.discount,
      additionalNotes: additionalNotes,
      signatureImage: signatureImage,
      footerText: footerText,
      maxPerPage: _resolveMaxItemsPerPage(settings),
    );
    for (final page in pages) {
      pdf.addPage(page);
    }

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

    final rows = items
        .map((item) => _PdfItemRow(
              name: item.itemName,
              quantity: item.quantity,
              unitPrice: item.unitPrice,
              total: item.total,
            ))
        .toList();

    final pages = _buildPages(
      ttf: ttf,
      ttfBold: ttfBold,
      headerRight: headerRight,
      headerLeft: headerLeft,
      companyName: companyName,
      taxNumber: taxNumber,
      logoImage: logoImage,
      logoSize: logoSize,
      title: 'عرض سعر',
      numberLabel: 'رقم العرض: $prefix$shortId',
      formattedDate: formattedDate,
      clientPrefix: clientPrefix,
      safeClientName: safeClientName,
      rows: rows,
      currency: currency,
      calculatedTotal: quotation.calculatedTotal,
      discount: quotation.discount,
      additionalNotes: additionalNotes,
      signatureImage: signatureImage,
      footerText: footerText,
      maxPerPage: _resolveMaxItemsPerPage(settings),
    );
    for (final page in pages) {
      pdf.addPage(page);
    }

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

/// تمثيل مبسّط لبند في جدول البنود (يستخدم لدمج نوعَي الفاتورة وعرض السعر في بناية واحدة).
class _PdfItemRow {
  final String name;
  final double quantity;
  final double unitPrice;
  final double total;
  _PdfItemRow({required this.name, required this.quantity, required this.unitPrice, required this.total});
}
