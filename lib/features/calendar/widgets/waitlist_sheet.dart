import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_state.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/flow_button.dart';
import '../../../core/widgets/flow_sheet.dart';
import '../../../core/widgets/flow_toast.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/appointment.dart';
import '../../../state/flow_controller.dart';

/// Waitlist management and slot filling in one sheet.
///
/// Choose an open slot, choose a waitlisted customer, send the offer. The
/// offer plays out as sending → accepted before the booking is written, so
/// the viewer sees cause and effect: the sheet closes and the new booking
/// grows into the calendar where the slot used to be.
Future<void> showWaitlistSheet(BuildContext context, {OpenSlot? slot}) {
  return showFlowSheet<void>(
    context,
    builder: (_) => _WaitlistSheet(initialSlot: slot),
  );
}

enum _Stage { choosing, sending, accepted }

class _WaitlistSheet extends ConsumerStatefulWidget {
  const _WaitlistSheet({this.initialSlot});
  final OpenSlot? initialSlot;

  @override
  ConsumerState<_WaitlistSheet> createState() => _WaitlistSheetState();
}

class _WaitlistSheetState extends ConsumerState<_WaitlistSheet> {
  OpenSlot? _slot;
  String? _entryId;
  _Stage _stage = _Stage.choosing;

  @override
  void initState() {
    super.initState();
    final s = ref.read(flowProvider);
    _slot = widget.initialSlot ?? s.openSlotsOn(s.today).firstOrNull;
    _entryId = _bestMatch(_slot);
  }

  /// See [FlowState.waitlistFor] for how customers are ranked.
  String? _bestMatch(OpenSlot? slot) =>
      slot == null ? null : ref.read(flowProvider).bestMatchFor(slot)?.id;

