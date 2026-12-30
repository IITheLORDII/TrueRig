import 'package:flutter/material.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/grade_seal.dart';
import 'package:darbogaz/features/analysis/plain_verdict.dart';

/// The plain-language answer shown first on every result screen. With a
/// [grade] it is centred under the grade seal and takes the seal's colour.
class PlainVerdictCard extends StatelessWidget {
  const PlainVerdictCard({
    super.key,
    required this.verdict,
    this.grade,
    this.showTip = false,
  });

  final PlainVerdict verdict;
  final Grade? grade;

  /// Adds the buying tip of the verdict; off where the screen gives its own
  /// advice.
  final bool showTip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (Color color, IconData icon) = switch (grade?.tone ?? verdict.tone) {
      Tone.good => (p.good, Icons.check_circle_rounded),
      Tone.warn => (p.warn, Icons.info_rounded),
      Tone.bad => (p.bad, Icons.warning_rounded),
      Tone.brand => (
        Theme.of(context).colorScheme.primary,
        Icons.thumb_up_alt_rounded,
      ),
      Tone.neutral => (p.muted, Icons.info_outline_rounded),
    };
    final overall = grade;
    return Card(
      color: color.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.l),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: overall == null
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: color, size: IconSizes.l),
                  const SizedBox(width: Space.m),
                  Expanded(child: _words(context)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GradeSeal(grade: overall),
                  const SizedBox(height: Space.m),
                  _words(context, centered: true),
                ],
              ),
      ),
    );
  }

  Widget _words(BuildContext context, {bool centered = false}) {
    final text = Theme.of(context).textTheme;
    final align = centered ? TextAlign.center : TextAlign.start;
    final tip = showTip ? verdict.tip : null;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        children: [
          Text(verdict.title, textAlign: align, style: text.titleLarge),
          const SizedBox(height: Space.xs),
          Text(
            tip == null ? verdict.detail : '${verdict.detail} $tip',
            textAlign: align,
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}
