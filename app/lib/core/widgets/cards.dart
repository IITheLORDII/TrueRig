import 'package:flutter/material.dart';

import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/common.dart';

/// Rounded square holding an icon (navigation and selection cards).
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color, this.size = 44});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.m),
      ),
      child: Icon(icon, color: c, size: IconSizes.m),
    );
  }
}

/// Tappable card: icon tile, title, one-line hint, trailing chevron (or a
/// custom trailing widget). Read by screen readers as one button.
class NavCard extends StatelessWidget {
  const NavCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.tint,
    this.emphasized = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Icon colour (defaults to primary).
  final Color? tint;

  /// Tinted background for the one featured card on a screen.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = tint ?? theme.colorScheme.primary;
    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title. $subtitle',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: emphasized ? c.withValues(alpha: 0.10) : null,
        shape: emphasized
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.l),
                side: BorderSide(color: c.withValues(alpha: 0.45)),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: Insets.card,
            child: Row(
              children: [
                IconTile(icon, color: c),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.palette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Space.s),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.palette.muted,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Choice card for questions (single or multiple selection).
class SelectCard extends StatelessWidget {
  const SelectCard({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.multi = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: subtitle == null ? title : '$title. $subtitle',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: Motion.fast,
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.12)
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(Radii.l),
          border: Border.all(
            color: selected ? scheme.primary : context.palette.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.l),
            onTap: onTap,
            child: Padding(
              padding: Insets.card,
              child: Row(
                children: [
                  if (icon != null) ...[
                    IconTile(icon!, size: 40),
                    const SizedBox(width: Space.m),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.palette.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Icon(
                    multi
                        ? (selected
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded)
                        : (selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded),
                    color: selected ? scheme.primary : context.palette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tinted message banner (info / good / warn / bad) with an optional action.
class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.title,
    this.message,
    this.tone = Tone.neutral,
    this.icon,
    this.action,
  });

  final String title;
  final String? message;
  final Tone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final (Color c, IconData defaultIcon) = switch (tone) {
      Tone.good => (p.good, Icons.check_circle_rounded),
      Tone.warn => (p.warn, Icons.info_rounded),
      Tone.bad => (p.bad, Icons.warning_rounded),
      Tone.brand => (theme.colorScheme.primary, Icons.auto_awesome_rounded),
      Tone.neutral => (p.muted, Icons.info_outline_rounded),
    };
    return Semantics(
      container: true,
      label: message == null ? title : '$title. $message',
      child: Container(
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(Radii.l),
          border: Border.all(color: c.withValues(alpha: 0.40)),
        ),
        padding: Insets.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon ?? defaultIcon, color: c, size: IconSizes.l),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (message != null) ...[
                        const SizedBox(height: Space.xs),
                        Text(message!, style: theme.textTheme.bodyMedium),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: Space.m),
              Align(alignment: Alignment.centerRight, child: action),
            ],
          ],
        ),
      ),
    );
  }
}

/// One line of a list with a leading icon (tips, cautions, reasons).
class BulletRow extends StatelessWidget {
  const BulletRow(this.text, {super.key, this.icon = Icons.circle, this.color});

  final String text;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final small = icon == Icons.circle;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: small ? 7 : 1),
            child: Icon(
              icon,
              size: small ? 6 : IconSizes.s,
              color: color ?? context.palette.muted,
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Full-width button for the main choices on Ana Sayfa: an icon badge,
/// a short title with one line that says what happens (or live status),
/// and an arrow (or [trailing]). No fixed height, so it grows with large
/// text; it dips slightly while pressed.
class BigChoiceTile extends StatefulWidget {
  const BigChoiceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.color,
    this.filled = false,
    this.trailing,
  });

  final IconData icon;
  final String label;

  /// One short line under the title: what the button does, or the live
  /// state ("PC · Çok iyi", "2/4 ana parça seçili").
  final String? hint;
  final VoidCallback onTap;

  /// Icon (and arrow) colour.
  final Color? color;

  /// The one main button of the screen: solid brand colour. Its icon and
  /// [trailing] sit on an opaque badge, so grade colours stay readable.
  final bool filled;

  /// Replaces the arrow; only repeats what [hint] says, as it is not read
  /// by screen readers.
  final Widget? trailing;

  @override
  State<BigChoiceTile> createState() => _BigChoiceTileState();
}

class _BigChoiceTileState extends State<BigChoiceTile> {
  static const double _pressedScale = 0.97;

  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.color ?? theme.colorScheme.primary;
    final hint = widget.hint;
    final scheme = theme.colorScheme;
    final filled = widget.filled;
    final ink = filled ? _onFill(scheme) : null;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      label: hint == null ? widget.label : '${widget.label}. $hint',
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? _pressedScale : 1,
        duration: Motion.fast,
        curve: Motion.curve,
        child: Material(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.l),
            side: filled
                ? BorderSide.none
                : BorderSide(color: scheme.outlineVariant),
          ),
          color: filled ? scheme.primary : scheme.surfaceContainerHigh,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: _press,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kBigTileHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.l,
                  vertical: Space.m,
                ),
                child: Row(
                  children: [
                    _IconBadge(icon: widget.icon, color: c, opaque: filled),
                    const SizedBox(width: Space.l),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          if (hint != null) ...[
                            const SizedBox(height: Space.xs),
                            Text(
                              hint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: ink ?? context.palette.muted,
                                fontWeight: filled ? FontWeight.w600 : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    if (widget.trailing case final trailing?)
                      filled
                          ? DecoratedBox(
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: _badge(scheme),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(Space.s),
                                child: trailing,
                              ),
                            )
                          : trailing
                    else
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled
                              ? _badge(scheme)
                              : c.withValues(alpha: 0.14),
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: IconSizes.s,
                          color: c,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text on the solid brand fill: 12.3:1 dark, 5.7:1 light.
Color _onFill(ColorScheme s) =>
    s.brightness == Brightness.dark ? const Color(0xFF0B1020) : Colors.white;

/// Opaque ground for grade colours on the fill (at least 5.9:1).
Color _badge(ColorScheme s) => _onFill(s);

/// Round icon badge: softly lit, or opaque on a filled button.
class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.color,
    this.opaque = false,
  });

  final IconData icon;
  final Color color;
  final bool opaque;

  @override
  Widget build(BuildContext context) => Container(
    width: kBigTileIcon,
    height: kBigTileIcon,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: opaque ? _badge(Theme.of(context).colorScheme) : null,
      gradient: opaque
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.35),
                color.withValues(alpha: 0.12),
              ],
            ),
    ),
    child: Icon(icon, color: color, size: IconSizes.m),
  );
}

/// Small explanatory note under a section (estimates, sources).
class Footnote extends StatelessWidget {
  const Footnote(this.text, {super.key, this.align = TextAlign.start});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: context.palette.muted),
  );
}
