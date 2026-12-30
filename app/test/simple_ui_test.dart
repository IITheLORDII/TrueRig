import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/app_controls.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/features/advisor/advisor_page.dart';
import 'package:darbogaz/features/builder/build_visual.dart';
import 'package:darbogaz/features/compare/compare_page.dart';
import 'package:darbogaz/features/performance/karne_page.dart';
import 'package:darbogaz/features/performance/performance_page.dart';
import 'package:darbogaz/features/device/device_page.dart';

import 'support.dart';

/// Ryzen 5 5600 + RTX 3060 12 GB + 32 GB DDR4: an ordinary gaming PC.
class _GamingPc extends BuildController {
  @override
  PcBuild build() {
    final c = PartCatalog.seed();
    return PcBuild(
      cpu: c.byId('r5-5600')! as Cpu,
      gpu: c.byId('rtx-3060-12')! as Gpu,
      ram: c.byId('kingston-ddr4-3200-32')! as Ram,
    );
  }
}

/// Words a child should not meet on the simple screens.
final _jargon = RegExp(
  r'FPS|1080p|1440p|\b4K\b|VRAM|MPN|token|darboğaz',
  caseSensitive: false,
);

/// The one technical label the user asked to keep as it is.
const _aiLabel = 'Yapay zekâ (LLM-local)';

void _expectEverydayWords(WidgetTester tester, String screen, [Finder? in_]) {
  final texts = in_ == null
      ? find.byType(RichText)
      : find.descendant(of: in_, matching: find.byType(RichText));
  for (final e in texts.evaluate()) {
    final text = (e.widget as RichText).text.toPlainText();
    final rest = text.replaceAll(_aiLabel, '');
    expect(_jargon.hasMatch(rest), isFalse, reason: '$screen: "$text"');
    expect(rest.contains('LLM'), isFalse, reason: '$screen: "$text"');
  }
}

final _segmented = find.byWidgetPredicate((w) => w is AppSegmented);

