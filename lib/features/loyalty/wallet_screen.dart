import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_avatar.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/customer.dart';
import '../../state/flow_controller.dart';
import '../../state/flow_state.dart';
import 'widgets/card_stack.dart';
import 'widgets/reward_unlock.dart';

/// Screen 05 — Loyalty and memberships wallet.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final segment = ref.watch(walletSegmentProvider);
    final top = MediaQuery.of(context).padding.top;

    return ListView(
      key: const PageStorageKey('wallet'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: top + Space.md,
        bottom: Space.navClearance(context),
      ),
      children: [
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ScreenHeader(
                  eyebrow: 'Loyalty & memberships',
                  title: 'Wallet',
                ),
                const SizedBox(height: Space.lg),
                SegmentedTabs(
                  height: 46,
                  labels: [
                    'Memberships',
                    'Rewards · ${s.rewardsReady.length} ready',
                  ],
                  index: segment,
                  onChanged: (i) =>
                      ref.read(walletSegmentProvider.notifier).set(i),
                ),
                const SizedBox(height: Space.lg),
                AnimatedSwitcher(
                  duration: Motion.medium,
                  switchInCurve: Motion.emphasised,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, ?current],
                  ),
                  child: segment == 0
                      ? _Memberships(key: const ValueKey('m'), state: s)
                      : _Rewards(key: const ValueKey('r'), state: s),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Memberships extends StatelessWidget {
  const _Memberships({super.key, required this.state});
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final tiers = state.profile.tiers;
    final mrr = tiers.fold<int>(
      0,
      (sum, t) => sum + t.monthlyPence * state.scaledMembersOn(t.id),
    );
    final members = tiers.fold<int>(
      0,
      (sum, t) => sum + state.scaledMembersOn(t.id),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Entrance(
          child: Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Recurring revenue',
                  value: mrr.toDouble(),
                  format: (v) => '${Money.whole(v.round())}/mo',
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: _Metric(
                  label: 'Active members',
                  value: members.toDouble(),
                  format: (v) => Numbers.grouped(v.round()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        Entrance(
          index: 1,
          child: MembershipCardStack(
            tiers: tiers,
            businessInitials: state.profile.initials,
            membersOf: (t) => state.scaledMembersOn(t.id),
            sampleOf: (t) => [
              for (final c
                  in state.customers.where((c) => c.tierId == t.id).take(3))
                (c.initials, c.avatarTone),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        Text(
          'Tap a card to open it · drag sideways to tilt',
          textAlign: TextAlign.center,
          style: FlowType.caption.copyWith(color: FlowColors.textTertiary),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.format,
  });
  final String label;
  final double value;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    return FlowCard(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedCounter(
              value: value,
              format: format,
              style: FlowType.figureM,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: FlowType.caption),
        ],
      ),
    );
  }
}

class _Rewards extends ConsumerWidget {
  const _Rewards({super.key, required this.state});
  final FlowState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewards = state.profile.rewards;
    final ready = state.rewardsReady;
    final close = state.closeToReward.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Entrance(
          child: Container(
            padding: const EdgeInsets.all(Space.lg),
            decoration: const BoxDecoration(
              color: FlowColors.forest,
              borderRadius: Radii.card,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rewards.name.toUpperCase(),
                        style: FlowType.overline.copyWith(
                          color: FlowColors.lime,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        rewards.rewardName,
                        style: FlowType.titleSmall.copyWith(
                          color: FlowColors.white,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        '${rewards.pointsPerPound} points per £1 · unlocks at ${Numbers.grouped(rewards.threshold)}',
                        style: FlowType.caption.copyWith(
                          color: FlowColors.textOnForestMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                const IconTile(
                  icon: Icons.redeem_rounded,
                  size: 56,
                  background: FlowColors.lime,
                  foreground: FlowColors.forest,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.xl),
        SectionHeader(
          title: 'Ready to redeem',
          trailing: Pill(
            label: '${ready.length}',
            dense: true,
            background: FlowColors.lime,
            foreground: FlowColors.forest,
          ),
        ),
        AnimatedDiffColumn<Customer>(
          items: ready,
          keyOf: (c) => c.id,
          itemBuilder: (context, c, _, _) => Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: _RewardTile(
              customer: c,
              state: state,
              isNew: c.id == state.lastRewardCustomerId,
              onRedeem: () => showRewardUnlock(context, c.id),
            ),
          ),
        ),
        if (ready.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: Space.md),
            child: Text(
              'No rewards waiting. Collect a payment to earn points.',
              style: FlowType.caption,
            ),
          ),
        const SizedBox(height: Space.lg),
        const SectionHeader(title: 'Close to a reward'),
        for (final (i, c) in close.indexed)
          Entrance(
            index: i + 2,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: _RewardTile(customer: c, state: state),
            ),
          ),
      ],
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.customer,
    required this.state,
    this.isNew = false,
    this.onRedeem,
  });
  final Customer customer;
  final FlowState state;
  final bool isNew;
  final VoidCallback? onRedeem;

  @override
  Widget build(BuildContext context) {
    final rewards = state.profile.rewards;
    final progress = customer.points / rewards.threshold;
    final ready = progress >= 1;

    final tile = FlowCard(
      padding: const EdgeInsets.all(14),
      color: isNew ? FlowColors.limeSoft : FlowColors.white,
      child: Row(
        children: [
          ProgressRing(
            value: progress,
            size: 52,
            stroke: 5,
            color: ready ? const Color(0xFF8BA83A) : FlowColors.forest,
            child: FlowAvatar(
              initials: customer.initials,
              tone: customer.avatarTone,
              size: 36,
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
                        customer.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.bodyStrong,
                      ),
                    ),
                    if (isNew) ...[
                      const SizedBox(width: 6),
                      const Pill(
                        label: 'Just unlocked',
                        dense: true,
                        background: FlowColors.lime,
                        foreground: FlowColors.forest,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                AnimatedCounter(
                  value: customer.points.toDouble(),
                  memoryKey: 'points-${customer.id}',
                  format: (v) => ready
                      ? '${Numbers.grouped(v.round())} points'
                      : '${Numbers.grouped(v.round())} · ${Numbers.grouped(rewards.threshold - v.round())} to go',
                  style: FlowType.caption.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (onRedeem != null)
            Pressable(
              onTap: onRedeem,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: FlowColors.forest,
                  borderRadius: Radii.chip,
                ),
                child: Text(
                  'Redeem',
                  style: FlowType.caption.copyWith(
                    color: FlowColors.lime,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return isNew ? _Unlocked(child: tile) : tile;
  }
}

/// Plays once when a freshly unlocked reward first appears: the tile scales
/// up from a lime halo that fades as it settles.
class _Unlocked extends StatelessWidget {
  const _Unlocked({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      builder: (context, t, child) {
        final scale = Motion.spring.transform((t * 1.6).clamp(0.0, 1.0));
        final halo = (1 - t).clamp(0.0, 1.0);
        return Transform.scale(
          scale: 0.9 + 0.1 * scale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: Radii.card,
              boxShadow: [
                BoxShadow(
                  color: FlowColors.lime.withValues(alpha: 0.9 * halo),
                  blurRadius: 30 * halo,
                  spreadRadius: 6 * halo,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
