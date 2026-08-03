import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/quotations_provider.dart';
import '../models/quotation_model.dart';
import '../../settings/providers/settings_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../projects/models/project_model.dart';
import '../../../core/database/database_helper.dart';
import '../../inventory/providers/catalog_provider.dart';
import '../../clients/providers/clients_provider.dart';

class CreateQuotationScreen extends StatefulWidget {
  final String? initialProjectId;
  final QuotationModel? existingQuotation;
  final List<QuotationItemModel>? existingItems;
  /// لو true يُفتح بنمط نسخ: يعبّئ البيانات لكنه ينشئ عرض جديد (لا يعدّل الأصلي).
  final bool cloneAsNew;

  const CreateQuotationScreen({
    super.key,
    this.initialProjectId,
    this.existingQuotation,
    this.existingItems,
    this.cloneAsNew = false,
  });

  @override
  State<CreateQuotationScreen> createState() => _CreateQuotationScreenState();
}

class _CreateQuotationScreenState extends State<CreateQuotationScreen> {
  int _currentStep = 0;
  String get currency => Provider.of<SettingsProvider>(context, listen: false).getSetting('currency', 'USD');
  ProjectModel? _selectedProject;
  final List<QuotationItemModel> _items = [];
  
  final _discountController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  bool get _isEditMode => widget.existingQuotation != null && !widget.cloneAsNew;

  @override
  void initState() {
    super.initState();
    
    if (_isEditMode) {
      _discountController.text = widget.existingQuotation!.discount.toString();
      _notesController.text = widget.existingQuotation!.notes ?? '';
      if (widget.existingItems != null) {
        _items.addAll(widget.existingItems!);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<ProjectsProvider>(context, listen: false);
      provider.fetchProjects().then((_) {
        final targetProjectId = widget.existingQuotation?.projectId ?? widget.initialProjectId;
        if (targetProjectId != null) {
          try {
            final proj = provider.projects.firstWhere((p) => p.id == targetProjectId);
            setState(() {
              _selectedProject = proj;
              _currentStep = 1; // Skip project selection step
            });
          } catch (e) {
            // Project not found, ignore
          }
        }
      });
    });
    
    _discountController.addListener(() {
      setState(() {}); // Rebuild to update totals when discount changes
    });
  }

