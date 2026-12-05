import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/charts/bar_chart.dart';
import '../../core/charts/line_chart.dart';
import '../../core/charts/sparkline.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/surfaces.dart';
import '../../state/flow_controller.dart';
import '../dashboard/widgets/revenue_card.dart';
import 'analytics_model.dart';

/// Screen 06 — Business analytics.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  /// Opens analytics with the revenue card flying into the header.
  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 650),
        reverseTransitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (_, _, _) => const AnalyticsScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(analyticsProvider(_period));
    final terms = ref.watch(flowProvider.select((s) => s.profile.terms));
    final top = MediaQuery.of(context).padding.top;
    final route = ModalRoute.of(context)!.animation!;

    // Content arrives after the Hero surface has mostly landed.
    Widget reveal(Widget child, [double start = 0.45]) => FadeTransition(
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
                      reveal(
                        Row(
                          children: [
                            RoundIconButton(
                              icon: Icons.arrow_back_rounded,
                              semanticLabel: 'Back',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: Space.md),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ANALYTICS', style: FlowType.overline),
                                  SizedBox(height: 2),
                                  Text('Insights', style: FlowType.titleSmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                        0.2,
                      ),
                      const SizedBox(height: Space.lg),
                      RevenueSurface(
                        child: reveal(
                          _RevenueHeader(
                            a: a,
                            period: _period,
                            onPeriod: (p) => setState(() => _period = p),
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.lg),
                      reveal(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Entrance(
                              index: 1,
                              child: _Kpis(a: a, terms: terms.appointments),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(index: 2, child: _Occupancy(a: a)),
                            const SizedBox(height: Space.lg),
                            Entrance(
                              index: 3,
                              child: _Retention(
                                a: a,
                                customers: terms.customers,
                              ),
                            ),
                            const SizedBox(height: Space.lg),
                            Entrance(index: 4, child: _Services(a: a)),
                          ],
                        ),
                        0.55,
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

class _RevenueHeader extends StatelessWidget {
  const _RevenueHeader({
    required this.a,
    required this.period,
    required this.onPeriod,
  });
  final AnalyticsSnapshot a;
  final AnalyticsPeriod period;
  final ValueChanged<AnalyticsPeriod> onPeriod;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.lg,
        Space.lg,
        Space.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.fast,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    'REVENUE · ${period.long.toUpperCase()}',
                    key: ValueKey(period),
                    style: FlowType.overline.copyWith(
                      color: FlowColors.textOnForestMuted,
                    ),
                  ),
                ),
              ),
              Pill(
                label: '${Numbers.signedPercent(a.change)} vs prior',
                background: FlowColors.lime,
                foreground: FlowColors.forest,
                icon: a.change >= 0
                    ? Icons.north_east_rounded
                    : Icons.south_east_rounded,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          AnimatedCounter(
            value: a.totalPence.toDouble(),
            format: (v) => Money.whole(v.round()),
            style: FlowType.figureXL.copyWith(color: FlowColors.white),
          ),
          const SizedBox(height: Space.lg),
          InteractiveLineChart(
            values: a.revenue,
            labels: a.labels,
            formatValue: (v) => Money.whole(v.round()),
            style: LineChartStyle.onForest,
            maxLabels: period == AnalyticsPeriod.month ? 5 : 7,
            height: 170,
          ),
          const SizedBox(height: Space.md),
          SegmentedTabs(
            dark: true,
            labels: [for (final p in AnalyticsPeriod.values) p.short],
            index: period.index,
            onChanged: (i) => onPeriod(AnalyticsPeriod.values[i]),
          ),
        ],
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.a, required this.terms});
  final AnalyticsSnapshot a;
  final String terms;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        terms,
        a.bookings.toDouble(),
        (double v) => Numbers.grouped(v.round()),
        Icons.event_available_rounded,
      ),
      (
        'Average ticket',
        a.averageTicketPence.toDouble(),
        (double v) => Money.whole(v.round()),
        Icons.receipt_long_rounded,
      ),
      (
        'Returning',
        a.returningCustomers.toDouble(),
        (double v) => Numbers.grouped(v.round()),
        Icons.autorenew_rounded,
      ),
      (
        'New',
        a.newCustomers.toDouble(),
        (double v) => Numbers.grouped(v.round()),
        Icons.person_add_alt_rounded,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - Space.sm) / 2;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final (label, value, format, icon) in items)
              SizedBox(
                width: w,
                child: FlowCard(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(
                        icon: icon,
                        size: 32,
                        circle: true,
                        foreground: FlowColors.forest,
                      ),
                      const SizedBox(height: Space.sm),
                      AnimatedCounter(
                        value: value,
                        format: format,
                        style: FlowType.figureL.copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FlowType.caption,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Occupancy extends StatelessWidget {
  const _Occupancy({required this.a});
  final AnalyticsSnapshot a;

  @override
  Widget build(BuildContext context) {
    final avg = a.occupancy.reduce((x, y) => x + y) / 7;
    var best = 0;
    for (var i = 1; i < 7; i++) {
      if (a.occupancy[i] > a.occupancy[best]) best = i;
    }
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Occupancy', style: FlowType.heading)),
              AnimatedCounter(
                value: avg * 100,
                format: (v) => '${v.round()}% avg',
                style: FlowType.figureS.copyWith(color: FlowColors.forest),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Share of bookable time filled, by weekday',
            style: FlowType.caption,
          ),
          const SizedBox(height: Space.lg),
          AnimatedBarChart(
            values: a.occupancy,
            labels: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
            formatValue: (v) => Numbers.percent(v),
            maxValue: 1,
            initialHighlight: best,
          ),
        ],
      ),
    );
  }
}

