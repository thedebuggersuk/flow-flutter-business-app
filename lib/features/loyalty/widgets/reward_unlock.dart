import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/flow_button.dart';
import '../../../state/flow_controller.dart';

/// Full-screen reward redemption.
///
/// Sequence: the progress ring completes → the gift opens into a check →
/// a single lime shockwave confirms → points visibly decrease. One ring and
/// one wave, rather than confetti, keeps the moment celebratory but calm.
Future<void> showRewardUnlock(BuildContext context, String customerId) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0xCC171917),
    transitionDuration: Motion.slow,
    pageBuilder: (_, _, _) => _RewardUnlock(customerId: customerId),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.92,
          end: 1.0,
        ).animate(CurvedAnimation(parent: animation, curve: Motion.spring)),
        child: child,
      ),
    ),
  );
}

class _RewardUnlock extends ConsumerStatefulWidget {
  const _RewardUnlock({required this.customerId});
  final String customerId;

  @override
  ConsumerState<_RewardUnlock> createState() => _RewardUnlockState();
}

class _RewardUnlockState extends ConsumerState<_RewardUnlock>
    with TickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _redeemed = false;
  late final int _pointsBefore = ref
      .read(flowProvider)
      .customer(widget.customerId)
      .points;

  @override
  void initState() {
    super.initState();
    _ring.forward();
  }

  @override
  void dispose() {
    _ring.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _redeem() {
    if (_redeemed) return;
    Haptics.success();
    ref.read(flowProvider.notifier).redeemReward(widget.customerId);
    setState(() => _redeemed = true);
    _burst.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final c = s.customer(widget.customerId);
    final rewards = s.profile.rewards;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Material(
              color: FlowColors.forest,
              borderRadius: Radii.cardLarge,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xl,
                  Space.xxl,
                  Space.xl,
                  Space.xl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 168,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_ring, _burst]),
                        builder: (context, _) => CustomPaint(
                          painter: _UnlockPainter(
                            ring: Motion.emphasised.transform(_ring.value),
                            burst: _burst.value,
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: Motion.medium,
                              transitionBuilder: (child, a) => ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: a,
                                  curve: Motion.springSnappy,
                                ),
                                child: child,
                              ),
                              child: _redeemed
                                  ? Container(
                                      key: const ValueKey('done'),
                                      width: 84,
                                      height: 84,
                                      decoration: const BoxDecoration(
                                        color: FlowColors.lime,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_rounded,
                                        size: 46,
                                        color: FlowColors.forest,
                                      ),
                                    )
                                  : Container(
                                      key: const ValueKey('gift'),
                                      width: 84,
                                      height: 84,
                                      decoration: BoxDecoration(
                                        color: FlowColors.forestLight,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: FlowColors.lime.withValues(
                                            alpha: 0.4,
                                          ),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.redeem_rounded,
                                        size: 38,
                                        color: FlowColors.lime,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    Text(
                      _redeemed ? 'REWARD REDEEMED' : 'REWARD UNLOCKED',
                      style: FlowType.overline.copyWith(color: FlowColors.lime),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      rewards.rewardName,
                      textAlign: TextAlign.center,
                      style: FlowType.titleSmall.copyWith(
                        color: FlowColors.white,
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: const BoxDecoration(
                            color: FlowColors.lime,
                            shape: BoxShape.circle,
                          ),
                          child: FlowAvatar(
                            initials: c.initials,
                            tone: c.avatarTone,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: Space.xs),
                        Flexible(
                          child: Text(
                            c.fullName,
                            overflow: TextOverflow.ellipsis,
                            style: FlowType.bodyStrong.copyWith(
                              color: FlowColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.sm),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: _pointsBefore.toDouble(),
                        end: c.points.toDouble(),
                      ),
                      duration: Motion.counter,
                      curve: Motion.emphasised,
                      builder: (context, v, _) => Text(
                        '${Numbers.grouped(v.round())} ${rewards.name.toLowerCase()}',
                        style: FlowType.figureS.copyWith(
                          color: FlowColors.textOnForestMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.xl),
                    if (!_redeemed)
                      FlowButton(
                        label:
                            'Redeem ${Numbers.grouped(rewards.threshold)} points',
                        icon: Icons.redeem_rounded,
                        style: FlowButtonStyle.lime,
                        onPressed: _redeem,
                      )
                    else
                      FlowButton(
                        label: 'Done',
                        style: FlowButtonStyle.lime,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    if (!_redeemed) ...[
                      const SizedBox(height: Space.xs),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Not now',
                          style: FlowType.bodyStrong.copyWith(
                            color: FlowColors.textOnForestMuted,
                          ),
                        ),
                      ),
                    ],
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

class _UnlockPainter extends CustomPainter {
  _UnlockPainter({required this.ring, required this.burst});
  final double ring;
  final double burst;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r, stroke..color = FlowColors.hairlineOnForest);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2 * ring,
      false,
      stroke..color = FlowColors.lime,
    );
    if (burst > 0 && burst < 1) {
      final t = Curves.easeOut.transform(burst);
      canvas.drawCircle(
        c,
        r + 4 + 40 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t)
          ..color = FlowColors.lime.withValues(alpha: 1 - t),
      );
    }
  }

  @override
  bool shouldRepaint(_UnlockPainter old) =>
      old.ring != ring || old.burst != burst;
}
