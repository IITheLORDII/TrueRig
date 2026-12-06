import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/platform/store_app.dart';
import 'package:darbogaz/core/router/tab_back.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/page_nav.dart';
import 'package:darbogaz/core/widgets/profile_action.dart';

/// One button of the "Daha fazla" lists.
typedef _Item = ({
  IconData icon,
  String title,
  String subtitle,
  String to,
});

/// "Daha fazla" tab: everything that is not used every day, grouped under
/// small headings, every entry the same kind of button.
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
      children: const [
        _Group('Karşılaştır ve seç', [
          (
            icon: Icons.compare_arrows_rounded,
            title: 'Hangisi daha iyi?',
            subtitle: 'İki bilgisayarı, telefonu ya da saati yan yana koy',
            to: '/compare',
          ),
          (
            icon: Icons.lightbulb_rounded,
            title: 'Bana bilgisayar öner',
            subtitle: 'Birkaç kolay soru, sana uygun bilgisayar',
            to: '/advisor',
          ),
        ]),
        _Group('Dene', [
          (
            icon: Icons.science_rounded,
            title: 'Kaydetmeden dene',
            subtitle: 'Model gez, PC topla, karşılaştır. Hiçbir şey kaydedilmez.',
            to: '/try',
          ),
        ]),
        _Shortcuts(),
        _Group('Uygulama', [
          (
            icon: Icons.help_outline_rounded,
            title: 'Nasıl kullanılır?',
            subtitle: 'Kısa tanıtımı yeniden göster',
            to: '/welcome',
          ),
          (
            icon: Icons.settings_rounded,
            title: 'Profil ve ayarlar',
            subtitle: 'Görünüm, kayıtlı cihazlar, sık sorulanlar',
            to: '/profile',
          ),
        ]),
      ],
    ),
  );
}

/// The one shortcut that fits the platform: barcode in the store app,
/// recognising this computer on the website.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) => _Group('Kısayollar', [
    if (isStoreApp)
      (
        icon: Icons.qr_code_scanner_rounded,
        title: 'Kutudaki barkodu tara',
        subtitle: 'Ürünün fiyatlarını hemen gör',
        to: '/prices/scan',
      )
    else
      (
        icon: Icons.radar_rounded,
        title: 'Bu bilgisayarı otomatik tanı',
        subtitle: 'Parçaları senin yerine bulalım',
        to: '/detect',
      ),
  ]);
}

/// A small heading and its buttons.
class _Group extends StatelessWidget {
  const _Group(this.title, this.items);

  final String title;
  final List<_Item> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title),
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(height: Space.cardGap),
        NavCard(
          icon: items[i].icon,
          title: items[i].title,
          subtitle: items[i].subtitle,
          onTap: () => context.push(items[i].to),
        ),
      ],
    ],
  );
}

/// "Kaydetmeden dene": the scratch area's three ways in. Nothing chosen
/// here touches the user's own devices.
class TryPage extends StatelessWidget {
  const TryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: const InnerNavBar(),
    appBar: AppBar(
      leading: const PageBackButton(),
      title: const BrandTitle('Kaydetmeden dene'),
    ),
    body: ListView(
      padding: Insets.page,
      children: const [
        Footnote('Dene, karşılaştır. Hiçbir şey kaydedilmez.'),
        _Group('Ne yapmak istersin?', [
          (
            icon: Icons.travel_explore_rounded,
            title: 'Model gez',
            subtitle: 'Hazır bilgisayarlara ve telefonlara göz at',
            to: '/sandbox?tab=browse',
          ),
          (
            icon: Icons.build_circle_rounded,
            title: 'PC topla',
            subtitle: 'Parça seç, sonucu hemen gör',
            to: '/sandbox?tab=pc',
          ),
          (
            icon: Icons.compare_arrows_rounded,
            title: 'Karşılaştır',
            subtitle: 'İki modeli yan yana koy',
            to: '/sandbox?compare=1',
          ),
        ]),
      ],
    ),
  );
}
