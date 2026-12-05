import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/appointment.dart';
import '../../../state/flow_controller.dart';

/// Status label shared by every appointment presentation.
(String, Color, Color, IconData?) appointmentStatus(Appointment a) {
  if (a.status == AppointmentStatus.completed) {
    return (
      'Completed',
      FlowColors.creamDeep,
      FlowColors.textSecondary,
      Icons.check_rounded,
    );
  }
  if (a.status == AppointmentStatus.inProgress) {
    return ('In session', FlowColors.lime, FlowColors.ink, null);
  }
  if (!a.depositPaid) {
    return (
      'Deposit due',
      FlowColors.warningSoft,
      const Color(0xFF8A6416),
      null,
    );
  }
  return (
    'Confirmed',
    FlowColors.limeSoft,
    FlowColors.forest,
    Icons.check_rounded,
  );
}

/// A booking in the daily timeline.
class AppointmentCard extends ConsumerWidget {
  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
    this.removing = false,
  });

  final Appointment appointment;
  final VoidCallback onTap;

  /// True while the card collapses after a cancellation.
  final bool removing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final a = appointment;
    final customer = s.customer(a.customerId);
    final service = s.profile.service(a.serviceId);
    final tone = FlowColors.services[service.tone % FlowColors.services.length];
    final (label, bg, fg, icon) = appointmentStatus(a);
    final fresh = s.lastBookedAppointmentId == a.id;
    final done = a.status == AppointmentStatus.completed;

    return Pressable(
      onTap: removing ? null : onTap,
      child: _FreshGlow(
        active: fresh,
        child: AnimatedContainer(
          duration: Motion.medium,
          decoration: BoxDecoration(
            color: removing ? FlowColors.dangerSoft : FlowColors.white,
            borderRadius: BorderRadius.circular(Radii.md + 2),
            border: Border.all(color: FlowColors.hairline),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.md + 2),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 5,
                    color: removing ? FlowColors.danger : tone.strong,
                  ),
                  Expanded(
                    child: Opacity(
                      opacity: done ? 0.62 : 1,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                FlowAvatar(
                                  initials: customer.initials,
                                  tone: customer.avatarTone,
                                  size: 38,
                                ),
                                const SizedBox(width: Space.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        customer.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FlowType.bodyStrong.copyWith(
                                          decoration: removing
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        service.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: FlowType.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: Space.xs),
                                if (removing)
                                  const Pill(
                                    label: 'Cancelled',
                                    background: FlowColors.danger,
                                    foreground: FlowColors.white,
                                    dense: true,
                                  )
                                else if (fresh)
                                  const Pill(
                                    label: 'Waitlist',
                                    background: FlowColors.lime,
                                    foreground: FlowColors.ink,
                                    icon: Icons.bolt_rounded,
                                    dense: true,
                                  )
                                else
                                  Pill(
                                    label: label,
                                    background: bg,
                                    foreground: fg,
                                    icon: icon,
                                    dense: true,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 14,
                                  color: FlowColors.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  Dates.range(a.start, a.minutes),
                                  style: FlowType.caption.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: Space.sm),
                                const Icon(
                                  Icons.person_outline_rounded,
                                  size: 14,
                                  color: FlowColors.textTertiary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    a.staff,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: FlowType.caption,
                                  ),
                                ),
                                Text(
                                  Money.whole(service.pricePence),
                                  style: FlowType.figureS.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A lime halo that pulses twice and fades, marking a just-made booking.
class _FreshGlow extends StatefulWidget {
  const _FreshGlow({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_FreshGlow> createState() => _FreshGlowState();
}

class _FreshGlowState extends State<_FreshGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.forward();
  }

  @override
  void didUpdateWidget(_FreshGlow old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        // Two soft pulses, then rest on a thin lime outline.
        final t = _c.value;
        final pulse = (1 - (t * 2 % 1)) * (t < 0.9 ? 1 : 0);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md + 4),
            boxShadow: [
              BoxShadow(
                color: FlowColors.lime.withValues(alpha: 0.55 * pulse),
                blurRadius: 18 * pulse,
                spreadRadius: 3 * pulse,
              ),
            ],
          ),
          position: DecorationPosition.background,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: FlowColors.lime,
              borderRadius: BorderRadius.circular(Radii.md + 4),
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Compact "up next" row for the dashboard.
class UpNextTile extends ConsumerWidget {
  const UpNextTile({super.key, required this.appointment, required this.onTap});
  final Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final a = appointment;
    final customer = s.customer(a.customerId);
    final service = s.profile.service(a.serviceId);
    final tone = FlowColors.services[service.tone % FlowColors.services.length];
    final live = a.status == AppointmentStatus.inProgress;

    return Pressable(
      onTap: onTap,
      child: FlowCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: live ? FlowColors.lime : tone.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    Dates.time(a.start),
                    style: FlowType.figureS.copyWith(
                      color: live ? FlowColors.ink : tone.strong,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    live ? 'Now' : '${a.minutes}m',
                    style: FlowType.caption.copyWith(
                      fontSize: 11,
                      color: live
                          ? FlowColors.forest
                          : tone.strong.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            FlowAvatar(
              initials: customer.initials,
              tone: customer.avatarTone,
              size: 36,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.bodyStrong,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${service.name} · ${a.staff}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.caption,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: FlowColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
