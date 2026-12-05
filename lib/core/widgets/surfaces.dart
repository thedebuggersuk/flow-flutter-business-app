import 'package:flutter/material.dart';

import '../theme/flow_theme.dart';

/// The standard white card used for most content groups.
class FlowCard extends StatelessWidget {
  const FlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.lg),
    this.color = FlowColors.white,
    this.radius = Radii.card,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final BorderRadius radius;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: border ? Border.all(color: FlowColors.hairline) : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A small rounded label. Used for statuses, tiers and deltas.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.background = FlowColors.creamDeep,
    this.foreground = FlowColors.ink,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(color: background, borderRadius: Radii.chip),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FlowType.caption.copyWith(
                color: foreground,
                fontSize: dense ? 11 : 12,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded-square icon tile.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.background = FlowColors.creamDeep,
    this.foreground = FlowColors.ink,
    this.size = 40,
    this.iconSize,
    this.circle = false,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;
  final double? iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.32),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: Icon(icon, size: iconSize ?? size * 0.48, color: foreground),
    );
  }
}

/// Title row above a content group, with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.trailing,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        children: [
          Expanded(child: Text(title, style: FlowType.heading)),
          ?trailing,
          if (action != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      action!,
                      style: FlowType.caption.copyWith(
                        color: FlowColors.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: FlowColors.forest,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Large editorial page title with an eyebrow line above it.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow.toUpperCase(), style: FlowType.overline),
              const SizedBox(height: 6),
              Text(
                title,
                style: FlowType.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
      ],
    );
  }
}

/// Centres page content and caps its width on tablets.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
        child: child,
      ),
    );
  }
}

/// A thin divider in the hairline colour.
class Hairline extends StatelessWidget {
  const Hairline({
    super.key,
    this.color = FlowColors.hairline,
    this.indent = 0,
  });
  final Color color;
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.only(left: indent),
      color: color,
    );
  }
}

/// Fades scrolling content out beneath the status bar so it never collides
/// with the clock and system icons. Place as the last child of a [Stack].
class StatusBarScrim extends StatelessWidget {
  const StatusBarScrim({super.key, this.color = FlowColors.cream});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: MediaQuery.paddingOf(context).top + Space.md,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.55, 1],
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
