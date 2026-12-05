import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../data/models/membership.dart';
import 'membership_card.dart';

/// Wallet-style stack of membership cards.
///
/// Collapsed, cards overlap and peek. Tapping one springs it to the top and
/// reveals its benefits while the rest tuck underneath. Dragging a card
/// sideways tilts it in 3D; on release it springs flat again.
class MembershipCardStack extends StatefulWidget {
  const MembershipCardStack({
    super.key,
    required this.tiers,
    required this.businessInitials,
    required this.membersOf,
    required this.sampleOf,
  });

  final List<MembershipTier> tiers;
  final String businessInitials;
  final int Function(MembershipTier) membersOf;
  final List<(String, int)> Function(MembershipTier) sampleOf;

  @override
  State<MembershipCardStack> createState() => _MembershipCardStackState();
}

class _MembershipCardStackState extends State<MembershipCardStack> {
  int? _expanded;

  static const _peek = 66.0;
  static const _details = 196.0;
  static const _tucked = 14.0;

  double _topOf(int i) {
    const h = MembershipCardFace.height;
    final open = _expanded;
    if (open == null) return i * _peek;
    if (i == open) return 0;
    final rank = [
      for (var j = 0; j < widget.tiers.length; j++)
        if (j != open) j,
    ].indexOf(i);
    return h + _details + Space.md + rank * _tucked;
  }

  double get _height {
    final n = widget.tiers.length;
    const h = MembershipCardFace.height;
    return _expanded == null
        ? (n - 1) * _peek + h
        : h + _details + Space.md + (n - 2) * _tucked + h;
  }

  @override
  Widget build(BuildContext context) {
    // Paint order: the expanded card last so it sits on top.
    final order = [for (var i = 0; i < widget.tiers.length; i++) i];
    if (_expanded != null) {
      order
        ..remove(_expanded)
        ..add(_expanded!);
    }

    return AnimatedContainer(
      duration: Motion.slow,
      curve: Motion.spring,
      height: _height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (_expanded != null)
            Positioned(
              top: MembershipCardFace.height + Space.sm,
              left: 0,
              right: 0,
              height: _details,
              child: _Details(
                key: ValueKey(_expanded),
                tier: widget.tiers[_expanded!],
                members: widget.membersOf(widget.tiers[_expanded!]),
              ),
            ),
          for (final i in order)
            AnimatedPositioned(
              key: ValueKey(widget.tiers[i].id),
              duration: const Duration(milliseconds: 620),
              curve: Motion.spring,
              top: _topOf(i),
              left: _expanded != null && i != _expanded ? Space.md : 0,
              right: _expanded != null && i != _expanded ? Space.md : 0,
              child: _TiltCard(
                onTap: () {
                  Haptics.tap();
                  setState(() => _expanded = _expanded == i ? null : i);
                },
                child: MembershipCardFace(
                  tier: widget.tiers[i],
                  businessInitials: widget.businessInitials,
                  members: widget.membersOf(widget.tiers[i]),
                  sample: widget.sampleOf(widget.tiers[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({super.key, required this.tier, required this.members});
  final MembershipTier tier;
  final int members;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.slow,
      curve: Motion.emphasised,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, -24 * (1 - t)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: FlowColors.white,
          borderRadius: Radii.card,
          border: Border.all(color: FlowColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Member benefits', style: FlowType.heading),
                ),
                Text(
                  '${Money.compact(tier.monthlyPence * members * 12)} a year',
                  style: FlowType.figureS.copyWith(color: FlowColors.forest),
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            for (final b in tier.benefits.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: FlowColors.limeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: FlowColors.forest,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        b,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.body,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tilts in 3D under a horizontal drag and springs back on release.
class _TiltCard extends StatefulWidget {
  const _TiltCard({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  State<_TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<_TiltCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tilt = AnimationController.unbounded(
    vsync: this,
  );

  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 14,
  );

  @override
  void dispose() {
    _tilt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onHorizontalDragUpdate: (d) {
        _tilt.stop();
        _tilt.value = (_tilt.value + d.delta.dx / 600).clamp(-0.22, 0.22);
      },
      onHorizontalDragEnd: (d) {
        final v = d.velocity.pixelsPerSecond.dx / 600;
        _tilt.animateWith(SpringSimulation(_spring, _tilt.value, 0, v));
      },
      child: AnimatedBuilder(
        animation: _tilt,
        builder: (context, child) {
          final a = _tilt.value;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(a)
              ..rotateX(-a.abs() * 0.25),
            child: Stack(
              children: [
                child!,
                // A soft sheen that slides with the tilt.
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: Radii.card,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-1 + a * 6, -1),
                            end: Alignment(1 + a * 6, 1),
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(
                                alpha: math.min(0.16, a.abs() * 0.9),
                              ),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}
