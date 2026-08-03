import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/quotations_provider.dart';
import '../models/quotation_model.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../invoices/models/invoice_model.dart';
import '../../settings/providers/settings_provider.dart';
import '../../../core/utils/pdf_helper.dart';
import 'package:printing/printing.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import 'create_quotation_screen.dart';

class QuotationDetailsScreen extends StatefulWidget {
  final QuotationModel quotation;
  const QuotationDetailsScreen({super.key, required this.quotation});

  @override
  State<QuotationDetailsScreen> createState() => _QuotationDetailsScreenState();
}

class _QuotationDetailsScreenState extends State<QuotationDetailsScreen> {
  bool _isDocumentMode = false;
  List<QuotationItemModel> _items = [];
  bool _isLoading = true;
  bool _showSecondaryCurrency = false;
  
  String get displayCurrency {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    return _showSecondaryCurrency 
        ? settings.getSetting('secondary_currency', 'USD') 
        : settings.getSetting('currency', 'SAR');
  }

  double get displayMultiplier {
    if (!_showSecondaryCurrency) return 1.0;
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    return double.tryParse(settings.getSetting('exchange_rate', '3.75')) ?? 1.0;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final provider = Provider.of<QuotationsProvider>(context, listen: false);
    final items = await provider.getQuotationItems(widget.quotation.id);
    
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  String _getClientName(String projectId) {
    try {
      final projectsProvider = Provider.of<ProjectsProvider>(context, listen: false);
      final project = projectsProvider.projects.firstWhere((p) => p.id == projectId);
      
      final clientsProvider = Provider.of<ClientsProvider>(context, listen: false);
      final client = clientsProvider.clients.firstWhere((c) => c.id == project.clientId);
      return client.name;
    } catch (e) {
      return projectId;
    }
  }

  String _getProjectName(String projectId) {
    try {
      final projectsProvider = Provider.of<ProjectsProvider>(context, listen: false);
      final project = projectsProvider.projects.firstWhere((p) => p.id == projectId);
      return project.name;
    } catch (e) {
      return projectId;
    }
  }

  Future<File> _generatePdfWithCurrentCurrency(QuotationModel quotation, bool includeSignature) async {
    final settings = Provider.of<SettingsProvider>(context, listen: false).settings;
    final clientName = _getClientName(quotation.projectId);
    
    final multipliedQuotation = QuotationModel(
      id: quotation.id,
      projectId: quotation.projectId,
      discount: quotation.discount * displayMultiplier,
      createdAt: quotation.createdAt,
      status: quotation.status,
      isActive: quotation.isActive,
      notes: quotation.notes,
      syncStatus: quotation.syncStatus,
      updatedAt: quotation.updatedAt,
      calculatedTotal: quotation.calculatedTotal * displayMultiplier,
    );

    final multipliedItems = _items.map((item) => QuotationItemModel(
      id: item.id,
      quoteId: item.quoteId,
      customName: item.customName,
      qty: item.qty,
      unitPrice: item.unitPrice * displayMultiplier,
      catalogItemId: item.catalogItemId,
      unitCost: item.unitCost * displayMultiplier,
      markupPercent: item.markupPercent,
      notes: item.notes,
      syncStatus: item.syncStatus,
      updatedAt: item.updatedAt,
    )).toList();

    final modifiedSettings = Map<String, String>.from(settings);
    modifiedSettings['currency'] = displayCurrency;

    return await PdfHelper.generateQuotationPdf(
      multipliedQuotation, 
      multipliedItems, 
      modifiedSettings, 
      clientName: clientName, 
      includeSignature: includeSignature
    );
  }

  void _deleteQuotation(QuotationModel quotation) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف عرض السعر', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من رغبتك في حذف عرض السعر؟ هذا الإجراء لا يمكن التراجع عنه.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = Provider.of<QuotationsProvider>(context, listen: false);
              await provider.deleteQuotation(quotation.id);
              if (mounted) {
                Navigator.pop(context); // Go back to previous screen
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف العرض بنجاح')));
              }
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _convertToInvoice(QuotationModel currentQuotation) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final invoiceProvider = Provider.of<InvoicesProvider>(context, listen: false);
    final quotationsProvider = Provider.of<QuotationsProvider>(context, listen: false);

    try {
      List<InvoiceItemModel> invoiceItems = _items.map((qItem) => InvoiceItemModel(
        id: '',
        invoiceId: '', 
        customName: qItem.itemName,
        qty: qItem.quantity,
        unitPrice: qItem.unitPrice,
      )).toList();

      final dueDate = DateTime.now().add(const Duration(days: 7)).toIso8601String();
      double grandTotal = currentQuotation.calculatedTotal; 
      
      await invoiceProvider.addInvoice(
        currentQuotation.projectId,
        grandTotal,
        dueDate,
        invoiceItems,
        quoteId: currentQuotation.id,
      );

      await quotationsProvider.updateQuotationStatus(currentQuotation.id, 'approved');

      if (!mounted) return;
      scaffoldMessenger.showSnackBar(const SnackBar(content: Text('تم تحويل العرض إلى فاتورة بنجاح')));
      navigator.pop();
    } catch (e) {
      debugPrint('Error converting to invoice: $e');
      if (!mounted) return;
      scaffoldMessenger.showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء التحويل')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final provider = Provider.of<QuotationsProvider>(context);
    final currentQuotation = provider.quotations.firstWhere((q) => q.id == widget.quotation.id, orElse: () => widget.quotation);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(_isDocumentMode ? 'معاينة المستند' : 'تفاصيل العرض', style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (currentQuotation.status != 'approved')
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'حذف العرض',
              onPressed: () => _deleteQuotation(currentQuotation),
            ),
          IconButton(
            icon: Icon(_isDocumentMode ? Icons.dashboard : Icons.description),
            tooltip: _isDocumentMode ? 'الوضع الإداري' : 'وضع المستند',
            onPressed: () {
              setState(() {
                _isDocumentMode = !_isDocumentMode;
              });
            },
          ),
          IconButton(
            icon: Icon(_showSecondaryCurrency ? Icons.attach_money : Icons.currency_exchange),
            tooltip: 'تحويل العملة',
            onPressed: () {
              setState(() {
                _showSecondaryCurrency = !_showSecondaryCurrency;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'مشاركة',
            onPressed: _showShareOptions,
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _isDocumentMode ? _buildDocumentMode(currentQuotation) : _buildAdminMode(currentQuotation),
      ),
      bottomNavigationBar: _isDocumentMode ? null : _buildBottomActions(currentQuotation),
    );
  }

  Widget _buildAdminMode(QuotationModel quotation) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildHeaderCard(quotation),
        const SizedBox(height: 16),
        const Text('البنود', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildItemsList(),
        const SizedBox(height: 16),
        _buildTotalsCard(quotation),
      ],
    );
  }

  Widget _buildHeaderCard(QuotationModel quotation) {
    String shortId = quotation.id.length > 8 ? quotation.id.substring(0, 8).toUpperCase() : quotation.id.toUpperCase();
    String formattedDate = quotation.createdAt != null ? quotation.createdAt!.split('T')[0] : 'N/A';
    
    Color statusColor = Colors.grey;
    String statusText = 'مسودة';
    if (quotation.status == 'approved') {
      statusColor = Colors.green;
      statusText = 'معتمد';
    } else if (quotation.status == 'rejected') {
      statusColor = Colors.red;
      statusText = 'مرفوض';
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#QUO-$shortId', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Icon(Icons.folder_open, color: Colors.grey.shade500, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'المشروع: ${_getProjectName(quotation.projectId)}', 
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.calendar_today, color: Colors.grey.shade500, size: 20),
                const SizedBox(width: 8),
                Text('التاريخ: $formattedDate', style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsList() {
    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('لا توجد بنود في هذا العرض.', style: TextStyle(color: Colors.grey)),
      );
    }
    return Column(
      children: List.generate(_items.length, (index) {
        final item = _items[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(item.itemName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('الكمية: ${item.quantity} | السعر: ${(item.unitPrice * displayMultiplier).toStringAsFixed(2)} $displayCurrency'),
            trailing: Text('${(item.total * displayMultiplier).toStringAsFixed(2)}\n$displayCurrency', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
        );
      }),
    );
  }

  Widget _buildTotalsCard(QuotationModel quotation) {
    double subtotal = _items.fold(0.0, (sum, item) => sum + item.total);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade900,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('المجموع', style: TextStyle(color: Colors.blue.shade100))),
              Flexible(child: Text('${(subtotal * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: TextStyle(color: Colors.blue.shade100), textAlign: TextAlign.right)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('الخصم', style: TextStyle(color: Colors.blue.shade100))),
              Flexible(child: Text('${(quotation.discount * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.right)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Divider(color: Colors.white24, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: const Text('الإجمالي النهائي', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))),
              Flexible(child: Text('${(quotation.calculatedTotal * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentMode(QuotationModel quotation) {
    return PdfPreview(
      build: (format) async {
        final file = await _generatePdfWithCurrentCurrency(quotation, true);
        return await file.readAsBytes();
      },
      allowPrinting: true,
      allowSharing: true,
      canChangeOrientation: false,
      canChangePageFormat: false,
      canDebug: false,
      pdfFileName: 'quotation_${quotation.id}.pdf',
    );
  }

  Widget _buildBottomActions(QuotationModel quotation) {
    bool canConvert = quotation.status != 'approved';
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // الصف الأول: تعديل + نسخ العرض
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreateQuotationScreen(
                            existingQuotation: quotation,
                            existingItems: _items,
                          ),
                        ),
                      ).then((_) {
                        _loadData();
                      });
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('تعديل'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreateQuotationScreen(
                            existingQuotation: quotation,
                            existingItems: _items,
                            cloneAsNew: true,
                          ),
                        ),
                      ).then((_) {
                        setState(() {});
                      });
                    },
                    icon: const Icon(Icons.content_copy),
                    label: const Text('نسخ العرض'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.orange),
                      foregroundColor: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // الصف الثاني: تحويل لفاتورة / طباعة
            if (canConvert) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _convertToInvoice(quotation),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('تحويل لفاتورة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _isDocumentMode = true;
                    });
                  },
                  icon: const Icon(Icons.print),
                  label: const Text('طباعة العرض'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        bool includeSignature = true;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('خيارات المشاركة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  SwitchListTile(
                    title: const Text('إرفاق التوقيع الإلكتروني'),
                    value: includeSignature,
                    onChanged: (val) {
                      setModalState(() {
                        includeSignature = val;
                      });
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                    title: const Text('مشاركة كملف PDF'),
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      navigator.pop();
                      try {
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('جاري إنشاء ملف PDF...')));
                        final file = await _generatePdfWithCurrentCurrency(widget.quotation, includeSignature);
                        await PdfHelper.shareFile(file, 'مرفق لكم عرض سعر رقم ${widget.quotation.id}');
                      } catch (e) {
                        debugPrint('Error generating PDF: $e');
                        if (mounted) {
                          scaffoldMessenger.showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء إنشاء الملف')));
                        }
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.message, color: Colors.green),
                    title: const Text('إرسال عبر واتساب'),
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      navigator.pop();
                      try {
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('جاري تجهيز الملف...')));
                        final file = await _generatePdfWithCurrentCurrency(widget.quotation, includeSignature);
                        await PdfHelper.shareFile(file, 'مرفق لكم عرض سعر رقم ${widget.quotation.id}');
                      } catch (e) {
                        debugPrint('Error generating PDF: $e');
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
