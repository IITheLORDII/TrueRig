/// Report-card grades ("Karne"): one plain word per subject so anyone can
/// tell at a glance whether a device is good at something.
library;

import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/verdicts.dart';
import 'package:darbogaz/core/widgets/common.dart';

enum Grade { great, ok, weak }

extension GradeText on Grade {
  String get word => switch (this) {
    Grade.great => 'Çok iyi',
    Grade.ok => 'İdare eder',
    Grade.weak => 'Zayıf',
  };

  Tone get tone => switch (this) {
    Grade.great => Tone.good,
    Grade.ok => Tone.warn,
    Grade.weak => Tone.bad,
  };

  /// Filled dots out of [kGradeDots], so the grade never relies on colour.
  int get dots => switch (this) {
    Grade.great => 3,
    Grade.ok => 2,
    Grade.weak => 1,
  };
}

const int kGradeDots = 3;

/// Phone battery: hours of mixed use that count as a full / an okay day.
const double kPhoneBatteryGreatHours = 8;
const double kPhoneBatteryOkHours = 5;

/// Phone everyday scenarios: average score (0..100) thresholds.
const double kUsageGreatScore = 70;
const double kUsageOkScore = 45;

/// Watch battery in days.
const double kWatchBatteryGreatDays = 2;
const double kWatchBatteryOkDays = 1;

/// Same thresholds as the FPS words ("akıcı" / "oynanır" / "takılır").
Grade gradeForFps(double fps) => fps >= kFpsSmooth
    ? Grade.great
    : fps >= kFpsPlayable
    ? Grade.ok
    : Grade.weak;

/// Everyday programs: great when none struggles, okay when at most a third
/// do.
Grade gradeForApps(List<AppEstimate> apps) {
  if (apps.isEmpty) return Grade.ok;
  final struggling = apps.where((a) => a.rating == AppRating.struggles).length;
  if (struggling == 0) return Grade.great;
  return struggling * 3 <= apps.length ? Grade.ok : Grade.weak;
}

/// Local AI models: great when at least half run at a usable speed, okay
/// when at least one does.
Grade gradeForLlm(List<LlmEstimate> models) {
  final usable = models
      .where(
        (m) =>
            m.placement != LlmPlacement.doesNotFit &&
            m.tokensPerSecond >= kTpsUsable,
      )
      .length;
  if (models.isNotEmpty && usable * 2 >= models.length) return Grade.great;
  return usable > 0 ? Grade.ok : Grade.weak;
}

Grade gradeForPhoneTier(PhoneTier tier) => switch (tier) {
  PhoneTier.flagship || PhoneTier.upper => Grade.great,
  PhoneTier.mid => Grade.ok,
  PhoneTier.entry => Grade.weak,
};

/// Everyday phone use (social media, video, camera…): average score.
Grade gradeForUsage(List<UsageRating> usage) {
  if (usage.isEmpty) return Grade.ok;
  final avg = usage.fold<double>(0, (s, u) => s + u.score) / usage.length;
  return avg >= kUsageGreatScore
      ? Grade.great
      : avg >= kUsageOkScore
      ? Grade.ok
      : Grade.weak;
}

Grade gradeForBatteryHours(double hours) => hours >= kPhoneBatteryGreatHours
    ? Grade.great
    : hours >= kPhoneBatteryOkHours
    ? Grade.ok
    : Grade.weak;

/// How well a watch works with the chosen phone; null when no phone is set.
Grade? gradeForWatchFit(WatchReport r) {
  if (r.phone == null) return null;
  if (!r.isCompatible) return Grade.weak;
  return r.availableFeatures.length == r.watch.features.length
      ? Grade.great
      : Grade.ok;
}

Grade gradeForWatchBattery(double days) => days >= kWatchBatteryGreatDays
    ? Grade.great
    : days >= kWatchBatteryOkDays
    ? Grade.ok
    : Grade.weak;

/// Overall grade from the tone of a plain verdict.
Grade gradeForTone(Tone tone) => switch (tone) {
  Tone.good => Grade.great,
  Tone.bad => Grade.weak,
  Tone.warn || Tone.brand || Tone.neutral => Grade.ok,
};
