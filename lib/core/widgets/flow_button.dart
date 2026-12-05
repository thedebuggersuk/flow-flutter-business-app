import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';
import 'pressable.dart';

enum FlowButtonStyle { primary, lime, ghost, danger }

/// The one button component used throughout FLOW.
class FlowButton extends StatelessWidget {
  const FlowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = FlowButtonStyle.primary,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final FlowButtonStyle style;
  final IconData? icon;
  final bool busy;
  final bool expand;
  final double height;

  (Color, Color, Color?) get _colors => switch (style) {
    FlowButtonStyle.primary => (FlowColors.forest, FlowColors.white, null),
    FlowButtonStyle.lime => (FlowColors.lime, FlowColors.ink, null),
    FlowButtonStyle.ghost => (
      Colors.transparent,
      FlowColors.ink,
      FlowColors.hairlineStrong,
    ),
    FlowButtonStyle.danger => (FlowColors.dangerSoft, FlowColors.danger, null),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _colors;
    final enabled = onPressed != null && !busy;
    return Pressable(
      onTap: enabled ? onPressed : null,
      child: AnimatedOpacity(
        duration: Motion.fast,
        opacity: onPressed == null && !busy ? 0.45 : 1,
        child: AnimatedContainer(
          duration: Motion.medium,
          curve: Motion.ease,
          height: height,
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: Radii.chip,
            border: border == null ? null : Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: Motion.fast,
                child: busy
                    ? SizedBox.square(
                        key: const ValueKey('busy'),
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: fg,
                        ),
                      )
                    : (icon == null
                          ? const SizedBox.shrink()
                          : Icon(icon, size: 19, color: fg)),
              ),
              if (busy || icon != null) const SizedBox(width: Space.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.bodyStrong.copyWith(color: fg, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A circular icon button used in headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.background = FlowColors.white,
    this.foreground = FlowColors.ink,
    this.size = 44,
    this.badge,
    required this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;
  final double size;

  /// Shows a lime dot (empty string) or a count.
  final String? badge;

  /// Read by screen readers: icon-only buttons must say what they do.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      semanticLabel: semanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: background,
                shape: BoxShape.circle,
                border: background == FlowColors.white
                    ? Border.all(color: FlowColors.hairline)
                    : null,
              ),
              child: Icon(icon, size: size * 0.45, color: foreground),
            ),
            Positioned(
              right: -2,
              top: -2,
              child: AnimatedScale(
                scale: badge == null ? 0 : 1,
                duration: Motion.medium,
                curve: Motion.springSnappy,
                child: _Badge(text: badge ?? ''),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final dot = text.isEmpty;
    return Container(
      constraints: BoxConstraints(minWidth: dot ? 12 : 18),
      height: dot ? 12 : 18,
      padding: EdgeInsets.symmetric(horizontal: dot ? 0 : 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: FlowColors.lime,
        borderRadius: Radii.chip,
        border: Border.all(color: FlowColors.cream, width: 2),
      ),
      child: dot
          ? null
          : Text(
              text,
              style: FlowType.caption.copyWith(
                fontSize: 10,
                height: 1,
                color: FlowColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}
