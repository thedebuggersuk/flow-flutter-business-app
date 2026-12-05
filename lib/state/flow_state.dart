import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../data/models/activity.dart';
import '../data/models/appointment.dart';
import '../data/models/customer.dart';
import '../data/models/industry.dart';
import '../data/models/payment.dart';
import '../data/models/service_item.dart';

/// The connected demo workflow, in the order it is recorded.
enum WorkflowStep {
  cancelled('Cancel an appointment'),
  slotOpened('An open slot appears'),
  waitlistSelected('Choose a waitlisted customer'),
  booked('Slot booked from the waitlist'),
  depositCollected('Collect the deposit'),
  dashboardUpdated('Dashboard shows the deposit'),
  pointsIncreased('Loyalty points increase'),
  rewardAvailable('A reward becomes available');

  const WorkflowStep(this.label);
  final String label;
}

/// Opening hours used to derive open slots.
abstract final class BusinessHours {
  static const openHour = 8;
  static const openMinute = 30;
  static const closeHour = 17;
  static const closeMinute = 30;

  /// Gaps shorter than this are buffers, not bookable slots.
  static const minimumSlotMinutes = 30;

  static DateTime open(DateTime day) =>
      DateTime(day.year, day.month, day.day, openHour, openMinute);
  static DateTime close(DateTime day) =>
      DateTime(day.year, day.month, day.day, closeHour, closeMinute);
}

/// One immutable snapshot of the whole business.
///
/// Every screen derives what it shows from this object, so a single action
/// (for example collecting a deposit) is reflected everywhere at once.
@immutable
class FlowState {
  const FlowState({
    required this.profile,
    required this.now,
    required this.customers,
    required this.appointments,
    required this.waitlist,
    required this.payments,
    required this.activity,
    required this.revenueHistory,
    required this.sequence,
    this.unreadNotifications = 3,
    this.lastBookedAppointmentId,
    this.lastRewardCustomerId,
    this.completedSteps = const {},
  });

  final IndustryProfile profile;

  /// The demo clock. Fixed per session so recordings are repeatable.
  final DateTime now;
  final List<Customer> customers;
  final List<Appointment> appointments;
  final List<WaitlistEntry> waitlist;
  final List<Payment> payments;

  /// Newest first.
  final List<ActivityEvent> activity;

  /// Daily takings for the 364 days before today, oldest first, in pence.
  final List<int> revenueHistory;

  /// Monotonic counter used to mint ids for new records.
  final int sequence;
  final int unreadNotifications;
  final String? lastBookedAppointmentId;
  final String? lastRewardCustomerId;
  final Set<WorkflowStep> completedSteps;

  DateTime get today => Dates.dateOnly(now);

  // ---------------------------------------------------------------- lookups

  Customer customer(String id) => customers.firstWhere((c) => c.id == id);

  Appointment? appointment(String? id) {
    if (id == null) return null;
    for (final a in appointments) {
      if (a.id == id) return a;
    }
    return null;
  }

  Payment payment(String id) => payments.firstWhere((p) => p.id == id);

  // ---------------------------------------------------------------- revenue

  /// Every payment received today, in pence: what reached the bank.
  /// Includes deposits, which are held rather than earned.
  int get takingsToday => paidToday.fold(0, (sum, p) => sum + p.amountPence);

  /// Deposits received today for bookings that haven't happened yet. This
  /// is money held on the customer's behalf, not revenue.
  int get depositsHeldToday => paidToday
      .where(
        (p) =>
            p.kind == PaymentKind.deposit &&
            appointment(p.appointmentId)?.status != AppointmentStatus.completed,
      )
      .fold(0, (sum, p) => sum + p.amountPence);

  /// Revenue earned today, in pence. A booking's deposit counts once the
  /// booking is completed, so a completed booking contributes its full
  /// price (deposit plus balance). Deposits for future bookings don't
  /// count.
  int get revenueToday {
    final earnedPayments = paidToday
        .where((p) => p.kind != PaymentKind.deposit)
        .fold(0, (sum, p) => sum + p.amountPence);
    final appliedDeposits = appointments
        .where(
          (a) =>
              a.status == AppointmentStatus.completed &&
              a.depositPaid &&
              Dates.sameDay(a.start, now),
        )
        .fold(0, (sum, a) => sum + a.depositPence);
    return earnedPayments + appliedDeposits;
  }

