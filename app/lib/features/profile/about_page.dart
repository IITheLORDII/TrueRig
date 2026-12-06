import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/page_nav.dart';

/// Shown version; must match `version:` in pubspec.yaml (a test checks).
const String kAppVersion = '1.0.0';

/// Where this copy of the app came from, in plain words.
String storeName({bool? web, TargetPlatform? platform}) {
  if (web ?? kIsWeb) return 'Web sitesi';
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android => 'Google Play',
    TargetPlatform.iOS => 'App Store',
    _ => 'Masaüstü uygulaması',
  };
}

/// "Hakkında": what the app is, its version and where it came from; the
/// open source licences sit quietly at the bottom.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = context.palette.muted;
    return Scaffold(
      bottomNavigationBar: const InnerNavBar(),
      appBar: AppBar(
        leading: const PageBackButton(),
        title: const BrandTitle('Hakkında'),
      ),
      body: ListView(
        padding: Insets.page,
        children: [
          const SizedBox(height: Space.l),
          const Center(child: TrueRigMark(size: 72)),
          const SizedBox(height: Space.m),
          Text(
            kAppName,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            'Doğru parçayı bul. Dengeli sistemi kur.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: Space.xl),
          SectionCard(
            title: 'Ne işe yarar?',
            icon: Icons.lightbulb_outline_rounded,
            child: Text(
              '$kAppName; bilgisayarının, telefonunun ve saatinin ne kadar '
              'iyi olduğunu sade bir karneyle gösterir. Parçaların birbirine '
              'uyup uymadığını kontrol eder, oyunlarda ve programlarda nasıl '
              'çalışacağını tahmin eder, iki cihazı karşılaştırır ve mağaza '
              'fiyatlarını tek yerde toplar.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: Space.cardGap),
          SectionCard(
            title: 'Uygulama bilgileri',
            icon: Icons.info_outline_rounded,
            child: Column(
              children: [
                _InfoRow(label: 'Sürüm', value: kAppVersion),
                const Divider(height: Space.l),
                _InfoRow(label: 'Nereden', value: storeName()),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          Text(
            '$kEstimateDisclaimer Fiyatlar mağazaların herkese açık '
            'sayfalarından alınır; $kAppName hiçbir mağazayla iş birliği '
            'yapmaz ve senin yerine satın alma yapmaz.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: Space.xl),
          Center(
            child: TextButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: kAppName,
                applicationVersion: kAppVersion,
                applicationIcon: const Padding(
                  padding: EdgeInsets.all(Space.s),
                  child: TrueRigMark(size: 40),
                ),
              ),
              child: const Text('Açık kaynak lisansları'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.muted,
            ),
          ),
        ),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
