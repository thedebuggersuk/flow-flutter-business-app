import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/appointment.dart';
import '../../../data/models/customer.dart';
import '../../../data/models/industry.dart';
import '../../../data/models/payment.dart';
import '../../../state/flow_controller.dart';

/// A digital receipt with a torn-paper bottom edge.
class Receipt extends StatelessWidget {
  const Receipt({
    super.key,
    required this.outcome,
    required this.profile,
    required this.customer,
    this.appointment,
  });

  final PaymentOutcome outcome;
  final IndustryProfile profile;
  final Customer? customer;
  final Appointment? appointment;

  /// What this payment did to the booking, in plain words.
  String get _status {
    final p = outcome.payment;
    final a = appointment;
    if (p.kind == PaymentKind.deposit) {
      return a == null
          ? 'Deposit received · held until the visit'
          : 'Deposit received · held for ${Dates.dayShort(a.start)}, '
                '${Dates.time(a.start)}';
    }
    if (a != null && a.depositPaid) {
      return 'Balance paid · ${Money.format(a.depositPence)} deposit applied';
    }
    return 'Paid in full';
  }

  @override
  Widget build(BuildContext context) {
    final p = outcome.payment;
    final rewards = profile.rewards;
    return ClipPath(
      clipper: const _TornEdge(),
      child: Container(
        color: FlowColors.white,
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          52,
          Space.lg,
          Space.xl + 10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              profile.businessName,
              textAlign: TextAlign.center,
              style: FlowType.titleSmall,
            ),
            Text(
              profile.location,
              textAlign: TextAlign.center,
              style: FlowType.caption,
            ),
            const SizedBox(height: Space.lg),
            Text(
              Money.format(p.amountPence),
              textAlign: TextAlign.center,
              style: FlowType.figureXL.copyWith(fontSize: 38),
            ),
            const SizedBox(height: 4),
            Text(
              _status,
              textAlign: TextAlign.center,
              style: FlowType.caption.copyWith(color: FlowColors.forest),
            ),
            const SizedBox(height: Space.lg),
            const _Perforation(),
            const SizedBox(height: Space.md),
            _Line('Receipt', p.reference),
            _Line('Date', Dates.full(p.paidAt!)),
            if (customer != null)
              _Line(profile.terms.customer, customer!.fullName),
            _Line('Item', p.description),
            _Line('Method', p.method!.label),
            const SizedBox(height: Space.xs),
            const Hairline(),
            const SizedBox(height: Space.sm),
            _Line('Total', Money.format(p.amountPence), strong: true),
            if (customer != null && outcome.pointsEarned > 0) ...[
              const SizedBox(height: Space.md),
              _PointsPanel(outcome: outcome, rewards: rewards),
            ],
            const SizedBox(height: Space.md),
            Text(
              'Demonstration receipt · no real payment was processed',
              textAlign: TextAlign.center,
              style: FlowType.caption.copyWith(
                fontSize: 10.5,
                color: FlowColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Points earned, any reward unlocked, and the new balance. Stacked so the
/// reward name and the running total each get a full line.
class _PointsPanel extends StatelessWidget {
  const _PointsPanel({required this.outcome, required this.rewards});
  final PaymentOutcome outcome;
  final RewardProgramme rewards;

  @override
  Widget build(BuildContext context) {
    final unlocked = outcome.rewardUnlocked;
    final toGo = rewards.threshold - outcome.pointsAfter;
    const ink = FlowColors.forest;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 12),
      decoration: BoxDecoration(
        color: unlocked ? FlowColors.lime : FlowColors.limeSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                unlocked ? Icons.redeem_rounded : Icons.auto_awesome_rounded,
                color: ink,
                size: 22,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '+${Numbers.grouped(outcome.pointsEarned)} ${rewards.name}',
                      style: FlowType.bodyStrong.copyWith(color: ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unlocked
                          ? 'Reward unlocked: ${rewards.rewardName}'
                          : toGo > 0
                          ? '${Numbers.grouped(toGo)} points to the next reward'
                          : 'Reward ready to redeem',
                      style: FlowType.caption.copyWith(
                        color: ink,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: const Color(0x1F183D32)),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('New balance', style: FlowType.caption.copyWith(color: ink)),
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: outcome.pointsBefore.toDouble(),
                  end: outcome.pointsAfter.toDouble(),
                ),
                duration: const Duration(milliseconds: 1400),
                curve: Motion.emphasised,
                builder: (context, v, _) => Text(
                  '${Numbers.grouped(v.round())} pts',
                  style: FlowType.figureS.copyWith(color: ink, fontSize: 15),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(label, style: strong ? FlowType.bodyStrong : FlowType.caption),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (strong ? FlowType.figureM : FlowType.bodyStrong).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final count = (box.maxWidth / 10).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: 5,
                height: 1.5,
                color: FlowColors.hairlineStrong,
              ),
          ],
        );
      },
    );
  }
}

/// Rounded top corners and a zig-zag bottom edge.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const r = Radii.lg;
    const tooth = 10.0;
    final path = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, size.height - tooth);
    final teeth = (size.width / (tooth * 2)).floor();
    final w = size.width / teeth;
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo(w * i - w / 2, size.height)
        ..lineTo(w * (i - 1), size.height - tooth);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}
