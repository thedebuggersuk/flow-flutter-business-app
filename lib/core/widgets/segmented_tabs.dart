import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';
import '../utils/haptics.dart';

/// A pill-shaped segmented control with a sliding indicator.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.dark = false,
    this.height = 40,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  /// Use on forest/ink surfaces.
  final bool dark;
  final double height;

  @override
  Widget build(BuildContext context) {
    final track = dark ? FlowColors.hairlineOnForest : FlowColors.creamDeep;
    final thumb = dark ? FlowColors.lime : FlowColors.white;
    const selected = FlowColors.ink;
    final idle = dark ? FlowColors.textOnForestMuted : FlowColors.textSecondary;

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: track, borderRadius: Radii.chip),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: Motion.medium,
                curve: Motion.springSnappy,
                left: w * index,
                top: 0,
                bottom: 0,
                width: w,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumb,
                    borderRadius: Radii.chip,
                    boxShadow: dark
                        ? null
                        : const [
                            BoxShadow(
                              color: Color(0x14171917),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == index) return;
                          Haptics.selection();
                          onChanged(i);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: Motion.fast,
                            style: FlowType.caption.copyWith(
                              fontWeight: FontWeight.w700,
                              color: i == index ? selected : idle,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
