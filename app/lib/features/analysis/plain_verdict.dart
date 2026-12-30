import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/verdicts.dart';
import 'package:darbogaz/core/widgets/common.dart';

export 'package:darbogaz/core/verdicts.dart' show fpsWord;

/// One-sentence answer to "so is it good?" for people who do not know
/// what a bottleneck or FPS is.
@immutable
class PlainVerdict {
  const PlainVerdict({
    required this.title,
    required this.detail,
    required this.tone,
    this.tip,
    this.upgrade,
  });

  final String title;
  final String detail;
  final Tone tone;

  /// What to buy to make it faster, for screens without advice of their own.
  final String? tip;

  /// The kind of part worth replacing first; null when no part is.
  final PartCategory? upgrade;
}

/// Typical FPS over the game library (geometric mean: one very light game
/// does not hide a struggling system).
double typicalFps(List<FpsEstimate> games) {
  if (games.isEmpty) return 0;
  final logSum = games.fold<double>(0, (s, e) => s + math.log(e.avgFps));
  return math.exp(logSum / games.length);
}

/// Gaming index of the processor class above which nothing noticeably
/// stronger is sold (Ryzen 7 7800X3D = 100).
const double kTopCpuScore = 100;

const _gpuTip = 'En çok fark: ekran kartını yükseltmek.';

/// The only verdict while parts do not fit together; the reasons are listed
/// under it.
const kPartsConflictVerdict = PlainVerdict(
  title: 'Bu parçalar birlikte çalışmaz',
  detail: 'Önce uymayan parçaları değiştir, sonra notunu gösterelim.',
  tone: Tone.bad,
);

/// A graphics card that sets the frame rate is normal in games; only a
/// processor holding the card back is a real bottleneck. So GPU-limited
/// systems are judged by their FPS, CPU-limited ones by the gap (never red
/// while games still run smoothly).
/// Plain words only (no FPS numbers): the numbers wait under
/// "Ayrıntıları gör".
PlainVerdict pcVerdict(SystemBottleneck general, {required Cpu cpu}) {
  final pct = general.bottleneckPercent;
  final fps = typicalFps(general.perGame);
  final gamesLine = fps >= kFpsSmooth
      ? 'Oyunlar akıcı çalışır.'
      : fps >= kFpsPlayable
      ? 'Oyunlar oynanır.'
      : 'Yeni oyunlar takılır.';
  final cpuLimited = general.limiter == Limiter.cpu && pct >= 10;

  if (cpuLimited && cpu.gamingScore >= kTopCpuScore) {
    return PlainVerdict(
      title: 'Sınır işlemcide, bu normal',
      detail:
          '$gamesLine İşlemcin zaten en güçlülerden. Bu çözünürlükte oyunun '
          'hızını işlemci belirler. Daha net bir ekranda ekran kartın daha '
          'çok iş yapar.',
      tone: fps >= kFpsSmooth ? Tone.good : Tone.warn,
    );
  }
  if (cpuLimited && fps >= kFpsSmooth) {
    // Good news first: "Genel: Çok iyi" can stand right above this title.
    return const PlainVerdict(
      title: 'Oyunlar akıcı; ekran kartın daha fazlasını da yapabilir',
      detail: 'İşlemcin ona yetişemiyor.',
      tip: 'Daha güçlü bir işlemci bu farkı kapatır.',
      upgrade: PartCategory.cpu,
      tone: Tone.warn,
    );
  }
  if (cpuLimited) {
    final strong = pct >= 20;
    return PlainVerdict(
      title: strong
          ? 'İşlemcin ekran kartını yavaşlatıyor'
          : 'İşlemcin biraz geride kalıyor',
      detail: '$gamesLine Ekran kartın gücünün bir kısmını kullanamıyor.',
      tip: 'Daha güçlü bir işlemci bu farkı kapatır.',
      upgrade: PartCategory.cpu,
      tone: strong ? Tone.bad : Tone.warn,
    );
  }
  if (fps >= kFpsSmooth) {
    return PlainVerdict(
      title: 'Bilgisayarın oyunlar için iyi',
      detail: '$gamesLine Parçaların birbirini yavaşlatmıyor.',
      tip: 'Daha da hızlı olsun istersen en çok fark ekran kartıyla olur.',
      upgrade: PartCategory.gpu,
      tone: Tone.good,
    );
  }
  if (fps >= kFpsPlayable) {
    return PlainVerdict(
      title: 'Oyunlar oynanır, ekran kartı sınırda',
      detail: '$gamesLine Yeni oyunlarda ayarları biraz düşürmen gerekebilir.',
      tip: _gpuTip,
      upgrade: PartCategory.gpu,
      tone: Tone.warn,
    );
  }
  return PlainVerdict(
    title: 'Ekran kartın yeni oyunlar için zayıf',
    detail: '$gamesLine Hafif oyunlar iyi çalışır.',
    tip: _gpuTip,
    upgrade: PartCategory.gpu,
    tone: Tone.bad,
  );
}

PlainVerdict phoneVerdict(PhoneSummary s, PhoneInsights i) {
  final games = switch (s.tier) {
    PhoneTier.flagship => 'Oyunların hepsini yüksek ayarda akıcı oynar.',
    PhoneTier.upper => 'Çoğu oyunu yüksek ayarda akıcı oynar.',
    PhoneTier.mid => 'Oyunları orta ayarda rahat oynar.',
    PhoneTier.entry => 'Günlük kullanım için yeterli, ağır oyunlarda zorlanır.',
  };
  final support = i.supportYearsLeft == 0
      ? ' Yazılım güncellemeleri bitti.'
      : '';
  return PlainVerdict(
    title: '${s.tier.label} telefon',
    detail:
        '$games Pil yaklaşık ${i.screenOnHours.round()} saat '
        'dayanır.$support',
    tone: switch (s.tier) {
      PhoneTier.flagship || PhoneTier.upper => Tone.good,
      PhoneTier.mid => Tone.brand,
      PhoneTier.entry => Tone.warn,
    },
  );
}

PlainVerdict watchVerdict(WatchReport r) {
  final phone = r.phone;
  if (phone == null) {
    return const PlainVerdict(
      title: 'Telefonunu seç',
      detail:
          'Saatin telefonunla çalışıp çalışmadığını görmek için telefonunu '
          'ekle.',
      tone: Tone.warn,
    );
  }
  if (!r.isCompatible) {
    final reason = r.issues.isEmpty ? '' : ' ${r.issues.first.message}';
    return PlainVerdict(
      title: 'Bu saat ${phone.displayName} ile çalışmaz',
      detail: 'Başka bir saat ya da telefon seçmelisin.$reason',
      tone: Tone.bad,
    );
  }
  final all = r.watch.features.length;
  final ok = r.availableFeatures.length;
  final days = r.batteryDays;
  final battery = days >= 1
      ? 'Pil ~${days.round()} gün gider.'
      : 'Pil ~${r.watch.batteryHours} saat gider.';
  return PlainVerdict(
    title: ok == all
        ? 'Telefonunla tam uyumlu'
        : 'Uyumlu, bazı özellikler çalışmaz',
    detail: ok == all
        ? 'Tüm özellikler çalışır. $battery'
        : '$all özellikten $ok tanesi bu telefonla çalışır. $battery',
    tone: ok == all ? Tone.good : Tone.warn,
  );
}
