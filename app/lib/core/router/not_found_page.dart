import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/widgets/flow.dart';
import 'package:darbogaz/core/widgets/page_nav.dart';

/// Shown for an address the app does not have (old or mistyped link).
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: const InnerNavBar(),
    appBar: AppBar(
      leading: const PageBackButton(),
      title: const BrandTitle('Sayfa yok'),
    ),
    body: StatView.empty(
      icon: Icons.link_off_rounded,
      message: 'Bu sayfa bulunamadı.',
      actionLabel: 'Ana Sayfa',
      onAction: () => context.go('/home'),
    ),
  );
}
