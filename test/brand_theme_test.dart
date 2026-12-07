import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_erp_andriod/core/theme/bms_design.dart';
import 'package:my_erp_andriod/core/theme/theme_provider.dart';
import 'package:my_erp_andriod/core/widgets/bms_list_widgets.dart';
import 'package:my_erp_andriod/core/widgets/bms_widgets.dart';
import 'package:my_erp_andriod/features/settings/providers/settings_provider.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Identity reaches nested V2 pages and badges in dark=' + dark.toString(), (tester) async {
      SharedPreferences.setMockInitialValues({'isDarkMode':dark});
      final provider = ThemeProvider();
      await tester.pumpWidget(ChangeNotifierProvider.value(value:provider,
        child:MaterialApp(theme:BmsDesign.theme(dark,brand:const Color(0xFF3498DB)),
          home:BmsPage(builder:(context)=>const Scaffold(body:BmsBadge('نشط'))))));
      await tester.pumpAndSettle();
      final badgeContext=tester.element(find.byType(BmsBadge));
      expect(Theme.of(badgeContext).colorScheme.primary,const Color(0xFF3498DB));
      expect(Theme.of(badgeContext).brightness,dark ? Brightness.dark : Brightness.light);
      expect(tester.widget<Text>(find.text('نشط')).style!.color,const Color(0xFF3498DB));
      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });
  }
  test('Normalize saved identity without accepting malformed colors', () {
    expect(SettingsProvider.normalizeBrandHex(' #3498db '),'3498DB');
    expect(SettingsProvider.normalizeBrandHex('FFFF'),'0D9488');
    expect(SettingsProvider.normalizeBrandHex('NaN'),'0D9488');
  });
}
