import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invoices_provider.dart';
import '../../treasury/providers/treasury_provider.dart';
import '../models/invoice_model.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../clients/providers/clients_provider.dart';
import '../../quotations/providers/quotations_provider.dart';

import '../../../core/utils/pdf_helper.dart';
import 'package:printing/printing.dart';
class InvoiceDetailsScreen extends StatefulWidget {
  final InvoiceModel invoice;
  const InvoiceDetailsScreen({super.key, required this.invoice});

  @override
  State<InvoiceDetailsScreen> createState() => _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  bool _isDocumentMode = false;
  List<InvoiceItemModel> _items = [];
  double _paidAmount = 0.0;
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
    final provider = Provider.of<InvoicesProvider>(context, listen: false);
    final items = await provider.getInvoiceItems(widget.invoice.id);
    final payments = await provider.getPayments(widget.invoice.id);
    
    double paid = 0.0;
    for (var p in payments) {
      paid += p.amount;
    }

    setState(() {
      _items = items;
      _paidAmount = paid;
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

  Future<File> _generatePdfWithCurrentCurrency(InvoiceModel invoice, bool includeSignature) async {
    final settings = Provider.of<SettingsProvider>(context, listen: false).settings;
    final clientName = _getClientName(invoice.projectId);
    
    final multipliedInvoice = InvoiceModel(
      id: invoice.id,
      projectId: invoice.projectId,
      totalAmount: invoice.totalAmount * displayMultiplier,
      discount: invoice.discount * displayMultiplier,
      createdAt: invoice.createdAt,
      quoteId: invoice.quoteId,
      status: invoice.status,
      dueDate: invoice.dueDate,
      notes: invoice.notes,
      syncStatus: invoice.syncStatus,
      updatedAt: invoice.updatedAt,
      paidAmount: invoice.paidAmount * displayMultiplier,
    );

    final multipliedItems = _items.map((item) => InvoiceItemModel(
      id: item.id,
      invoiceId: item.invoiceId,
      customName: item.customName,
      qty: item.qty,
      unitPrice: item.unitPrice * displayMultiplier,
      catalogItemId: item.catalogItemId,
      unitCost: item.unitCost * displayMultiplier,
      syncStatus: item.syncStatus,
      updatedAt: item.updatedAt,
    )).toList();

    final modifiedSettings = Map<String, String>.from(settings);
    modifiedSettings['currency'] = displayCurrency;

    return await PdfHelper.generateInvoicePdf(
      multipliedInvoice, 
      multipliedItems, 
      modifiedSettings, 
      clientName: clientName, 
      includeSignature: includeSignature
    );
  }

  void _deleteInvoice(InvoiceModel invoice) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الفاتورة', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text('هل أنت متأكد من رغبتك في حذف الفاتورة؟ الإجراء سيعيد عرض السعر (إن وجد) لحالة مسودة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = Provider.of<InvoicesProvider>(context, listen: false);
              await provider.deleteInvoice(invoice.id);
              
              if (!mounted) return;
              if (invoice.quoteId != null) {
                Provider.of<QuotationsProvider>(context, listen: false).fetchQuotations();
              }
              
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الفاتورة بنجاح')));
              }
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    
    // Get the latest invoice data from provider in case it was updated
    final invoicesProvider = Provider.of<InvoicesProvider>(context);
    final currentInvoice = invoicesProvider.invoices.firstWhere(
      (i) => i.id == widget.invoice.id, 
      orElse: () => widget.invoice
    );

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(_isDocumentMode ? 'معاينة المستند' : 'تفاصيل الفاتورة', style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (_paidAmount == 0)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              tooltip: 'حذف الفاتورة',
              onPressed: () => _deleteInvoice(currentInvoice),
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
        child: _isDocumentMode ? _buildDocumentMode(currentInvoice) : _buildAdminMode(currentInvoice),
      ),
      bottomNavigationBar: _isDocumentMode ? null : _buildBottomActions(currentInvoice),
    );
  }

  Widget _buildAdminMode(InvoiceModel invoice) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildHeaderCard(invoice),
        const SizedBox(height: 16),
        _buildFinancialCard(invoice),
        const SizedBox(height: 16),
        const Text('البنود', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _buildItemsList(),
      ],
    );
  }

  Widget _buildHeaderCard(InvoiceModel invoice) {
    String shortId = invoice.id.length > 8 ? invoice.id.substring(0, 8).toUpperCase() : invoice.id.toUpperCase();
    String formattedDate = invoice.createdAt != null ? invoice.createdAt!.split('T')[0] : 'N/A';
    
    Color statusColor = Colors.red;
    String statusText = 'غير مدفوعة';
    if (invoice.status == 'paid') {
      statusColor = Colors.green;
      statusText = 'مدفوعة بالكامل';
    } else if (invoice.status == 'partially_paid') {
      statusColor = Colors.orange;
      statusText = 'دفعة جزئية';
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
                Text('#INV-$shortId', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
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
                    'المشروع: ${_getProjectName(invoice.projectId)}', 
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
                Text('تاريخ الإصدار: $formattedDate', style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialCard(InvoiceModel invoice) {
    double remaining = invoice.totalAmount - _paidAmount;
    if (remaining < 0) remaining = 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              Flexible(child: Text('إجمالي الفاتورة', style: TextStyle(color: Colors.grey.shade600, fontSize: 16))),
              Flexible(child: Text('${(invoice.totalAmount * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('المدفوع', style: TextStyle(color: Colors.green.shade600, fontSize: 16))),
              Flexible(child: Text('${(_paidAmount * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: const TextStyle(color: Colors.green, fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Divider(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text('المتبقي للتحصيل', style: TextStyle(color: Colors.red.shade600, fontSize: 16, fontWeight: FontWeight.bold))),
              Flexible(child: Text('${(remaining * displayMultiplier).toStringAsFixed(2)} $displayCurrency', style: const TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList() {
    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text('لا توجد بنود في هذه الفاتورة.', style: TextStyle(color: Colors.grey)),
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
            subtitle: Text('الكمية: ${item.quantity} | سعر الوحدة: ${(item.unitPrice * displayMultiplier).toStringAsFixed(2)}'),
            trailing: Text('${(item.total * displayMultiplier).toStringAsFixed(2)}\n$displayCurrency', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          ),
        );
      }),
    );
  }

  Widget _buildDocumentMode(InvoiceModel invoice) {
    return PdfPreview(
      build: (format) async {
        final file = await _generatePdfWithCurrentCurrency(invoice, true);
        return await file.readAsBytes();
      },
      allowPrinting: true,
      allowSharing: true,
      canChangeOrientation: false,
      canChangePageFormat: false,
      canDebug: false,
      pdfFileName: 'invoice_${invoice.id}.pdf',
    );
  }

  Widget _buildBottomActions(InvoiceModel invoice) {
    if (invoice.status == 'paid') return const SizedBox.shrink();

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showAddPaymentModal(invoice),
                icon: const Icon(Icons.payment),
                label: const Text('تسجيل دفعة (تحصيل)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPaymentModal(InvoiceModel invoice) {
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    final refController = TextEditingController();
    double remaining = invoice.totalAmount - _paidAmount;
    if (remaining < 0) remaining = 0;
    
    amountController.text = remaining.toStringAsFixed(2);
    final paymentCurrency = Provider.of<SettingsProvider>(context, listen: false)
        .getSetting('currency', 'SAR');
    String selectedMethod = 'cash';
    bool isSavingPayment = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تسجيل دفعة جديدة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'المبلغ (المتبقي: ${remaining.toStringAsFixed(2)})',
                      suffixText: paymentCurrency,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedMethod,
                    decoration: InputDecoration(
                      labelText: 'طريقة الدفع',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'cash', child: Text('نقدي (كاش)')),
                      DropdownMenuItem(value: 'transfer', child: Text('حوالة بنكية')),
                      DropdownMenuItem(value: 'deposit', child: Text('إيداع')),
                      DropdownMenuItem(value: 'check', child: Text('شيك')),
                    ],
                    onChanged: (val) {
                      setState(() {
                        if (val != null) selectedMethod = val;
                      });
                    },
                  ),
                  if (selectedMethod != 'cash') ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: refController,
                      decoration: InputDecoration(
                        labelText: 'رقم المرجع / الحوالة (اختياري)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    decoration: InputDecoration(
                      labelText: 'البيان (ملاحظات)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSavingPayment ? null : () async {
                        final amount = double.tryParse(amountController.text);
                        if (amount == null || !amount.isFinite || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('أدخل مبلغاً صحيحاً أكبر من صفر')),
                          );
                          return;
                        }
                        if (amount - remaining > 0.005) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('المبلغ يتجاوز المتبقي ${remaining.toStringAsFixed(2)} $paymentCurrency')),
                          );
                          return;
                        }
                        setState(() => isSavingPayment = true);
                        try {
                            final invoicesProvider = Provider.of<InvoicesProvider>(context, listen: false);
                            final treasuryProvider = Provider.of<TreasuryProvider>(context, listen: false);
                            await invoicesProvider.addPayment(
                              invoice.id, 
                              amount, 
                              selectedMethod, 
                              refController.text.trim().isEmpty ? null : refController.text.trim(), 
                              notesController.text.trim()
                            );
                            
                            // Invoice and cash-ledger rows are committed together in the provider.
                            await treasuryProvider.fetchTransactions();
                            if (!context.mounted) {
                              if (mounted) _loadData();
                              return;
                            }
                            setState(() => isSavingPayment = false);
                            Navigator.of(context).pop();
                            _loadData(); // Refresh local payments and items
                        } catch (e) {
                          if (context.mounted) {
                            setState(() => isSavingPayment = false);
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('تعذر حفظ الدفعة: $e')),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(isSavingPayment ? 'جارٍ الحفظ…' : 'حفظ الدفعة وتحديث الخزينة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      amountController.dispose();
      notesController.dispose();
      refController.dispose();
    });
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
                        final file = await _generatePdfWithCurrentCurrency(widget.invoice, includeSignature);
                        await PdfHelper.shareFile(file, 'مرفق لكم فاتورة رقم ${widget.invoice.id}');
                      } catch (e) {
                        debugPrint('Error generating PDF: $e');
                        if (!mounted) return;
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('حدث خطأ أثناء إنشاء الملف')));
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
                        final file = await _generatePdfWithCurrentCurrency(widget.invoice, includeSignature);
                        await PdfHelper.shareFile(file, 'مرفق لكم فاتورة رقم ${widget.invoice.id}');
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
