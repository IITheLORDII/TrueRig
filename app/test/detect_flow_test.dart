import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:darbogaz/app.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/saved_devices.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/widgets/buttons.dart';
import 'package:darbogaz/features/detect/detect_page.dart';
import 'package:darbogaz/features/detect/detection_controller.dart';
import 'package:perf_engine/perf_engine.dart';

import 'support.dart';

String _code(Map<String, Object?> json) =>
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

final _laptop = _code({
  'v': 1,
  'cpu': '12th Gen Intel(R) Core(TM) i5-12450H',
  'cores': 8,
  'threads': 12,
  'gpus': ['NVIDIA GeForce GTX 1650', 'Intel(R) UHD Graphics'],
  'ram': [
    {'gb': 16, 'mts': 3200, 'type': 26},
    {'gb': 16, 'mts': 3200, 'type': 26},
  ],
  'board': 'CASPER BILGISAYAR SISTEMLERI NLAK 001',
});

/// What a browser tells: the card and the thread count, no processor name.
DetectionState _browser({int threads = 12, String gpu = 'GeForce RTX 3060'}) =>
    DetectionState(
      result: HardwareDetector(HardwareMatcher(PartCatalog.seed())).resolve(
        HardwareReport(gpuNames: [gpu], threads: threads, source: 'browser'),
      ),
    );

class _Seen extends DetectionController {
  _Seen(this.seen);

  final DetectionState seen;

  @override
  DetectionState? build() => seen;
}

