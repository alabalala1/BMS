import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/bms_design.dart';
import '../providers/auth_provider.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});
  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> with SingleTickerProviderStateMixin {
  String _pin = '', _firstPin = '', _error = '';
  bool _confirming = false, _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<AuthProvider>().hasPinSet) _biometrics(automatic: true);
    });
  }

  @override
  void dispose() { _shake.dispose(); super.dispose(); }

  Future<void> _biometrics({bool automatic = false}) async {
    final auth = context.read<AuthProvider>();
    if (_busy) return;
    if (!auth.hasPinSet || !auth.isBiometricEnabled) {
      if (!automatic) setState(() => _error = auth.hasPinSet
          ? 'ادخل برمز PIN ثم فعّل البصمة من الإعدادات ← حماية البيانات.'
          : 'أنشئ رمز PIN أولاً، ثم فعّل البصمة من الإعدادات.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final authenticated = await auth.authenticateWithBiometrics();
      if (mounted && !authenticated && !automatic) {
        setState(() => _error = auth.biometricError);
      }
    } catch (_) {
      if (mounted && !automatic) setState(() => _error = 'تعذر تشغيل البصمة. يمكنك استخدام رمز PIN.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _fail(String message) {
    setState(() { _error = message; _pin = ''; });
    _shake.forward(from: 0);
  }

  Future<void> _key(String value) async {
    if (_busy) return;
    if (value == 'bio') { await _biometrics(); return; }
    setState(() {
      _error = '';
      if (value == 'back') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) { _pin += value; }
    });
    if (value == 'back') return;
    final auth = context.read<AuthProvider>();
    // Existing four-digit PINs remain usable during the V2 upgrade.
    if (auth.hasPinSet && (_pin.length == 4 || _pin.length == 6)) {
      setState(() => _busy = true);
      try {
        final valid = await auth.verifyPin(_pin);
        if (!mounted) return;
        if (!valid && _pin.length == 6) _fail('رمز PIN غير صحيح، حاول مجدداً');
      } catch (_) {
        if (mounted) _fail('تعذر التحقق من الرمز، حاول مجدداً');
      } finally { if (mounted) setState(() => _busy = false); }
    } else if (!auth.hasPinSet && _pin.length == 6) {
      if (!_confirming) {
        setState(() { _firstPin = _pin; _pin = ''; _confirming = true; });
      } else if (_pin != _firstPin) {
        _fail('الرمزان غير متطابقين، أعد التأكيد');
      } else {
        setState(() => _busy = true);
        try {
          final saved = await auth.setPin(_pin);
          if (mounted && !saved) _fail('تعذر حفظ الرمز، حاول مجدداً');
        } catch (_) {
          if (mounted) _fail('تعذر حفظ الرمز، حاول مجدداً');
        } finally { if (mounted) setState(() => _busy = false); }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final theme = BmsDesign.theme(dark, brand: BmsDesign.primaryOf(context));
    final border = dark ? BmsDesign.darkBorder : BmsDesign.lightBorder;
    final bioEnabled = auth.hasPinSet && auth.isBiometricSupported && auth.isBiometricEnabled;
    final subtitle = auth.hasPinSet
        ? 'أدخل رمز PIN أو استخدم البصمة للمتابعة'
        : _confirming ? 'أعد إدخال رمز PIN لتأكيده' : 'أنشئ رمز PIN من 6 أرقام لحماية التطبيق';
    return Theme(data: theme, child: Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
        return SingleChildScrollView(child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(children: [
                Container(width: 72, height: 72,
                  decoration: BoxDecoration(color: BmsDesign.primaryOf(context),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: BmsDesign.primaryOf(context).withValues(alpha: .2), blurRadius: 24, offset: const Offset(0, 8))]),
                  child: const Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 38)),
                const SizedBox(height: 20),
                Text('نظام إدارة الأعمال', textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(subtitle, textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w500)),
              ]),
              Padding(padding: const EdgeInsets.symmetric(vertical: 32), child: Column(children: [
                Semantics(label: 'تم إدخال ${_pin.length} أرقام', child: ExcludeSemantics(
                  child: AnimatedBuilder(animation: _shake, builder: (context, child) => Transform.translate(
                    offset: Offset(math.sin(_shake.value * math.pi * 8) * 10 * (1 - _shake.value), 0), child: child),
                    child: Directionality(textDirection: TextDirection.ltr, child: Row(mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(6, (i) => Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 14),
                        child: AnimatedScale(scale: i < _pin.length ? 1.1 : 1, duration: const Duration(milliseconds: 160),
                          child: AnimatedContainer(duration: const Duration(milliseconds: 160), width: 14, height: 14,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: i < _pin.length ? BmsDesign.primaryOf(context) : border)))))))))),
                const SizedBox(height: 16),
                ConstrainedBox(constraints: const BoxConstraints(minHeight: 24), child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_error, textAlign: TextAlign.center, semanticsLabel: _error, style: const TextStyle(color: Color(0xFFF43F5E), fontSize: 12))),
              ])),
              Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 310),
                child: Directionality(textDirection: TextDirection.ltr, child: GridView.builder(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisExtent: 64, mainAxisSpacing: 14, crossAxisSpacing: 14),
                  itemBuilder: (context, index) {
                    final value = index < 9 ? '${index + 1}' : index == 9 ? 'bio' : index == 10 ? '0' : 'back';
                    final bio = value == 'bio';
                    final enabled = !_busy;
                    return Semantics(button: true, label: bio ? 'البصمة' : value == 'back' ? 'حذف الرقم الأخير' : value,
                      child: Material(color: bio ? BmsDesign.tintOf(context) : theme.colorScheme.surface,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: border)),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(onTap: enabled ? () => _key(value) : null,
                          child: Center(child: bio ? Opacity(opacity: bioEnabled ? 1 : .4, child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.fingerprint, color: BmsDesign.primaryOf(context), size: 28),
                            Text('البصمة', style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold, color: BmsDesign.primaryOf(context))),
                          ])) : value == 'back' ? const Icon(Icons.backspace_outlined, size: 24)
                            : Text(value, style: theme.textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w800))))));
                  })))),
            ])),
        ));
      })),
    ));
  }
}