void main() {
  testWidgets('Ana Sayfa: four big buttons and nothing that repeats them', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(BigChoiceTile), findsNWidgets(4));
    for (final t in [
      'Cihazım iyi mi?',
      'Hangisi daha iyi?',
      'Bilgisayarımı topla',
      'Bana bilgisayar öner',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    for (final gone in [
      'PC toplamaya başla',
      'Bilgisayarı ne için alıyorsun?',
      'NE ÖĞRENMEK İSTERSİN?',
      'Kaydetmeden dene',
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('the big buttons show live state', (tester) async {
    await pumpApp(tester);
    expect(find.text('Cihazını ekle, notunu gör'), findsOneWidget);
    expect(find.text('Parçaları tek tek seç'), findsOneWidget);
  });

  testWidgets('with a PC the buttons show its grade and build progress', (
    tester,
  ) async {
    await pumpApp(tester, build: _GamingPc.new);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            RegExp(r'^PC · (Çok iyi|İdare eder|Zayıf)$').hasMatch(w.data ?? ''),
      ),
      findsOneWidget,
    );
    expect(find.text('3/4 ana parça seçili'), findsOneWidget);
  });

  testWidgets('each big button leads straight to its place', (tester) async {
    await pumpApp(tester, build: _GamingPc.new);
    for (final (label, page) in [
      ('Cihazım iyi mi?', KarnePage),
      ('Hangisi daha iyi?', ComparePage),
      ('Bilgisayarımı topla', DevicesPage),
      ('Bana bilgisayar öner', AdvisorPage),
    ]) {
      await tapText(tester, label);
      expect(find.byType(page), findsOneWidget, reason: label);
      await openTab(tester, 'Ana Sayfa');
    }
  });

  testWidgets('simple screens use everyday words', (tester) async {
    await pumpApp(tester, build: _GamingPc.new);
    _expectEverydayWords(tester, 'Ana Sayfa');
    await openTab(tester, 'Sonuçlar');
    _expectEverydayWords(tester, 'Sonuçlar');
    await openTab(tester, 'Cihazlarım');
    _expectEverydayWords(tester, 'Cihazlarım', find.byType(BuildVisual));
  });

  testWidgets('Karne: grades first, technical controls in the details', (
    tester,
  ) async {
    await pumpApp(tester, build: _GamingPc.new);
    await openTab(tester, 'Sonuçlar');
    for (final t in ['Notların', 'Oyunlar', 'Ödev ve programlar', _aiLabel]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    final grades = find.byWidgetPredicate(
      (w) =>
          w is Text &&
          const ['Çok iyi', 'İdare eder', 'Zayıf'].contains(w.data),
    );
    expect(grades, findsNWidgets(3));
    expect(_segmented, findsNothing);
    expect(find.text('1080p'), findsNothing);

    await tapText(tester, 'Ayrıntıları gör');
    expect(find.byType(KarneDetailsPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byTooltip('Geri'), findsWidgets);
    expect(_segmented, findsWidgets);
    expect(find.text(_aiLabel), findsOneWidget); // the section switch
  });

  testWidgets('"Daha fazla" holds what is not needed every day', (
    tester,
  ) async {
    await pumpApp(tester);
    final bar = find.byType(NavigationBar);
    expect(
      find.descendant(of: bar, matching: find.text('Karşılaştır')),
      findsNothing,
    );
    await openTab(tester, 'Daha fazla');
    for (final t in [
      'Hangisi daha iyi?',
      'Bana bilgisayar öner',
      'Kaydetmeden dene',
      'Profil ve ayarlar',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Nasıl kullanılır?'), findsNothing);
    // Only buttons, all of the same kind.
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(NavCard), findsNWidgets(4));

    await tapText(tester, 'Kaydetmeden dene');
    for (final t in ['Model gez', 'PC topla', 'Karşılaştır']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byType(NavigationBar), findsOneWidget);
    await tap(tester, find.byTooltip('Geri'));

    await tapText(tester, 'Hangisi daha iyi?');
    expect(find.byType(ComparePage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byTooltip('Geri'), findsWidgets);
  });

  testWidgets('Karşılaştır works without a device of your own', (tester) async {
    await pumpApp(tester);
    await tapText(tester, 'Hangisi daha iyi?');
    await tapText(tester, 'Telefon');
    await tap(tester, find.text('Cihaz seç').first); // left side
    expect(find.text('Benim telefonum (henüz eklenmedi)'), findsOneWidget);
    await tapText(tester, 'Başka bir telefon seç');
    await search(tester, 'iPhone 15 Pro');
    await tapText(tester, 'Apple iPhone 15 Pro');
    expect(find.text('Birinci'), findsOneWidget);
    await tap(tester, find.text('Cihaz seç').first); // right side
    await search(tester, 'Pixel 8');
    await tapText(tester, 'Google Pixel 8');
    expect(find.text('Kim önde?'), findsOneWidget);
    expect(find.textContaining('Benim:'), findsNothing);
    expect(find.textContaining('Birinci: '), findsOneWidget);
    expect(find.textContaining('İkinci: '), findsOneWidget);
  });

  testWidgets('the left side can be my device or another one', (tester) async {
    await pumpApp(
      tester,
      prefs: await prefsWith({
        'device.kind': 'phone',
        'phone.selection': ['pixel-8', 'tensor-g3', '8'],
      }),
    );
    await tapText(tester, 'Hangisi daha iyi?');
    // My saved phone is not filled in by itself.
    expect(find.text('Google Pixel 8'), findsNothing);
    await tap(tester, find.text('Cihaz seç').first);
    await tap(tester, find.textContaining('Benim telefonum:'));
    expect(find.text('Benim'), findsOneWidget);
    expect(find.text('Google Pixel 8'), findsWidgets);
    await tapText(tester, 'Cihaz seç'); // right side
    await search(tester, 'iPhone 15');
    await tapText(tester, 'Apple iPhone 15');
    expect(find.textContaining('Benim: '), findsOneWidget);

    await tap(tester, find.text('Google Pixel 8').first);
    await tapText(tester, 'Başka bir telefon seç');
    await search(tester, 'iPhone 15 Pro');
    await tapText(tester, 'Apple iPhone 15 Pro');
    expect(find.text('Birinci'), findsOneWidget);
    expect(find.text('Apple iPhone 15 Pro'), findsWidgets);
  });

  testWidgets('the big buttons fit a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    tester.view.physicalSize = const Size(320, 2000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final e in find.byType(BigChoiceTile).evaluate()) {
      final size = tester.getSize(find.byWidget(e.widget));
      expect(size.height, greaterThanOrEqualTo(kBigTileHeight));
    }
  });
}
