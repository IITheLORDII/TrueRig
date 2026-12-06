import 'package:flutter_test/flutter_test.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/widgets/common.dart';

AppEstimate _app(AppRating rating) => AppEstimate(
  app: kApps.first,
  score: 50,
  rating: rating,
  weakestComponent: 'İşlemci',
  componentScores: const {},
);

LlmEstimate _model(
  double tokensPerSecond, {
  LlmPlacement placement = LlmPlacement.fullGpu,
}) => LlmEstimate(
  model: kLlmModels.first,
  quant: Quantization.q4km,
  contextTokens: 8192,
  requiredGb: 5,
  placement: placement,
  gpuFraction: 1,
  tokensPerSecond: tokensPerSecond,
);

void main() {
  test('every grade has a word, a colour and dots', () {
    expect(Grade.values.map((g) => g.word), [
      'Çok iyi',
      'İdare eder',
      'Zayıf',
    ]);
    expect(Grade.values.map((g) => g.dots), [3, 2, 1]);
    expect(Grade.values.map((g) => g.tone), [Tone.good, Tone.warn, Tone.bad]);
  });

  test('games use the same 60 / 30 limits as the FPS words', () {
    expect(gradeForFps(60), Grade.great);
    expect(gradeForFps(59.9), Grade.ok);
    expect(gradeForFps(30), Grade.ok);
    expect(gradeForFps(29.9), Grade.weak);
  });

  test('programs: none struggling is great, up to a third is okay', () {
    final smooth = _app(AppRating.smooth);
    final adequate = _app(AppRating.adequate);
    final struggles = _app(AppRating.struggles);
    expect(gradeForApps([smooth, adequate, smooth]), Grade.great);
    expect(gradeForApps([smooth, smooth, struggles]), Grade.ok);
    expect(gradeForApps([smooth, struggles, struggles]), Grade.weak);
  });

  test('local AI: half usable is great, one usable is okay', () {
    final fast = _model(40);
    final slow = _model(3);
    final tooBig = _model(40, placement: LlmPlacement.doesNotFit);
    expect(gradeForLlm([fast, slow]), Grade.great);
    expect(gradeForLlm([fast, slow, slow]), Grade.ok);
    expect(gradeForLlm([slow, tooBig]), Grade.weak);
    expect(gradeForLlm(const []), Grade.weak);
  });

  test('phones: tier, everyday use and battery', () {
    expect(gradeForPhoneTier(PhoneTier.flagship), Grade.great);
    expect(gradeForPhoneTier(PhoneTier.upper), Grade.great);
    expect(gradeForPhoneTier(PhoneTier.mid), Grade.ok);
    expect(gradeForPhoneTier(PhoneTier.entry), Grade.weak);

    expect(gradeForUsage(const [UsageRating('a', 90), UsageRating('b', 60)]),
        Grade.great);
    expect(gradeForUsage(const [UsageRating('a', 50)]), Grade.ok);
    expect(gradeForUsage(const [UsageRating('a', 30)]), Grade.weak);

    expect(gradeForBatteryHours(8), Grade.great);
    expect(gradeForBatteryHours(5), Grade.ok);
    expect(gradeForBatteryHours(4.9), Grade.weak);
  });

  test('watches: fit with the phone and battery days', () {
    final catalog = MobileCatalog.seed();
    final watch = catalog.watch('aw-s10')!;
    const check = WatchCompatibility();
    expect(gradeForWatchFit(check.check(watch, null)), isNull);
    expect(
      gradeForWatchFit(check.check(watch, catalog.phone('galaxy-s24-ultra'))),
      Grade.weak,
    );
    expect(
      gradeForWatchFit(check.check(watch, catalog.phone('iphone-15-pro'))),
      isNot(Grade.weak),
    );

    expect(gradeForWatchBattery(2), Grade.great);
    expect(gradeForWatchBattery(1), Grade.ok);
    expect(gradeForWatchBattery(0.75), Grade.weak);
  });

  test('the overall grade follows the plain verdict colour', () {
    expect(gradeForTone(Tone.good), Grade.great);
    expect(gradeForTone(Tone.brand), Grade.ok);
    expect(gradeForTone(Tone.warn), Grade.ok);
    expect(gradeForTone(Tone.bad), Grade.weak);
  });
}