  /// What's still owed for [a] once its paid deposit is taken off.
  int balanceFor(Appointment a) {
    final price = profile.service(a.serviceId).pricePence;
    return a.depositPaid ? price - a.depositPence : price;
  }

  /// The last seven days of revenue ending with today's live figure.
  List<int> get lastSevenDays => [
    ...revenueHistory.sublist(revenueHistory.length - 6),
    revenueToday,
  ];

  /// Same weekday last week, for the headline comparison.
  int get sameDayLastWeek => revenueHistory[revenueHistory.length - 7];

  List<Payment> get outstanding =>
      payments.where((p) => !p.isPaid).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int get outstandingTotal =>
      outstanding.fold(0, (sum, p) => sum + p.amountPence);

  List<Payment> get paidToday =>
      payments
          .where(
            (p) =>
                p.isPaid && p.paidAt != null && Dates.sameDay(p.paidAt!, now),
          )
          .toList()
        ..sort((a, b) => b.paidAt!.compareTo(a.paidAt!));

  // --------------------------------------------------------------- schedule

  List<Appointment> appointmentsOn(DateTime day) =>
      appointments
          .where((a) => a.isActive && Dates.sameDay(a.start, day))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  /// Upcoming appointments later today, soonest first.
  List<Appointment> get upNext =>
      appointmentsOn(today)
          .where((a) => a.status != AppointmentStatus.completed)
          .toList();

