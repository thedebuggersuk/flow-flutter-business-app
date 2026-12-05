import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/formatters.dart';
import '../data/demo/demo_seed.dart';
import '../data/demo/industries.dart';
import '../data/models/activity.dart';
import '../data/models/appointment.dart';
import '../data/models/industry.dart';
import '../data/models/payment.dart';
import 'flow_state.dart';

/// The demo clock: today's real date at a fixed 10:42 so the schedule,
/// greeting and "up next" list look identical on every recording.
final demoClockProvider = Provider<DateTime>((ref) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, 10, 42);
});

/// The industry the demo starts in.
final initialIndustryProvider = Provider<IndustryType>(
  (ref) => IndustryType.dental,
);

final flowProvider = NotifierProvider<FlowController, FlowState>(
  FlowController.new,
);

/// Every business action in FLOW goes through this controller.
///
/// Actions are pure state transitions: no timers, no I/O. UI layers own the
/// choreography (sending offers, processing payments) and call in here once
/// the visible moment has played out.
class FlowController extends Notifier<FlowState> {
  @override
  FlowState build() => DemoSeed.build(
    Industries.of(ref.read(initialIndustryProvider)),
    ref.read(demoClockProvider),
  );

  /// Restores predictable sample data for the current industry.
  void resetDemo() => state = DemoSeed.build(state.profile, state.now);

  void switchIndustry(IndustryType type) {
    if (type == state.profile.type) return;
    state = DemoSeed.build(Industries.of(type), state.now);
  }

  // ------------------------------------------------------------- schedule

  /// Step 1–2: cancelling frees the booking's time, which surfaces as an
  /// [OpenSlot] because slots are derived from gaps in the schedule.
  void cancelAppointment(String appointmentId) {
    final appt = state.appointment(appointmentId);
    if (appt == null || appt.status != AppointmentStatus.confirmed) return;
    final customer = state.customer(appt.customerId);
    final service = state.profile.service(appt.serviceId);

    state = state.copyWith(
      appointments: [
        for (final a in state.appointments)
          a.id == appointmentId
              ? a.copyWith(status: AppointmentStatus.cancelled)
              : a,
      ],
      // An unpaid deposit for a cancelled booking is no longer owed.
      payments: state.payments
          .where((p) => !(p.appointmentId == appointmentId && !p.isPaid))
          .toList(),
      activity: [
        _event(
          ActivityKind.cancellation,
          '${customer.shortName} cancelled',
          appt.depositPaid
              ? '${service.name} · ${Dates.range(appt.start, appt.minutes)} is now open · ${Money.format(appt.depositPence)} deposit kept on account'
              : '${service.name} · ${Dates.range(appt.start, appt.minutes)} is now open',
        ),
        ...state.activity,
      ],
      unreadNotifications: state.unreadNotifications + 1,
      sequence: state.sequence + 1,
      completedSteps: {
        ...state.completedSteps,
        WorkflowStep.cancelled,
        WorkflowStep.slotOpened,
      },
    );
  }

  /// Step 3–4: the chosen waitlisted customer takes the slot with a
  /// qualified, free team member. A deposit is raised as an outstanding
  /// payment, ready to collect.
  ///
  /// Returns the new appointment id, or null if the slot has gone or the
  /// customer doesn't fit it (length, availability or staff).
  String? bookFromWaitlist({
    required String waitlistId,
    required OpenSlot slot,
  }) {
    final entry = state.waitlist.where((w) => w.id == waitlistId).firstOrNull;
    if (entry == null) return null;
    // The slot must still be open, and the customer must fit it: service
    // length, their availability, and a qualified team member who is free.
    final stillOpen = state
        .openSlotsOn(slot.start)
        .any((o) => !o.start.isAfter(slot.start) && !o.end.isBefore(slot.end));
    if (!stillOpen || state.waitlistMismatch(entry, slot) != null) return null;
    final service = state.profile.service(entry.serviceId);
    final clinician = state.clinicianFor(service, slot.start)!;

    final customer = state.customer(entry.customerId);
    final seq = state.sequence;
    final appointmentId = 'a-wl-$seq';
    final appointment = Appointment(
      id: appointmentId,
      customerId: customer.id,
      serviceId: service.id,
      staff: clinician,
      start: slot.start,
      minutes: service.minutes,
      status: AppointmentStatus.confirmed,
      depositPence: service.depositPence,
      depositPaid: false,
      source: BookingSource.waitlist,
    );
    final deposit = Payment(
      id: 'p-dep-$appointmentId',
      customerId: customer.id,
      appointmentId: appointmentId,
      description: '${service.name} · deposit',
      amountPence: service.depositPence,
      status: PaymentStatus.outstanding,
      kind: PaymentKind.deposit,
      createdAt: state.now,
      reference: 'FL-${4300 + seq}',
    );

    state = state.copyWith(
      appointments: [...state.appointments, appointment],
      waitlist: state.waitlist.where((w) => w.id != waitlistId).toList(),
      payments: [...state.payments, deposit],
      activity: [
        _event(
          ActivityKind.booking,
          '${customer.shortName} booked from the waitlist',
          '${service.name} · ${Dates.range(slot.start, service.minutes)}',
        ),
        ...state.activity,
      ],
      lastBookedAppointmentId: appointmentId,
      unreadNotifications: state.unreadNotifications + 1,
      sequence: seq + 1,
      completedSteps: {
        ...state.completedSteps,
        WorkflowStep.waitlistSelected,
        WorkflowStep.booked,
      },
    );
    return appointmentId;
  }

