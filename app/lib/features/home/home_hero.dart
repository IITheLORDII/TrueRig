import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/grade_row.dart';
import 'package:darbogaz/features/analysis/pc_missing.dart';
import 'package:darbogaz/features/device/add_device_sheet.dart';
import 'package:darbogaz/features/home/device_grade.dart';

/// The four parts every desktop needs (for "2/4 ana parça seçili").
const _coreParts = [
  PartCategory.cpu,
  PartCategory.gpu,
  PartCategory.motherboard,
  PartCategory.ram,
];

/// Welcome card at the top of Ana Sayfa: what the app is for in one line
/// and the four things people open it for, one under the other. The
/// buttons also show live state: the device's grade and how far the PC
/// build is.
class HomeHeroCard extends ConsumerWidget {
  const HomeHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.palette;
    final kind = deviceToShow(ref, watch: true);
    final grade = kind == null ? null : ref.watch(overallGradeProvider(kind));
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: p.outline),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              kBrandCyan.withValues(alpha: 0.12),
              scheme.surfaceContainer,
            ),
            scheme.surfaceContainer,
            Color.alphaBlend(
              kBrandViolet.withValues(alpha: 0.18),
              scheme.surfaceContainer,
            ),
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      child: Stack(
        children: [
          // Faint brand mark in the corner.
          const Positioned(
            right: -18,
            top: -14,
            child: ExcludeSemantics(
              child: Opacity(opacity: 0.07, child: TrueRigMark(size: 120)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Heading(),
                const SizedBox(height: Space.l),
                BigChoiceTile(
                  icon: Icons.verified_rounded,
                  label: 'Cihazım iyi mi?',
                  hint: _gradeHint(ref, kind, grade),
                  // The badge follows the grade: no green over a bad result.
                  filled: true,
                  color: kind == null
                      ? scheme.primary
                      : toneColor(context, grade?.tone ?? Tone.bad),
                  trailing: grade == null ? null : GradeDots(grade: grade),
                  onTap: () => openMyReport(context, ref),
                ),
                const SizedBox(height: Space.m),
                BigChoiceTile(
                  icon: Icons.compare_arrows_rounded,
                  label: 'Hangisi daha iyi?',
                  hint: 'İki cihazı yan yana koy',
                  color: p.accentAlt,
                  onTap: () => context.push('/compare'),
                ),
                const SizedBox(height: Space.m),
                BigChoiceTile(
                  icon: Icons.handyman_rounded,
                  label: 'Bilgisayarımı topla',
                  hint: _buildHint(ref.watch(buildProvider)),
                  color: p.accentAlt,
                  onTap: () => context.go('/devices?kind=pc'),
                ),
                const SizedBox(height: Space.m),
                BigChoiceTile(
                  icon: Icons.lightbulb_rounded,
                  label: 'Bana bilgisayar öner',
                  hint: 'Birkaç soruda doğru seçim',
                  color: p.accentAlt,
                  onTap: () => context.push('/advisor'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "PC · Çok iyi" for the device the button talks about, or what is
  /// still missing.
  static String _gradeHint(WidgetRef ref, DeviceKind? kind, Grade? grade) {
    if (kind == null) {
      final missing = missingCorePart(ref.watch(buildProvider));
      return missing == null
          ? 'Cihazını ekle, notunu gör'
          : chooseAlso(missing);
    }
    // Only a PC whose parts do not fit has no grade.
    return '${kind.label} · ${grade?.word ?? 'Parçalar uymuyor'}';
  }

  static String _buildHint(PcBuild build) {
    final done = _coreParts.where((c) => build.partFor(c) != null).length;
    if (done == 0) return 'Parçaları tek tek seç';
    if (done == _coreParts.length) return 'Ana parçalar tamam';
    return '$done/${_coreParts.length} ana parça seçili';
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s,
              vertical: Space.xs,
            ),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Text(
              'KARAR VERMEK ARTIK DAHA KOLAY',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: Space.m),
          Text(
            'Doğru parçayı bul.\nDengeli sistemi kur.',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Cihazım iyi mi?": opens the Sonuçlar page of the device shown there,
/// or of the first one that is set up. A half-chosen PC goes there too, to
/// be told what is missing; with no device yet, asks how to add one.
void openMyReport(BuildContext context, WidgetRef ref) {
  final halfPc = missingCorePart(ref.read(buildProvider)) != null;
  final kind = deviceToShow(ref) ?? (halfPc ? DeviceKind.pc : null);
  if (kind == null) {
    showAddDeviceSheet(context, ref, DeviceKind.pc);
    return;
  }
  ref.read(activeDeviceProvider.notifier).set(kind);
  context.go('/analysis');
}
