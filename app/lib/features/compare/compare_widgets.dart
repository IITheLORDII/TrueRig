import 'package:flutter/material.dart';

import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/features/compare/compare_metrics.dart';

/// Fixed colours so "Benim" and "Karşılaştırılan" read the same everywhere.
abstract final class CompareColors {
  static Color mine(BuildContext context) =>
      Theme.of(context).colorScheme.primary;
  static Color other(BuildContext context) => context.palette.accentAlt;
}

/// One side of the comparison (name + tap to change).
class SideCard extends StatelessWidget {
  const SideCard({
    super.key,
    required this.caption,
    required this.name,
    required this.color,
    this.onTap,
    this.highlight = false,
  });

  final String caption;
  final String name;
  final Color color;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: highlight ? color.withValues(alpha: 0.12) : null,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.l),
        side: BorderSide(color: color.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  Expanded(
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.palette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Row(
                children: [
                  if (highlight) ...[
                    Icon(Icons.add_rounded, size: 18, color: color),
                    const SizedBox(width: Space.xs),
                  ],
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              if (onTap != null && !highlight)
                Text(
                  'Değiştir',
                  style: theme.textTheme.labelMedium?.copyWith(color: color),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sentence saying which side is ahead.
String verdictHeadline(String mine, String other, ({int a, int b}) wins) {
  final (:a, :b) = wins;
  final total = a + b;
  if (total == 0 || (a - b).abs() <= total * 0.1) {
    return 'İkisi neredeyse aynı seviyede';
  }
  return '${a > b ? mine : other} daha iyi';
}

/// The verdict as plain text for the clipboard. Takes model names, never
/// the names the user gave their devices.
String compareShareText(
  String mine,
  String other,
  List<CompareSection> sections,
) {
  final wins = countWins(sections);
  return [
    'TrueRig karşılaştırması: $mine ve $other',
    verdictHeadline(mine, other, wins),
    '$mine: ${wins.a} başlıkta önde',
    '$other: ${wins.b} başlıkta önde',
    for (final r in topDifferences(sections))
      '${r.label}: ${r.winner == -1 ? mine : other} önde '
          '(${r.aDisplay} / ${r.bDisplay})',
    'Bunlar tahmindir, ölçüm değil.',
  ].join('\n');
}

/// What to do next while a side is still missing.
class ComparePrompt extends StatelessWidget {
  const ComparePrompt({
    super.key,
    required this.message,
    required this.actions,
  });

  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.m),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
      for (final a in actions) ...[a, const SizedBox(height: Space.s)],
    ],
  );
}

/// "Kim önde?": rows won by each side and a split bar.
class VerdictCard extends StatelessWidget {
  const VerdictCard({
    super.key,
    required this.mine,
    required this.other,
    required this.wins,
    this.leftIsMine = false,
    this.highlights = const [],
  });

  final String mine;
  final String other;
  final ({int a, int b}) wins;

  /// The left side is the user's own device, not one from the catalog.
  final bool leftIsMine;

  /// Biggest differences, shown as plain lines under the headline.
  final List<CompareRow> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = wins.a;
    final b = wins.b;
    final total = a + b;
    final mineColor = CompareColors.mine(context);
    final otherColor = CompareColors.other(context);
    return SectionCard(
      hero: true,
      title: 'Kim önde?',
      icon: Icons.emoji_events_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            verdictHeadline(mine, other, wins),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: Space.s),
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.s),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (total == 0)
                    Expanded(child: ColoredBox(color: context.palette.muted))
                  else ...[
                    if (a > 0)
                      Expanded(
                        flex: a,
                        child: ColoredBox(color: mineColor),
                      ),
                    if (b > 0)
                      Expanded(
                        flex: b,
                        child: ColoredBox(color: otherColor),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${leftIsMine ? 'Benim' : 'Birinci'}: $a başlıkta önde',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: mineColor,
                  ),
                ),
              ),
              Text(
                '${leftIsMine ? 'Diğeri' : 'İkinci'}: $b başlıkta önde',
                style: theme.textTheme.labelMedium?.copyWith(color: otherColor),
              ),
            ],
          ),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            Text(
              'En büyük farklar',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: Space.xs),
            for (final r in highlights)
              BulletRow(
                '${r.label}: ${r.winner == -1 ? mine : other} önde '
                '(${r.aDisplay} / ${r.bDisplay})',
                icon: Icons.check_rounded,
                color: r.winner == -1 ? mineColor : otherColor,
              ),
          ],
        ],
      ),
    );
  }
}
