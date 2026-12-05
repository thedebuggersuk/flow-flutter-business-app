import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/appointment.dart';
import '../../state/flow_controller.dart';
import 'widgets/appointment_card.dart';
import 'widgets/appointment_sheet.dart';
import 'widgets/date_strip.dart';
import 'widgets/waitlist_sheet.dart';

/// Screen 02 — Smart calendar.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final day = ref.watch(selectedDayProvider);
    final terms = s.profile.terms;
    final top = MediaQuery.of(context).padding.top;

    final booked = s.appointmentsOn(day);
    final slots = s.openSlotsOn(day);
    final isToday = Dates.sameDay(day, s.now);
    final items = _timeline(booked, slots, isToday ? s.now : null);

    return ListView(
      key: const PageStorageKey('calendar'),
      padding: EdgeInsets.only(
        top: top + Space.md,
        bottom: Space.navClearance(context),
      ),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: [
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: ScreenHeader(
              eyebrow: Dates.month(day),
              title: 'Schedule',
              trailing: RoundIconButton(
                icon: Icons.hourglass_top_rounded,
                semanticLabel: 'Waitlist',
                badge: s.waitlist.isEmpty ? null : '${s.waitlist.length}',
                onTap: () => showWaitlistSheet(context),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        const DateStrip(),
        const SizedBox(height: Space.lg),
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Entrance(
                  child: _DaySummary(
                    bookings: booked.length,
                    open: slots.length,
                    occupancy: s.occupancyOn(day),
                    label: terms.appointments,
                  ),
                ),
                const SizedBox(height: Space.lg),
                AnimatedSwitcher(
                  duration: Motion.medium,
                  switchInCurve: Motion.emphasised,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, ?current],
                  ),
                  child: AnimatedDiffColumn<_TimelineItem>(
                    key: ValueKey(day),
                    items: items,
                    keyOf: (i) => i.key,
                    itemBuilder: (context, item, animation, removing) =>
                        _TimelineRow(item: item, removing: removing),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Merges bookings, open slots and the "now" marker into time order.
  static List<_TimelineItem> _timeline(
    List<Appointment> booked,
    List<OpenSlot> slots,
    DateTime? now,
  ) {
    final items = [
      for (final a in booked) _TimelineItem.booking(a),
      for (final sl in slots) _TimelineItem.slot(sl),
    ]..sort((a, b) => a.start.compareTo(b.start));
    if (now != null) {
      final i = items.indexWhere((x) => x.start.isAfter(now));
      items.insert(i < 0 ? items.length : i, _TimelineItem.now(now));
    }
    return items;
  }
}

class _TimelineItem {
  _TimelineItem.booking(Appointment this.appointment)
    : slot = null,
      start = appointment.start,
      key = appointment.id;
  _TimelineItem.slot(OpenSlot this.slot)
    : appointment = null,
      start = slot.start,
      key = slot.id;
  _TimelineItem.now(this.start) : appointment = null, slot = null, key = 'now';

  final Appointment? appointment;
  final OpenSlot? slot;
  final DateTime start;
  final String key;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item, required this.removing});
  final _TimelineItem item;
  final bool removing;

  @override
  Widget build(BuildContext context) {
    if (item.appointment == null && item.slot == null) {
      return _NowMarker(time: item.start);
    }
    final a = item.appointment;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 50,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                Dates.time(item.start),
                style: FlowType.figureS.copyWith(
                  fontSize: 13,
                  color: a == null ? FlowColors.forest : FlowColors.ink,
                ),
              ),
            ),
          ),
          Expanded(
            child: a != null
                ? AppointmentCard(
                    appointment: a,
                    removing: removing,
                    onTap: () => showAppointmentSheet(context, a.id),
                  )
                : _SlotCard(slot: item.slot!),
          ),
        ],
      ),
    );
  }
}

class _NowMarker extends StatelessWidget {
  const _NowMarker({required this.time});
  final DateTime time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              Dates.time(time),
              style: FlowType.figureS.copyWith(
                fontSize: 12,
                color: FlowColors.forest,
              ),
            ),
          ),
          const _PulseDot(),
          Expanded(child: Container(height: 1.5, color: FlowColors.forest)),
          const SizedBox(width: 8),
          const Pill(
            label: 'Now',
            background: FlowColors.forest,
            foreground: FlowColors.lime,
            dense: true,
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 18,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 8 + 10 * _c.value,
              height: 8 + 10 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FlowColors.forest.withValues(
                  alpha: 0.25 * (1 - _c.value),
                ),
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: FlowColors.forest,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotCard extends ConsumerWidget {
  const _SlotCard({required this.slot});
  final OpenSlot slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only customers who can actually take this slot (length, availability
    // and a free team member).
    final waiting = ref.watch(
      flowProvider.select((s) => s.waitlistFor(slot).length),
    );
    final isToday = ref.watch(
      flowProvider.select((s) => Dates.sameDay(s.now, slot.start)),
    );
    return DashedBorder(
      color: FlowColors.forest.withValues(alpha: 0.45),
      radius: Radii.md + 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FlowColors.limeSoft.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(Radii.md + 2),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: FlowColors.lime,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded, color: FlowColors.forest),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available',
                    style: FlowType.bodyStrong.copyWith(
                      color: FlowColors.forest,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Dates.range(slot.start, slot.minutes)} · ${Dates.duration(slot.minutes)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.caption.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (isToday && waiting > 0)
              Pressable(
                onTap: () => showWaitlistSheet(context, slot: slot),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: const BoxDecoration(
                    color: FlowColors.forest,
                    borderRadius: Radii.chip,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 15,
                        color: FlowColors.lime,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Fill · $waiting',
                        style: FlowType.caption.copyWith(
                          color: FlowColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DaySummary extends StatelessWidget {
  const _DaySummary({
    required this.bookings,
    required this.open,
    required this.occupancy,
    required this.label,
  });

  final int bookings;
  final int open;
  final double occupancy;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FlowCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: _Stat(value: bookings.toDouble(), label: label),
          ),
          Container(width: 1, height: 36, color: FlowColors.hairline),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: Space.md),
              child: _Stat(
                value: open.toDouble(),
                label: open == 1 ? 'Open slot' : 'Open slots',
              ),
            ),
          ),
          Container(width: 1, height: 36, color: FlowColors.hairline),
          const SizedBox(width: Space.md),
          ProgressRing(
            value: occupancy,
            size: 46,
            stroke: 6,
            color: FlowColors.forest,
            child: AnimatedCounter(
              value: occupancy * 100,
              format: (v) => '${v.round()}%',
              style: FlowType.figureS.copyWith(fontSize: 11),
            ),
          ),
          const SizedBox(width: Space.xs),
          const Text('Booked', style: FlowType.caption),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final double value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedCounter(
            value: value,
            format: (v) => v.round().toString(),
            style: FlowType.figureM,
            startFraction: 0,
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FlowType.caption,
          ),
        ],
      ),
    );
  }
}
