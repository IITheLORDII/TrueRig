import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/common.dart';

/// The overall grade as a ring of [kGradeDots] slices with a status icon in
/// the middle and "Genel: …" under it. Read by screen readers as one
/// sentence.
class GradeSeal extends StatelessWidget {
  const GradeSeal({super.key, required this.grade});

  final Grade grade;

  static const double _size = 96;

  @override
  Widget build(BuildContext context) {
    final c = toneColor(context, grade.tone);
    final filled = grade.dots.toDouble();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      label: 'Genel not: ${grade.word}, $kGradeDots üzerinden ${grade.dots}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion ? filled : 0, end: filled),
            duration: reduceMotion ? Duration.zero : Motion.slow,
            curve: Motion.curve,
            builder: (_, value, child) => CustomPaint(
              size: const Size.square(_size),
              painter: GradeRingPainter(filled: value, color: c),
              child: child,
            ),
            child: SizedBox.square(
              dimension: _size,
              child: Icon(
                switch (grade) {
                  Grade.great => Icons.check_circle_rounded,
                  Grade.ok => Icons.info_rounded,
                  Grade.weak => Icons.warning_rounded,
                },
                color: c,
                size: IconSizes.xl,
              ),
            ),
          ),
          const SizedBox(height: Space.s),
          Text(
            'Genel: ${grade.word}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// [kGradeDots] arcs, clockwise from the top; the first [filled] of them
/// are solid (a fraction fills one partly).
class GradeRingPainter extends CustomPainter {
  const GradeRingPainter({required this.filled, required this.color});

  final double filled;
  final Color color;

  static const double _stroke = 9;
  static const double _emptyOpacity = 0.25;

  /// Radians between two slices, wide enough for the round ends.
  static const double _gap = 0.36;
  static const double _slice = 2 * math.pi / kGradeDots;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < kGradeDots; i++) {
      final start = -math.pi / 2 + i * _slice + _gap / 2;
      const sweep = _slice - _gap;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        paint..color = color.withValues(alpha: _emptyOpacity),
      );
      final part = (filled - i).clamp(0.0, 1.0);
      if (part > 0) {
        canvas.drawArc(rect, start, sweep * part, false, paint..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(GradeRingPainter old) =>
      old.filled != filled || old.color != color;
}
