import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_state.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/flow_button.dart';
import '../../../core/widgets/flow_sheet.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/appointment.dart';
import '../../../state/flow_controller.dart';
import 'appointment_card.dart';

/// Appointment details with cancellation management.
///
/// Cancelling is a deliberate two-step action: the destructive button first
/// asks for confirmation in place, then the sheet closes so the viewer sees
/// the booking collapse in the timeline behind it.
Future<void> showAppointmentSheet(BuildContext context, String appointmentId) {
  return showFlowSheet<void>(
    context,
    builder: (_) => _AppointmentSheet(appointmentId: appointmentId),
  );
}

class _AppointmentSheet extends ConsumerStatefulWidget {
  const _AppointmentSheet({required this.appointmentId});
  final String appointmentId;

  @override
  ConsumerState<_AppointmentSheet> createState() => _AppointmentSheetState();
}

class _AppointmentSheetState extends ConsumerState<_AppointmentSheet> {
  bool _confirming = false;

  Future<void> _cancel() async {
    if (!_confirming) {
      Haptics.selection();
      setState(() => _confirming = true);
      return;
    }
    Haptics.confirm();
    final container = ProviderScope.containerOf(context);
    final a = container.read(flowProvider).appointment(widget.appointmentId)!;
    Navigator.of(context).pop();
    await Future<void>.delayed(const Duration(milliseconds: 240));
    await focusCalendar(container, Dates.dateOnly(a.start));
    container
        .read(flowProvider.notifier)
        .cancelAppointment(widget.appointmentId);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final a = s.appointment(widget.appointmentId);
    if (a == null) return const SizedBox.shrink();
    final customer = s.customer(a.customerId);
    final service = s.profile.service(a.serviceId);
    final terms = s.profile.terms;
    final (label, bg, fg, icon) = appointmentStatus(a);
    final cancellable = a.status == AppointmentStatus.confirmed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            FlowAvatar(
              initials: customer.initials,
              tone: customer.avatarTone,
              size: 56,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customer.fullName, style: FlowType.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    '${terms.customer} since ${Dates.month(customer.memberSince)}',
                    style: FlowType.caption,
                  ),
                ],
              ),
            ),
            Pill(label: label, background: bg, foreground: fg, icon: icon),
          ],
        ),
        const SizedBox(height: Space.lg),
        FlowCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Row(
                Icons.auto_awesome_outlined,
                terms.appointment,
                service.name,
              ),
              const Hairline(indent: 52),
              _Row(
                Icons.schedule_rounded,
                'When',
                '${Dates.dayShort(a.start)} · ${Dates.range(a.start, a.minutes)}',
              ),
              const Hairline(indent: 52),
              _Row(Icons.person_outline_rounded, terms.staff, a.staff),
              const Hairline(indent: 52),
              _Row(
                Icons.payments_outlined,
                'Price',
                Money.format(service.pricePence),
              ),
              const Hairline(indent: 52),
              _Row(
                Icons.verified_outlined,
                'Deposit',
                a.depositPaid
                    ? '${Money.format(a.depositPence)} paid · '
                          '${Money.format(s.balanceFor(a))} balance'
                    : '${Money.format(a.depositPence)} · due',
              ),
            ],
          ),
        ),
        if (customer.notes.isNotEmpty) ...[
          const SizedBox(height: Space.sm),
          FlowCard(
            color: FlowColors.creamDeep,
            border: false,
            padding: const EdgeInsets.all(Space.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.sticky_note_2_outlined,
                  size: 18,
                  color: FlowColors.textSecondary,
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(customer.notes.first, style: FlowType.body),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Space.lg),
        if (cancellable) ...[
          AnimatedSwitcher(
            duration: Motion.medium,
            child: _confirming
                ? Padding(
                    key: const ValueKey('confirm'),
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Text(
                      'Cancel ${customer.firstName}\'s ${terms.appointment.toLowerCase()}? '
                      'The ${Dates.time(a.start)} slot will open for the waitlist.'
                      '${a.depositPaid ? ' Their ${Money.format(a.depositPence)} deposit stays on account.' : ''}',
                      textAlign: TextAlign.center,
                      style: FlowType.caption,
                    ),
                  )
                : const SizedBox(key: ValueKey('idle')),
          ),
          FlowButton(
            label: _confirming
                ? 'Yes, cancel ${terms.appointment.toLowerCase()}'
                : 'Cancel ${terms.appointment.toLowerCase()}',
            icon: Icons.event_busy_rounded,
            style: FlowButtonStyle.danger,
            onPressed: _cancel,
          ),
          const SizedBox(height: Space.sm),
        ],
        FlowButton(
          label: 'Done',
          style: FlowButtonStyle.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: FlowColors.textSecondary),
          const SizedBox(width: Space.md),
          Text(label, style: FlowType.caption),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FlowType.bodyStrong.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
