import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/saved_devices.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/grade_seal.dart';
import 'package:darbogaz/core/widgets/plain_verdict_card.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';
import 'package:darbogaz/features/performance/next_step.dart';
import 'package:darbogaz/features/performance/result_text.dart';

import 'support.dart';

final _catalog = PartCatalog.seed();

PcBuild _build(List<String> ids) =>
    ids.fold(const PcBuild(), (b, id) => b.withPart(_catalog.byId(id)!));

class _Fixed extends BuildController {
  _Fixed(this.ids);

  final List<String> ids;

  @override
  PcBuild build() => _build(ids);
}

BuildController Function() _pc(List<String> ids) =>
    () => _Fixed(ids);

const _great = ['r5-5600', 'rtx-4090'];
const _weak = ['r7-9800x3d', 'gtx-1650'];
const _buyFirst = 'Parça alacaksan önce şuna bak: ';
const _buyNothing =
    'Şimdilik parça alma. Belirgin fark yaratacak uyumlu bir parça bulamadık.';

/// The advice for [build] as the results page works it out.
({String text, PlainVerdict verdict, GeneralUpgradeAdvice advice}) _advise(
  PcBuild build, {
  Grade overall = Grade.ok,
  Resolution resolution = Resolution.p1080,
}) {
  final advice = const UpgradeAdvisor().adviseGeneral(
    build: build,
    catalog: _catalog,
    resolution: resolution,
  );
  final verdict = pcVerdict(advice.current, cpu: build.cpu!);
  return (
    text: nextStep(
      overall: overall,
      build: build,
      upgrade: verdict.upgrade,
      options: advice.options,
    ),
    verdict: verdict,
    advice: advice,
  );
}

Future<void> _pumpCard(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: child),
    ),
  ),
);

