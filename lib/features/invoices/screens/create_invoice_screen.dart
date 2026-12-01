import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/invoices_provider.dart';
import '../models/invoice_model.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../projects/models/project_model.dart';
import '../../inventory/providers/catalog_provider.dart';

class CreateInvoiceScreen extends StatefulWidget {
  final String? initialProjectId;
  const CreateInvoiceScreen({super.key, this.initialProjectId});

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  int _currentStep = 0;
  String get currency => Provider.of<SettingsProvider>(context, listen: false).getSetting('currency', 'USD');
  ProjectModel? _selectedProject;
  final List<InvoiceItemModel> _items = [];
  
  final _discountController = TextEditingController(text: '0');
  final _taxController = TextEditingController(text: '15'); // 15% VAT for example

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ProjectsProvider>(context, listen: false);
      provider.fetchProjects().then((_) {
        if (!mounted || widget.initialProjectId == null) return;
        final matches = provider.projects.where((p) => p.id == widget.initialProjectId);
        if (matches.isNotEmpty) setState(() => _selectedProject = matches.first);
      });
    });
    
    _discountController.addListener(() => setState(() {}));
    _taxController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _discountController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  double get _subtotal {
    return _items.fold(0.0, (sum, item) => sum + item.total);
  }

  double get _discount {
    return double.tryParse(_discountController.text) ?? 0.0;
  }

  double get _taxPercent {
    return double.tryParse(_taxController.text) ?? 0.0;
  }

  double get _taxAmount {
    double afterDiscount = _subtotal - _discount;
    if (afterDiscount < 0) afterDiscount = 0;
    return afterDiscount * (_taxPercent / 100.0);
  }

  double get _grandTotal {
    double afterDiscount = _subtotal - _discount;
    if (afterDiscount < 0) afterDiscount = 0;
    return afterDiscount + _taxAmount;
  }

  void _saveInvoice() async {
    if (_selectedProject == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار مشروع')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إضافة بند واحد على الأقل')));
      return;
    }

    final dueDate = DateTime.now().add(const Duration(days: 7)).toIso8601String(); // Default 7 days

    await Provider.of<InvoicesProvider>(context, listen: false).addInvoice(
      _selectedProject!.id,
      _grandTotal,
      dueDate,
      _items,
    );

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إنشاء الفاتورة بنجاح')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء فاتورة', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stepper(
        type: StepperType.horizontal,
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep == 0 && _selectedProject == null) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار مشروع')));
            return;
          }
          if (_currentStep == 1 && _items.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إضافة بند واحد على الأقل')));
            return;
          }

          if (_currentStep < 2) {
            setState(() => _currentStep += 1);
          } else {
            _saveInvoice();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          }
        },
        controlsBuilder: (context, details) {
          final isLastStep = _currentStep == 2;
          return Padding(
            padding: const EdgeInsets.only(top: 24.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isLastStep ? 'حفظ وإصدار' : 'التالي', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                if (_currentStep > 0) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: details.onStepCancel,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('السابق', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('المشروع'),
            content: _buildProjectSelectionStep(),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
          ),
          Step(
            title: const Text('البنود'),
            content: _buildItemsStep(),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
          ),
          Step(
            title: const Text('الملخص'),
            content: _buildSummaryStep(),
            isActive: _currentStep >= 2,
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildProjectSelectionStep() {
    return Consumer<ProjectsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.projects.isEmpty) {
          return const Center(child: Text('لا توجد مشاريع. أضف مشروعاً أولاً.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اختر المشروع المراد إصدار الفاتورة له:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...provider.projects.map((project) {
              final isSelected = _selectedProject?.id == project.id;
              return InkWell(
                onTap: () {
                  setState(() => _selectedProject = project);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300, width: isSelected ? 2 : 1),
                    borderRadius: BorderRadius.circular(8),
                    color: isSelected ? Colors.blue.shade50 : Colors.white,
                  ),
                  child: ListTile(
                    title: Text(project.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                    subtitle: Text('العميل: ${project.clientId}'),
                    trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.blue) : null,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildItemsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('بنود الفاتورة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            TextButton.icon(
              onPressed: _showAddItemModal,
              icon: const Icon(Icons.add),
              label: const Text('إضافة بند'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: Text('لم يتم إضافة بنود بعد.', style: TextStyle(color: Colors.grey))),
          ),
        ..._items.asMap().entries.map((entry) {
          int index = entry.key;
          InvoiceItemModel item = entry.value;
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(item.itemName, style: const TextStyle(fontWeight: FontWeight.bold))),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () {
                          setState(() {
                            _items.removeAt(index);
                          });
                        },
                      ),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildItemDetail('الكمية', item.quantity.toString()),
                      _buildItemDetail('سعر الوحدة', item.unitPrice.toStringAsFixed(2)),
                      _buildItemDetail('الإجمالي', item.total.toStringAsFixed(2), isTotal: true),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
        if (_items.isNotEmpty) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('إجمالي البنود:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('${_subtotal.toStringAsFixed(2)} $currency', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
              ],
            ),
          ),
        ]
      ],
    );
  }

  void _showAddItemModal() {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16, right: 16, top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('إضافة بند', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl, 
                decoration: InputDecoration(
                  labelText: 'اسم البند',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                )
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl, 
                      keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                      decoration: InputDecoration(
                        labelText: 'الكمية',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      )
                    )
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl, 
                      keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                      decoration: InputDecoration(
                        labelText: 'سعر الوحدة',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      )
                    )
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.isNotEmpty && priceCtrl.text.isNotEmpty) {
                      final qty = double.tryParse(qtyCtrl.text) ?? 1.0;
                      final price = double.tryParse(priceCtrl.text) ?? 0.0;
                      
                      // Auto-add to catalog
                      final catalogProv = Provider.of<CatalogProvider>(context, listen: false);
                      final String generatedId = await catalogProv.addItem(
                        'عام', // default category
                        nameCtrl.text.trim(),
                        'حبه', // default unit
                        null,  // no description
                        price,
                      );

                      if (!ctx.mounted) return;

                      setState(() {
                        _items.add(InvoiceItemModel(
                          id: '', // temporary
                          invoiceId: '', // temporary
                          catalogItemId: generatedId,
                          customName: nameCtrl.text.trim(),
                          qty: qty,
                          unitPrice: price,
                        ));
                      });
                      Navigator.pop(ctx);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('إضافة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }
    );
  }

  Widget _buildItemDetail(String label, String value, {bool isTotal = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isTotal ? Colors.blue : Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('الخصم والضرائب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _discountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'الخصم',
                  suffixText: currency,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextField(
                controller: _taxController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'الضريبة',
                  suffixText: '%',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('المجموع:'),
                  Text('${_subtotal.toStringAsFixed(2)} $currency', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الخصم:'),
                  Text('${_discount.toStringAsFixed(2)} $currency', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('الضريبة (${_taxController.text}%):'),
                  Text('${_taxAmount.toStringAsFixed(2)} $currency', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                ],
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الإجمالي النهائي:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('${_grandTotal.toStringAsFixed(2)} $currency', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

