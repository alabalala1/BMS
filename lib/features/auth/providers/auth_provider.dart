import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthProvider extends ChangeNotifier with WidgetsBindingObserver {
  static const String _pinKey = 'local_pin_code';
  static const String _biometricKey = 'biometric_enabled';
  static const String _securePinKey = 'local_pin_code';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  final LocalAuthentication _localAuth;
  late final Future<void> initialization;
  String _biometricError = '';
  bool _biometricInProgress = false;
  String get biometricError => _biometricError;
  
  bool _isAuthenticated = false;
  bool _hasPinSet = false;
  bool _isInitialized = false;
  bool _isBiometricSupported = false;
  bool _isBiometricEnabled = false;
  DateTime? _lastBackgroundTime;

  bool get isAuthenticated => _isAuthenticated;
  bool get hasPinSet => _hasPinSet;
  bool get isInitialized => _isInitialized;
  bool get isBiometricSupported => _isBiometricSupported;
  bool get isBiometricEnabled => _isBiometricEnabled;

  AuthProvider({LocalAuthentication? localAuth}) : _localAuth = localAuth ?? LocalAuthentication() {
    initialization = _initAuth();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _lastBackgroundTime = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_isInitialized && !_biometricInProgress) refreshBiometricAvailability();
      if (_lastBackgroundTime != null) {
        final difference = DateTime.now().difference(_lastBackgroundTime!);
        if (difference.inMinutes >= 10) {
          logout();
        }
        _lastBackgroundTime = null;
      }
    }
  }

  Future<void> _initAuth() async {
    final prefs = await SharedPreferences.getInstance();
    var pin = await _secureStorage.read(key: _securePinKey);
    // Move existing clear-text PINs out of SharedPreferences on upgrade.
    final legacyPin = prefs.getString(_pinKey);
    if (pin == null && legacyPin != null && legacyPin.isNotEmpty) {
      await _secureStorage.write(key: _securePinKey, value: legacyPin);
      await prefs.remove(_pinKey);
      pin = legacyPin;
    }
    _hasPinSet = pin != null && pin.isNotEmpty;
    
    await refreshBiometricAvailability(notify: false);
    
    _isBiometricEnabled = prefs.getBool(_biometricKey) ?? false;
    
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> setPin(String newPin) async {
    if (newPin.length < 4) return false;
    await _secureStorage.write(key: _securePinKey, value: newPin);
    _hasPinSet = true;
    _isAuthenticated = true; // Auto login after setting PIN
    notifyListeners();
    return true;
  }

  Future<bool> verifyPin(String enteredPin) async {
    final storedPin = await _secureStorage.read(key: _securePinKey);
    
    if (storedPin == enteredPin) {
      _isAuthenticated = true;
      notifyListeners();
      return true;
    }
    return false;
  }
  
  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricKey, enabled);
    _isBiometricEnabled = enabled;
    notifyListeners();
  }

  Future<void> refreshBiometricAvailability({bool notify = true}) async {
    try {
      _isBiometricSupported = await _localAuth.canCheckBiometrics &&
          (await _localAuth.getAvailableBiometrics()).isNotEmpty;
      _biometricError = _isBiometricSupported ? '' : 'أضف بصمة في إعدادات الجهاز ثم أعد المحاولة.';
    } on LocalAuthException catch (_) {
      _isBiometricSupported = false;
      _biometricError = 'تعذر الوصول إلى البصمة. استخدم رمز PIN.';
    } on PlatformException catch (_) {
      _isBiometricSupported = false;
      _biometricError = 'تعذر الوصول إلى البصمة. استخدم رمز PIN.';
    }
    if (notify) notifyListeners();
  }

  Future<bool> authenticateWithBiometrics({bool ignoreEnabledCheck = false}) async {
    if (_biometricInProgress) return false;
    if (!_hasPinSet || (!ignoreEnabledCheck && !_isBiometricEnabled)) {
      _biometricError = 'ادخل برمز PIN ثم فعّل البصمة من الإعدادات ← حماية البيانات.';
      return false;
    }
    _biometricInProgress = true;
    try {
      await refreshBiometricAvailability(notify: false);
      if (!_isBiometricSupported) return false;
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'تحقق بالبصمة لفتح نظام إدارة الأعمال',
        persistAcrossBackgrounding: true,
        biometricOnly: true,
      );
      if (authenticated) {
        _isAuthenticated = true;
        _biometricError = '';
        notifyListeners();
        return true;
      }
      _biometricError = 'لم يتم التحقق بالبصمة. حاول مجدداً أو استخدم رمز PIN.';
    } on LocalAuthException catch (error) {
      _biometricError = switch (error.code) {
        LocalAuthExceptionCode.noBiometricsEnrolled || LocalAuthExceptionCode.noCredentialsSet =>
          'أضف بصمة في إعدادات الجهاز ثم أعد المحاولة.',
        LocalAuthExceptionCode.temporaryLockout || LocalAuthExceptionCode.biometricLockout =>
          'البصمة مقفلة مؤقتاً. افتح قفل الجهاز ثم حاول، أو استخدم رمز PIN.',
        LocalAuthExceptionCode.userCanceled || LocalAuthExceptionCode.systemCanceled =>
          'تم إلغاء التحقق. يمكنك استخدام رمز PIN.',
        _ => 'تعذر تشغيل البصمة. حاول مجدداً أو استخدم رمز PIN.',
      };
    } on PlatformException catch (_) {
      _biometricError = 'تعذر تشغيل البصمة. حاول مجدداً أو استخدم رمز PIN.';
    } finally {
      _biometricInProgress = false;
    }
    return false;
  }

  void logout() {
    _isAuthenticated = false;
    notifyListeners();
  }

  Future<void> clearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinKey);
    await _secureStorage.delete(key: _securePinKey);
    await prefs.remove(_biometricKey);
    _hasPinSet = false;
    _isBiometricEnabled = false;
    _isAuthenticated = false;
    notifyListeners();
  }
}
