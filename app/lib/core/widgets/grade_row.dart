import 'package:flutter/material.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';

/// One subject of the Karne: icon, subject, a short plain note and the
/// grade as a word plus dots (never colour alone).
class GradeRow extends StatelessWidget {
  const GradeRow({
    super.key,
    required this.icon,
    required this.subject,
    required this.grade,
    this.note,
  });

  final IconData icon;
  final String subject;
  final Grade grade;
  final String? note;

  /// From this text scale on, the grade goes under the note instead of
  /// beside it, so both keep enough width on small phones.
  static const double _largeText = 1.3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = toneColor(context, grade.tone);
    final hint = note;
    final below = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    final result = [
      GradeDots(grade: grade),
      const SizedBox(height: Space.xs),
      Text(
        grade.word,
        style: theme.textTheme.labelLarge?.copyWith(
          color: c,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];
    return Semantics(
      container: true,
      label: hint == null
          ? '$subject: ${grade.word}'
          : '$subject: ${grade.word}. $hint',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.s),
        child: Row(
          children: [
            IconTile(icon, color: c),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(subject, style: theme.textTheme.titleMedium),
                  if (hint != null)
                    Text(
                      hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.palette.muted,
                      ),
                    ),
                  if (below) ...[const SizedBox(height: Space.xs), ...result],
                ],
              ),
            ),
            if (!below) ...[
              const SizedBox(width: Space.s),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: result,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The grade as filled dots out of [kGradeDots].
class GradeDots extends StatelessWidget {
  const GradeDots({super.key, required this.grade});

  final Grade grade;

  static const double _size = 10;

  @override
  Widget build(BuildContext context) {
    final c = toneColor(context, grade.tone);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.xs,
      children: [
        for (var i = 0; i < kGradeDots; i++)
          Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < grade.dots ? c : null,
              border: Border.all(color: c, width: 1.5),
            ),
          ),
      ],
    );
  }
}
