import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../providers/settings_provider.dart';

class SetupWizardScreen extends StatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isSaving = false;

  final _formKey1 = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();

  // Page 1
  final _companyNameCtrl = TextEditingController();
  final _companyPhoneCtrl = TextEditingController();
  final _headerRightCtrl = TextEditingController(text: 'مستشارك التقني\nعدن المنصورة عمارة شقوق\nهاتف : 781492753');
  final _headerLeftCtrl = TextEditingController(text: 'Technical advisor\nAden Mansura -Shigog Building\nPhone :781492753');
  String? _logoPath;

  // Page 2
  final _currencyCtrl = TextEditingController(text: 'SAR');
  final _secondaryCurrencyCtrl = TextEditingController(text: 'USD');
  final _exchangeRateCtrl = TextEditingController(text: '3.75');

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

  void _nextPage() {
    if (_currentPage == 0) {
      // We don't require anything, but let's at least check basic form state if we had validators
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _previousPage() {
    _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  Future<void> _finishSetup() async {
    setState(() {
      _isSaving = true;
    });

    final provider = Provider.of<SettingsProvider>(context, listen: false);

    Map<String, String> newSettings = {
      if (_companyNameCtrl.text.isNotEmpty) 'company_name': _companyNameCtrl.text.trim(),
      if (_companyPhoneCtrl.text.isNotEmpty) 'company_phone': _companyPhoneCtrl.text.trim(),
      if (_headerRightCtrl.text.isNotEmpty) 'header_right': _headerRightCtrl.text.trim(),
      if (_headerLeftCtrl.text.isNotEmpty) 'header_left': _headerLeftCtrl.text.trim(),
      if (_logoPath != null) 'logo_path': _logoPath!,
      if (_currencyCtrl.text.isNotEmpty) 'currency': _currencyCtrl.text.trim(),
      if (_secondaryCurrencyCtrl.text.isNotEmpty) 'secondary_currency': _secondaryCurrencyCtrl.text.trim(),
      if (_exchangeRateCtrl.text.isNotEmpty) 'exchange_rate': _exchangeRateCtrl.text.trim(),
      'is_setup_completed': 'true',
    };

    await provider.updateMultipleSettings(newSettings);

    // main.dart's Consumer will automatically react to is_setup_completed and navigate to MainLayout
  }

  Future<void> _skipSetup() async {
    setState(() {
      _isSaving = true;
    });
    final provider = Provider.of<SettingsProvider>(context, listen: false);
    await provider.updateSetting('is_setup_completed', 'true');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isSaving
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const SizedBox(height: 20),
                  Text(
                    'تهيئة النظام الأساسية',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: LinearProgressIndicator(
                      value: (_currentPage + 1) / 2,
                      backgroundColor: Colors.grey.shade300,
                      color: Theme.of(context).primaryColor,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      children: [
                        _buildPage1(),
                        _buildPage2(),
                      ],
                    ),
                  ),
                  _buildBottomControls(),
                ],
              ),
      ),
    );
  }

  Widget _buildPage1() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'بيانات المنشأة والهوية',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'أدخل التفاصيل الأساسية للمنشأة. ستظهر هذه المعلومات في الفواتير وعروض الأسعار.',
              style: TextStyle(color: Colors.grey),
            ),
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
                            Text('اختيار شعار', style: TextStyle(color: Colors.blue.shade300, fontWeight: FontWeight.bold)),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildTextField('اسم المنشأة', _companyNameCtrl),
            const SizedBox(height: 16),
            _buildTextField('رقم الجوال (اختياري)', _companyPhoneCtrl, keyboardType: TextInputType.phone),
            const SizedBox(height: 16),
            _buildTextField('الترويسة اليمنى (عربي)', _headerRightCtrl, maxLines: 3),
            const SizedBox(height: 16),
            _buildTextField('الترويسة اليسرى (إنجليزي)', _headerLeftCtrl, maxLines: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildPage2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _formKey2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'العملات والنظام المالي',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'حدد العملة الأساسية والثانوية التي سيعتمد عليها النظام.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            _buildTextField('العملة الأساسية', _currencyCtrl),
            const SizedBox(height: 16),
            _buildTextField('العملة الثانوية', _secondaryCurrencyCtrl),
            const SizedBox(height: 16),
            _buildTextField('سعر التحويل (من الأساسية للثانوية)', _exchangeRateCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, TextInputType? keyboardType}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade800 : Colors.white,
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage == 0)
            TextButton(
              onPressed: _skipSetup,
              child: const Text('تخطي للإعدادات الافتراضية', style: TextStyle(color: Colors.grey)),
            )
          else
            TextButton(
              onPressed: _previousPage,
              child: const Text('السابق'),
            ),
          
          ElevatedButton(
            onPressed: _currentPage == 1 ? _finishSetup : _nextPage,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              _currentPage == 1 ? 'إنهاء وحفظ' : 'التالي',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
