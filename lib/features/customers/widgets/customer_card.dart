import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/customer.dart';
import '../../../data/models/membership.dart';
import '../../../state/flow_controller.dart';
import '../customer_profile_screen.dart';

/// Hero tags shared between a directory card and its profile.
String customerPlateTag(String id) => 'customer-plate-$id';
String customerAvatarTag(String id) => 'customer-avatar-$id';

/// The white card surface that expands into the profile header.
class CustomerPlate extends StatelessWidget {
  const CustomerPlate({super.key, required this.id, this.radius = Radii.lg});
  final String id;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: customerPlateTag(id),
      // Animate the corner radius as the card grows into the header.
      flightShuttleBuilder: (_, animation, direction, _, _) => AnimatedBuilder(
        animation: animation,
        builder: (context, _) => DecoratedBox(
          decoration: BoxDecoration(
            color: FlowColors.white,
            borderRadius: BorderRadius.circular(
              Radii.lg + (Radii.xl - Radii.lg) * animation.value,
            ),
            border: Border.all(color: FlowColors.hairline),
          ),
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: FlowColors.white,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: FlowColors.hairline),
        ),
      ),
    );
  }
}

class CustomerCard extends ConsumerWidget {
  const CustomerCard({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final c = customer;
    final tier = s.profile.tier(c.tierId);
    final ready = c.points >= s.profile.rewards.threshold;

    return Pressable(
      onTap: () => CustomerProfileScreen.open(context, c.id),
      child: Stack(
        children: [
          Positioned.fill(child: CustomerPlate(id: c.id)),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Hero(
                  tag: customerAvatarTag(c.id),
                  child: FlowAvatar(
                    initials: c.initials,
                    tone: c.avatarTone,
                    size: 48,
                    ring: ready,
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              c.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FlowType.bodyStrong.copyWith(fontSize: 15),
                            ),
                          ),
                          if (c.vip) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Color(0xFFA07C2A),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        c.atRisk
                            ? 'No visit for ${s.now.difference(c.lastVisit).inDays} days'
                            : 'Last visit ${Dates.relative(c.lastVisit, s.now).toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.caption.copyWith(
                          color: c.atRisk
                              ? FlowColors.danger
                              : FlowColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Pill(
                            label: tier?.name ?? 'Pay as you go',
                            dense: true,
                            background: switch (tier?.style) {
                              null => FlowColors.creamDeep,
                              TierStyle.cream => FlowColors.limeSoft,
                              TierStyle.forest => FlowColors.forest,
                              TierStyle.ink => FlowColors.ink,
                            },
                            foreground: switch (tier?.style) {
                              null => FlowColors.textSecondary,
                              TierStyle.cream => FlowColors.forest,
                              _ => FlowColors.lime,
                            },
                          ),
                          if (ready)
                            const Pill(
                              label: 'Reward ready',
                              dense: true,
                              icon: Icons.redeem_rounded,
                              background: FlowColors.lime,
                              foreground: FlowColors.forest,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.xs),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(Numbers.grouped(c.points), style: FlowType.figureS),
                    Text(
                      'points',
                      style: FlowType.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
