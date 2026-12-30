import 'package:flutter/material.dart';

/// Rounded tile with the part category's icon.
class PartThumb extends StatelessWidget {
  const PartThumb({super.key, required this.fallbackIcon, this.size = 44});

  final IconData fallbackIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(fallbackIcon, color: scheme.primary, size: size * 0.5),
    );
  }
}
