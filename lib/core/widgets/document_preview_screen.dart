import 'dart:io';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../utils/pdf_helper.dart';
import '../utils/sales_document.dart';
import '../theme/bms_design.dart';

class DocumentPreviewScreen extends StatefulWidget {
  final Future<File> Function() generate;
  final String filename;
  final String? qrData;
  const DocumentPreviewScreen({super.key, required this.generate, required this.filename, this.qrData});
  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}
class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  late Future<File> _file;
  @override
  void initState() { super.initState(); _file = widget.generate(); }
  Future<void> _action(bool print) async {
    try {
      final file = await _file;
      if (print) {
        final bytes = await file.readAsBytes();
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: widget.filename);
      } else { await PdfHelper.shareFile(file, widget.filename); }
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تجهيز المستند، أعد المحاولة'))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('معاينة المستند'), actions: [
      if (widget.qrData != null) IconButton(tooltip: 'رمز مرجع المستند', onPressed: () => SalesDocument.showQr(context, widget.qrData!), icon: const Icon(Icons.qr_code)),
      IconButton(tooltip: 'حفظ أو مشاركة PDF', onPressed: () => _action(false), icon: const Icon(Icons.download_outlined)),
    ]),
    backgroundColor: const Color(0xFFE2E8F0),
    body: FutureBuilder<File>(future: _file, builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: FilledButton(onPressed: () => setState(() => _file = widget.generate()), child: const Text('إعادة المحاولة')));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      return Theme(data: BmsDesign.theme(false, brand: BmsDesign.primaryOf(context)), child: PdfPreview(
        build: (_) => snapshot.data!.readAsBytes(), pdfFileName: widget.filename,
        allowPrinting: false, allowSharing: false, useActions: false,
        canChangeOrientation: false, canChangePageFormat: false, canDebug: false,
        previewPageMargin: const EdgeInsets.all(16),
      ));
    }),
    bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
      Expanded(child: OutlinedButton.icon(onPressed: () => _action(false), icon: const Icon(Icons.share_outlined), label: const Text('مشاركة'))),
      const SizedBox(width: 12), Expanded(child: FilledButton.icon(onPressed: () => _action(true), icon: const Icon(Icons.print_outlined), label: const Text('طباعة'))),
    ]))),
  );
}