class _Retention extends StatelessWidget {
  const _Retention({required this.a, required this.customers});
  final AnalyticsSnapshot a;
  final String customers;

  @override
  Widget build(BuildContext context) {
    final total = a.returningCustomers + a.newCustomers;
    final returningShare = total == 0 ? 0.0 : a.returningCustomers / total;
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Customer retention', style: FlowType.heading),
          const SizedBox(height: 2),
          Text(
            '$customers who came back within the period',
            style: FlowType.caption,
          ),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              ProgressRing(
                value: a.retention,
                size: 92,
                stroke: 10,
                child: AnimatedCounter(
                  value: a.retention * 100,
                  format: (v) => '${v.round()}%',
                  style: FlowType.figureM,
                ),
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Returning trend', style: FlowType.caption),
                    const SizedBox(height: 4),
                    Sparkline(
                      values: a.returningTrend,
                      color: FlowColors.forest,
                    ),
                    const SizedBox(height: Space.sm),
                    ClipRRect(
                      borderRadius: Radii.chip,
                      child: SizedBox(
                        height: 10,
                        child: Row(
                          children: [
                            Expanded(
                              flex: (returningShare * 1000).round(),
                              child: Container(color: FlowColors.forest),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              flex: ((1 - returningShare) * 1000).round(),
                              child: Container(color: FlowColors.lime),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _Legend(
                          color: FlowColors.forest,
                          label: 'Returning ${Numbers.percent(returningShare)}',
                        ),
                        const SizedBox(width: Space.sm),
                        const _Legend(color: FlowColors.lime, label: 'New'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: FlowType.caption.copyWith(fontSize: 11)),
      ],
    );
  }
}

class _Services extends StatelessWidget {
  const _Services({required this.a});
  final AnalyticsSnapshot a;

  @override
  Widget build(BuildContext context) {
    final top = a.services.first.share;
    return FlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Service performance', style: FlowType.heading),
          const SizedBox(height: 2),
          Text(
            'Revenue by service, ${a.period.long.toLowerCase()}',
            style: FlowType.caption,
          ),
          const SizedBox(height: Space.md),
          for (final (i, sp) in a.services.indexed) ...[
            if (i > 0) const SizedBox(height: Space.md),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: FlowColors
                        .services[sp.service.tone % FlowColors.services.length]
                        .strong,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Text(
                    sp.service.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.bodyStrong,
                  ),
                ),
                AnimatedCounter(
                  value: sp.revenuePence.toDouble(),
                  format: (v) => Money.whole(v.round()),
                  style: FlowType.figureS,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ProgressBar(
                    value: sp.share / top,
                    height: 6,
                    color: FlowColors
                        .services[sp.service.tone % FlowColors.services.length]
                        .strong,
                  ),
                ),
                const SizedBox(width: Space.sm),
                SizedBox(
                  width: 82,
                  child: Text(
                    '${Numbers.grouped(sp.bookings)} · ${Numbers.percent(sp.share)}',
                    textAlign: TextAlign.right,
                    style: FlowType.caption.copyWith(
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