  /// Bookable gaps in a day's schedule. For today, gaps that have already
  /// passed are ignored.
  List<OpenSlot> openSlotsOn(DateTime day) {
    final booked = appointmentsOn(day);
    final slots = <OpenSlot>[];
    var cursor = BusinessHours.open(day);
    final close = BusinessHours.close(day);
    if (Dates.sameDay(day, now) && now.isAfter(cursor)) {
      // Round up to the next quarter hour.
      final q = ((now.minute + 14) ~/ 15) * 15;
      cursor = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
      ).add(Duration(minutes: q));
    }
    for (final a in booked) {
      if (a.start.isAfter(cursor)) {
        _addSlot(slots, cursor, a.start);
      }
      if (a.end.isAfter(cursor)) cursor = a.end;
    }
    if (close.isAfter(cursor)) _addSlot(slots, cursor, close);
    return slots;
  }

  static void _addSlot(List<OpenSlot> into, DateTime from, DateTime to) {
    final minutes = to.difference(from).inMinutes;
    if (minutes >= BusinessHours.minimumSlotMinutes) {
      into.add(OpenSlot(start: from, minutes: minutes));
    }
  }

  /// Share of today's bookable minutes that are booked.
  double occupancyOn(DateTime day) {
    final total = BusinessHours.close(day)
        .difference(BusinessHours.open(day))
        .inMinutes;
    final booked = appointmentsOn(day).fold<int>(0, (s, a) => s + a.minutes);
    return (booked / total).clamp(0, 1).toDouble();
  }

  // --------------------------------------------------------------- waitlist

  /// The cancelled booking whose time [slot] opened up, if there is one.
  Appointment? freedBy(OpenSlot slot) {
    for (final a in appointments) {
      if (a.status == AppointmentStatus.cancelled &&
          !a.start.isBefore(slot.start) &&
          a.start.isBefore(slot.end)) {
        return a;
      }
    }
    return null;
  }

  /// A qualified team member who has nothing booked for [service] starting
  /// at [start]. Whoever's booking was cancelled is asked first.
  String? clinicianFor(ServiceItem service, DateTime start) {
    final end = start.add(Duration(minutes: service.minutes));
    bool free(String who) => !appointments.any(
      (a) =>
          a.isActive &&
          a.staff == who &&
          a.start.isBefore(end) &&
          a.end.isAfter(start),
    );
    final freed = appointments
        .where(
          (a) =>
              a.status == AppointmentStatus.cancelled &&
              !a.start.isAfter(start) &&
              a.end.isAfter(start),
        )
        .map((a) => a.staff)
        .toSet();
    final team = profile.staffFor(service)
      ..sort(
        (a, b) => (freed.contains(a) ? 0 : 1) - (freed.contains(b) ? 0 : 1),
      );
    return team.where(free).firstOrNull;
  }

  /// Why [entry] can't take [slot], or null if they can.
  String? waitlistMismatch(WaitlistEntry entry, OpenSlot slot) {
    final service = profile.service(entry.serviceId);
    if (service.minutes > slot.minutes) {
      return 'Needs ${Dates.duration(service.minutes)} · slot too short';
    }
    if (!entry.isAvailableAt(slot.start)) {
      return '${entry.availability} · not available then';
    }
    if (clinicianFor(service, slot.start) == null) {
      return 'No ${profile.terms.staff.toLowerCase()} free';
    }
    return null;
  }

  /// Everyone on the waitlist who can take [slot], best match first.
  ///
  /// Someone waiting for the same service as the cancelled booking comes
  /// first, because the time, room and team member are already set up for
  /// it. Ties go to whoever has waited longest.
  List<WaitlistEntry> waitlistFor(OpenSlot slot) {
    final freedService = freedBy(slot)?.serviceId;
    int rank(WaitlistEntry w) => w.serviceId == freedService ? 0 : 1;
    return waitlist.where((w) => waitlistMismatch(w, slot) == null).toList()
      ..sort((a, b) {
        final byService = rank(a).compareTo(rank(b));
        return byService != 0 ? byService : a.since.compareTo(b.since);
      });
  }

  WaitlistEntry? bestMatchFor(OpenSlot slot) => waitlistFor(slot).firstOrNull;

  // ---------------------------------------------------------------- loyalty

  List<Customer> get rewardsReady =>
      customers.where((c) => c.points >= profile.rewards.threshold).toList()
        ..sort((a, b) => b.points.compareTo(a.points));

  /// Customers within reach of a reward, closest first.
  List<Customer> get closeToReward {
    final t = profile.rewards.threshold;
    return customers.where((c) => c.points < t && c.points >= t * 0.55).toList()
      ..sort((a, b) => b.points.compareTo(a.points));
  }

  int membersOn(String tierId) =>
      customers.where((c) => c.tierId == tierId).length;

  /// Members across the whole book, scaled up from the 24-person demo
  /// sample so figures read like a real business. Entry tiers carry the
  /// most members, as they would in practice.
  int scaledMembersOn(String tierId) {
    const weights = [38, 21, 9];
    final index = profile.tiers.indexWhere((t) => t.id == tierId);
    return (membersOn(tierId) + 1) * weights[index.clamp(0, 2)];
  }

  // --------------------------------------------------------------- retention

  /// Share of customers who are regulars (four or more visits) and have
  /// been in recently.
  double get retentionRate {
    final returning = customers.where((c) => c.visits >= 4 && !c.atRisk).length;
    return returning / customers.length;
  }

  FlowState copyWith({
    IndustryProfile? profile,
    DateTime? now,
    List<Customer>? customers,
    List<Appointment>? appointments,
    List<WaitlistEntry>? waitlist,
    List<Payment>? payments,
    List<ActivityEvent>? activity,
    List<int>? revenueHistory,
    int? sequence,
    int? unreadNotifications,
    String? lastBookedAppointmentId,
    String? lastRewardCustomerId,
    Set<WorkflowStep>? completedSteps,
  }) {
    return FlowState(
      profile: profile ?? this.profile,
      now: now ?? this.now,
      customers: customers ?? this.customers,
      appointments: appointments ?? this.appointments,
      waitlist: waitlist ?? this.waitlist,
      payments: payments ?? this.payments,
      activity: activity ?? this.activity,
      revenueHistory: revenueHistory ?? this.revenueHistory,
      sequence: sequence ?? this.sequence,
      unreadNotifications: unreadNotifications ?? this.unreadNotifications,
      lastBookedAppointmentId:
          lastBookedAppointmentId ?? this.lastBookedAppointmentId,
      lastRewardCustomerId: lastRewardCustomerId ?? this.lastRewardCustomerId,
      completedSteps: completedSteps ?? this.completedSteps,
    );
  }
}
