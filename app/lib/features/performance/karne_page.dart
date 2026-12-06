import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/router/tab_back.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/details.dart';
import 'package:darbogaz/core/widgets/device_chip.dart';
import 'package:darbogaz/core/widgets/flow.dart';
import 'package:darbogaz/core/widgets/grade_row.dart';
import 'package:darbogaz/core/widgets/plain_verdict_card.dart';
import 'package:darbogaz/core/widgets/profile_action.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';
import 'package:darbogaz/features/device/add_device_sheet.dart';

/// Where "Ayrıntıları gör" leads: the full analysis of the active device.
const String kKarneDetailsPath = '/analysis/more';

/// Local AI defaults, the same ones the "Yapay zekâ (LLM-local)" section
/// starts with.
const Quantization _llmQuant = Quantization.q4km;
const int _llmContext = 8192;

/// "Karne" tab: a report card for the active device. One plain answer,
/// one grade per subject, and everything technical behind
/// "Ayrıntıları gör".
class KarnePage extends ConsumerWidget {
  const KarnePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(activeDeviceProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const TabBackButton(),
        title: const BrandTitle('Sonuçlar'),
        actions: const [ProfileAction()],
      ),
      body: ListView(
        padding: Insets.page,
        children: [
          const DeviceChip(),
          const SizedBox(height: Space.l),
          switch (kind) {
            DeviceKind.pc => const _PcKarne(),
            DeviceKind.phone => const _PhoneKarne(),
            DeviceKind.watch => const _WatchKarne(),
          },
        ],
      ),
    );
  }
}

class _PcKarne extends ConsumerWidget {
  const _PcKarne();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final general = ref.watch(generalBottleneckProvider);
    if (general == null) {
      return StatView.empty(
        icon: Icons.computer_rounded,
        message:
            'Bilgisayarını ekle. Oyunlarda ve programlarda nasıl olduğunu '
            'sade dille söyleyelim.',
        actionLabel: 'Bilgisayarımı ekle',
        onAction: () => showAddDeviceSheet(context, ref, DeviceKind.pc),
      );
    }
    final build = ref.watch(buildProvider);
    final errors = ref
        .watch(compatibilityProvider)
        .bySeverity(IssueSeverity.error);
    const apps = AppEstimator();
    const ai = LlmEstimator();
    final games = gradeForFps(typicalFps(general.perGame));
    final programs = gradeForApps([
      for (final a in kApps) apps.estimate(a, build),
    ]);
    final llm = gradeForLlm([
      for (final m in kLlmModels)
        ai.estimate(
          model: m,
          quant: _llmQuant,
          cpu: build.cpu,
          gpu: build.gpu,
          ram: build.ram,
          contextTokens: _llmContext,
        ),
    ]);
    return _KarneBody(
      verdict: pcVerdict(general),
      warning: errors.isEmpty ? null : errors.first.message,
      rows: [
        GradeRow(
          icon: Icons.sports_esports_rounded,
          subject: 'Oyunlar',
          grade: games,
          note: switch (games) {
            Grade.great => 'Oyunlar akıcı çalışır',
            Grade.ok => 'Oynanır, bazen ayar düşürmen gerekir',
            Grade.weak => 'Yeni oyunlar takılır',
          },
        ),
        GradeRow(
          icon: Icons.school_rounded,
          subject: 'Ödev ve programlar',
          grade: programs,
          note: switch (programs) {
            Grade.great => 'Ödev, çizim ve video programları rahat çalışır',
            Grade.ok => 'Çoğu program rahat, birkaçı yavaş',
            Grade.weak => 'Ağır programlar zorlanır',
          },
        ),
        GradeRow(
          icon: Icons.smart_toy_rounded,
          subject: 'Yapay zekâ (LLM-local)',
          grade: llm,
          note: switch (llm) {
            Grade.great => 'Yapay zekâ bilgisayarında rahat çalışır',
            Grade.ok => 'Küçük yapay zekâ modelleri çalışır',
            Grade.weak => 'Yapay zekâ çok yavaş çalışır',
          },
        ),
      ],
    );
  }
}

