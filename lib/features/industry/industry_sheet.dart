import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_sheet.dart';
import '../../core/widgets/pressable.dart';
import '../../data/demo/industries.dart';
import '../../data/models/industry.dart';
import '../../state/flow_controller.dart';

/// Screen 07 — choose which demonstration business FLOW runs as.
Future<void> showIndustrySheet(BuildContext context) {
  return showFlowSheet<void>(context, builder: (_) => const _IndustrySheet());
}

class _IndustrySheet extends ConsumerWidget {
  const _IndustrySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(flowProvider.select((s) => s.profile.type));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle(
          title: 'Switch business',
          subtitle: 'One FLOW foundation, five industries. Terminology, services and data adapt instantly.',
        ),
        for (final (i, p) in Industries.all.indexed)
          Entrance(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: _IndustryCard(
                profile: p,
                selected: p.type == current,
                onTap: () {
                  if (p.type == current) {
                    Navigator.of(context).pop();
                    return;
                  }
                  Navigator.of(context).pop();
                  ref.read(industrySwitchProvider.notifier).set(p.type);
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _IndustryCard extends StatelessWidget {
  const _IndustryCard({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final IndustryProfile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? FlowColors.white : FlowColors.ink;
    final muted = selected
        ? FlowColors.textOnForestMuted
        : FlowColors.textSecondary;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.medium,
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: selected ? FlowColors.forest : FlowColors.white,
          borderRadius: Radii.card,
          border: Border.all(
            color: selected ? FlowColors.forest : FlowColors.hairline,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? FlowColors.lime : FlowColors.creamDeep,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(profile.icon, color: FlowColors.forest, size: 22),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.label.toUpperCase(),
                    style: FlowType.overline.copyWith(
                      color: selected
                          ? FlowColors.lime
                          : FlowColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.businessName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.heading.copyWith(color: fg),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${profile.terms.customers} · ${profile.terms.appointments} · ${profile.location}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.caption.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.xs),
            AnimatedSwitcher(
              duration: Motion.medium,
              child: selected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey('on'),
                      color: FlowColors.lime,
                    )
                  : const Icon(
                      Icons.arrow_forward_rounded,
                      key: ValueKey('off'),
                      size: 20,
                      color: FlowColors.textTertiary,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
