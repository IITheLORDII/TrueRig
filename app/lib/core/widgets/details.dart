import 'package:flutter/material.dart';

import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';

const String kDetailsLabel = 'Ayrıntıları gör';
const String kDetailsCloseLabel = 'Ayrıntıları gizle';

/// "Ayrıntıları gör": every screen shows the simple answer first; numbers
/// and technical cards wait behind this button. Nothing inside is built
/// while it is closed.
class MoreDetails extends StatefulWidget {
  const MoreDetails({
    super.key,
    required this.children,
    this.label = kDetailsLabel,
    this.closeLabel = kDetailsCloseLabel,
    this.icon = Icons.tune_rounded,
  });

  final List<Widget> children;
  final String label;
  final String closeLabel;
  final IconData icon;

  @override
  State<MoreDetails> createState() => _MoreDetailsState();
}

class _MoreDetailsState extends State<MoreDetails> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _DetailsBar(
        icon: widget.icon,
        label: _open ? widget.closeLabel : widget.label,
        expanded: _open,
        onTap: _toggle,
        trailing: AnimatedRotation(
          turns: _open ? 0.5 : 0,
          duration: Motion.fast,
          child: const Icon(Icons.expand_more_rounded),
        ),
      ),
      AnimatedSize(
        duration: Motion.normal,
        curve: Motion.curve,
        alignment: Alignment.topCenter,
        child: !_open
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: Space.cardGap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: widget.children,
                ),
              ),
      ),
    ],
  );
}

/// Same look as [MoreDetails], but opens another page.
class DetailsLink extends StatelessWidget {
  const DetailsLink({
    super.key,
    required this.onTap,
    this.label = kDetailsLabel,
    this.icon = Icons.tune_rounded,
  });

  final VoidCallback onTap;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => _DetailsBar(
    icon: icon,
    label: label,
    onTap: onTap,
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

/// Full-width outlined bar, read by screen readers as one button.
class _DetailsBar extends StatelessWidget {
  const _DetailsBar({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.trailing,
    this.expanded,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget trailing;

  /// Open / closed for an in-place section; null for a link.
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme.primary;
    return Semantics(
      container: true,
      button: true,
      expanded: expanded,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: theme.colorScheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.l),
          side: BorderSide(color: context.palette.outline),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kButtonHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.l,
                vertical: Space.s,
              ),
              child: IconTheme.merge(
                data: IconThemeData(color: c),
                child: Row(
                  children: [
                    Icon(icon, size: IconSizes.m),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(
                        label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: c,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    trailing,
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