void main() {
  Future<ProviderContainer> pump(WidgetTester tester, {String? code}) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: DetectPage(initialCode: code),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('helper code from the URL is applied and resolved', (
    tester,
  ) async {
    final c = await pump(tester, code: _laptop);
    expect(find.text('Tam algılama'), findsOneWidget);
    expect(find.text('Intel Core i5-12450H'), findsOneWidget);
    expect(find.text('NVIDIA GeForce GTX 1650'), findsOneWidget);
    expect(c.read(detectionProvider)?.build.ram?.totalGb, 32);
  });

  testWidgets('store apps hide the Windows helper (web-only feature)', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Tam algılama (Windows)'), findsNothing);
    expect(find.textContaining('web sürümünü'), findsOneWidget);
  });

  test('malformed helper codes are rejected without throwing', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(detectionProvider.notifier);
    expect(ctrl.detectFromCode('bozuk-kod'), isFalse);
    expect(c.read(detectionProvider), isNull);
  });

  test('applyToBuild replaces the build and sets the screen resolution', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final ctrl = c.read(detectionProvider.notifier);
    expect(ctrl.detectFromCode(_laptop), isTrue);
    c
        .read(buildProvider.notifier)
        .setPart(c.read(catalogProvider).byId('rtx-4090')!);
    ctrl.applyToBuild();
    final build = c.read(buildProvider);
    expect(build.gpu?.id, 'gtx-1650');
    expect(build.cpu?.id, 'i5-12450h');
  });

  test('suggested resolution follows physical screen width', () {
    DetectionState s(int w) => DetectionState(
      result: DetectionResult(
        report: HardwareReport(screenWidth: w, screenHeight: 1),
        build: const PcBuild(),
        cpuCandidates: const [],
        unmatched: const [],
      ),
    );
    expect(s(1920).suggestedResolution, Resolution.p1080);
    expect(s(2560).suggestedResolution, Resolution.p1440);
    expect(s(3840).suggestedResolution, Resolution.p2160);
  });

  Future<ProviderContainer> saved(Map<String, Object> values) async {
    final prefs = await prefsWith(values);
    final c = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    )..listen(savedDevicesProvider, (_, _) {});
    addTearDown(c.dispose);
    return c;
  }

  test('detection adds a new PC and keeps the saved one', () async {
    final c = await saved({
      'pc.build': ['r5-5600', 'rtx-3060-12'],
      'pc.prebuilt': ['Casper Excalibur G770', '1'],
    });
    final ctrl = c.read(detectionProvider.notifier)..detectFromCode(_laptop);
    ctrl.applyToBuild();
    List<SavedDevice> pcs() => c.read(savedDevicesProvider).of(DeviceKind.pc);
    expect(pcs(), hasLength(2));
    expect(pcs().first.data, containsAll(['r5-5600', 'rtx-3060-12']));
    expect(pcs().first.data.first, 'Casper Excalibur G770');
    expect(c.read(buildProvider).cpu?.id, 'i5-12450h');
    // The old ready-made name does not stick to the new PC.
    expect(c.read(prebuiltProvider), isNull);

    ctrl.applyToBuild(); // the same PC again is not a third one
    expect(pcs(), hasLength(2));
  });

  test('detection fills an empty slot in place', () async {
    final c = await saved({});
    c.read(detectionProvider.notifier)
      ..detectFromCode(_laptop)
      ..applyToBuild();
    expect(c.read(savedDevicesProvider).of(DeviceKind.pc), hasLength(1));
  });

  Future<ProviderContainer> pumpSeen(
    WidgetTester tester,
    DetectionState seen,
  ) async {
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await prefsWith({});
    final c = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        detectionProvider.overrideWith(() => _Seen(seen)),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const DarbogazApp()),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(NavigationBar))).push('/detect');
    await tester.pumpAndSettle();
    return c;
  }

  PrimaryButton analyse(WidgetTester tester) => tester.widget(
    find.widgetWithText(PrimaryButton, 'Bu sistemle analiz et'),
  );

  testWidgets('no analysis before the processor is chosen', (tester) async {
    final c = await pumpSeen(tester, _browser());
    expect(analyse(tester).onPressed, isNull);
    expect(find.text('Önce işlemcini seç.'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing); // far too many
    await tapText(tester, 'İşlemcimi nasıl bulurum?');
    expect(find.textContaining('Hakkında'), findsOneWidget);

    await tapText(tester, 'İşlemcimi listeden seç');
    await search(tester, '5600');
    await tapText(tester, 'AMD Ryzen 5 5600');
    expect(c.read(detectionProvider)?.build.cpu?.id, 'r5-5600');
    expect(find.text('Önce işlemcini seç.'), findsNothing);
    expect(analyse(tester).onPressed, isNotNull);
    expect(find.text('İşlemciyi değiştir'), findsOneWidget);
  });

  testWidgets('a few candidates are shown as chips', (tester) async {
    final seen = _browser(threads: 2);
    final few = DetectionState(
      result: DetectionResult(
        report: seen.result.report,
        build: seen.result.build,
        cpuCandidates: PartCatalog.seed()
            .byCategory(PartCategory.cpu)
            .cast<Cpu>()
            .take(3)
            .toList(),
        unmatched: const [],
      ),
    );
    await pumpSeen(tester, few);
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    await tap(tester, find.byType(ChoiceChip));
    expect(analyse(tester).onPressed, isNotNull);
    expect(find.byType(ChoiceChip), findsNWidgets(3)); // can change it
  });

  testWidgets('an unlisted card says how to go on', (tester) async {
    await pumpSeen(tester, _browser(gpu: 'NVIDIA GeForce RTX 9999'));
    expect(find.textContaining('henüz listede yok'), findsOneWidget);
    expect(find.textContaining('Adı en yakın modeli'), findsOneWidget);
  });

  testWidgets('the Windows tool is reachable after a detection', (
    tester,
  ) async {
    final c = await pumpSeen(tester, _browser());
    await tapText(tester, 'Windows aracıyla tam algıla');
    expect(c.read(detectionProvider), isNull);
    expect(find.text('Tam algılama (Windows)'), findsOneWidget);
    expect(find.textContaining('ekran kartı, RAM ve anakart'), findsNothing);
    await tapText(tester, 'Bu araç güvenli mi?');
    expect(find.textContaining('ekran kartı, RAM ve anakart'), findsOneWidget);

    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text']);
        }
        return null;
      },
    );
    await tapText(tester, 'Komutu kopyala');
    expect(copied, [
      r'powershell -NoProfile -ExecutionPolicy Bypass -File '
          r'"%USERPROFILE%\Downloads\detect.ps1"',
    ]);
    expect(find.text('Komut kopyalandı.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _laptop);
    await tapText(tester, 'Kodu uygula');
    expect(find.text('Tam algılama'), findsOneWidget);
    await tapText(tester, 'Yeniden algıla');
    expect(c.read(detectionProvider), isNull);
  });

  testWidgets('the code does not stay in the address', (tester) async {
    await pumpApp(tester);
    final router = GoRouter.of(tester.element(find.byType(NavigationBar)))
      ..go('/detect?hw=$_laptop');
    await tester.pumpAndSettle();
    expect(find.text('Intel Core i5-12450H'), findsOneWidget);
    expect(router.state.uri.toString(), '/detect');

    // A second code while the page is open replaces the first result.
    final other = _code({
      'v': 1,
      'cpu': 'AMD Ryzen 5 5600 6-Core Processor',
      'gpus': ['NVIDIA GeForce RTX 3060'],
    });
    router.go('/detect?hw=$other');
    await tester.pumpAndSettle();
    expect(find.text('AMD Ryzen 5 5600'), findsOneWidget);
    expect(router.state.uri.toString(), '/detect');
  });

  testWidgets('detecting a saved PC again updates it, never copies it', (
    tester,
  ) async {
    final c = await pump(tester, code: _laptop);
    int slots() => c.read(savedDevicesProvider).of(DeviceKind.pc).length;
    final apply = c.read(detectionProvider.notifier).applyToBuild;
    apply();
    final catalog = c.read(catalogProvider);
    final box = catalog.byCategory(PartCategory.pcCase).first;
    c.read(buildProvider.notifier).setPart(box);
    apply(); // a part added by hand stays
    expect(slots(), 1);
    expect(c.read(buildProvider).pcCase?.id, box.id);

    c.read(savedDevicesProvider.notifier).addNew(DeviceKind.pc);
    c.read(buildProvider.notifier).setPart(catalog.byId('r5-5600')!);
    apply(); // from another PC: opens the saved one
    expect(slots(), 2);
    expect(c.read(buildProvider).cpu?.id, 'i5-12450h');
    expect(c.read(buildProvider).pcCase?.id, box.id);
  });

  testWidgets('a PC with unknown built-in graphics is not copied either', (
    tester,
  ) async {
    final c = await pump(
      tester,
      code: _code({
        'v': 1,
        'cpu': '12th Gen Intel(R) Core(TM) i5-12400',
        'gpus': ['Intel(R) UHD Graphics 730'],
      }),
    );
    expect(c.read(detectionProvider)!.build.gpu, isNull);
    final apply = c.read(detectionProvider.notifier).applyToBuild;
    apply();
    apply();
    // The user then picks a card; detecting again keeps it.
    final card = c.read(catalogProvider).byId('rtx-3060-12')!;
    c.read(buildProvider.notifier).setPart(card);
    apply();
    expect(c.read(savedDevicesProvider).of(DeviceKind.pc), hasLength(1));
    expect(c.read(buildProvider).gpu?.id, card.id);
  });
}
