import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../data/models/membership.dart';

/// Colours for each wallet card treatment.
class TierColors {
  const TierColors(this.background, this.foreground, this.muted, this.accent);
  final Color background;
  final Color foreground;
  final Color muted;
  final Color accent;

  static TierColors of(TierStyle style) => switch (style) {
    TierStyle.cream => const TierColors(
      Color(0xFFEDE8D3),
      FlowColors.forest,
      Color(0xFF5A665B),
      FlowColors.forest,
    ),
    TierStyle.forest => const TierColors(
      FlowColors.forest,
      FlowColors.white,
      FlowColors.textOnForestMuted,
      FlowColors.lime,
    ),
    TierStyle.ink => const TierColors(
      FlowColors.ink,
      FlowColors.cream,
      Color(0xFF9A9C95),
      FlowColors.lime,
    ),
  };
}

/// The face of a membership card in the wallet.
class MembershipCardFace extends StatelessWidget {
  const MembershipCardFace({
    super.key,
    required this.tier,
    required this.businessInitials,
    required this.members,
    required this.sample,
  });

  final MembershipTier tier;
  final String businessInitials;
  final int members;
  final List<(String, int)> sample;

  static const height = 196.0;

  @override
  Widget build(BuildContext context) {
    final c = TierColors.of(tier.style);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: Radii.card,
        boxShadow: const [
          BoxShadow(
            color: Color(0x29171917),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: Radii.card,
        child: CustomPaint(
          painter: _CardPattern(
            c.accent.withValues(
              alpha: tier.style == TierStyle.cream ? 0.08 : 0.1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        businessInitials,
                        style: FlowType.caption.copyWith(
                          color: c.background,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        tier.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.titleSmall.copyWith(
                          color: c.foreground,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    Text(
                      'MEMBERSHIP',
                      style: FlowType.overline.copyWith(
                        color: c.muted,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text.rich(
                  TextSpan(
                    text: Money.format(tier.monthlyPence),
                    style: FlowType.figureL.copyWith(color: c.foreground),
                    children: [
                      TextSpan(
                        text: ' / month',
                        style: FlowType.caption.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    AvatarStack(
                      people: sample,
                      size: 26,
                      border: tier.style == TierStyle.cream
                          ? c.background
                          : c.accent,
                      extra: math.max(0, members - sample.length),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        '${Numbers.grouped(members)} members',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.caption.copyWith(color: c.muted),
                      ),
                    ),
                    Text(
                      '${Money.compact(tier.monthlyPence * members)}/mo',
                      style: FlowType.figureS.copyWith(color: c.accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Original decorative linework: concentric arcs from the top-right corner.
class _CardPattern extends CustomPainter {
  _CardPattern(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final origin = Offset(size.width * 1.02, -size.height * 0.1);
    for (var i = 1; i <= 9; i++) {
      canvas.drawCircle(origin, 26.0 * i, paint);
    }
  }

  @override
  bool shouldRepaint(_CardPattern old) => old.color != color;
}
