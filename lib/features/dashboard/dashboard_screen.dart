import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/activity.dart';
import '../../state/flow_controller.dart';
import '../analytics/analytics_screen.dart';
import '../calendar/widgets/appointment_card.dart';
import '../calendar/widgets/appointment_sheet.dart';
import '../calendar/widgets/waitlist_sheet.dart';
import '../demo/demo_sheet.dart';
import '../industry/industry_sheet.dart';
import 'widgets/activity_tile.dart';
import 'widgets/notifications_sheet.dart';
import 'widgets/revenue_card.dart';

/// Screen 01 — Business dashboard. The app opens straight here.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.of(context).padding.top;
    final sections = <Widget>[
      const _TopBar(),
      const SizedBox(height: Space.xl),
      const _Greeting(),
      const SizedBox(height: Space.lg),
      const RevenueCard(),
      const SizedBox(height: Space.lg),
      const _QuickActions(),
      const SizedBox(height: Space.xl),
      const _UpNext(),
      const SizedBox(height: Space.xl),
      const _Health(),
      const SizedBox(height: Space.xl),
      const _LiveActivity(),
    ];

    return ListView(
      key: const PageStorageKey('dashboard'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.only(
        top: top + Space.sm,
        bottom: Space.navClearance(context),
      ),
      children: [
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, w) in sections.indexed)
                  w is SizedBox ? w : Entrance(index: i ~/ 2, child: w),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(flowProvider.select((s) => s.profile));
    final unread = ref.watch(flowProvider.select((s) => s.unreadNotifications));

    return Row(
      children: [
        Expanded(
          child: Pressable(
            onTap: () => showIndustrySheet(context),
            semanticLabel: 'Switch business',
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: FlowColors.forest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    profile.initials,
                    style: FlowType.heading.copyWith(
                      color: FlowColors.lime,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.bodyStrong,
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              profile.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FlowType.caption,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: FlowColors.textSecondary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.sm),
        RoundIconButton(
          icon: Icons.notifications_none_rounded,
          semanticLabel: 'Notifications',
          badge: unread > 0 ? '$unread' : null,
          onTap: () => showNotificationsSheet(context),
        ),
        const SizedBox(width: Space.xs),
        RoundIconButton(
          icon: Icons.tune_rounded,
          semanticLabel: 'Demo controls',
          background: FlowColors.ink,
          foreground: FlowColors.lime,
          onTap: () => showDemoSheet(context),
        ),
      ],
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final hour = s.now.hour;
    final greeting = hour < 12
        ? 'Good morning,'
        : (hour < 18 ? 'Good afternoon,' : 'Good evening,');
    final left = s.upNext.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(Dates.dayLong(s.now).toUpperCase(), style: FlowType.overline),
        const SizedBox(height: Space.xs),
        Text.rich(
          TextSpan(
            text: '$greeting ',
            children: [
              TextSpan(
                text: s.profile.ownerName,
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  color: FlowColors.forest,
                ),
              ),
            ],
          ),
          style: FlowType.display,
        ),
        const SizedBox(height: Space.xs),
        Text(
          '$left ${s.profile.terms.appointments.toLowerCase()} still to come today, '
          '${s.waitlist.length} on the waitlist.',
          style: FlowType.body.copyWith(color: FlowColors.textSecondary),
        ),
      ],
    );
  }
}

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void go(AppTab tab) => ref.read(tabProvider.notifier).set(tab);

    final actions = [
      (Icons.add_rounded, 'New booking', () => go(AppTab.calendar)),
      (Icons.contactless_rounded, 'Take payment', () => go(AppTab.payments)),
      (
        Icons.hourglass_top_rounded,
        'Waitlist',
        () => showWaitlistSheet(context),
      ),
      (Icons.insights_rounded, 'Insights', () => AnalyticsScreen.open(context)),
    ];

    return Row(
      children: [
        for (final (i, (icon, label, onTap)) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: Space.xs),
          Expanded(
            child: Pressable(
              onTap: onTap,
              child: Container(
                height: 92,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: Space.sm,
                ),
                decoration: BoxDecoration(
                  color: i == 0 ? FlowColors.lime : FlowColors.white,
                  borderRadius: Radii.card,
                  border: i == 0
                      ? null
                      : Border.all(color: FlowColors.hairline),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconTile(
                      icon: icon,
                      size: 36,
                      circle: true,
                      background: i == 0
                          ? FlowColors.forest
                          : FlowColors.creamDeep,
                      foreground: i == 0 ? FlowColors.lime : FlowColors.forest,
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: FlowType.caption.copyWith(
                        color: FlowColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _UpNext extends ConsumerWidget {
  const _UpNext();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(
      flowProvider.select((s) => s.upNext.take(3).toList()),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Up next',
          action: 'Calendar',
          onAction: () => ref.read(tabProvider.notifier).set(AppTab.calendar),
        ),
        AnimatedDiffColumn(
          items: next,
          keyOf: (a) => a.id,
          itemBuilder: (context, a, _, _) => Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: UpNextTile(
              appointment: a,
              onTap: () => showAppointmentSheet(context, a.id),
            ),
          ),
        ),
      ],
    );
  }
}

/// Retention and today's occupancy as animated rings.
class _Health extends ConsumerWidget {
  const _Health();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final retention = s.retentionRate;
    final occupancy = s.occupancyOn(s.today);
    return Row(
      children: [
        Expanded(
          child: _RingCard(
            value: retention,
            label: 'Retention',
            detail: 'Returning ${s.profile.terms.customers.toLowerCase()}',
            color: FlowColors.forest,
          ),
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: _RingCard(
            value: occupancy,
            label: 'Booked today',
            detail: _slots(s.openSlotsOn(s.today).length),
            color: const Color(0xFF8BA83A),
          ),
        ),
      ],
    );
  }
}

String _slots(int n) => n == 1 ? '1 slot open' : '$n slots open';

class _RingCard extends StatelessWidget {
  const _RingCard({
    required this.value,
    required this.label,
    required this.detail,
    required this.color,
  });

  final double value;
  final String label;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FlowCard(
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        children: [
          ProgressRing(
            value: value,
            size: 58,
            stroke: 7,
            color: color,
            child: AnimatedCounter(
              value: value * 100,
              format: (v) => '${v.round()}%',
              style: FlowType.figureS.copyWith(fontSize: 13),
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.bodyStrong,
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 2,
                  style: FlowType.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveActivity extends ConsumerWidget {
  const _LiveActivity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(
      flowProvider.select((s) => s.activity.take(6).toList()),
    );
    final now = ref.watch(flowProvider.select((s) => s.now));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Live activity', trailing: _LiveBadge()),
        FlowCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: 6,
          ),
          child: AnimatedDiffColumn<ActivityEvent>(
            items: events,
            keyOf: (e) => e.id,
            itemBuilder: (context, e, _, _) => ActivityTile(event: e, now: now),
          ),
        ),
      ],
    );
  }
}

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();

  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: const BoxDecoration(
        color: FlowColors.forest,
        borderRadius: Radii.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween(
              begin: 0.35,
              end: 1.0,
            ).animate(CurvedAnimation(parent: _c, curve: Motion.ease)),
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: FlowColors.lime,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Live',
            style: FlowType.caption.copyWith(
              color: FlowColors.white,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
