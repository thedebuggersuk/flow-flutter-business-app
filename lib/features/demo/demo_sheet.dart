import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/animated_counter.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/flow_sheet.dart';
import '../../core/widgets/flow_toast.dart';
import '../../core/widgets/progress_ring.dart';
import '../../core/widgets/surfaces.dart';
import '../../state/flow_controller.dart';
import '../../state/flow_state.dart';
import '../industry/industry_sheet.dart';

/// Demo mode control centre: workflow checklist, reset and business switch.
Future<void> showDemoSheet(BuildContext context) {
  return showFlowSheet<void>(context, builder: (_) => const _DemoSheet());
}

class _DemoSheet extends ConsumerWidget {
  const _DemoSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(flowProvider.select((s) => s.completedSteps));
    const steps = WorkflowStep.values;
    final progress = done.length / steps.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: SheetTitle(
                title: 'Demo mode',
                subtitle:
                    'Fictional data. No real customers, no real payments.',
              ),
            ),
            ProgressRing(
              value: progress,
              size: 54,
              stroke: 6,
              color: FlowColors.forest,
              child: Text(
                '${done.length}/${steps.length}',
                style: FlowType.figureS.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
        FlowCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: Space.xs,
          ),
          child: Column(
            children: [
              for (final (i, step) in steps.indexed) ...[
                if (i > 0) const Hairline(indent: 40),
                _StepRow(
                  index: i + 1,
                  label: step.label,
                  done: done.contains(step),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        FlowButton(
          label: 'Reset demo data',
          icon: Icons.restart_alt_rounded,
          onPressed: () {
            Haptics.confirm();
            final container = ProviderScope.containerOf(context);
            final overlay = Navigator.of(context, rootNavigator: true).context;
            Navigator.of(context).pop();
            container.read(flowProvider.notifier).resetDemo();
            AnimatedCounter.forgetAll();
            container.read(tabProvider.notifier).set(AppTab.home);
            container.read(walletSegmentProvider.notifier).set(0);
            container
                .read(selectedDayProvider.notifier)
                .set(container.read(flowProvider).today);
            container
                .read(demoEpochProvider.notifier)
                .set(container.read(demoEpochProvider) + 1);
            showFlowToast(
              overlay,
              'Demo reset · ready to record',
              icon: Icons.restart_alt_rounded,
            );
          },
        ),
        const SizedBox(height: Space.sm),
        FlowButton(
          label: 'Switch business',
          icon: Icons.swap_horiz_rounded,
          style: FlowButtonStyle.ghost,
          onPressed: () {
            final root = Navigator.of(context, rootNavigator: true).context;
            Navigator.of(context).pop();
            showIndustrySheet(root);
          },
        ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.label,
    required this.done,
  });
  final int index;
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          AnimatedContainer(
            duration: Motion.medium,
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? FlowColors.lime : FlowColors.creamDeep,
              shape: BoxShape.circle,
            ),
            child: done
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: FlowColors.forest,
                  )
                : Text(
                    '$index',
                    style: FlowType.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              label,
              style: FlowType.body.copyWith(
                color: done ? FlowColors.ink : FlowColors.textSecondary,
                fontWeight: done ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