double _ringValue(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(GradeSeal),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((p) => p.painter)
    .whereType<GradeRingPainter>()
    .single
    .filled;

void main() {
  test('huge gains are told as "times faster", never as %559', () {
    expect(speedUpText(35.4), 'tahminen %35 hızlanır');
    expect(speedUpText(100), 'yaklaşık 2 kat hızlı çalışır');
    expect(speedUpText(559), 'yaklaşık 7 kat hızlı çalışır');
  });

  group('grade seal', () {
    testWidgets('fills up to the dots of the grade', (tester) async {
      for (final g in Grade.values) {
        await _pumpCard(tester, GradeSeal(key: ValueKey(g), grade: g));
        expect(_ringValue(tester), 0, reason: g.word);
        await tester.pumpAndSettle();
        expect(_ringValue(tester), g.dots, reason: g.word);
        expect(find.text('Genel: ${g.word}'), findsOneWidget);
      }
    });

    testWidgets('starts full when motion is reduced', (tester) async {
      await _pumpCard(
        tester,
        const GradeSeal(grade: Grade.ok),
        reduceMotion: true,
      );
      expect(_ringValue(tester), Grade.ok.dots);
    });

    testWidgets('is read as one sentence', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpCard(tester, const GradeSeal(grade: Grade.ok));
      expect(
        tester.getSemantics(find.byType(GradeSeal)),
        matchesSemantics(label: 'Genel not: İdare eder, 3 üzerinden 2'),
      );
      handle.dispose();
    });

    testWidgets('PC, phone and watch show it, parts that do not fit do not', (
      tester,
    ) async {
      await pumpApp(tester, build: _pc(_great));
      await openTab(tester, 'Sonuçlar');
      expect(find.byType(GradeSeal), findsOneWidget);
      expect(find.byType(VerdictChip), findsNothing);

      for (final prefs in [
        {
          'device.kind': 'phone',
          'phone.selection': ['pixel-8', 'tensor-g3', '8'],
        },
        {
          'device.kind': 'watch',
          'watch.selection': ['aw-s10', 'iphone-15-pro'],
        },
      ]) {
        await tester.pumpWidget(const SizedBox());
        await pumpApp(tester, prefs: await prefsWith(prefs));
        await openTab(tester, 'Sonuçlar');
        expect(find.byType(GradeSeal), findsOneWidget, reason: '$prefs');
        expect(find.text(kNextStepTitle), findsNothing, reason: '$prefs');
      }

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, build: _pc([..._great, 'msi-b650-tomahawk']));
      await openTab(tester, 'Sonuçlar');
      expect(find.text('Bu parçalar birlikte çalışmaz'), findsOneWidget);
      expect(find.byType(GradeSeal), findsNothing);
      expect(find.text(kNextStepTitle), findsNothing);
      expect(find.text('Sonucu kopyala'), findsNothing);
    });
  });

  testWidgets('the buying tip shows only where it is asked for', (
    tester,
  ) async {
    const verdict = PlainVerdict(
      title: 'Başlık',
      detail: 'Açıklama.',
      tip: 'İpucu.',
      tone: Tone.good,
    );
    await _pumpCard(tester, const PlainVerdictCard(verdict: verdict));
    expect(find.textContaining('İpucu.'), findsNothing);
    await _pumpCard(
      tester,
      const PlainVerdictCard(verdict: verdict, showTip: true),
    );
    expect(find.text('Açıklama. İpucu.'), findsOneWidget);
  });

  group('next step', () {
    test('a very good PC needs nothing', () {
      expect(
        _advise(_build(_great), overall: Grade.great).text,
        'Bir şey yapmana gerek yok. Bilgisayarın işini görüyor.',
      );
    });

    test('a laptop is told what can be done, never to buy a part', () {
      final laptops = [
        for (final s in kPrebuilts)
          if (s.isLaptop) s.variants.first,
      ];
      expect(laptops, isNotEmpty);
      for (final v in laptops) {
        final build = buildFromVariant(_catalog, v);
        expect(
          _advise(build).text,
          'Dizüstünde işlemci ve ekran kartı değişmez. Oyun oynarken şarja '
          'tak ve performans modunu aç.',
          reason: '${v.cpuId} ${v.gpuId}',
        );
      }
    });

    test('one memory module: add a second one first', () {
      final single = _catalog.rams.firstWhere(
        (r) => r.moduleCount == 1 && r.formFactor == RamFormFactor.dimm,
      );
      expect(
        _advise(_build([..._weak, single.id])).text,
        'Önce aynısından bir RAM daha tak. En kolay adım bu.',
      );
    });

    test('says so when the power supply has to change too', () {
      final psu = _catalog.psus.reduce((a, b) => a.watts < b.watts ? a : b);
      final a = _advise(_build([..._weak, psu.id]));
      final psuFits = a.advice.options.where((o) => !o.needsPsuUpgrade);
      expect(psuFits.length, lessThan(a.advice.options.length));
      expect(a.text, startsWith(_buyFirst));
      expect(
        a.text,
        endsWith(' Bunun için güç kaynağını da değiştirmen gerekir.'),
      );
    });

    test('no useful part: do not buy', () {
      expect(_advise(_build(['r7-5800x3d', 'rtx-4090'])).text, _buyNothing);
    });

    test('never contradicts the verdict, for every kind of PC', () {
      final cpus = _catalog.cpus.where((c) => !isSolderedCpu(c)).toList();
      final gpus = _catalog.gpus.where((g) => !isLaptopGpu(g)).toList();
      var bought = 0;
      var skipped = 0;
      for (final cpu in cpus) {
        for (final (i, gpu) in gpus.indexed) {
          final build = PcBuild(cpu: cpu, gpu: gpu);
          final a = _advise(
            build,
            resolution: Resolution.values[i % Resolution.values.length],
          );
          final v = a.verdict;
          final why = '${cpu.id} + ${gpu.id}: "${v.title}" / "${a.text}"';
          if (!a.text.startsWith(_buyFirst)) {
            skipped++;
            expect(a.text, _buyNothing, reason: why);
            continue;
          }
          bought++;
          final same = a.advice.options.where(
            (o) => o.part.category == v.upgrade,
          );
          final best = same.reduce(
            (x, y) => y.gainPercent > x.gainPercent ? y : x,
          );
          expect(
            a.text,
            '$_buyFirst${best.part.displayName}. Oyunlar '
            '${speedUpText(best.gainPercent)}.',
            reason: why,
          );
          // The part named by the verdict is the one to buy.
          expect(
            best.part.category,
            v.title.startsWith('İşlemcin') ||
                    v.title.contains('ekran kartın daha fazlasını')
                ? PartCategory.cpu
                : PartCategory.gpu,
            reason: why,
          );
          expect(v.title, isNot(contains('normal')), reason: why);
          expect(
            partConflicts(
              const CompatibilityChecker().check(build.withPart(best.part)),
            ),
            isEmpty,
            reason: why,
          );
        }
      }
      expect(bought, greaterThan(1000));
      expect(skipped, greaterThan(0));
    });

    testWidgets('one short card under the grades, only for a PC', (
      tester,
    ) async {
      await pumpApp(tester, build: _pc(_weak));
      await openTab(tester, 'Sonuçlar');
      expect(find.text(kNextStepTitle), findsOneWidget);
      expect(find.textContaining(_buyFirst), findsOneWidget);
      // The verdict above does not say the same thing again.
      expect(find.textContaining('En çok fark'), findsNothing);
      expect(
        tester.getTopLeft(find.text(kNextStepTitle)).dy,
        greaterThan(tester.getTopLeft(find.text('Notların')).dy),
      );
    });
  });

  group('copy the result', () {
    test('text for each device', () {
      expect(
        resultText(
          kind: DeviceKind.pc,
          model: 'AMD Ryzen 5 5600 + NVIDIA GeForce RTX 4090',
          overall: Grade.great,
          grades: const [
            (subject: 'Oyunlar', grade: Grade.great),
            (subject: 'Ödev ve programlar', grade: Grade.ok),
          ],
        ),
        "TrueRig'e göre bilgisayarım: Çok iyi\n"
        'AMD Ryzen 5 5600 + NVIDIA GeForce RTX 4090\n'
        'Oyunlar: Çok iyi\n'
        'Ödev ve programlar: İdare eder\n'
        'Bunlar tahmindir, ölçüm değil.',
      );
      String firstLine(DeviceKind kind) => resultText(
        kind: kind,
        model: 'x',
        overall: Grade.weak,
        grades: const [],
      ).split('\n').first;
      expect(firstLine(DeviceKind.phone), "TrueRig'e göre telefonum: Zayıf");
      expect(firstLine(DeviceKind.watch), "TrueRig'e göre saatim: Zayıf");
    });

    testWidgets('the button copies the model, never the given name', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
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
      await pumpApp(
        tester,
        prefs: await prefsWith({
          'pc.build': _great,
          'devices.saved':
              '{"pc":{"a":0,"l":[{"n":"Ayşe","d":["","0","r5-5600",'
              '"rtx-4090"]}]}}',
        }),
      );
      await openTab(tester, 'Sonuçlar');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GradeSeal)),
      );
      expect(
        container.read(savedDevicesProvider.notifier).labelOf(DeviceKind.pc, 0),
        'Ayşe',
      );
      await tapText(tester, 'Sonucu kopyala');
      expect(
        find.text('Sonuç kopyalandı. İstediğin yere yapıştır.'),
        findsOneWidget,
      );
      expect(copied, contains('Ryzen 5 5600 + '));
      expect(copied, contains('Oyunlar: Çok iyi'));
      expect(copied, isNot(contains('Ayşe')));
    });
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final parts in [_great, _weak]) {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, build: _pc(parts));
      tester.view.physicalSize = const Size(320, 2400);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Ana Sayfa $parts');
      await openTab(tester, 'Sonuçlar');
      expect(find.byType(GradeSeal), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Sonuçlar $parts');
    }
  });

  testWidgets('light theme: the seal is readable', (tester) async {
    final handle = tester.ensureSemantics();
    for (final g in Grade.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: PlainVerdictCard(
              verdict: const PlainVerdict(
                title: 'Başlık',
                detail: 'Açıklama.',
                tone: Tone.good,
              ),
              grade: g,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    handle.dispose();
  });
}
