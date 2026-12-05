import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/charts/bar_chart.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_avatar.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/appointment.dart';
import '../../data/models/customer.dart';
import '../../state/flow_controller.dart';
import '../../state/flow_state.dart';
import '../loyalty/widgets/reward_unlock.dart';
import 'widgets/customer_card.dart';

/// Full customer profile, reached by expanding a directory card.
class CustomerProfileScreen extends ConsumerWidget {
  const CustomerProfileScreen({super.key, required this.customerId});
  final String customerId;

  static Future<void> open(BuildContext context, String id) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 620),
        reverseTransitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (_, _, _) => CustomerProfileScreen(customerId: id),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final c = s.customer(customerId);
    final route = ModalRoute.of(context)!.animation!;
    final top = MediaQuery.of(context).padding.top;

    Widget reveal(Widget child, [double start = 0.5]) => FadeTransition(
      opacity: CurvedAnimation(
        parent: route,
        curve: Interval(start, 1, curve: Curves.easeOut),
      ),
      child: child,
    );

    return Scaffold(
      backgroundColor: FlowColors.cream,
      body: Stack(
        children: [
          ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(0, top + Space.sm, 0, Space.xxxl),
            children: [
              ContentWidth(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Header(customer: c, state: s, reveal: reveal),
                      const SizedBox(height: Space.lg),
                      reveal(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Entrance(
                              index: 1,
                              child: _Loyalty(customer: c, state: s),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(
                              index: 2,
                              child: _Membership(customer: c, state: s),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(
                              index: 3,
                              child: _Spending(customer: c, state: s),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(
                              index: 4,
                              child: _History(customer: c, state: s),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(index: 5, child: _Notes(customer: c)),
                          ],
                        ),
                        0.6,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const StatusBarScrim(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.customer,
    required this.state,
    required this.reveal,
  });
  final Customer customer;
  final FlowState state;
  final Widget Function(Widget, [double]) reveal;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final tier = state.profile.tier(c.tierId);
    final ready = c.points >= state.profile.rewards.threshold;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomerPlate(id: c.id, radius: Radii.xl),
        ),
        Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: customerAvatarTag(c.id),
                    child: FlowAvatar(
                      initials: c.initials,
                      tone: c.avatarTone,
                      size: 84,
                      ring: ready,
                    ),
                  ),
                  const Spacer(),
                  reveal(
                    RoundIconButton(
                      icon: Icons.close_rounded,
                      semanticLabel: 'Close profile',
                      background: FlowColors.creamDeep,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    0.3,
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              reveal(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.fullName, style: FlowType.title),
                    const SizedBox(height: 4),
                    Text(
                      '${state.profile.terms.customer} since ${Dates.month(c.memberSince)}'
                      '${tier == null ? '' : ' · ${tier.name}'}',
                      style: FlowType.caption,
                    ),
                    const SizedBox(height: Space.md),
                    Wrap(
                      spacing: Space.xs,
                      runSpacing: Space.xs,
                      children: [
                        Pill(label: c.phone, icon: Icons.phone_outlined),
                        Pill(label: c.email, icon: Icons.mail_outline_rounded),
                      ],
                    ),
                    const SizedBox(height: Space.lg),
                    const Hairline(),
                    const SizedBox(height: Space.md),
                    Row(
                      children: [
                        _Stat(
                          label: 'Lifetime spend',
                          value: c.lifetimeSpendPence.toDouble(),
                          format: (v) => Money.whole(v.round()),
                        ),
                        _Stat(
                          label: 'Visits',
                          value: c.visits.toDouble(),
                          format: (v) => '${v.round()}',
                        ),
                        _Stat(
                          label: 'Points',
                          value: c.points.toDouble(),
                          format: (v) => Numbers.grouped(v.round()),
                          memoryKey: 'points-${c.id}',
                        ),
                      ],
                    ),
                  ],
                ),
                0.45,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.format,
    this.memoryKey,
  });
  final String label;
  final double value;
  final String Function(double) format;
  final String? memoryKey;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedCounter(
            value: value,
            format: format,
            style: FlowType.figureM,
            memoryKey: memoryKey,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FlowType.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _Loyalty extends StatelessWidget {
  const _Loyalty({required this.customer, required this.state});
  final Customer customer;
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final rewards = state.profile.rewards;
    final progress = customer.points / rewards.threshold;
    final ready = progress >= 1;
    final remaining = rewards.threshold - customer.points;
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: const BoxDecoration(
        color: FlowColors.forest,
        borderRadius: Radii.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rewards.name.toUpperCase(),
                  style: FlowType.overline.copyWith(color: FlowColors.lime),
                ),
              ),
              Text(
                '${Numbers.grouped(customer.points)} / ${Numbers.grouped(rewards.threshold)}',
                style: FlowType.figureS.copyWith(color: FlowColors.white),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          ProgressBar(
            value: progress,
            height: 10,
            color: FlowColors.lime,
            track: FlowColors.hairlineOnForest,
          ),
          const SizedBox(height: Space.sm),
          Text(
            ready
                ? 'Reward ready: ${rewards.rewardName}'
                : '${Numbers.grouped(remaining)} points to ${rewards.rewardName.toLowerCase()}',
            style: FlowType.caption.copyWith(color: FlowColors.textOnForest),
          ),
          if (ready) ...[
            const SizedBox(height: Space.md),
            FlowButton(
              label: 'Redeem reward',
              icon: Icons.redeem_rounded,
              style: FlowButtonStyle.lime,
              height: 48,
              onPressed: () => showRewardUnlock(context, customer.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _Membership extends StatelessWidget {
  const _Membership({required this.customer, required this.state});
  final Customer customer;
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final tier = state.profile.tier(customer.tierId);
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Membership', style: FlowType.heading),
              ),
              Pill(
                label: tier == null ? 'Pay as you go' : 'Active',
                dense: true,
                icon: tier == null ? null : Icons.check_rounded,
                background: tier == null
                    ? FlowColors.creamDeep
                    : FlowColors.limeSoft,
                foreground: tier == null
                    ? FlowColors.textSecondary
                    : FlowColors.forest,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          if (tier == null)
            Text(
              'Not on a plan yet. Members in this business visit more often — a good candidate for ${state.profile.tiers.first.name}.',
              style: FlowType.body.copyWith(color: FlowColors.textSecondary),
            )
          else ...[
            Text(
              '${tier.name} · ${Money.format(tier.monthlyPence)} a month',
              style: FlowType.bodyStrong,
            ),
            const SizedBox(height: Space.sm),
            for (final b in tier.benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: FlowColors.forest,
                    ),
                    const SizedBox(width: Space.xs),
                    Expanded(child: Text(b, style: FlowType.body)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Spending extends StatelessWidget {
  const _Spending({required this.customer, required this.state});
  final Customer customer;
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final months = [
      for (var i = 5; i >= 0; i--)
        Dates.monthShort(DateTime(state.now.year, state.now.month - i)),
    ];
    final total = customer.monthlySpendPence.fold<int>(0, (a, b) => a + b);
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Spending', style: FlowType.heading)),
              Text(
                Money.whole(total),
                style: FlowType.figureS.copyWith(color: FlowColors.forest),
              ),
            ],
          ),
          const Text('Last six months', style: FlowType.caption),
          const SizedBox(height: Space.lg),
          AnimatedBarChart(
            values: [for (final v in customer.monthlySpendPence) v.toDouble()],
            labels: months,
            formatValue: (v) => Money.whole(v.round()),
            initialHighlight: 5,
            height: 130,
          ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.customer, required this.state});
  final Customer customer;
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final terms = state.profile.terms;
    final items =
        state.appointments.where((a) => a.customerId == customer.id).toList()
          ..sort((a, b) => b.start.compareTo(a.start));
    return FlowCard(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.lg,
        Space.lg,
        Space.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${terms.appointment} history', style: FlowType.heading),
          const SizedBox(height: Space.xs),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(
                'Last seen ${Dates.dayMonth(customer.lastVisit)} · ${customer.visits} visits in total',
                style: FlowType.caption,
              ),
            ),
          for (final (i, a) in items.take(6).indexed) ...[
            if (i > 0) const Hairline(),
            _HistoryRow(appointment: a, state: state),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.appointment, required this.state});
  final Appointment appointment;
  final FlowState state;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final service = state.profile.service(a.serviceId);
    final upcoming = a.start.isAfter(state.now);
    final cancelled = a.status == AppointmentStatus.cancelled;
    final tone = FlowColors.services[service.tone % FlowColors.services.length];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: tone.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  '${a.start.day}',
                  style: FlowType.figureS.copyWith(color: tone.strong),
                ),
                Text(
                  Dates.monthShort(a.start).toUpperCase(),
                  style: FlowType.caption.copyWith(
                    fontSize: 9,
                    color: tone.strong,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.bodyStrong.copyWith(
                    decoration: cancelled ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  '${Dates.time(a.start)} · ${a.staff}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.caption,
                ),
              ],
            ),
          ),
          Pill(
            dense: true,
            label: cancelled
                ? 'Cancelled'
                : (upcoming ? 'Upcoming' : 'Completed'),
            background: cancelled
                ? FlowColors.dangerSoft
                : (upcoming ? FlowColors.limeSoft : FlowColors.creamDeep),
            foreground: cancelled
                ? FlowColors.danger
                : (upcoming ? FlowColors.forest : FlowColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Notes extends ConsumerStatefulWidget {
  const _Notes({required this.customer});
  final Customer customer;

  @override
  ConsumerState<_Notes> createState() => _NotesState();
}

class _NotesState extends ConsumerState<_Notes> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _add() {
    ref.read(flowProvider.notifier).addNote(widget.customer.id, _text.text);
    _text.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.customer.notes;
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Notes', style: FlowType.heading),
          const SizedBox(height: Space.sm),
          AnimatedDiffColumn<String>(
            items: notes,
            keyOf: (n) => n,
            itemBuilder: (context, n, _, _) => Container(
              margin: const EdgeInsets.only(bottom: Space.xs),
              padding: const EdgeInsets.all(Space.sm),
              decoration: BoxDecoration(
                color: FlowColors.creamDeep,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.sticky_note_2_outlined,
                    size: 16,
                    color: FlowColors.textSecondary,
                  ),
                  const SizedBox(width: Space.xs),
                  Expanded(child: Text(n, style: FlowType.body)),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Container(
            padding: const EdgeInsets.only(left: Space.md, right: 6),
            decoration: BoxDecoration(
              borderRadius: Radii.chip,
              border: Border.all(color: FlowColors.hairlineStrong),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    style: FlowType.body,
                    onSubmitted: (_) => _add(),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Add a note',
                      hintStyle: FlowType.body.copyWith(
                        color: FlowColors.textTertiary,
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: _text,
                  builder: (context, value, _) => AnimatedScale(
                    scale: value.text.trim().isEmpty ? 0.0 : 1.0,
                    duration: Motion.medium,
                    curve: Motion.springSnappy,
                    child: RoundIconButton(
                      icon: Icons.arrow_upward_rounded,
                      semanticLabel: 'Add note',
                      size: 38,
                      background: FlowColors.forest,
                      foreground: FlowColors.lime,
                      onTap: _add,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
