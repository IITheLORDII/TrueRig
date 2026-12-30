import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/widgets/flow.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'support.dart';

const _laptop = {
  'pc.build': ['i5-12450h', 'gtx-1650'],
  'pc.prebuilt': ['Casper Excalibur G770 · i5-12450H', '1'],
};

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(NavigationBar)));

void main() {
  testWidgets('Temizle forgets the ready-made system too', (tester) async {
    await pumpApp(tester, prefs: await prefsWith(_laptop));
    await openTab(tester, 'Cihazlarım');
    await tapText(tester, 'Temizle');
    await tap(tester, find.text('Temizle').last); // confirm
    final c = _container(tester);
    expect(c.read(buildProvider).parts, isEmpty);
    expect(c.read(prebuiltProvider), isNull);
  });

  testWidgets('Kaldır marks the ready-made system as edited', (tester) async {
    await pumpApp(tester, prefs: await prefsWith(_laptop));
    await openTab(tester, 'Cihazlarım');
    await tap(tester, find.byTooltip('Kaldır'));
    final c = _container(tester);
    expect(c.read(prebuiltProvider)?.label, endsWith('(düzenlendi)'));
    await tap(tester, find.byTooltip('Kaldır'));
    expect(c.read(prebuiltProvider), isNull); // nothing of it is left
  });

  testWidgets('/devices?kind= always opens that section', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Bilgisayarımı topla');
    expect(find.text('Diğer parçalar'), findsOneWidget);
    await tapText(tester, 'Telefonum');
    expect(find.text('Telefon seç'), findsOneWidget);
    // The tab stays alive; the same link must still open the PC.
    await openTab(tester, 'Ana Sayfa');
    await tapText(tester, 'Bilgisayarımı topla');
    expect(find.text('Diğer parçalar'), findsOneWidget);
    // Coming back by the tab itself keeps the last section.
    await tapText(tester, 'Telefonum');
    await openTab(tester, 'Ana Sayfa');
    await openTab(tester, 'Cihazlarım');
    expect(find.text('Telefon seç'), findsOneWidget);
    expect(_container(tester).read(activeDeviceProvider), DeviceKind.phone);
  });

  testWidgets('an unknown address says so in Turkish', (tester) async {
    await pumpApp(tester);
    GoRouter.of(tester.element(find.byType(NavigationBar))).go('/olmayan');
    await tester.pumpAndSettle();
    expect(find.text('Bu sayfa bulunamadı.'), findsOneWidget);
    await tap(
      tester,
      find.descendant(
        of: find.byType(StatView),
        matching: find.text('Ana Sayfa'),
      ),
    );
    expect(find.text('Cihazım iyi mi?'), findsOneWidget);
  });

  testWidgets('a part that is not listed gets a way out', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Cihazlarım');
    await tapText(tester, 'İşlemci');
    await search(tester, 'zzzzqqq');
    expect(
      find.text(
        'Bu model henüz listede yok. Adı en yakın modeli seçebilirsin; '
        'sonuçlar o modele göre tahmin olur.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the chosen theme survives a restart', (tester) async {
    final prefs = await prefsWith({});
    await pumpApp(tester, prefs: prefs);
    await tap(tester, find.byTooltip('Profil ve ayarlar'));
    await tapText(tester, 'Açık');
    final again = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(again.dispose);
    expect(again.read(themeModeProvider), ThemeMode.light);
  });
}
