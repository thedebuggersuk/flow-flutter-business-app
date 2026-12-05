import 'package:flutter/material.dart';

import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/activity.dart';

/// Icon and colours for each kind of business event.
(IconData, Color, Color) activityStyle(ActivityKind kind) => switch (kind) {
  ActivityKind.payment => (
    Icons.south_west_rounded,
    FlowColors.limeSoft,
    FlowColors.forest,
  ),
  ActivityKind.booking => (
    Icons.event_available_rounded,
    FlowColors.services[0].soft,
    FlowColors.forest,
  ),
  ActivityKind.cancellation => (
    Icons.event_busy_rounded,
    FlowColors.dangerSoft,
    FlowColors.danger,
  ),
  ActivityKind.waitlist => (
    Icons.hourglass_top_rounded,
    FlowColors.warningSoft,
    const Color(0xFF8A6416),
  ),
  ActivityKind.checkIn => (
    Icons.login_rounded,
    FlowColors.services[5].soft,
    FlowColors.services[5].strong,
  ),
  ActivityKind.membership => (
    Icons.workspace_premium_outlined,
    FlowColors.services[3].soft,
    FlowColors.services[3].strong,
  ),
  ActivityKind.reward => (
    Icons.redeem_rounded,
    FlowColors.lime,
    FlowColors.forest,
  ),
  ActivityKind.redemption => (
    Icons.celebration_outlined,
    FlowColors.lime,
    FlowColors.forest,
  ),
};

class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.event, required this.now});
  final ActivityEvent event;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = activityStyle(event.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          IconTile(
            icon: icon,
            background: bg,
            foreground: fg,
            size: 40,
            circle: true,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.bodyStrong.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  event.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FlowType.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.xs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (event.amountPence != null)
                Text(
                  '+${Money.format(event.amountPence!)}',
                  style: FlowType.figureS.copyWith(
                    color: FlowColors.forest,
                    fontSize: 13,
                  ),
                ),
              Text(
                Dates.relative(event.at, now),
                style: FlowType.caption.copyWith(
                  fontSize: 11,
                  color: FlowColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
