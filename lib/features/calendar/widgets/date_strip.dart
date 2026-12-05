import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_state.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../state/flow_controller.dart';

/// Horizontal day picker. Shows three days back and two weeks ahead, with a
/// dot per day indicating how busy it is.
class DateStrip extends ConsumerStatefulWidget {
  const DateStrip({super.key});

  @override
  ConsumerState<DateStrip> createState() => _DateStripState();
}

class _DateStripState extends ConsumerState<DateStrip> {
  static const _back = 3;
  static const _days = 17;
  static const _width = 56.0;
  static const _gap = 8.0;

  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final s = ref.read(flowProvider);
    final selected = ref.read(selectedDayProvider);
    final index = selected.difference(s.today).inDays + _back;
    _scroll = ScrollController(
      initialScrollOffset: ((index - 1) * (_width + _gap)).clamp(
        0,
        double.infinity,
      ),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final selected = ref.watch(selectedDayProvider);

    return SizedBox(
      height: 84,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        itemCount: _days,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final day = s.today.add(Duration(days: i - _back));
          final on = Dates.sameDay(day, selected);
          final isToday = Dates.sameDay(day, s.today);
          final load = s.occupancyOn(day);
          return GestureDetector(
            onTap: () {
              if (on) return;
              Haptics.selection();
              ref.read(selectedDayProvider.notifier).set(day);
            },
            child: AnimatedContainer(
              duration: Motion.medium,
              curve: Motion.ease,
              width: _width,
              decoration: BoxDecoration(
                color: on ? FlowColors.forest : FlowColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: on
                      ? FlowColors.forest
                      : (isToday
                            ? FlowColors.forest.withValues(alpha: 0.4)
                            : FlowColors.hairline),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isToday ? 'Today' : Dates.weekday(day),
                    style: FlowType.caption.copyWith(
                      fontSize: 11,
                      color: on
                          ? FlowColors.textOnForestMuted
                          : FlowColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.day}',
                    style: FlowType.figureM.copyWith(
                      fontSize: 20,
                      color: on ? FlowColors.white : FlowColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: Motion.medium,
                    width: 6 + 14 * load,
                    height: 4,
                    decoration: BoxDecoration(
                      color: on
                          ? FlowColors.lime
                          : FlowColors.forest.withValues(
                              alpha: 0.25 + 0.5 * load,
                            ),
                      borderRadius: Radii.chip,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