class _PhoneKarne extends ConsumerWidget {
  const _PhoneKarne();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spec = ref.watch(phoneSpecProvider);
    if (spec == null) {
      return const _AddFirst(
        kind: DeviceKind.phone,
        icon: Icons.smartphone_rounded,
        message: 'Telefonunu ekle, ne kadar iyi olduğunu söyleyelim.',
      );
    }
    final summary = const PhoneEstimator().summarize(spec);
    final insights = const PhoneInsightEstimator().analyze(
      spec,
      currentYear: DateTime.now().year,
    );
    final games = gradeForPhoneTier(summary.tier);
    final usage = gradeForUsage(insights.usage);
    final battery = gradeForBatteryHours(insights.screenOnHours);
    return _KarneBody(
      verdict: phoneVerdict(summary, insights),
      rows: [
        GradeRow(
          icon: Icons.sports_esports_rounded,
          subject: 'Oyunlar',
          grade: games,
          note: switch (games) {
            Grade.great => 'Oyunları akıcı oynar',
            Grade.ok => 'Oyunları orta ayarda oynar',
            Grade.weak => 'Ağır oyunlarda zorlanır',
          },
        ),
        GradeRow(
          icon: Icons.apps_rounded,
          subject: 'Uygulamalar',
          grade: usage,
          note: switch (usage) {
            Grade.great => 'Günlük uygulamalar hızlı açılır',
            Grade.ok => 'Günlük işler için yeterli',
            Grade.weak => 'Uygulamalar yavaş açılabilir',
          },
        ),
        GradeRow(
          icon: Icons.battery_charging_full_rounded,
          subject: 'Pil',
          grade: battery,
          note: 'Yaklaşık ${insights.screenOnHours.round()} saat dayanır',
        ),
      ],
    );
  }
}

class _WatchKarne extends ConsumerWidget {
  const _WatchKarne();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(watchReportProvider);
    if (report == null) {
      return const _AddFirst(
        kind: DeviceKind.watch,
        icon: Icons.watch_rounded,
        message: 'Saatini ekle, telefonunla uyumunu gösterelim.',
      );
    }
    final fit = gradeForWatchFit(report);
    final days = report.batteryDays;
    final all = report.watch.features.length;
    final working = report.availableFeatures.length;
    return _KarneBody(
      verdict: watchVerdict(report),
      rows: [
        if (fit != null)
          GradeRow(
            icon: Icons.link_rounded,
            subject: 'Telefonunla uyum',
            grade: fit,
            note: switch (fit) {
              Grade.great => 'Tüm özellikler çalışır',
              Grade.ok => '$all özellikten $working tanesi çalışır',
              Grade.weak => 'Bu telefonla çalışmaz',
            },
          ),
        GradeRow(
          icon: Icons.battery_charging_full_rounded,
          subject: 'Pil',
          grade: gradeForWatchBattery(days),
          note: days >= 1
              ? 'Yaklaşık ${days.round()} gün dayanır'
              : 'Yaklaşık ${report.watch.batteryHours} saat dayanır',
        ),
      ],
    );
  }
}

/// Verdict, an optional "parts do not fit" warning, the grades and the
/// way to the details.
class _KarneBody extends StatelessWidget {
  const _KarneBody({required this.verdict, required this.rows, this.warning});

  final PlainVerdict verdict;
  final List<Widget> rows;
  final String? warning;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlainVerdictCard(verdict: verdict),
      if (warning != null) ...[
        const SizedBox(height: Space.cardGap),
        Notice(
          title: 'Bazı parçalar birbirine uymuyor',
          message: warning,
          tone: Tone.bad,
        ),
      ],
      const SizedBox(height: Space.cardGap),
      SectionCard(
        title: 'Notların',
        icon: Icons.assignment_rounded,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              rows[i],
            ],
          ],
        ),
      ),
      const SizedBox(height: Space.cardGap),
      DetailsLink(onTap: () => context.push(kKarneDetailsPath)),
    ],
  );
}

class _AddFirst extends ConsumerWidget {
  const _AddFirst({
    required this.kind,
    required this.icon,
    required this.message,
  });

  final DeviceKind kind;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) => StatView.empty(
    icon: icon,
    message: message,
    actionLabel: '${kind.label} ekle',
    onAction: () => showAddDeviceSheet(context, ref, kind),
  );
}
