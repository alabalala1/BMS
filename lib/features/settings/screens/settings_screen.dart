import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/settings_provider.dart';
// Removed unused import
import '../../../core/theme/theme_provider.dart';
import '../../auth/providers/auth_provider.dart';
import 'signature_screen.dart';
import '../../../core/utils/sales_document.dart';
import '../../../core/widgets/document_preview_screen.dart';
import '../../../core/database/database_helper.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import '../../../services/http_server/http_server_provider.dart';
import '../../../services/google_drive/backup_provider.dart';
import '../../../services/google_drive/google_drive_service.dart';
import '../../clients/providers/clients_provider.dart';
import '../../projects/providers/projects_provider.dart';
import '../../invoices/providers/invoices_provider.dart';
import '../../quotations/providers/quotations_provider.dart';
import '../../treasury/providers/treasury_provider.dart';
import '../../inventory/providers/catalog_provider.dart';
import '../../memos/providers/memos_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _brandColorCtrl = TextEditingController(text: '0D9488');
  String _documentTemplate = 'modern';
  String? _logoPath;
  String? _signaturePath;
  int _appVersionTapCount = 0;

  final _formKeyGeneral = GlobalKey<FormState>();
  final _formKeyQuotes = GlobalKey<FormState>();
  final _formKeyInvoices = GlobalKey<FormState>();
  final _formKeyPrint = GlobalKey<FormState>();

  // General Settings Controllers
  final _companyNameCtrl = TextEditingController();
  final _companyPhoneCtrl = TextEditingController();
  final _taxNumberCtrl = TextEditingController();
  final _currencyCtrl = TextEditingController();
  final _secondaryCurrencyCtrl = TextEditingController();
  final _exchangeRateCtrl = TextEditingController();

  // Quotes Settings Controllers
  final _quotePrefixCtrl = TextEditingController();
  final _quoteClientPrefixCtrl = TextEditingController();
  final _quoteFooterCtrl = TextEditingController();

  // Invoices Settings Controllers
  final _invoicePrefixCtrl = TextEditingController();
  final _invoiceClientPrefixCtrl = TextEditingController();
  final _invoiceFooterCtrl = TextEditingController();
  final _invoiceNotesCtrl = TextEditingController();

  // Print Settings Controllers
  final _logoSizeCtrl = TextEditingController();
  final _headerRightCtrl = TextEditingController();
  final _headerLeftCtrl = TextEditingController();
  final _maxItemsPerPageCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSettings();
    });
  }

  void _loadSettings() {
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    
    _brandColorCtrl.text = SettingsProvider.normalizeBrandHex(provider.getSetting('brand_color', '0D9488'));
    _documentTemplate = SalesDocument.resolveTemplate(provider.settings);
    // General
    _companyNameCtrl.text = provider.getSetting('company_name', '');
    _companyPhoneCtrl.text = provider.getSetting('company_phone', '');
    _taxNumberCtrl.text = provider.getSetting('tax_number', '');
    _currencyCtrl.text = provider.getSetting('currency', 'SAR');
    _secondaryCurrencyCtrl.text = provider.getSetting('secondary_currency', 'USD');
    _exchangeRateCtrl.text = provider.getSetting('exchange_rate', '3.75');

    // Quotes
    _quotePrefixCtrl.text = provider.getSetting('quote_prefix', 'QUO-');
    _quoteClientPrefixCtrl.text = provider.getSetting('quote_client_prefix', 'مقدم إلى السادة:');
    _quoteFooterCtrl.text = provider.getSetting('quote_footer_text', 'جميع الأسعار المذكورة أعلاه قابلة للتغيير. نشكر لكم ثقتكم.');

    // Invoices
    _invoicePrefixCtrl.text = provider.getSetting('invoice_prefix', 'INV-');
    _invoiceClientPrefixCtrl.text = provider.getSetting('invoice_client_prefix', 'مطلوب من السادة:');
    _invoiceFooterCtrl.text = provider.getSetting('invoice_footer_text', 'هذه فاتورة نهائية معتمدة. نشكر لكم تعاملكم معنا.');
    _invoiceNotesCtrl.text = provider.getSetting('invoice_additional_notes', 'الفاتورة صالحة الدفع. نشكر لكم تعاملكم معنا.');

    // Print
    _logoSizeCtrl.text = provider.getSetting('logo_size', '180');
    _headerRightCtrl.text = provider.getSetting('header_right', 'مستشارك التقني\nعدن المنصورة عمارة شقوق\nهاتف : 781492753');
    _headerLeftCtrl.text = provider.getSetting('header_left', 'Technical advisor\nAden Mansura -Shigog Building\nPhone :781492753');
    _maxItemsPerPageCtrl.text = provider.getSetting('max_items_per_page', '14');
    final savedPath = provider.getSetting('logo_path', '');
    if (savedPath.isNotEmpty) {
      _logoPath = savedPath;
    }
    
    final signaturePath = provider.getSetting('signature_path', '');
    if (signaturePath.isNotEmpty) {
      _signaturePath = signaturePath;
    }
    
    if (mounted) {
      setState(() {});
    }
  }

  void _saveSettings() async {
    final hex = _brandColorCtrl.text.trim().replaceFirst('#', '').toUpperCase();
    if (!RegExp(r'^[0-9A-F]{6}
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    
    Map<String, String> newSettings = {
      'brand_color': hex,
      'document_template': _documentTemplate,
      'company_name': _companyNameCtrl.text.trim(),
      'company_phone': _companyPhoneCtrl.text.trim(),
      'tax_number': _taxNumberCtrl.text.trim(),
      'currency': _currencyCtrl.text.trim(),
      'secondary_currency': _secondaryCurrencyCtrl.text.trim(),
      'exchange_rate': _exchangeRateCtrl.text.trim(),
      
      'quote_prefix': _quotePrefixCtrl.text.trim(),
      'quote_client_prefix': _quoteClientPrefixCtrl.text.trim(),
      'quote_footer_text': _quoteFooterCtrl.text.trim(),

      'invoice_prefix': _invoicePrefixCtrl.text.trim(),
      'invoice_client_prefix': _invoiceClientPrefixCtrl.text.trim(),
      'invoice_footer_text': _invoiceFooterCtrl.text.trim(),
      'invoice_additional_notes': _invoiceNotesCtrl.text.trim(),

      'logo_size': _logoSizeCtrl.text.trim(),
      'header_right': _headerRightCtrl.text.trim(),
      'header_left': _headerLeftCtrl.text.trim(),
      'max_items_per_page': _maxItemsPerPageCtrl.text.trim(),
      if (_logoPath != null) 'logo_path': _logoPath!,
    };

    try {
      await provider.updateMultipleSettings(newSettings);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الإعدادات. أعد المحاولة.')));
      return;
    }
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الإعدادات بنجاح', style: TextStyle(fontWeight: FontWeight.bold))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? null : Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('الإعدادات', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.business), text: 'الإعدادات العامة'),
            Tab(icon: Icon(Icons.request_quote), text: 'عروض الأسعار'),
            Tab(icon: Icon(Icons.receipt), text: 'الفواتير'),
            Tab(icon: Icon(Icons.print), text: 'إعدادات الطباعة'),
            Tab(icon: Icon(Icons.security), text: 'حماية البيانات'),
            Tab(icon: Icon(Icons.wifi), text: 'الشبكة والمشاركة'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'حفظ التغييرات',
            onPressed: _saveSettings,
          )
        ],
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SafeArea(
            bottom: true,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGeneralTab(),
                _buildQuotesTab(),
                _buildInvoicesTab(),
                _buildPrintTab(),
                _buildDataProtectionTab(),
                _buildNetworkTab(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGeneralTab() {
    return Form(
      key: _formKeyGeneral,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('هوية الشركة الأساسية'),
          _buildTextField('اسم المنشأة', _companyNameCtrl),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTextField('رقم الجوال', _companyPhoneCtrl, keyboardType: TextInputType.phone)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('الرقم الضريبي', _taxNumberCtrl, keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('العملات'),
          Row(
            children: [
              Expanded(child: _buildTextField('العملة الأساسية', _currencyCtrl)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('العملة الثانوية', _secondaryCurrencyCtrl)),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField('سعر التحويل (من الأساسية للثانوية)', _exchangeRateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ الإعدادات العامة'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('المظهر والثيمات'),
          Consumer<ThemeProvider>(
            builder: (context, themeProv, child) {
              return Column(
                children: [
                  _buildBrandSettings(),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<DesignStyle>(
                    initialValue: themeProv.currentStyle,
                    decoration: InputDecoration(
                      labelText: 'نمط التصميم (Design Style)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: DesignStyle.material, child: Text('Material Design (الافتراضي)')),
                      DropdownMenuItem(value: DesignStyle.cupertino, child: Text('Cupertino (نمط iOS)')),
                      DropdownMenuItem(value: DesignStyle.neumorphism, child: Text('Neumorphism (بارز)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        themeProv.setDesignStyle(val);
                      }
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('الأمان'),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('تغيير رمز المرور', style: TextStyle(fontWeight: FontWeight.bold)),
                    content: const Text('هل أنت متأكد من رغبتك في إعداد رمز مرور جديد؟ سيطلب منك إدخال الرمز الجديد فوراً.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          await auth.clearPin();
                          if (mounted) {
                            Navigator.popUntil(context, (route) => route.isFirst);
                          }
                        },
                        child: const Text('موافق'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.lock_reset, color: Colors.blue),
              label: const Text('تغيير رمز المرور', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.blue),
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('معلومات التطبيق'),
          Center(
            child: GestureDetector(
              onTap: () async {
                _appVersionTapCount++;
                if (_appVersionTapCount >= 7) {
                  _appVersionTapCount = 0;
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('مسح جميع البيانات!', style: TextStyle(color: Colors.red)),
                      content: const Text('أنت على وشك مسح جميع قواعد البيانات. هل أنت متأكد؟ لا يمكن التراجع عن هذه العملية!'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('تأكيد المسح'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await DatabaseHelper.instance.clearAllData();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم مسح قاعدة البيانات بنجاح. الرجاء إعادة تشغيل التطبيق.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  }
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('الإصدار 1.0.0 (V3)', style: TextStyle(color: Colors.grey)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildQuotesTab() {
    return Form(
      key: _formKeyQuotes,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('تخصيص نصوص عروض الأسعار'),
          _buildTextField('البادئة الترقيمية (Prefix)', _quotePrefixCtrl, hintText: 'مثال: QUO-'),
          const SizedBox(height: 16),
          _buildTextField('النص المكتوب قبل اسم العميل', _quoteClientPrefixCtrl),
          const SizedBox(height: 16),
          _buildTextField('رسالة التذييل', _quoteFooterCtrl, maxLines: 4),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات عروض الأسعار'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoicesTab() {
    return Form(
      key: _formKeyInvoices,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('تخصيص نصوص الفواتير'),
          _buildTextField('البادئة الترقيمية (Prefix)', _invoicePrefixCtrl, hintText: 'مثال: INV-'),
          const SizedBox(height: 16),
          _buildTextField('النص المكتوب قبل اسم العميل', _invoiceClientPrefixCtrl),
          const SizedBox(height: 16),
          _buildTextField('ملاحظات او شروط اضافية', _invoiceNotesCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('رسالة التذييل', _invoiceFooterCtrl, maxLines: 4),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات الفواتير'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandSettings() {
    final valid = RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(_brandColorCtrl.text.trim());
    final color = Color(0xFF000000 | int.parse(SettingsProvider.normalizeBrandHex(_brandColorCtrl.text), radix: 16));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('لون الهوية الموحد', style: TextStyle(fontWeight: FontWeight.bold)),
      const Text('يطبق على التطبيق وعروض الأسعار والفواتير بعد الحفظ. ألوان التنبيهات والحالات تحتفظ بدلالتها.'),
      const SizedBox(height: 12),
      TextField(key: const ValueKey('brand-color-input'), controller: _brandColorCtrl,
        textDirection: TextDirection.ltr, maxLength: 7,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: 'لون HEX', hintText: '0D9488',
          errorText: valid ? null : 'أدخل 6 خانات للون',
          suffixIcon: Padding(padding: const EdgeInsets.all(10), child: CircleAvatar(backgroundColor: color, radius: 10)))),
      Wrap(spacing: 10, runSpacing: 8, children: [
        for (final hex in ['0D9488', '3498DB', '2563EB', '7C3AED', 'D97706', 'BE185D', '334155'])
          Semantics(label: 'اختيار لون ' + hex, button: true,
            child: InkWell(key: ValueKey('brand-' + hex), borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _brandColorCtrl.text = hex),
              child: Container(width: 42, height: 42,
                decoration: BoxDecoration(color: Color(0xFF000000 | int.parse(hex, radix: 16)), shape: BoxShape.circle,
                  border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: _brandColorCtrl.text.toUpperCase() == hex ? 3 : 0)))),
      ]),
    ]);
  }

  Widget _buildDocumentTemplates() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('نموذج عروض الأسعار والفواتير', style: TextStyle(fontWeight: FontWeight.bold)),
    const Text('اختيار واحد للمستندين. يتغير العنوان والبيانات بحسب نوع المستند، مع QR والتوقيع الإلكتروني المحفوظ.'),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      key: ValueKey('document-template-' + _documentTemplate),
      initialValue: _documentTemplate, isExpanded: true,
      items: SalesDocument.templates.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
      onChanged: (value) { if (value != null) setState(() => _documentTemplate = value); }),
    const SizedBox(height: 12),
    Text(_documentTemplate == 'classic' ? 'شعار في المنتصف، ترويسة عربية وإنجليزية على الجانبين وجدول مرقم.' : 'ترويسة حديثة باسم المنشأة، جدول واضح وملخص مالي.'),
    const SizedBox(height: 12),
    Wrap(spacing: 12, runSpacing: 8, children: [
      OutlinedButton.icon(onPressed: () => _previewTemplate(true), icon: const Icon(Icons.request_quote_outlined), label: const Text('معاينة عرض سعر')),
      OutlinedButton.icon(onPressed: () => _previewTemplate(false), icon: const Icon(Icons.receipt_long_outlined), label: const Text('معاينة فاتورة')),
    ]),
    const Text('المعاينة تستخدم بيانات توضيحية ولا تنشئ معاملات. النموذج الثالث يضاف بعد اعتماد صورته.'),
  ]);

  void _previewTemplate(bool quote) {
    final settings = <String, String>{
      ...context.read<SettingsProvider>().settings,
      'brand_color': SettingsProvider.normalizeBrandHex(_brandColorCtrl.text),
      'document_template': _documentTemplate,
      'company_name': _companyNameCtrl.text,
      'header_right': _headerRightCtrl.text, 'header_left': _headerLeftCtrl.text,
      'quote_client_prefix': _quoteClientPrefixCtrl.text, 'invoice_client_prefix': _invoiceClientPrefixCtrl.text,
      'quote_footer_text': _quoteFooterCtrl.text, 'invoice_footer_text': _invoiceFooterCtrl.text,
      'logo_size': _logoSizeCtrl.text,
      if (_logoPath != null) 'logo_path': _logoPath!,
      if (_signaturePath != null) 'signature_path': _signaturePath!,
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => DocumentPreviewScreen(
      filename: 'BMS-template-preview.pdf',
      generate: () => SalesDocument.generate(
        ref: quote ? 'QUO-PREVIEW' : 'INV-PREVIEW', title: quote ? 'عرض سعر' : 'فاتورة مبيعات',
        client: 'عميل تجريبي — معاينة', date: DateTime.now().toIso8601String().split('T').first,
        currency: _currencyCtrl.text.trim().isEmpty ? 'SAR' : _currencyCtrl.text.trim(),
        rows: [['خدمة تركيب وتجهيز', '2 قطعة', '100.00', '200.00'], ['خدمة صيانة', '1 خدمة', '104.00', '104.00']],
        total: 300, discount: 4, paid: quote ? null : 100, settings: settings))));
  }

  Widget _buildPrintTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Form(
      key: _formKeyPrint,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('إعدادات الطباعة والمستندات'),
          _buildDocumentTemplates(),
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: _pickLogo,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.white,
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
                  ]
                ),
                child: _logoPath != null && _logoPath!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(File(_logoPath!), fit: BoxFit.contain),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 40, color: Colors.blue.shade300),
                          const SizedBox(height: 8),
                          Text('اختر شعار', style: TextStyle(color: Colors.blue.shade300, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildTextField('الترويسة اليمنى (عربي)', _headerRightCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('الترويسة اليسرى (إنجليزي)', _headerLeftCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('حجم الشعار في المطبوعات (بكسل)', _logoSizeCtrl, keyboardType: TextInputType.number, hintText: 'مثال: 180'),
          const SizedBox(height: 16),
          _buildTextField(
            'أقصى عدد بنود في الصفحة (عروض/فواتير)',
            _maxItemsPerPageCtrl,
            keyboardType: TextInputType.number,
            hintText: 'مثال: 14 (يُقسّم ما زاد على صفحات تالية)',
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('التوقيع الإلكتروني'),
          Center(
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SignatureScreen()),
                );
                _loadSettings(); // Reload to get new signature path
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                height: 150,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200, width: 2, style: BorderStyle.solid),
                ),
                child: _signaturePath != null && File(_signaturePath!).existsSync()
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.file(File(_signaturePath!), fit: BoxFit.contain, height: 130),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final provider = Provider.of<SettingsProvider>(context, listen: false);
                                await provider.updateSetting('signature_path', '');
                                setState(() {
                                  _signaturePath = null;
                                });
                              },
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.draw, size: 40, color: Colors.blue.shade300),
                          const SizedBox(height: 8),
                          Text('إضافة توقيع جديد', style: TextStyle(color: Colors.blue.shade300, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات الطباعة'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = pickedFile.name;
      final savedImage = await File(pickedFile.path).copy('${appDir.path}/$fileName');
      setState(() {
        _logoPath = savedImage.path;
      });
    }
  }

  Widget _buildDataProtectionTab() {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionHeader('الأمان والدخول'),
            if (!auth.isBiometricSupported)
              const Padding(
                padding: EdgeInsets.only(bottom: 16.0),
                child: Text('عذراً، جهازك لا يدعم أو لم يتم إعداد البصمة فيه.', style: TextStyle(color: Colors.red)),
              ),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: SwitchListTile(
                title: const Text('تسجيل الدخول بالبصمة', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('استخدام بصمة الإصبع أو الوجه لفتح التطبيق بدلاً من إدخال الرمز السري في كل مرة.'),
                value: auth.isBiometricEnabled,
                activeThumbColor: Colors.green,
                onChanged: auth.isBiometricSupported
                    ? (bool value) async {
                        if (value) {
                          // Try to authenticate before enabling
                          bool authenticated = await auth.authenticateWithBiometrics(ignoreEnabledCheck: true);
                          if (authenticated) {
                            await auth.setBiometricEnabled(true);
                          }
                        } else {
                          await auth.setBiometricEnabled(false);
                        }
                      }
                    : null,
              ),
            ),
            const SizedBox(height: 32),
            _buildSectionHeader('النسخ الاحتياطي والاستعادة'),
            const Text(
              'يمكنك حفظ نسخة احتياطية من كافة بياناتك (العملاء، المشاريع، الفواتير وغيرها) لاستعادتها لاحقاً. يرجى الاحتفاظ بملف النسخة الاحتياطية في مكان آمن.',
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _backupDatabase,
                icon: const Icon(Icons.backup),
                label: const Text('إنشاء نسخة احتياطية'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _restoreDatabase,
                icon: const Icon(Icons.restore),
                label: const Text('استعادة من نسخة احتياطية'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Colors.blue),
                  foregroundColor: Colors.blue,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _backupDatabase() async {
    try {
      final dbPath = await DatabaseHelper.instance.getDatabaseBackupPath();

      if (dbPath == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم العثور على قاعدة البيانات'), backgroundColor: Colors.red),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final backupFileName = 'my_bms_backup_${DateTime.now().millisecondsSinceEpoch}.db';
      final tempFile = File('${tempDir.path}/$backupFileName');
      
      await File(dbPath).copy(tempFile.path);

      if (!mounted) return;

      final xFile = XFile(tempFile.path, mimeType: 'application/octet-stream');
      
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: 'نسخة احتياطية لبيانات النظام',
          subject: 'نسخة احتياطية',
        ),
      );

      if (result.status == ShareResultStatus.success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال النسخة الاحتياطية بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _restoreDatabase() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) {
        return; // User canceled
      }

      final sourcePath = result.files.single.path!;

      if (!sourcePath.toLowerCase().endsWith('.db') && !sourcePath.toLowerCase().endsWith('.sqlite')) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الامتداد غير صالح. الرجاء اختيار ملف قاعدة بيانات (.db)'), backgroundColor: Colors.red),
        );
        return;
      }
      
      try {
        final file = File(sourcePath);
        final header = await file.openRead(0, 16).first;
        final magicHeaderStr = String.fromCharCodes(header);
        if (!magicHeaderStr.startsWith('SQLite format 3')) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الملف المحدد ليس قاعدة بيانات صحيحة أو أنه تالف!'), backgroundColor: Colors.red),
          );
          return;
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر قراءة الملف! تأكد من صلاحية الملف.'), backgroundColor: Colors.red),
        );
        return;
      }

      if (!mounted) return;

      bool? confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('استعادة قاعدة البيانات', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('أنت على وشك استبدال كافة البيانات الحالية ببيانات النسخة الاحتياطية المحددة. ستفقد أي بيانات غير منسوخة. هل أنت متأكد؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('استعادة الآن'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      bool success = await DatabaseHelper.instance.importDatabase(sourcePath);

      if (!mounted) return;

      if (success) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('نجاح', style: TextStyle(color: Colors.green)),
            content: const Text('تم استعادة النسخة الاحتياطية بنجاح. يرجى إعادة تشغيل التطبيق لتطبيق التغييرات بشكل صحيح.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  // Restart or clear back stack
                  Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                },
                child: const Text('موافق'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('فشل استعادة النسخة الاحتياطية'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ====================== Google Drive backup UI ==========================

  Widget _buildGoogleDriveCard(BackupProvider backup) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_upload, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    backup.isSignedIn
                        ? 'متصل بحساب: ${backup.userEmail ?? ""}'
                        : 'غير متصل بحساب Google',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!backup.isSignedIn)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: backup.isBusy ? null : () => backup.signIn(),
                  icon: const Icon(Icons.login),
                  label: const Text('تسجيل الدخول بحساب Google'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: backup.isBusy
                      ? null
                      : () async {
                          final ok = await backup.uploadBackup();
                          if (!mounted) return;
                          _showSnack(
                            ok ? 'تم رفع النسخة الاحتياطية بنجاح' : (backup.error ?? 'فشل الرفع'),
                            ok ? Colors.green : Colors.red,
                          );
                        },
                  icon: backup.isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.backup),
                  label: const Text('نسخ احتياطي إلى Google Drive'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: backup.isBusy
                      ? null
                      : () => _showRestoreSheet(backup),
                  icon: const Icon(Icons.cloud_download),
                  label: const Text('استعادة من Google Drive'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    foregroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: backup.isBusy ? null : () => backup.signOut(),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('تسجيل الخروج'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showRestoreSheet(BackupProvider backup) async {
    // Fetch the latest list before showing the sheet.
    await backup.refreshBackups();
    if (!mounted) return;

    if (backup.error != null) {
      _showSnack(backup.error!, Colors.red);
      return;
    }

    if (backup.backups.isEmpty) {
      _showSnack('لا توجد نسخ احتياطية في Google Drive', Colors.orange);
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => Consumer<BackupProvider>(
        builder: (ctx, prov, _) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'النسخ الاحتياطية المتاحة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const Divider(height: 1),
                if (prov.isBusy)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.6,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: prov.backups.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final f = prov.backups[i];
                        return ListTile(
                          leading: const Icon(Icons.storage, color: Colors.blue),
                          title: Text(f.name, textDirection: TextDirection.ltr),
                          subtitle: Text(
                            _formatBackupDate(f.modifiedTime),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (prov.isBusy)
                                const Padding(
                                  padding: EdgeInsets.only(right: 8),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                ),
                              IconButton(
                                tooltip: 'استعادة',
                                icon: const Icon(Icons.restore, color: Colors.green),
                                onPressed: prov.isBusy
                                    ? null
                                    : () => _confirmRestore(ctx, prov, f),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: prov.isBusy
                                    ? null
                                    : () => _confirmDelete(ctx, prov, f),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatBackupDate(DateTime? dt) {
    if (dt == null) return '';
    final d = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  void _confirmRestore(
    BuildContext sheetCtx,
    BackupProvider prov,
    DriveBackupFile file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة النسخة الاحتياطية',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            'سيتم استبدال جميع البيانات الحالية بالنسخة:\n${file.name}\nهل أنت متأكد؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await prov.downloadAndRestore(file);
    if (!sheetCtx.mounted) return;

    if (ok) {
      Navigator.pop(sheetCtx); // close the sheet
      showDialog(
        context: sheetCtx,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('نجاح', style: TextStyle(color: Colors.green)),
          content: const Text(
              'تم استعادة النسخة الاحتياطية بنجاح. يرجى إعادة تشغيل التطبيق لتطبيق التغييرات.'),
          actions: [
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamedAndRemoveUntil(
                      '/', (route) => false),
              child: const Text('موافق'),
            ),
          ],
        ),
      );
    } else {
      _showSnack(prov.error ?? 'فشل الاستعادة', Colors.red);
    }
  }

  void _confirmDelete(
    BuildContext sheetCtx,
    BackupProvider prov,
    DriveBackupFile file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف النسخة الاحتياطية'),
        content: Text('سيتم حذف ${file.name} نهائياً من Google Drive. متابعة؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await prov.deleteBackup(file);
    if (!sheetCtx.mounted) return;
    _showSnack(
      ok ? 'تم حذف النسخة' : (prov.error ?? 'فشل الحذف'),
      ok ? Colors.green : Colors.red,
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, TextInputType? keyboardType, String? hintText}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade800 : Colors.white,
      ),
    );
  }

  Widget _buildNetworkTab() {
    return Consumer2<HttpServerProvider, BackupProvider>(
      builder: (context, serverProvider, backupProvider, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // --- Google Drive backup section ---
            _buildSectionHeader('النسخ الاحتياطي على Google Drive'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'يمكنك حفظ نسخة احتياطية من بياناتك في حساب Google Drive الخاص بك واستعادتها على أي جهاز. يتم تخزين النسخ في مجلد خاص بالتطبيق لا يمكن الوصول إليه إلا من خلال حسابك.',
                style: TextStyle(color: Colors.grey, height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            _buildGoogleDriveCard(backupProvider),
            const SizedBox(height: 32),

            // --- Local network sharing section ---
            _buildSectionHeader('المشاركة عبر الشبكة المحلية (Web UI)'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'يمكنك تشغيل الخادم المحلي للوصول إلى واجهة النظام وإضافة العملاء والبيانات بسرعة من أي جهاز (كمبيوتر أو هاتف آخر) متصل بنفس الشبكة (Wi-Fi).',
                style: TextStyle(color: Colors.grey, height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('تشغيل الخادم المحلي', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(serverProvider.isServerRunning ? 'الخادم يعمل حالياً' : 'الخادم متوقف'),
                    value: serverProvider.isServerRunning,
                    activeThumbColor: Colors.green,
                    onChanged: (bool value) async {
                      if (value) {
                        final clientsProv = Provider.of<ClientsProvider>(context, listen: false);
                        final projectsProv = Provider.of<ProjectsProvider>(context, listen: false);
                        final invoicesProv = Provider.of<InvoicesProvider>(context, listen: false);
                        final quotationsProv = Provider.of<QuotationsProvider>(context, listen: false);
                        final treasuryProv = Provider.of<TreasuryProvider>(context, listen: false);
                        final catalogProv = Provider.of<CatalogProvider>(context, listen: false);
                        final memosProv = Provider.of<MemosProvider>(context, listen: false);
                        
                        await serverProvider.startServer(
                          clientsProv,
                          projectsProv,
                          invoicesProv,
                          quotationsProv,
                          treasuryProv,
                          catalogProv,
                          memosProv,
                        );
                      } else {
                        await serverProvider.stopServer();
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('إبقاء الشاشة مضاءة (Wakelock)'),
                    subtitle: const Text('يمنع انطفاء شاشة الهاتف أثناء عمل السيرفر'),
                    value: serverProvider.isWakelockEnabled,
                    activeThumbColor: Colors.blue,
                    onChanged: (bool value) {
                      serverProvider.setWakelock(value);
                    },
                  ),
                ],
              ),
            ),
            if (serverProvider.isServerRunning && serverProvider.serverAddress != null) ...[
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: Colors.blue.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.blue.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Icon(Icons.wifi, size: 48, color: Colors.blue),
                      const SizedBox(height: 16),
                      const Text(
                        'افتح هذا الرابط في متصفح الكمبيوتر أو هاتف آخر:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'يتطلب رمز الوصول. الاتصال عبر HTTP غير مشفر؛ استخدم شبكة موثوقة فقط.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.deepOrange),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        'http://${serverProvider.serverAddress}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          letterSpacing: 1.2,
                        ),
                      ),
                      if (serverProvider.accessToken != null) ...[
                        const SizedBox(height: 16),
                        const Text('رمز الوصول (أدخله في صفحة الويب):',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        SelectableText(serverProvider.accessToken!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: 'monospace')),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy),
                          label: const Text('نسخ رمز الوصول'),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: serverProvider.accessToken!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ رمز الوصول')),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('نسخ الرابط'),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: 'http://${serverProvider.serverAddress}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ الرابط!')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _brandColorCtrl.dispose();
    _exchangeRateCtrl.dispose();
    _maxItemsPerPageCtrl.dispose();
    _tabController.dispose();
    _companyNameCtrl.dispose();
    _companyPhoneCtrl.dispose();
    _taxNumberCtrl.dispose();
    _currencyCtrl.dispose();
    _secondaryCurrencyCtrl.dispose();
    _quotePrefixCtrl.dispose();
    _quoteClientPrefixCtrl.dispose();
    _quoteFooterCtrl.dispose();
    _invoicePrefixCtrl.dispose();
    _invoiceClientPrefixCtrl.dispose();
    _invoiceFooterCtrl.dispose();
    _invoiceNotesCtrl.dispose();
    _logoSizeCtrl.dispose();
    _headerRightCtrl.dispose();
    _headerLeftCtrl.dispose();
    super.dispose();
  }
}
).hasMatch(hex)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل لوناً صحيحاً من 6 خانات مثل 0D9488')));
      return;
    }
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    
    Map<String, String> newSettings = {
      'company_name': _companyNameCtrl.text.trim(),
      'company_phone': _companyPhoneCtrl.text.trim(),
      'tax_number': _taxNumberCtrl.text.trim(),
      'currency': _currencyCtrl.text.trim(),
      'secondary_currency': _secondaryCurrencyCtrl.text.trim(),
      'exchange_rate': _exchangeRateCtrl.text.trim(),
      
      'quote_prefix': _quotePrefixCtrl.text.trim(),
      'quote_client_prefix': _quoteClientPrefixCtrl.text.trim(),
      'quote_footer_text': _quoteFooterCtrl.text.trim(),

      'invoice_prefix': _invoicePrefixCtrl.text.trim(),
      'invoice_client_prefix': _invoiceClientPrefixCtrl.text.trim(),
      'invoice_footer_text': _invoiceFooterCtrl.text.trim(),
      'invoice_additional_notes': _invoiceNotesCtrl.text.trim(),

      'logo_size': _logoSizeCtrl.text.trim(),
      'header_right': _headerRightCtrl.text.trim(),
      'header_left': _headerLeftCtrl.text.trim(),
      'max_items_per_page': _maxItemsPerPageCtrl.text.trim(),
      if (_logoPath != null) 'logo_path': _logoPath!,
    };

    await provider.updateMultipleSettings(newSettings);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الإعدادات بنجاح', style: TextStyle(fontWeight: FontWeight.bold))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? null : Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('الإعدادات', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.business), text: 'الإعدادات العامة'),
            Tab(icon: Icon(Icons.request_quote), text: 'عروض الأسعار'),
            Tab(icon: Icon(Icons.receipt), text: 'الفواتير'),
            Tab(icon: Icon(Icons.print), text: 'إعدادات الطباعة'),
            Tab(icon: Icon(Icons.security), text: 'حماية البيانات'),
            Tab(icon: Icon(Icons.wifi), text: 'الشبكة والمشاركة'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'حفظ التغييرات',
            onPressed: _saveSettings,
          )
        ],
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return SafeArea(
            bottom: true,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGeneralTab(),
                _buildQuotesTab(),
                _buildInvoicesTab(),
                _buildPrintTab(),
                _buildDataProtectionTab(),
                _buildNetworkTab(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGeneralTab() {
    return Form(
      key: _formKeyGeneral,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('هوية الشركة الأساسية'),
          _buildTextField('اسم المنشأة', _companyNameCtrl),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTextField('رقم الجوال', _companyPhoneCtrl, keyboardType: TextInputType.phone)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('الرقم الضريبي', _taxNumberCtrl, keyboardType: TextInputType.number)),
            ],
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('العملات'),
          Row(
            children: [
              Expanded(child: _buildTextField('العملة الأساسية', _currencyCtrl)),
              const SizedBox(width: 16),
              Expanded(child: _buildTextField('العملة الثانوية', _secondaryCurrencyCtrl)),
            ],
          ),
          const SizedBox(height: 16),
          _buildTextField('سعر التحويل (من الأساسية للثانوية)', _exchangeRateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ الإعدادات العامة'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('المظهر والثيمات'),
          Consumer<ThemeProvider>(
            builder: (context, themeProv, child) {
              return Column(
                children: [
                  DropdownButtonFormField<AppTheme>(
                    initialValue: themeProv.currentTheme,
                    decoration: InputDecoration(
                      labelText: 'لون الثيم (Theme Color)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: AppTheme.defaultTheme, child: Text('أزرق احترافي')),
                      DropdownMenuItem(value: AppTheme.youthTheme, child: Text('برتقالي شبابي')),
                      DropdownMenuItem(value: AppTheme.feminineTheme, child: Text('وردي أنيق')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        themeProv.setAppTheme(val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<DesignStyle>(
                    initialValue: themeProv.currentStyle,
                    decoration: InputDecoration(
                      labelText: 'نمط التصميم (Design Style)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: DesignStyle.material, child: Text('Material Design (الافتراضي)')),
                      DropdownMenuItem(value: DesignStyle.cupertino, child: Text('Cupertino (نمط iOS)')),
                      DropdownMenuItem(value: DesignStyle.neumorphism, child: Text('Neumorphism (بارز)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        themeProv.setDesignStyle(val);
                      }
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('الأمان'),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('تغيير رمز المرور', style: TextStyle(fontWeight: FontWeight.bold)),
                    content: const Text('هل أنت متأكد من رغبتك في إعداد رمز مرور جديد؟ سيطلب منك إدخال الرمز الجديد فوراً.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          await auth.clearPin();
                          if (mounted) {
                            Navigator.popUntil(context, (route) => route.isFirst);
                          }
                        },
                        child: const Text('موافق'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.lock_reset, color: Colors.blue),
              label: const Text('تغيير رمز المرور', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.blue),
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('معلومات التطبيق'),
          Center(
            child: GestureDetector(
              onTap: () async {
                _appVersionTapCount++;
                if (_appVersionTapCount >= 7) {
                  _appVersionTapCount = 0;
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('مسح جميع البيانات!', style: TextStyle(color: Colors.red)),
                      content: const Text('أنت على وشك مسح جميع قواعد البيانات. هل أنت متأكد؟ لا يمكن التراجع عن هذه العملية!'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('تأكيد المسح'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await DatabaseHelper.instance.clearAllData();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم مسح قاعدة البيانات بنجاح. الرجاء إعادة تشغيل التطبيق.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  }
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('الإصدار 1.0.0 (V3)', style: TextStyle(color: Colors.grey)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildQuotesTab() {
    return Form(
      key: _formKeyQuotes,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('تخصيص نصوص عروض الأسعار'),
          _buildTextField('البادئة الترقيمية (Prefix)', _quotePrefixCtrl, hintText: 'مثال: QUO-'),
          const SizedBox(height: 16),
          _buildTextField('النص المكتوب قبل اسم العميل', _quoteClientPrefixCtrl),
          const SizedBox(height: 16),
          _buildTextField('رسالة التذييل', _quoteFooterCtrl, maxLines: 4),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات عروض الأسعار'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoicesTab() {
    return Form(
      key: _formKeyInvoices,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('تخصيص نصوص الفواتير'),
          _buildTextField('البادئة الترقيمية (Prefix)', _invoicePrefixCtrl, hintText: 'مثال: INV-'),
          const SizedBox(height: 16),
          _buildTextField('النص المكتوب قبل اسم العميل', _invoiceClientPrefixCtrl),
          const SizedBox(height: 16),
          _buildTextField('ملاحظات او شروط اضافية', _invoiceNotesCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('رسالة التذييل', _invoiceFooterCtrl, maxLines: 4),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات الفواتير'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrintTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Form(
      key: _formKeyPrint,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('إعدادات الطباعة والمستندات'),
          Center(
            child: GestureDetector(
              onTap: _pickLogo,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.white,
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
                  ]
                ),
                child: _logoPath != null && _logoPath!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(File(_logoPath!), fit: BoxFit.contain),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 40, color: Colors.blue.shade300),
                          const SizedBox(height: 8),
                          Text('اختر شعار', style: TextStyle(color: Colors.blue.shade300, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildTextField('الترويسة اليمنى (عربي)', _headerRightCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('الترويسة اليسرى (إنجليزي)', _headerLeftCtrl, maxLines: 3),
          const SizedBox(height: 16),
          _buildTextField('حجم الشعار في المطبوعات (بكسل)', _logoSizeCtrl, keyboardType: TextInputType.number, hintText: 'مثال: 180'),
          const SizedBox(height: 16),
          _buildTextField(
            'أقصى عدد بنود في الصفحة (عروض/فواتير)',
            _maxItemsPerPageCtrl,
            keyboardType: TextInputType.number,
            hintText: 'مثال: 14 (يُقسّم ما زاد على صفحات تالية)',
          ),
          const SizedBox(height: 32),
          _buildSectionHeader('التوقيع الإلكتروني'),
          Center(
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SignatureScreen()),
                );
                _loadSettings(); // Reload to get new signature path
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                height: 150,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade800 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200, width: 2, style: BorderStyle.solid),
                ),
                child: _signaturePath != null && File(_signaturePath!).existsSync()
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.file(File(_signaturePath!), fit: BoxFit.contain, height: 130),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final provider = Provider.of<SettingsProvider>(context, listen: false);
                                await provider.updateSetting('signature_path', '');
                                setState(() {
                                  _signaturePath = null;
                                });
                              },
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.draw, size: 40, color: Colors.blue.shade300),
                          const SizedBox(height: 8),
                          Text('إضافة توقيع جديد', style: TextStyle(color: Colors.blue.shade300, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('حفظ إعدادات الطباعة'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = pickedFile.name;
      final savedImage = await File(pickedFile.path).copy('${appDir.path}/$fileName');
      setState(() {
        _logoPath = savedImage.path;
      });
    }
  }

  Widget _buildDataProtectionTab() {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionHeader('الأمان والدخول'),
            if (!auth.isBiometricSupported)
              const Padding(
                padding: EdgeInsets.only(bottom: 16.0),
                child: Text('عذراً، جهازك لا يدعم أو لم يتم إعداد البصمة فيه.', style: TextStyle(color: Colors.red)),
              ),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: SwitchListTile(
                title: const Text('تسجيل الدخول بالبصمة', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('استخدام بصمة الإصبع أو الوجه لفتح التطبيق بدلاً من إدخال الرمز السري في كل مرة.'),
                value: auth.isBiometricEnabled,
                activeThumbColor: Colors.green,
                onChanged: auth.isBiometricSupported
                    ? (bool value) async {
                        if (value) {
                          // Try to authenticate before enabling
                          bool authenticated = await auth.authenticateWithBiometrics(ignoreEnabledCheck: true);
                          if (authenticated) {
                            await auth.setBiometricEnabled(true);
                          }
                        } else {
                          await auth.setBiometricEnabled(false);
                        }
                      }
                    : null,
              ),
            ),
            const SizedBox(height: 32),
            _buildSectionHeader('النسخ الاحتياطي والاستعادة'),
            const Text(
              'يمكنك حفظ نسخة احتياطية من كافة بياناتك (العملاء، المشاريع، الفواتير وغيرها) لاستعادتها لاحقاً. يرجى الاحتفاظ بملف النسخة الاحتياطية في مكان آمن.',
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _backupDatabase,
                icon: const Icon(Icons.backup),
                label: const Text('إنشاء نسخة احتياطية'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _restoreDatabase,
                icon: const Icon(Icons.restore),
                label: const Text('استعادة من نسخة احتياطية'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Colors.blue),
                  foregroundColor: Colors.blue,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _backupDatabase() async {
    try {
      final dbPath = await DatabaseHelper.instance.getDatabaseBackupPath();

      if (dbPath == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم العثور على قاعدة البيانات'), backgroundColor: Colors.red),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final backupFileName = 'my_bms_backup_${DateTime.now().millisecondsSinceEpoch}.db';
      final tempFile = File('${tempDir.path}/$backupFileName');
      
      await File(dbPath).copy(tempFile.path);

      if (!mounted) return;

      final xFile = XFile(tempFile.path, mimeType: 'application/octet-stream');
      
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: 'نسخة احتياطية لبيانات النظام',
          subject: 'نسخة احتياطية',
        ),
      );

      if (result.status == ShareResultStatus.success) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال النسخة الاحتياطية بنجاح'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _restoreDatabase() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) {
        return; // User canceled
      }

      final sourcePath = result.files.single.path!;

      if (!sourcePath.toLowerCase().endsWith('.db') && !sourcePath.toLowerCase().endsWith('.sqlite')) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الامتداد غير صالح. الرجاء اختيار ملف قاعدة بيانات (.db)'), backgroundColor: Colors.red),
        );
        return;
      }
      
      try {
        final file = File(sourcePath);
        final header = await file.openRead(0, 16).first;
        final magicHeaderStr = String.fromCharCodes(header);
        if (!magicHeaderStr.startsWith('SQLite format 3')) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الملف المحدد ليس قاعدة بيانات صحيحة أو أنه تالف!'), backgroundColor: Colors.red),
          );
          return;
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر قراءة الملف! تأكد من صلاحية الملف.'), backgroundColor: Colors.red),
        );
        return;
      }

      if (!mounted) return;

      bool? confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('استعادة قاعدة البيانات', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('أنت على وشك استبدال كافة البيانات الحالية ببيانات النسخة الاحتياطية المحددة. ستفقد أي بيانات غير منسوخة. هل أنت متأكد؟'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('استعادة الآن'),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      bool success = await DatabaseHelper.instance.importDatabase(sourcePath);

      if (!mounted) return;

      if (success) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('نجاح', style: TextStyle(color: Colors.green)),
            content: const Text('تم استعادة النسخة الاحتياطية بنجاح. يرجى إعادة تشغيل التطبيق لتطبيق التغييرات بشكل صحيح.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  // Restart or clear back stack
                  Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                },
                child: const Text('موافق'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('فشل استعادة النسخة الاحتياطية'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ====================== Google Drive backup UI ==========================

  Widget _buildGoogleDriveCard(BackupProvider backup) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_upload, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    backup.isSignedIn
                        ? 'متصل بحساب: ${backup.userEmail ?? ""}'
                        : 'غير متصل بحساب Google',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!backup.isSignedIn)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: backup.isBusy ? null : () => backup.signIn(),
                  icon: const Icon(Icons.login),
                  label: const Text('تسجيل الدخول بحساب Google'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              )
            else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: backup.isBusy
                      ? null
                      : () async {
                          final ok = await backup.uploadBackup();
                          if (!mounted) return;
                          _showSnack(
                            ok ? 'تم رفع النسخة الاحتياطية بنجاح' : (backup.error ?? 'فشل الرفع'),
                            ok ? Colors.green : Colors.red,
                          );
                        },
                  icon: backup.isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.backup),
                  label: const Text('نسخ احتياطي إلى Google Drive'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: backup.isBusy
                      ? null
                      : () => _showRestoreSheet(backup),
                  icon: const Icon(Icons.cloud_download),
                  label: const Text('استعادة من Google Drive'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    foregroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: backup.isBusy ? null : () => backup.signOut(),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('تسجيل الخروج'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showRestoreSheet(BackupProvider backup) async {
    // Fetch the latest list before showing the sheet.
    await backup.refreshBackups();
    if (!mounted) return;

    if (backup.error != null) {
      _showSnack(backup.error!, Colors.red);
      return;
    }

    if (backup.backups.isEmpty) {
      _showSnack('لا توجد نسخ احتياطية في Google Drive', Colors.orange);
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => Consumer<BackupProvider>(
        builder: (ctx, prov, _) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'النسخ الاحتياطية المتاحة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const Divider(height: 1),
                if (prov.isBusy)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.6,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: prov.backups.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final f = prov.backups[i];
                        return ListTile(
                          leading: const Icon(Icons.storage, color: Colors.blue),
                          title: Text(f.name, textDirection: TextDirection.ltr),
                          subtitle: Text(
                            _formatBackupDate(f.modifiedTime),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (prov.isBusy)
                                const Padding(
                                  padding: EdgeInsets.only(right: 8),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                ),
                              IconButton(
                                tooltip: 'استعادة',
                                icon: const Icon(Icons.restore, color: Colors.green),
                                onPressed: prov.isBusy
                                    ? null
                                    : () => _confirmRestore(ctx, prov, f),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: prov.isBusy
                                    ? null
                                    : () => _confirmDelete(ctx, prov, f),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatBackupDate(DateTime? dt) {
    if (dt == null) return '';
    final d = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  void _confirmRestore(
    BuildContext sheetCtx,
    BackupProvider prov,
    DriveBackupFile file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: const Text('استعادة النسخة الاحتياطية',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            'سيتم استبدال جميع البيانات الحالية بالنسخة:\n${file.name}\nهل أنت متأكد؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await prov.downloadAndRestore(file);
    if (!sheetCtx.mounted) return;

    if (ok) {
      Navigator.pop(sheetCtx); // close the sheet
      showDialog(
        context: sheetCtx,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('نجاح', style: TextStyle(color: Colors.green)),
          content: const Text(
              'تم استعادة النسخة الاحتياطية بنجاح. يرجى إعادة تشغيل التطبيق لتطبيق التغييرات.'),
          actions: [
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamedAndRemoveUntil(
                      '/', (route) => false),
              child: const Text('موافق'),
            ),
          ],
        ),
      );
    } else {
      _showSnack(prov.error ?? 'فشل الاستعادة', Colors.red);
    }
  }

  void _confirmDelete(
    BuildContext sheetCtx,
    BackupProvider prov,
    DriveBackupFile file,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف النسخة الاحتياطية'),
        content: Text('سيتم حذف ${file.name} نهائياً من Google Drive. متابعة؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await prov.deleteBackup(file);
    if (!sheetCtx.mounted) return;
    _showSnack(
      ok ? 'تم حذف النسخة' : (prov.error ?? 'فشل الحذف'),
      ok ? Colors.green : Colors.red,
    );
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, TextInputType? keyboardType, String? hintText}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade800 : Colors.white,
      ),
    );
  }

  Widget _buildNetworkTab() {
    return Consumer2<HttpServerProvider, BackupProvider>(
      builder: (context, serverProvider, backupProvider, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // --- Google Drive backup section ---
            _buildSectionHeader('النسخ الاحتياطي على Google Drive'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'يمكنك حفظ نسخة احتياطية من بياناتك في حساب Google Drive الخاص بك واستعادتها على أي جهاز. يتم تخزين النسخ في مجلد خاص بالتطبيق لا يمكن الوصول إليه إلا من خلال حسابك.',
                style: TextStyle(color: Colors.grey, height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            _buildGoogleDriveCard(backupProvider),
            const SizedBox(height: 32),

            // --- Local network sharing section ---
            _buildSectionHeader('المشاركة عبر الشبكة المحلية (Web UI)'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'يمكنك تشغيل الخادم المحلي للوصول إلى واجهة النظام وإضافة العملاء والبيانات بسرعة من أي جهاز (كمبيوتر أو هاتف آخر) متصل بنفس الشبكة (Wi-Fi).',
                style: TextStyle(color: Colors.grey, height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('تشغيل الخادم المحلي', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(serverProvider.isServerRunning ? 'الخادم يعمل حالياً' : 'الخادم متوقف'),
                    value: serverProvider.isServerRunning,
                    activeThumbColor: Colors.green,
                    onChanged: (bool value) async {
                      if (value) {
                        final clientsProv = Provider.of<ClientsProvider>(context, listen: false);
                        final projectsProv = Provider.of<ProjectsProvider>(context, listen: false);
                        final invoicesProv = Provider.of<InvoicesProvider>(context, listen: false);
                        final quotationsProv = Provider.of<QuotationsProvider>(context, listen: false);
                        final treasuryProv = Provider.of<TreasuryProvider>(context, listen: false);
                        final catalogProv = Provider.of<CatalogProvider>(context, listen: false);
                        final memosProv = Provider.of<MemosProvider>(context, listen: false);
                        
                        await serverProvider.startServer(
                          clientsProv,
                          projectsProv,
                          invoicesProv,
                          quotationsProv,
                          treasuryProv,
                          catalogProv,
                          memosProv,
                        );
                      } else {
                        await serverProvider.stopServer();
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('إبقاء الشاشة مضاءة (Wakelock)'),
                    subtitle: const Text('يمنع انطفاء شاشة الهاتف أثناء عمل السيرفر'),
                    value: serverProvider.isWakelockEnabled,
                    activeThumbColor: Colors.blue,
                    onChanged: (bool value) {
                      serverProvider.setWakelock(value);
                    },
                  ),
                ],
              ),
            ),
            if (serverProvider.isServerRunning && serverProvider.serverAddress != null) ...[
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: Colors.blue.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.blue.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Icon(Icons.wifi, size: 48, color: Colors.blue),
                      const SizedBox(height: 16),
                      const Text(
                        'افتح هذا الرابط في متصفح الكمبيوتر أو هاتف آخر:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'يتطلب رمز الوصول. الاتصال عبر HTTP غير مشفر؛ استخدم شبكة موثوقة فقط.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.deepOrange),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        'http://${serverProvider.serverAddress}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          letterSpacing: 1.2,
                        ),
                      ),
                      if (serverProvider.accessToken != null) ...[
                        const SizedBox(height: 16),
                        const Text('رمز الوصول (أدخله في صفحة الويب):',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        SelectableText(serverProvider.accessToken!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: 'monospace')),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.copy),
                          label: const Text('نسخ رمز الوصول'),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: serverProvider.accessToken!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ رمز الوصول')),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('نسخ الرابط'),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: 'http://${serverProvider.serverAddress}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ الرابط!')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _companyNameCtrl.dispose();
    _companyPhoneCtrl.dispose();
    _taxNumberCtrl.dispose();
    _currencyCtrl.dispose();
    _secondaryCurrencyCtrl.dispose();
    _quotePrefixCtrl.dispose();
    _quoteClientPrefixCtrl.dispose();
    _quoteFooterCtrl.dispose();
    _invoicePrefixCtrl.dispose();
    _invoiceClientPrefixCtrl.dispose();
    _invoiceFooterCtrl.dispose();
    _invoiceNotesCtrl.dispose();
    _logoSizeCtrl.dispose();
    _headerRightCtrl.dispose();
    _headerLeftCtrl.dispose();
    super.dispose();
  }
}
