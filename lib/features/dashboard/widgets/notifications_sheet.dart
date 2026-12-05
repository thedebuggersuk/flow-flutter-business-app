import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/flow_theme.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/flow_sheet.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../state/flow_controller.dart';
import 'activity_tile.dart';

/// Business notifications: every event in the activity stream, newest first.
Future<void> showNotificationsSheet(BuildContext context) {
  final container = ProviderScope.containerOf(context);
  return showFlowSheet<void>(
    context,
    builder: (_) => const _NotificationsSheet(),
  ).whenComplete(
    () => container.read(flowProvider.notifier).markNotificationsRead(),
  );
}

class _NotificationsSheet extends ConsumerWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final unread = s.unreadNotifications;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(
          title: 'Notifications',
          subtitle: unread == 0
              ? 'You\'re all caught up'
              : '$unread new since you last looked',
        ),
        FlowCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.md,
            vertical: 6,
          ),
          child: Column(
            children: [
              for (final (i, e) in s.activity.indexed) ...[
                if (i > 0) const Hairline(indent: 52),
                Entrance(
                  index: i,
                  child: Row(
                    children: [
                      Expanded(
                        child: ActivityTile(event: e, now: s.now),
                      ),
                      if (i < unread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: const BoxDecoration(
                            color: FlowColors.forest,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
