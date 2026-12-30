import 'package:flutter/material.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';

/// Narrowest window that has room for the panel next to the phone frame.
const double kIntroPanelFromWidth = 1000;

const double _panelWidth = 360;

/// Website only: the app stores show the app on its own.
bool showIntroPanel({required bool isWeb, required double width}) =>
    isWeb && width >= kIntroPanelFromWidth;

/// What TrueRig is, beside the phone frame on wide browser windows. It has
/// nothing to tap, and shrinks as a whole when the window is low.
class WebIntroPanel extends StatelessWidget {
  const WebIntroPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Outside the app's pages, so it brings its own text style.
    return Material(
      type: MaterialType.transparency,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: _panelWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TrueRigMark(size: 40),
                  SizedBox(width: Space.s),
                  TrueRigWordmark(fontSize: 28),
                ],
              ),
              const SizedBox(height: Space.l),
              Text(
                'Cihazın iyi mi? Sade Türkçeyle öğren.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: Space.l),
              for (final line in const [
                'Bilgisayar, telefon ve saat',
                'Parçalar uyuyor mu, hemen gör',
                'Hesap yok, reklam yok. Seçtiklerin bu cihazda kalır.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.s),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Text(
                          line,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: context.palette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