  // ------------------------------------------------------------- payments

  /// Step 5–8: collecting a payment updates the day's takings, marks a
  /// deposit paid (held, not yet earned) or completes the visit when its
  /// balance is paid, credits loyalty points on the amount paid and, if the
  /// threshold is crossed, unlocks a reward. Returns a [PaymentOutcome] for
  /// the receipt.
  PaymentOutcome? collectPayment(String paymentId, PaymentMethod method) {
    final payment = state.payments.where((p) => p.id == paymentId).firstOrNull;
    if (payment == null || payment.isPaid) return null;

    final rewards = state.profile.rewards;
    final earned = payment.customerId == null
        ? 0
        : rewards.pointsFor(payment.amountPence);
    final customer = payment.customerId == null
        ? null
        : state.customer(payment.customerId!);
    final before = customer?.points ?? 0;
    final after = before + earned;
    final unlocked =
        customer != null &&
        before < rewards.threshold &&
        after >= rewards.threshold;

    final steps = {...state.completedSteps};
    final fromWaitlist =
        state.appointment(payment.appointmentId)?.source ==
        BookingSource.waitlist;
    if (fromWaitlist) {
      steps.addAll([
        WorkflowStep.depositCollected,
        WorkflowStep.dashboardUpdated,
        WorkflowStep.pointsIncreased,
      ]);
    }
    if (unlocked) steps.add(WorkflowStep.rewardAvailable);

    final events = [
      _event(
        ActivityKind.payment,
        customer == null
            ? 'Payment received'
            : 'Payment from ${customer.shortName}',
        '${payment.description} · ${method.label}',
        amount: payment.amountPence,
      ),
      if (unlocked)
        _event(
          ActivityKind.reward,
          '${customer.shortName} unlocked a reward',
          rewards.rewardName,
          offset: 1,
        ),
    ];

    state = state.copyWith(
      payments: [
        for (final p in state.payments)
          p.id == paymentId ? p.markPaid(method, state.now) : p,
      ],
      appointments: [
        for (final a in state.appointments)
          if (a.id != payment.appointmentId)
            a
          else if (payment.kind == PaymentKind.deposit)
            a.copyWith(depositPaid: true)
          // Paying the balance completes the visit, which is when its
          // deposit is earned.
          else if (payment.kind == PaymentKind.balance &&
              a.status == AppointmentStatus.inProgress)
            a.copyWith(status: AppointmentStatus.completed)
          else
            a,
      ],
      customers: [
        for (final c in state.customers)
          c.id == customer?.id
              ? c.copyWith(
                  points: after,
                  lifetimeSpendPence:
                      c.lifetimeSpendPence + payment.amountPence,
                  monthlySpendPence: [
                    ...c.monthlySpendPence.take(5),
                    c.monthlySpendPence.last + payment.amountPence,
                  ],
                )
              : c,
      ],
      activity: [...events.reversed, ...state.activity],
      lastRewardCustomerId: unlocked ? customer.id : null,
      unreadNotifications: state.unreadNotifications + events.length,
      sequence: state.sequence + events.length,
      completedSteps: steps,
    );

    return PaymentOutcome(
      payment: state.payment(paymentId),
      pointsEarned: earned,
      pointsBefore: before,
      pointsAfter: after,
      rewardUnlocked: unlocked,
    );
  }

  // -------------------------------------------------------------- loyalty

  /// Spends a reward's worth of points. Returns false if not yet eligible.
  bool redeemReward(String customerId) {
    final rewards = state.profile.rewards;
    final customer = state.customer(customerId);
    if (customer.points < rewards.threshold) return false;
    state = state.copyWith(
      customers: [
        for (final c in state.customers)
          c.id == customerId
              ? c.copyWith(
                  points: c.points - rewards.threshold,
                  rewardsRedeemed: c.rewardsRedeemed + 1,
                )
              : c,
      ],
      activity: [
        _event(
          ActivityKind.redemption,
          '${customer.shortName} redeemed a reward',
          rewards.rewardName,
        ),
        ...state.activity,
      ],
      sequence: state.sequence + 1,
    );
    return true;
  }

  // ------------------------------------------------------------ customers

  void addNote(String customerId, String note) {
    final text = note.trim();
    if (text.isEmpty) return;
    state = state.copyWith(
      customers: [
        for (final c in state.customers)
          c.id == customerId ? c.copyWith(notes: [text, ...c.notes]) : c,
      ],
    );
  }

  void markNotificationsRead() =>
      state = state.copyWith(unreadNotifications: 0);

  // -------------------------------------------------------------- helpers

  ActivityEvent _event(
    ActivityKind kind,
    String title,
    String detail, {
    int? amount,
    int offset = 0,
  }) {
    return ActivityEvent(
      id: 'e-live-${state.sequence + offset}',
      kind: kind,
      title: title,
      detail: detail,
      at: state.now,
      amountPence: amount,
    );
  }
}

/// What happened when a payment was collected, for the digital receipt.
class PaymentOutcome {
  const PaymentOutcome({
    required this.payment,
    required this.pointsEarned,
    required this.pointsBefore,
    required this.pointsAfter,
    required this.rewardUnlocked,
  });

  final Payment payment;
  final int pointsEarned;
  final int pointsBefore;
  final int pointsAfter;
  final bool rewardUnlocked;
}
