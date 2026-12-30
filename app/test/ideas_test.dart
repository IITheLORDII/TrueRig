import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:darbogaz/app.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/widgets/buttons.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/web_intro_panel.dart';

import 'support.dart';

/// Records what the app puts on the clipboard.
List<String> _clipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

const _pc = ['r5-5600', 'rtx-3060-12', 'kingston-ddr4-3200-32'];
const _phone = ['pixel-8', 'tensor-g3', '8'];

Future<void> _openCompare(
  WidgetTester tester, [
  Map<String, Object> values = const {},
]) async {
  await pumpApp(tester, prefs: await prefsWith(values));
  await tapText(tester, 'Hangisi daha iyi?');
}

const _emptyText = 'Aklında iki cihaz mı var? Önce birincisini seç.';
const _secondText =
    'Şimdi ikincisini seç. Hangisi neyde önde, burada göreceksin.';

Widget _framed({required bool isWeb}) => MaterialApp(
  theme: AppTheme.dark(),
  builder: (context, child) => CenteredFrame(isWeb: isWeb, child: child),
  home: const Scaffold(body: Text('uygulama')),
);

void _screen(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _headline = 'Cihazın iyi mi? Sade Türkçeyle öğren.';

void main() {
  group('Karşılaştır empty screen', () {
    testWidgets('without a saved device offers only "Birincisini seç"', (
      tester,
    ) async {
      await _openCompare(tester);
      expect(find.text(_emptyText), findsOneWidget);
      expect(find.text('Benim bilgisayarım'), findsNothing);
      expect(find.byType(PrimaryButton), findsOneWidget);

      await tapText(tester, 'Birincisini seç');
      expect(find.text('Hangi bilgisayar?'), findsOneWidget);
    });

    testWidgets('a saved PC is one tap away but never filled in by itself', (
      tester,
    ) async {
      await _openCompare(tester, {'pc.build': _pc});
      expect(find.text('Başka bir bilgisayar'), findsOneWidget);
      expect(find.text('Ryzen 5 5600 + GeForce RTX 3060'), findsNothing);
      expect(find.text('Birinci'), findsOneWidget);

      await tapText(tester, 'Benim bilgisayarım');
      expect(find.text('Benim'), findsOneWidget);
      expect(find.text(_secondText), findsOneWidget);
      expect(find.text('İkincisini seç'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
    });

    testWidgets('several saved devices open the list', (tester) async {
      await _openCompare(tester, {
        'device.kind': 'phone',
        'devices.saved':
            '{"phone":{"a":0,"l":[{"d":["pixel-8","tensor-g3","8"]},'
            '{"d":["iphone-13","a15-4gpu","4"]}]}}',
      });
      await tapText(tester, 'Benim telefonum');
      expect(find.text('Neyi karşılaştıralım?'), findsOneWidget);
      await tap(tester, find.textContaining('Apple iPhone 13'));
      expect(find.text(_secondText), findsOneWidget);
    });

    testWidgets('the result can be copied with model names', (tester) async {
      final copied = _clipboard(tester);
      await _openCompare(tester, {
        'device.kind': 'phone',
        'devices.saved':
            '{"phone":{"a":0,"l":[{"n":"Gizli Ad",'
            '"d":["pixel-8","tensor-g3","8"]}]}}',
        'phone.selection': _phone,
      });
      await tapText(tester, 'Benim telefonum');
      await tapText(tester, 'İkincisini seç');
      await search(tester, 'iPhone 15');
      await tapText(tester, 'Apple iPhone 15');
      await tapText(tester, 'Sonucu kopyala');

      expect(copied.single, contains('Google Pixel 8'));
      expect(copied.single, contains('Apple iPhone 15'));
      expect(copied.single, contains('tahmin'));
      expect(copied.single, isNot(contains('Gizli Ad')));
    });

    testWidgets('fits 320 px with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openCompare(tester, {'pc.build': _pc});
      tester.view.physicalSize = const Size(320, 2000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Cihazlarım order', () {
    testWidgets('results button sits in the status box, ready-made below', (
      tester,
    ) async {
      await pumpApp(tester, prefs: await prefsWith({'pc.build': _pc}));
      await openTab(tester, 'Cihazlarım');
      expect(
        find.descendant(
          of: find.byType(Notice),
          matching: find.text('Sonuçları gör'),
        ),
        findsOneWidget,
      );
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      final ready = top('Hazır sistem seç (isteğe bağlı)');
      expect(top('Sonuçları gör'), lessThan(top('AMD Ryzen 5 5600')));
      expect(ready, greaterThan(top('Diğer parçalar')));
      expect(ready, lessThan(top('Temizle')));
    });

    testWidgets('without parts the ready-made card stays on top', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, 'Cihazlarım');
      expect(
        tester.getTopLeft(find.text('Hazır sistem seç (isteğe bağlı)')).dy,
        lessThan(tester.getTopLeft(find.text('İşlemci').first).dy),
      );
      expect(find.text('Sonuçları gör'), findsNothing);
    });
  });

  testWidgets('new everyday texts', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Sonuçlar');
    expect(
      find.text(
        'Parça bilmen şart değil. Laptopunun ya da hazır bilgisayarının '
        'adını seç, ne kadar iyi olduğunu söyleyelim.',
      ),
      findsOneWidget,
    );
    await openTab(tester, 'Daha fazla');
    expect(find.text('Almadan önce bak. Hiçbir şey kaydedilmez.'), findsOne);
  });

  for (final mode in ['dark', 'light']) {
    testWidgets('home: one filled button, the rest share one icon colour '
        '($mode)', (tester) async {
      await pumpApp(
        tester,
        prefs: await prefsWith({'pc.build': _pc, 'theme.mode': mode}),
      );
      final tiles = tester
          .widgetList<BigChoiceTile>(find.byType(BigChoiceTile))
          .toList();
      expect(tiles.where((t) => t.filled).single.label, 'Cihazım iyi mi?');
      final rest = tiles.where((t) => !t.filled).map((t) => t.color).toSet();
      final palette = mode == 'dark' ? AppPalette.dark : AppPalette.light;
      expect(rest, {palette.accentAlt});
    });
  }

  testWidgets('the advice list can be copied', (tester) async {
    final copied = _clipboard(tester);
    await pumpApp(tester);
    await tapText(tester, 'Bana bilgisayar öner');
    await tapText(tester, 'İnternet, ofis ve ders');
    await tapText(tester, 'Devam');
    await tapText(tester, 'Devam');
    await tapText(tester, 'Önerileri göster');
    await tapText(tester, 'Listeyi kopyala');

    expect(copied.single, contains('kaba tahmin, mağaza fiyatı değil'));
    expect(copied.single, contains('30.12.2026'));
    expect(copied.single, contains('En uygun'));
    expect(
      find.text('Liste kopyalandı. Bilen birine gönderip sorabilirsin.'),
      findsOneWidget,
    );
  });

  group('wide website panel', () {
    test('only the website, from 1000 px', () {
      expect(showIntroPanel(isWeb: true, width: 1000), isTrue);
      expect(showIntroPanel(isWeb: true, width: 999), isFalse);
      expect(showIntroPanel(isWeb: false, width: 1600), isFalse);
    });

    testWidgets('sits left of the phone frame', (tester) async {
      _screen(tester, 1280, 800);
      await tester.pumpWidget(_framed(isWeb: true));
      expect(find.text(_headline), findsOneWidget);
      expect(
        tester.getTopRight(find.byType(WebIntroPanel)).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text('uygulama')).dx),
      );
    });

    testWidgets('does not overflow a low window with large text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      _screen(tester, 1000, 480);
      await tester.pumpWidget(_framed(isWeb: true));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is absent in narrow windows and store apps', (tester) async {
      _screen(tester, 900, 800);
      await tester.pumpWidget(_framed(isWeb: true));
      expect(find.byType(WebIntroPanel), findsNothing);
      _screen(tester, 1600, 900);
      await tester.pumpWidget(_framed(isWeb: false));
      expect(find.byType(WebIntroPanel), findsNothing);
    });
  });
}