  @override
  void dispose() {
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _subtotal {
    return _items.fold(0.0, (sum, item) => sum + item.total);
  }

  double get _discount {
    return double.tryParse(_discountController.text) ?? 0.0;
  }

  double get _grandTotal {
    double total = _subtotal - _discount;
    return total < 0 ? 0 : total;
  }

  void _saveQuotation() async {
    if (_selectedProject == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء اختيار مشروع')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الرجاء إضافة بند واحد على الأقل')));
      return;
    }

    if (_isEditMode) {
      await Provider.of<QuotationsProvider>(context, listen: false).updateQuotation(
        widget.existingQuotation!.id,
        _selectedProject!.id,
        _grandTotal,
        _discount,
        'draft', // Force status back to draft when edited
        _notesController.text.trim(),
        _items,
      );
    } else {
      await Provider.of<QuotationsProvider>(context, listen: false).addQuotation(
        _selectedProject!.id,
        _grandTotal,
        _discount,
        'draft',
        _notesController.text.trim(),
        _items,
      );
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_isEditMode ? 'تم تعديل عرض السعر بنجاح' : 'تم حفظ عرض السعر بنجاح')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
        title: Text(
          widget.cloneAsNew ? 'نسخ عرض سعر' : (_isEditMode ? 'تعديل عرض سعر' : 'إنشاء عرض سعر'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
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
            _saveQuotation();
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
    return Consumer2<ProjectsProvider, ClientsProvider>(
      builder: (context, projectProvider, clientProvider, child) {
        if (projectProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (projectProvider.projects.isEmpty) {
          return const Center(child: Text('لا توجد مشاريع. أضف مشروعاً أولاً.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('اختر المشروع المراد إصدار العرض له:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...projectProvider.projects.map((project) {
              final isSelected = _selectedProject?.id == project.id;
              
              // Get client name
              String clientName = project.clientId;
              try {
                final client = clientProvider.clients.firstWhere((c) => c.id == project.clientId);
                clientName = client.name;
              } catch (_) {}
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
                    subtitle: Text('العميل: $clientName'),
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
            const Text('بنود العرض', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
          QuotationItemModel item = entry.value;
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
                        icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 20),
                        tooltip: 'تعديل البند',
                        onPressed: () {
                          _showAddItemModal(editingItem: item, editingIndex: index);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        tooltip: 'حذف البند',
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
                      Expanded(child: _buildItemDetail('الكمية', item.quantity.toString())),
                      Expanded(child: _buildItemDetail('التكلفة', item.unitCost.toStringAsFixed(2))),
                      Expanded(child: _buildItemDetail('هامش %', item.markupPercent.toStringAsFixed(2))),
                      Expanded(child: _buildItemDetail('سعر الوحدة', item.unitPrice.toStringAsFixed(2))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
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

  void _showAddItemModal({QuotationItemModel? editingItem, int? editingIndex}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          bottom: true,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: _AddItemModal(
              editingItem: editingItem,
              editingIndex: editingIndex,
              onAdd: (item) {
                setState(() {
                  _items.add(item);
                });
              },
              onEdit: (index, item) {
                setState(() {
                  _items[index] = item;
                });
              },
            ),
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
        const Text('الخصم والملاحظات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        TextField(
          controller: _discountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'قيمة الخصم العام',
            suffixText: currency,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'شروط وملاحظات العرض',
            alignLabelWithHint: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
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

class _AddItemModal extends StatefulWidget {
  final Function(QuotationItemModel) onAdd;
  // دعم وضع التعديل: إن مُرّر editingItem تُعبأ الحقول ببياناته ويصبح الزر "تعديل"
  final QuotationItemModel? editingItem;
  final int? editingIndex;
  final Function(int index, QuotationItemModel item)? onEdit;

  const _AddItemModal({
    required this.onAdd,
    this.editingItem,
    this.editingIndex,
    this.onEdit,
  });

  @override
  State<_AddItemModal> createState() => _AddItemModalState();
}

class _AddItemModalState extends State<_AddItemModal> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _costCtrl = TextEditingController();
  final _marginCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  List<Map<String, dynamic>> _catalogItems = [];
  Map<String, dynamic>? _selectedCatalogItem;
  bool _isLoadingCatalog = true;
  TextEditingController? _searchCtrl;

  // هل نحن في وضع التعديل؟ (يُحسب مرة في initState)
  late final bool _isEditing;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.editingItem != null;

    // إن كنا نعدّل بنداً موجوداً نعبّئ الحقول ببياناته مسبقاً.
    if (_isEditing) {
      final item = widget.editingItem!;
      _nameCtrl.text = item.customName ?? '';
      _qtyCtrl.text = item.quantity.toString();
      _costCtrl.text = item.unitCost.toStringAsFixed(2);
      _marginCtrl.text = item.markupPercent.toStringAsFixed(2);
      _priceCtrl.text = item.unitPrice.toStringAsFixed(2);
      // الحفاظ على رابط الكتالوج إن وُجد حتى لا يُعاد إنشاؤه كعنصر جديد.
      if (item.catalogItemId != null && item.catalogItemId!.isNotEmpty) {
        _selectedCatalogItem = {'id': item.catalogItemId, 'name': item.customName ?? ''};
      }
    }

    _fetchCatalogItems();

    _costCtrl.addListener(_onCostOrMarginChanged);
    _marginCtrl.addListener(_onCostOrMarginChanged);
    _priceCtrl.addListener(_onPriceChanged);
  }

  Future<void> _fetchCatalogItems() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final items = await db.query('catalog_items');
      setState(() {
        _catalogItems = items;
        _isLoadingCatalog = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingCatalog = false;
      });
    }
  }

  bool _isUpdatingFromListener = false;

  void _onCostOrMarginChanged() {
    if (_isUpdatingFromListener) return;
    
    final cost = double.tryParse(_costCtrl.text) ?? 0.0;
    final margin = double.tryParse(_marginCtrl.text) ?? 0.0;
    
    if (cost > 0) {
      final price = cost + (cost * margin / 100);
      _isUpdatingFromListener = true;
      _priceCtrl.text = price.toStringAsFixed(2);
      _isUpdatingFromListener = false;
    }
  }

  void _onPriceChanged() {
    if (_isUpdatingFromListener) return;
    
    final cost = double.tryParse(_costCtrl.text) ?? 0.0;
    final price = double.tryParse(_priceCtrl.text) ?? 0.0;
    
    if (cost > 0 && price > 0) {
      final margin = ((price - cost) / cost) * 100;
      _isUpdatingFromListener = true;
      _marginCtrl.text = margin.toStringAsFixed(2);
      _isUpdatingFromListener = false;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    _marginCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEditing ? 'تعديل البند' : 'إضافة بند',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          if (_isLoadingCatalog)
            const Center(child: CircularProgressIndicator())
          else
            Autocomplete<Map<String, dynamic>>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return const Iterable<Map<String, dynamic>>.empty();
                }
                return _catalogItems.where((item) {
                  return item['name'].toString().toLowerCase().contains(textEditingValue.text.toLowerCase());
                });
              },
              displayStringForOption: (option) => option['name'] as String,
              onSelected: (option) {
                setState(() {
                  _selectedCatalogItem = option;
                  _nameCtrl.text = option['name'];
                  _costCtrl.text = (option['current_price'] ?? 0).toString();
                  // Re-trigger calculation
                  _onCostOrMarginChanged();
                });
              },
              fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                if (_searchCtrl != controller) {
                   _searchCtrl = controller;
                   _searchCtrl!.addListener(() {
                     _nameCtrl.text = _searchCtrl!.text;
                     // Reset selected item if user modifies the text manually after selecting
                     if (_selectedCatalogItem != null && _selectedCatalogItem!['name'] != _searchCtrl!.text) {
                       _selectedCatalogItem = null;
                     }
                   });
                }
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onEditingComplete: onEditingComplete,
                  decoration: InputDecoration(
                    labelText: 'اسم البند (بحث في الكتالوج أو اسم مخصص)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    suffixIcon: const Icon(Icons.search),
                  ),
                );
              },
            ),
          
          const SizedBox(height: 16),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qtyCtrl, 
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
                  controller: _costCtrl, 
                  keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                  decoration: InputDecoration(
                    labelText: 'التكلفة',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  )
                )
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _marginCtrl, 
                  keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                  decoration: InputDecoration(
                    labelText: 'هامش الربح %',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  )
                )
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _priceCtrl, 
                  keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                  decoration: InputDecoration(
                    labelText: 'سعر البيع',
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
                if (_nameCtrl.text.isNotEmpty && _priceCtrl.text.isNotEmpty) {
                  final qty = double.tryParse(_qtyCtrl.text) ?? 1.0;
                  final cost = double.tryParse(_costCtrl.text) ?? 0.0;
                  final margin = double.tryParse(_marginCtrl.text) ?? 0.0;
                  final price = double.tryParse(_priceCtrl.text) ?? 0.0;

                  String? catalogId = _selectedCatalogItem?['id']?.toString();

                  // في وضع التعديل نحتفظ بمعرّف الكتالوج الأصلي إن لم يُغيّر الاسم.
                  if (_isEditing && catalogId == null && widget.editingItem!.catalogItemId != null && widget.editingItem!.catalogItemId!.isNotEmpty) {
                    catalogId = widget.editingItem!.catalogItemId;
                  }

                  if (catalogId == null) {
                    // Auto-add to catalog
                    final catalogProv = Provider.of<CatalogProvider>(context, listen: false);
                    catalogId = await catalogProv.addItem(
                      'عام', // default category
                      _nameCtrl.text.trim(),
                      'حبه', // default unit
                      null,  // no description
                      cost,
                    );
                  }

                  if (!context.mounted) return;

                  final builtItem = QuotationItemModel(
                    id: _isEditing ? widget.editingItem!.id : '',
                    quoteId: _isEditing ? widget.editingItem!.quoteId : '',
                    catalogItemId: catalogId,
                    customName: _nameCtrl.text.trim(),
                    qty: qty,
                    unitCost: cost,
                    markupPercent: margin,
                    unitPrice: price,
                  );

                  if (_isEditing && widget.onEdit != null) {
                    widget.onEdit!(widget.editingIndex!, builtItem);
                  } else {
                    widget.onAdd(builtItem);
                  }

                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('الرجاء إدخال اسم البند وسعر البيع')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _isEditing ? 'حفظ التعديل' : 'إضافة',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
