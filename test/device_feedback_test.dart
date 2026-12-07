import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:my_erp_andriod/features/auth/providers/auth_provider.dart';
import 'package:my_erp_andriod/features/auth/screens/pin_screen.dart';
import 'package:my_erp_andriod/features/projects/screens/project_tab_picker.dart';

class _Biometrics extends LocalAuthentication {
  List<BiometricType> enrolled = [BiometricType.fingerprint];
  LocalAuthException? failure;
  bool result = true;
  int calls = 0;
  bool? onlyBiometrics;
  @override
  Future<bool> get canCheckBiometrics async => true;
  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => enrolled;
  @override
  Future<bool> authenticate({required String localizedReason, Iterable<dynamic> authMessages = const [],
    bool biometricOnly = false, bool sensitiveTransaction = true, bool persistAcrossBackgrounding = false}) async {
    calls++;
    onlyBiometrics = biometricOnly;
    if (failure != null) throw failure!;
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<AuthProvider> auth(_Biometrics bio, {bool enabled = true}) async {
    SharedPreferences.setMockInitialValues({'biometric_enabled':enabled});
    FlutterSecureStorage.setMockInitialValues({'local_pin_code':'123456'});
    final provider = AuthProvider(localAuth:bio);
    await provider.initialization;
    return provider;
  }

  test('Enrolled biometric succeeds and uses biometric-only authentication', () async {
    final bio = _Biometrics(), provider = await auth(bio);
    expect(await provider.authenticateWithBiometrics(), isTrue);
    expect(bio.calls,1); expect(bio.onlyBiometrics,isTrue); expect(provider.isAuthenticated,isTrue);
    provider.dispose();
  });
  test('Current local_auth lockout exception becomes feedback and PIN still works', () async {
    final bio = _Biometrics()..failure = const LocalAuthException(code:LocalAuthExceptionCode.temporaryLockout);
    final provider = await auth(bio);
    expect(await provider.authenticateWithBiometrics(),isFalse);
    expect(provider.biometricError,contains('مقفلة'));
    expect(provider.isAuthenticated,isFalse);
    expect(await provider.verifyPin('123456'),isTrue);
    provider.dispose();
  });
  test('No enrolled biometric never authenticates and reports setup instructions', () async {
    final bio = _Biometrics()..enrolled = [];
    final provider = await auth(bio);
    expect(await provider.authenticateWithBiometrics(),isFalse);
    expect(bio.calls,0); expect(provider.biometricError,contains('إعدادات الجهاز'));
    expect(provider.isAuthenticated,isFalse);
    provider.dispose();
  });
  testWidgets('Disabled fingerprint button explains activation instead of ignoring taps', (tester) async {
    final bio = _Biometrics(), provider = await auth(bio,enabled:false);
    await tester.pumpWidget(ChangeNotifierProvider.value(value:provider,child:const MaterialApp(home:PinScreen())));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.fingerprint));
    await tester.tap(find.byIcon(Icons.fingerprint)); await tester.pumpAndSettle();
    expect(find.textContaining('فعّل البصمة'),findsOneWidget);
    expect(bio.calls,0); expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink()); provider.dispose();
  });
  testWidgets('Fingerprint button retries after the automatic prompt was cancelled', (tester) async {
    final bio = _Biometrics()..result=false;
    final provider = await auth(bio);
    await tester.pumpWidget(ChangeNotifierProvider.value(value:provider,child:const MaterialApp(home:PinScreen())));
    await tester.pumpAndSettle(); final calls=bio.calls;
    bio.result=true;
    await tester.ensureVisible(find.byIcon(Icons.fingerprint));
    await tester.tap(find.byIcon(Icons.fingerprint)); await tester.pumpAndSettle();
    expect(bio.calls,calls+1); expect(provider.isAuthenticated,isTrue); expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink()); provider.dispose();
  });

  for (final inset in [34.0, 80.0]) {
    testWidgets('All project sections scroll above Android bottom inset ' + inset.toString(), (tester) async {
      tester.view.physicalSize=const Size(320,640); tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
      int? selected;
      await tester.pumpWidget(MaterialApp(builder:(context,child)=>MediaQuery(
        data:MediaQuery.of(context).copyWith(padding:EdgeInsets.only(bottom:inset),viewPadding:EdgeInsets.only(bottom:inset),textScaler:TextScaler.linear(1.8)),
        child:Directionality(textDirection:TextDirection.rtl,child:child!)),
        home:Builder(builder:(context)=>Scaffold(body:TextButton(
          onPressed:() async { selected=await showProjectTabPicker(context); },child:const Text('الكل'))))));
      await tester.tap(find.text('الكل')); await tester.pumpAndSettle();
      final timeline=find.byKey(const ValueKey('project-section-12'));
      await tester.scrollUntilVisible(timeline,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('project-sections-grid')),matching:find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(tester.getRect(timeline).bottom,lessThanOrEqualTo(640-inset));
      await tester.tap(timeline); await tester.pumpAndSettle();
      expect(selected,12); expect(tester.takeException(),isNull);
    });
  }
}
