import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/router/tab_back.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/profile_action.dart';
import 'package:darbogaz/features/home/home_sections.dart';

/// "Daha fazla" tab: everything that is not used every day, in one calm
/// list, so the other tabs stay short.
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const TabBackButton(),
      title: const BrandTitle('Daha fazla'),
      actions: const [ProfileAction()],
    ),
    body: ListView(
      padding: Insets.page,
      children: [
        const SectionHeader('Karşılaştır ve seç'),
        NavCard(
          icon: Icons.compare_arrows_rounded,
          title: 'Hangisi daha iyi?',
          subtitle: 'İki bilgisayarı, telefonu ya da saati yan yana koy',
          onTap: () => context.push('/compare'),
        ),
        const SizedBox(height: Space.cardGap),
        NavCard(
          icon: Icons.lightbulb_rounded,
          title: 'Bana bilgisayar öner',
          subtitle: 'Birkaç kolay soru, sana uygun bilgisayar',
          onTap: () => context.push('/advisor'),
        ),
        const SizedBox(height: Space.xl),
        const HomeTryCard(),
        const SectionHeader('Kısayollar'),
        const HomeShortcuts(),
        const SectionHeader('Uygulama'),
        NavCard(
          icon: Icons.settings_rounded,
          title: 'Profil ve ayarlar',
          subtitle: 'Görünüm, kayıtlı cihazlar',
          onTap: () => context.push('/profile'),
        ),
      ],
    ),
  );
}