  Future<void> _offer() async {
    final slot = _slot;
    final entryId = _entryId;
    if (slot == null || entryId == null) return;
    final s = ref.read(flowProvider);
    final entry = s.waitlist.firstWhere((w) => w.id == entryId);
    final customer = s.customer(entry.customerId);

    Haptics.tap();
    setState(() => _stage = _Stage.sending);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    Haptics.success();
    setState(() => _stage = _Stage.accepted);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final container = ProviderScope.containerOf(context);
    final overlayContext = Navigator.of(context, rootNavigator: true).context;
    Navigator.of(context).pop();
    await Future<void>.delayed(const Duration(milliseconds: 240));
    await focusCalendar(container, Dates.dateOnly(slot.start));
    container
        .read(flowProvider.notifier)
        .bookFromWaitlist(waitlistId: entryId, slot: slot);
    if (overlayContext.mounted) {
      showFlowToast(
        overlayContext,
        '${customer.firstName} booked · deposit requested',
        icon: Icons.bolt_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final slots = s.openSlotsOn(s.today);
    final terms = s.profile.terms;
    final busy = _stage != _Stage.choosing;
    final selected = s.waitlist.where((w) => w.id == _entryId).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(
          title: 'Waitlist',
          subtitle:
              '${s.waitlist.length} ${terms.customers.toLowerCase()} waiting · '
              'offer an open slot to fill your day',
        ),
        const Text('OPEN TODAY', style: FlowType.overline),
        const SizedBox(height: Space.xs),
        if (slots.isEmpty)
          const Text('No open slots today.', style: FlowType.caption)
        else
          SizedBox(
            height: 58,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: slots.length,
              separatorBuilder: (_, _) => const SizedBox(width: Space.xs),
              itemBuilder: (context, i) {
                final slot = slots[i];
                final on = slot == _slot;
                return Pressable(
                  onTap: busy
                      ? null
                      : () => setState(() {
                          _slot = slot;
                          _entryId = _bestMatch(slot);
                        }),
                  child: AnimatedContainer(
                    duration: Motion.medium,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: on ? FlowColors.forest : FlowColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: on ? FlowColors.forest : FlowColors.hairline,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          Dates.time(slot.start),
                          style: FlowType.figureS.copyWith(
                            color: on ? FlowColors.white : FlowColors.ink,
                          ),
                        ),
                        Text(
                          Dates.duration(slot.minutes),
                          style: FlowType.caption.copyWith(
                            fontSize: 11,
                            color: on
                                ? FlowColors.lime
                                : FlowColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: Space.lg),
        const Text('WAITING', style: FlowType.overline),
        const SizedBox(height: Space.xs),
        if (s.waitlist.isEmpty)
          const FlowCard(
            child: Text(
              'Everyone on the waitlist has been booked.',
              style: FlowType.caption,
            ),
          ),
        for (final (i, w) in s.waitlist.indexed)
          Entrance(
            index: i,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: _WaitlistTile(
                entry: w,
                slot: _slot,
                selected: w.id == _entryId,
                bestMatch: w.id == _bestMatch(_slot),
                stage: w.id == _entryId ? _stage : _Stage.choosing,
                onTap: busy ? null : () => setState(() => _entryId = w.id),
              ),
            ),
          ),
        const SizedBox(height: Space.md),
        FlowButton(
          label: switch (_stage) {
            _Stage.choosing when selected == null || _slot == null =>
              'Choose a slot and a ${terms.customer.toLowerCase()}',
            _Stage.choosing =>
              'Offer ${Dates.time(_slot!.start)} to ${s.customer(selected!.customerId).firstName}',
            _Stage.sending => 'Sending offer…',
            _Stage.accepted => 'Offer accepted',
          },
          icon: _stage == _Stage.accepted
              ? Icons.check_rounded
              : Icons.send_rounded,
          style: FlowButtonStyle.lime,
          busy: _stage == _Stage.sending,
          onPressed: switch (_stage) {
            _Stage.accepted => () {},
            _ when selected == null || _slot == null || busy => null,
            _ => _offer,
          },
        ),
      ],
    );
  }
}

class _WaitlistTile extends ConsumerWidget {
  const _WaitlistTile({
    required this.entry,
    required this.slot,
    required this.selected,
    required this.bestMatch,
    required this.stage,
    required this.onTap,
  });

  final WaitlistEntry entry;
  final OpenSlot? slot;
  final bool selected;
  final bool bestMatch;
  final _Stage stage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final customer = s.customer(entry.customerId);
    final service = s.profile.service(entry.serviceId);
    final mismatch = slot == null ? null : s.waitlistMismatch(entry, slot!);
    final fits = mismatch == null;
    final tier = s.profile.tier(customer.tierId);

    return Pressable(
      onTap: fits ? onTap : null,
      child: AnimatedOpacity(
        duration: Motion.medium,
        opacity: fits ? 1 : 0.5,
        child: AnimatedContainer(
          duration: Motion.medium,
          curve: Motion.ease,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: FlowColors.white,
            borderRadius: Radii.card,
            border: Border.all(
              color: selected ? FlowColors.forest : FlowColors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              FlowAvatar(
                initials: customer.initials,
                tone: customer.avatarTone,
                size: 42,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            customer.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FlowType.bodyStrong,
                          ),
                        ),
                        if (bestMatch) ...[
                          const SizedBox(width: 6),
                          const Pill(
                            label: 'Best match',
                            background: FlowColors.lime,
                            dense: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${service.name} · ${Dates.duration(service.minutes)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FlowType.caption.copyWith(color: FlowColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mismatch ??
                          '${entry.availability} · waiting ${Dates.relative(entry.since, s.now).replaceAll(' ago', '')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FlowType.caption.copyWith(fontSize: 11),
                    ),
                    if (tier != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${tier.name} · ${Numbers.grouped(customer.points)} pts',
                        style: FlowType.caption.copyWith(
                          fontSize: 11,
                          color: FlowColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              SizedBox.square(
                dimension: 28,
                child: AnimatedSwitcher(
                  duration: Motion.medium,
                  transitionBuilder: (child, a) => ScaleTransition(
                    scale: CurvedAnimation(
                      parent: a,
                      curve: Motion.springSnappy,
                    ),
                    child: child,
                  ),
                  child: switch (stage) {
                    _Stage.sending => const Padding(
                      key: ValueKey('sending'),
                      padding: EdgeInsets.all(4),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: FlowColors.forest,
                      ),
                    ),
                    _Stage.accepted => Container(
                      key: const ValueKey('accepted'),
                      decoration: const BoxDecoration(
                        color: FlowColors.lime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: FlowColors.forest,
                      ),
                    ),
                    _Stage.choosing => Container(
                      key: ValueKey('radio-$selected'),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? FlowColors.forest : null,
                        border: Border.all(
                          color: selected
                              ? FlowColors.forest
                              : FlowColors.hairlineStrong,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: FlowColors.white,
                            )
                          : null,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
