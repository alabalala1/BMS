import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _enteredPin = '';
  String _setupPinFirstStep = '';
  bool _isConfirming = false;
  String _errorMessage = '';
  bool _didPromptBiometrics = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptBiometrics();
    });
  }

  Future<void> _checkAndPromptBiometrics() async {
    if (_didPromptBiometrics) return;
    _didPromptBiometrics = true;
    
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.hasPinSet && auth.isBiometricSupported && auth.isBiometricEnabled) {
      await auth.authenticateWithBiometrics();
    }
  }

  void _onKeypadPressed(String val) {
    if (val == 'bio') {
      _checkAndPromptBiometrics();
      return;
    }
    setState(() {
      _errorMessage = '';
      if (val == 'back') {
        if (_enteredPin.isNotEmpty) {
          _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        }
      } else if (_enteredPin.length < 4) {
        _enteredPin += val;
      }
    });

    if (_enteredPin.length == 4) {
      _processPin();
    }
  }

  Future<void> _processPin() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    if (!auth.hasPinSet) {
      // Setting up PIN
      if (!_isConfirming) {
        setState(() {
          _setupPinFirstStep = _enteredPin;
          _enteredPin = '';
          _isConfirming = true;
        });
      } else {
        if (_enteredPin == _setupPinFirstStep) {
          bool success = await auth.setPin(_enteredPin);
          if (!success) {
            setState(() {
              _errorMessage = 'حدث خطأ أثناء حفظ الرمز';
              _reset();
            });
          }
        } else {
          setState(() {
            _errorMessage = 'الرمز غير متطابق، حاول مجدداً';
            _reset();
          });
        }
      }
    } else {
      // Verifying PIN
      bool success = await auth.verifyPin(_enteredPin);
      if (!success) {
        setState(() {
          _errorMessage = 'رمز مرور خاطئ';
          _enteredPin = '';
        });
      }
    }
  }

  void _reset() {
    _enteredPin = '';
    _setupPinFirstStep = '';
    _isConfirming = false;
  }

  Widget _buildDot(bool isFilled) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? Theme.of(context).primaryColor : Colors.transparent,
        border: Border.all(color: Theme.of(context).primaryColor, width: 2),
      ),
    );
  }

  Widget _buildKey(String val) {
    return InkWell(
      onTap: () => _onKeypadPressed(val),
      customBorder: const CircleBorder(),
      child: Container(
        width: 70,
        height: 70,
        alignment: Alignment.center,
        child: val == 'back'
            ? const Icon(Icons.backspace_outlined, size: 28)
            : val == 'bio'
                ? const Icon(Icons.fingerprint, size: 36, color: Colors.blue)
                : Text(val, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    String title = '';
    if (!auth.hasPinSet) {
      title = _isConfirming ? 'تأكيد رمز المرور' : 'تعيين رمز مرور جديد';
    } else {
      title = 'أدخل رمز المرور للمتابعة';
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 60, color: Colors.blueGrey),
            const SizedBox(height: 20),
            Text(
              'My BMS',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
            ),
            const SizedBox(height: 40),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) => _buildDot(index < _enteredPin.length)),
            ),
            const SizedBox(height: 20),
            if (_errorMessage.isNotEmpty)
              Text(_errorMessage, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            _buildKeypad(auth),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad(AuthProvider auth) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3'].map((e) => _buildKey(e)).toList(),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6'].map((e) => _buildKey(e)).toList(),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9'].map((e) => _buildKey(e)).toList(),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            auth.hasPinSet && auth.isBiometricSupported && auth.isBiometricEnabled
                ? _buildKey('bio')
                : const SizedBox(width: 70), // Empty space
            _buildKey('0'),
            _buildKey('back'),
          ],
        ),
      ],
    );
  }
}
