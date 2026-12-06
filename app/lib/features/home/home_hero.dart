import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/features/device/add_device_sheet.dart';

/// Welcome card at the top of Ana Sayfa: what the app is for in one line
/// and the four things people open it for, as big picture buttons.
class HomeHeroCard extends ConsumerWidget {
  const HomeHeroCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = context.palette;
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
              kBrandCyan.withValues(alpha: 0.10),
              scheme.surfaceContainer,
            ),
            scheme.surfaceContainer,
            Color.alphaBlend(
              kBrandViolet.withValues(alpha: 0.16),
              scheme.surfaceContainer,
            ),
          ],
          stops: const [0, 0.5, 1],
        ),
      ),
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Text(
              'KARAR VERMEK ARTIK DAHA KOLAY',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: Space.s),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Text(
              'Doğru parçayı bul.\nDengeli sistemi kur.',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: Space.l),
          _ChoiceRow(
            first: BigChoiceTile(
              icon: Icons.verified_rounded,
              label: 'Cihazım iyi mi?',
              color: p.good,
              onTap: () => openMyReport(context, ref),
            ),
            second: BigChoiceTile(
              icon: Icons.compare_arrows_rounded,
              label: 'Hangisi daha iyi?',
              color: kBrandViolet,
              onTap: () => context.push('/compare'),
            ),
          ),
          const SizedBox(height: Space.m),
          _ChoiceRow(
            first: BigChoiceTile(
              icon: Icons.handyman_rounded,
              label: 'Bilgisayarımı topla',
              color: p.warn,
              onTap: () => context.go('/devices?kind=pc'),
            ),
            second: BigChoiceTile(
              icon: Icons.lightbulb_rounded,
              label: 'Bana bilgisayar öner',
              color: kBrandCyan,
              onTap: () => context.push('/advisor'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Two choices side by side, always the same height.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: first),
        const SizedBox(width: Space.m),
        Expanded(child: second),
      ],
    ),
  );
}

/// "Cihazım iyi mi?": opens the Karne of the device shown there, or of the
/// first one that is set up; with no device yet, asks how to add one.
void openMyReport(BuildContext context, WidgetRef ref) {
  final kind = _deviceToShow(ref);
  if (kind == null) {
    showAddDeviceSheet(context, ref, DeviceKind.pc);
    return;
  }
  ref.read(activeDeviceProvider.notifier).set(kind);
  context.go('/analysis');
}

DeviceKind? _deviceToShow(WidgetRef ref) {
  bool isSet(DeviceKind k) => switch (k) {
    DeviceKind.pc => ref.read(buildProvider).cpu != null,
    DeviceKind.phone => ref.read(phoneSpecProvider) != null,
    DeviceKind.watch => ref.read(watchReportProvider) != null,
  };
  final active = ref.read(activeDeviceProvider);
  if (isSet(active)) return active;
  for (final k in DeviceKind.values) {
    if (isSet(k)) return k;
  }
  return null;
}
