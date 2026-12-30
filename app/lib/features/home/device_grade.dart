import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';

/// Local AI defaults, the same ones the "Yapay zekâ (LLM-local)" section
/// starts with.
const Quantization _llmQuant = Quantization.q4km;
const int _llmContext = 8192;

typedef PcGrades = ({Grade games, Grade programs, Grade llm});
typedef PhoneGrades = ({Grade games, Grade usage, Grade battery});

/// [fit] is null while no phone is known to pair the watch with.
typedef WatchGrades = ({Grade? fit, Grade battery});

/// The subject grades of the PC; null until it has a processor and a
/// graphics card, and while its parts do not fit together.
final pcGradesProvider = Provider<PcGrades?>((ref) {
  final general = ref.watch(generalBottleneckProvider);
  if (general == null || ref.watch(partConflictsProvider).isNotEmpty) {
    return null;
  }
  final build = ref.watch(buildProvider);
  const apps = AppEstimator();
  const ai = LlmEstimator();
  return (
    games: gradeForFps(typicalFps(general.perGame)),
    programs: gradeForApps([for (final a in kApps) apps.estimate(a, build)]),
    llm: gradeForLlm([
      for (final m in kLlmModels)
        ai.estimate(
          model: m,
          quant: _llmQuant,
          cpu: build.cpu,
          gpu: build.gpu,
          ram: build.ram,
          contextTokens: _llmContext,
        ),
    ]),
  );
});

final phoneGradesProvider = Provider<PhoneGrades?>((ref) {
  final spec = ref.watch(phoneSpecProvider);
  if (spec == null) return null;
  final insights = const PhoneInsightEstimator().analyze(
    spec,
    currentYear: DateTime.now().year,
  );
  return (
    games: gradeForPhoneTier(const PhoneEstimator().summarize(spec).tier),
    usage: gradeForUsage(insights.usage),
    battery: gradeForBatteryHours(insights.screenOnHours),
  );
});

final watchGradesProvider = Provider<WatchGrades?>((ref) {
  final report = ref.watch(watchReportProvider);
  if (report == null) return null;
  return (
    fit: gradeForWatchFit(report),
    battery: gradeForWatchBattery(report.batteryDays),
  );
});

/// The overall grade of the device of a kind, made from its subject grades.
/// Ana Sayfa and Sonuçlar both show this one; null when there is none.
final overallGradeProvider = Provider.family<Grade?, DeviceKind>((ref, kind) {
  final List<Grade?>? grades = switch (kind) {
    DeviceKind.pc => switch (ref.watch(pcGradesProvider)) {
      null => null,
      final g => [g.games, g.programs, g.llm],
    },
    DeviceKind.phone => switch (ref.watch(phoneGradesProvider)) {
      null => null,
      final g => [g.games, g.usage, g.battery],
    },
    DeviceKind.watch => switch (ref.watch(watchGradesProvider)) {
      null => null,
      final g => [g.fit, g.battery],
    },
  };
  return grades == null ? null : overallGrade(grades.nonNulls.toList());
});

/// Whether [kind] has been set up (read once, for tap handlers). A PC needs
/// both a processor and a graphics card.
bool deviceIsSet(WidgetRef ref, DeviceKind kind, {bool watch = false}) {
  if (kind == DeviceKind.pc) {
    final b = watch ? ref.watch(buildProvider) : ref.read(buildProvider);
    return b.cpu != null && b.gpu != null;
  }
  final Provider<Object?> p = kind == DeviceKind.phone
      ? phoneSpecProvider
      : watchReportProvider;
  return (watch ? ref.watch(p) : ref.read(p)) != null;
}

/// The device "Cihazım iyi mi?" talks about: the one shown last, else the
/// first one set up (PC, then phone, then watch); null when there is none.
DeviceKind? deviceToShow(WidgetRef ref, {bool watch = false}) {
  final active = watch
      ? ref.watch(activeDeviceProvider)
      : ref.read(activeDeviceProvider);
  if (deviceIsSet(ref, active, watch: watch)) return active;
  for (final k in DeviceKind.values) {
    if (deviceIsSet(ref, k, watch: watch)) return k;
  }
  return null;
}
