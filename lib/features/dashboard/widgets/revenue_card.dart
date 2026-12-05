import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/charts/line_chart.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/animated_counter.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../state/flow_controller.dart';
import '../../analytics/analytics_screen.dart';

/// Shared Hero tag between the dashboard card and the analytics header.
const revenueHeroTag = 'revenue-hero';

/// The forest surface both ends of the revenue Hero share. During flight
/// only this surface travels; content on each side fades with the route,
/// which avoids text being stretched mid-transition.
class RevenueSurface extends StatelessWidget {
  const RevenueSurface({super.key, this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: revenueHeroTag,
      flightShuttleBuilder: (_, animation, _, _, _) => const _Plate(),
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            const Positioned.fill(child: _Plate()),
            ?child,
          ],
        ),
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: FlowColors.forest,
        borderRadius: Radii.cardLarge,
      ),
    );
  }
}

/// Today's earned revenue with a live, touchable seven-day chart.
///
/// Deposits for future bookings are money held, not revenue, so they are
/// shown beside the figure rather than added to it.
class RevenueCard extends ConsumerWidget {
  const RevenueCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(flowProvider.select((s) => s.revenueToday));
    final week = ref.watch(flowProvider.select((s) => s.lastSevenDays));
    final lastWeek = ref.watch(flowProvider.select((s) => s.sameDayLastWeek));
    final outstanding = ref.watch(
      flowProvider.select((s) => s.outstandingTotal),
    );
    final held = ref.watch(flowProvider.select((s) => s.depositsHeldToday));
    final now = ref.watch(flowProvider.select((s) => s.now));
    final change = (today - lastWeek) / lastWeek;
    final labels = [
      for (var i = 6; i >= 0; i--)
        i == 0 ? 'Today' : Dates.weekday(now.subtract(Duration(days: i))),
    ];

    return Pressable(
      scale: 0.985,
      onTap: () => AnalyticsScreen.open(context),
      child: RevenueSurface(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.lg,
            Space.lg,
            Space.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "TODAY'S REVENUE",
                    style: FlowType.overline.copyWith(
                      color: FlowColors.textOnForestMuted,
                    ),
                  ),
                  const Spacer(),
                  Pill(
                    label:
                        '${Numbers.signedPercent(change)} vs last ${Dates.weekday(now)}',
                    background: FlowColors.lime,
                    foreground: FlowColors.forest,
                    icon: change >= 0
                        ? Icons.north_east_rounded
                        : Icons.south_east_rounded,
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: Space.sm),
              AnimatedCounter(
                value: today.toDouble(),
                memoryKey: 'revenue-today',
                format: Money.fromDouble,
                style: FlowType.figureXL.copyWith(color: FlowColors.white),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: Motion.medium,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, ?current],
                ),
                child: Text.rich(
                  key: ValueKey(held),
                  TextSpan(
                    children: [
                      if (held > 0) ...[
                        TextSpan(
                          text: '${Money.format(held)} deposits held',
                          style: const TextStyle(
                            color: FlowColors.lime,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const TextSpan(text: ' · '),
                      ],
                      TextSpan(
                        text: held > 0
                            ? '${Money.format(outstanding)} outstanding'
                            : '${Money.format(outstanding)} outstanding · '
                                  'tap for insights',
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.caption.copyWith(
                    color: FlowColors.textOnForestMuted,
                  ),
                ),
              ),
              const SizedBox(height: Space.lg),
              InteractiveLineChart(
                values: [for (final v in week) v.toDouble()],
                labels: labels,
                formatValue: (v) => Money.whole(v.round()),
                style: LineChartStyle.onForest,
                height: 138,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
