import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';

/// The overall grade the Sonuçlar page gives a device, or null while that
/// device is not set up. Watches its providers, so call it from build.
Grade? deviceGrade(WidgetRef ref, DeviceKind kind) {
  switch (kind) {
    case DeviceKind.pc:
      final g = ref.watch(generalBottleneckProvider);
      return g == null ? null : gradeForTone(pcVerdict(g).tone);
    case DeviceKind.phone:
      final s = ref.watch(phoneSpecProvider);
      if (s == null) return null;
      final insights = const PhoneInsightEstimator().analyze(
        s,
        currentYear: DateTime.now().year,
      );
      return gradeForTone(
        phoneVerdict(const PhoneEstimator().summarize(s), insights).tone,
      );
    case DeviceKind.watch:
      final r = ref.watch(watchReportProvider);
      return r == null ? null : gradeForTone(watchVerdict(r).tone);
  }
}

/// Whether [kind] has been set up (read once, for tap handlers).
bool deviceIsSet(
  WidgetRef ref,
  DeviceKind kind, {
  bool watch = false,
}) => switch (kind) {
  DeviceKind.pc =>
    (watch ? ref.watch(buildProvider) : ref.read(buildProvider)).cpu != null,
  DeviceKind.phone =>
    (watch ? ref.watch(phoneSpecProvider) : ref.read(phoneSpecProvider)) !=
        null,
  DeviceKind.watch =>
    (watch ? ref.watch(watchReportProvider) : ref.read(watchReportProvider)) !=
        null,
};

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
