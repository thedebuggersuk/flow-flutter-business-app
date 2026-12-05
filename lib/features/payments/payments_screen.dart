import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/segmented_tabs.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/payment.dart';
import '../../state/flow_controller.dart';
import 'checkout_screen.dart';
import 'widgets/payment_tile.dart';

/// Screen 04 — Payments overview.
class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final top = MediaQuery.of(context).padding.top;
    final outstanding = s.outstanding;
    final paid = s.paidToday;
    final collected = s.takingsToday;
    final owed = s.outstandingTotal;
    final list = _segment == 0 ? outstanding : paid;

    return ListView(
      key: const PageStorageKey('payments'),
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
                ScreenHeader(eyebrow: Dates.dayLong(s.now), title: 'Payments'),
                const SizedBox(height: Space.lg),
                Entrance(
                  child: Container(
                    padding: const EdgeInsets.all(Space.lg),
                    decoration: const BoxDecoration(
                      color: FlowColors.ink,
                      borderRadius: Radii.cardLarge,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'COLLECTED TODAY',
                          style: FlowType.overline.copyWith(
                            color: FlowColors.textOnForestMuted,
                          ),
                        ),
                        const SizedBox(height: Space.sm),
                        AnimatedCounter(
                          value: collected.toDouble(),
                          memoryKey: 'revenue-payments',
                          format: Money.fromDouble,
                          style: FlowType.figureXL.copyWith(
                            color: FlowColors.white,
                          ),
                        ),
                        const SizedBox(height: Space.lg),
                        ProgressBar(
                          value: collected / (collected + owed),
                          height: 8,
                          color: FlowColors.lime,
                          track: const Color(0x26FFFFFF),
                        ),
                        const SizedBox(height: Space.sm),
                        Row(
                          children: [
                            _Legend(
                              label: '${paid.length} payments',
                              color: FlowColors.lime,
                            ),
                            const Spacer(),
                            _Legend(
                              label: '${Money.format(owed)} outstanding',
                              color: const Color(0x66FFFFFF),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.lg),
                Entrance(
                  index: 1,
                  child: SegmentedTabs(
                    height: 46,
                    labels: [
                      'Outstanding · ${outstanding.length}',
                      'Collected · ${paid.length}',
                    ],
                    index: _segment,
                    onChanged: (i) => setState(() => _segment = i),
                  ),
                ),
                const SizedBox(height: Space.md),
                AnimatedSwitcher(
                  duration: Motion.medium,
                  child: list.isEmpty
                      ? _AllClear(
                          key: ValueKey('empty-$_segment'),
                          paidView: _segment == 1,
                        )
                      : const SizedBox.shrink(),
                ),
                AnimatedSwitcher(
                  duration: Motion.medium,
                  switchInCurve: Motion.emphasised,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, ?current],
                  ),
                  child: AnimatedDiffColumn<Payment>(
                    key: ValueKey(_segment),
                    items: list,
                    keyOf: (p) => p.id,
                    itemBuilder: (context, p, _, _) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: Entrance(
                        index: list.indexOf(p) + 2,
                        child: PaymentTile(
                          payment: p,
                          state: s,
                          onTap: p.isPaid
                              ? null
                              : () => CheckoutScreen.open(context, p.id),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: FlowType.caption.copyWith(color: FlowColors.textOnForest),
        ),
      ],
    );
  }
}

class _AllClear extends StatelessWidget {
  const _AllClear({super.key, required this.paidView});
  final bool paidView;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxl),
      child: Column(
        children: [
          const IconTile(
            icon: Icons.done_all_rounded,
            size: 56,
            circle: true,
            background: FlowColors.lime,
            foreground: FlowColors.forest,
          ),
          const SizedBox(height: Space.md),
          Text(
            paidView ? 'Nothing collected yet' : 'All settled',
            style: FlowType.heading,
          ),
          const SizedBox(height: 4),
          Text(
            paidView
                ? 'Payments you take today appear here.'
                : 'No outstanding payments. Nicely done.',
            style: FlowType.caption,
          ),
        ],
      ),
    );
  }
}
