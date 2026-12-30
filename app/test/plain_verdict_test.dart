import 'package:flutter_test/flutter_test.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';

void main() {
  final parts = PartCatalog.seed();
  final mobile = MobileCatalog.seed();
  const analyzer = SystemBottleneckAnalyzer();

  PlainVerdict verdict(String cpuId, String gpuId) {
    final cpu = parts.byId(cpuId)! as Cpu;
    return pcVerdict(
      analyzer.analyze(
        cpu: cpu,
        gpu: parts.byId(gpuId)! as Gpu,
        resolution: Resolution.p1080,
      ),
      cpu: cpu,
    );
  }

  PhoneSpec phone(String id) {
    final p = mobile.phone(id)!;
    return PhoneSpec(
      phone: p,
      soc: mobile.soc(p.socId)!,
      ramGb: p.defaultRamGb,
    );
  }

  group('pcVerdict', () {
    test('weak CPU with a top GPU names the CPU', () {
      final v = verdict('r5-3600', 'rtx-4090');
      expect('${v.title} ${v.detail}', contains('İşlemcin'));
      expect(v.tone, isNot(Tone.good));
      // Plain words only; the FPS numbers wait under "Ayrıntıları gör".
      expect(v.detail, isNot(contains('FPS')));
      expect(v.upgrade, PartCategory.cpu);
      expect(v.tip, contains('işlemci'));
    });

    test('CPU-limited: smooth games lead with the good news', () {
      var smooth = 0;
      var rough = 0;
      for (final cpu in parts.cpus) {
        if (cpu.gamingScore >= kTopCpuScore) continue;
        for (final id in ['rtx-4090', 'rtx-4060', 'gtx-1650']) {
          final v = verdict(cpu.id, id);
          if (v.upgrade != PartCategory.cpu) continue;
          final good = v.title.startsWith('Oyunlar akıcı;');
          good ? smooth++ : rough++;
          expect(
            v.title.contains('yavaşlatıyor') || v.title.contains('geride'),
            !good,
            reason: '${cpu.id} $id',
          );
          // Never red while games run smoothly.
          if (good) expect(v.tone, Tone.warn, reason: '${cpu.id} $id');
        }
      }
      expect(smooth, greaterThan(0));
      expect(rough, greaterThan(0));
    });

    test('buying tips stay out of the sentence itself', () {
      for (final (cpu, gpu) in [
        ('r5-3600', 'rtx-4090'),
        ('r5-7600', 'rtx-4060'),
        ('r7-9800x3d', 'gtx-1650'),
        ('r7-9800x3d', 'gtx-1050ti'),
      ]) {
        final v = verdict(cpu, gpu);
        expect(v.tip, isNotNull, reason: '$cpu $gpu');
        expect(
          v.detail,
          isNot(matches('En çok fark|en çok fark|güçlü bir işlemci')),
          reason: '$cpu $gpu',
        );
      }
    });

    test('games that run smoothly are never a red verdict', () {
      expect(verdict('r5-5600', 'rtx-4090').tone, Tone.warn);
    });

    test('a top processor is not told to buy a stronger one', () {
      for (final cpu in ['r7-7800x3d', 'r7-9800x3d']) {
        final v = verdict(cpu, 'rtx-5090');
        expect(v.title, contains('normal'), reason: cpu);
        expect(v.tip, isNull, reason: cpu);
        expect(v.upgrade, isNull, reason: cpu);
        expect(v.tone, Tone.good, reason: cpu);
      }
    });

    test('weak GPU with a top CPU is judged by FPS', () {
      final v = verdict('r7-9800x3d', 'gtx-1650');
      // "Oyunlar oynanır, ekran kartı sınırda" or "Ekran kartın ... zayıf".
      expect(v.title, contains('kran kart'));
      expect(v.tone, isNot(Tone.good));
    });

    test('a normal mid-range pair is called good, not weak', () {
      final v = verdict('r5-7600', 'rtx-4060');
      expect(v.title, 'Bilgisayarın oyunlar için iyi');
      expect(v.tone, Tone.good);
    });

    test('FPS words', () {
      expect(fpsWord(144), 'akıcı');
      expect(fpsWord(45), 'oynanır');
      expect(fpsWord(20), 'takılır');
    });
  });

  test('phoneVerdict speaks in tiers and battery hours', () {
    final s = phone('pixel-8');
    final v = phoneVerdict(
      const PhoneEstimator().summarize(s),
      const PhoneInsightEstimator().analyze(s, currentYear: 2026),
    );
    expect(v.title, endsWith('telefon'));
    expect(v.detail, contains('saat'));
  });

  group('watchVerdict', () {
    final watch = mobile.watches.firstWhere(
      (w) =>
          w.worksWith.length == 1 && w.worksWith.single == MobilePlatform.ios,
    );
    const compat = WatchCompatibility();

    test('no phone asks for one', () {
      expect(watchVerdict(compat.check(watch, null)).title, 'Telefonunu seç');
    });

    test('Apple Watch with an Android phone is incompatible', () {
      final v = watchVerdict(compat.check(watch, mobile.phone('pixel-8')));
      expect(v.tone, Tone.bad);
      expect(v.title, contains('çalışmaz'));
    });

    test('Apple Watch with an iPhone is compatible', () {
      final v = watchVerdict(compat.check(watch, mobile.phone('iphone-15')));
      expect(v.tone, isNot(Tone.bad));
    });
  });
}
