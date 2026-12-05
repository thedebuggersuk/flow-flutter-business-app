import 'dart:math';

import '../../core/utils/formatters.dart';
import '../../state/flow_state.dart';
import '../models/activity.dart';
import '../models/appointment.dart';
import '../models/customer.dart';
import '../models/industry.dart';
import '../models/payment.dart';
import '../models/service_item.dart';

/// Builds a complete, deterministic business for a given industry.
///
/// The same profile and clock always produce the same data, which keeps the
/// demonstration repeatable for recording. All names are fictional and all
/// phone numbers sit in Ofcom's reserved drama range (07700 900xxx).
class DemoSeed {
  DemoSeed(this.profile, this.now) : _rng = Random(profile.seed);

  final IndustryProfile profile;
  final DateTime now;
  final Random _rng;

  static FlowState build(IndustryProfile profile, DateTime now) =>
      DemoSeed(profile, now)._build();

  DateTime get _today => Dates.dateOnly(now);
  List<ServiceItem> get _services => profile.services;

  FlowState _build() {
    final customers = _customers();
    final appointments = <Appointment>[];
    for (var offset = -7; offset <= 13; offset++) {
      final day = _today.add(Duration(days: offset));
      appointments.addAll(_day(day, customers, isToday: offset == 0));
    }

    // The waitlist hero wants exactly the service of the next confirmed
    // booking, so cancelling it produces a perfect fit.
    final firstCancellable = appointments.firstWhere(
      (a) =>
          Dates.sameDay(a.start, _today) &&
          a.status == AppointmentStatus.confirmed,
    );
    final bookedToday = appointments
        .where((a) => Dates.sameDay(a.start, _today))
        .map((a) => a.customerId)
        .toSet();
    final candidates = customers
        .where(
          (c) =>
              !bookedToday.contains(c.id) &&
              c.tierId != null &&
              c.points < profile.rewards.threshold * 0.8,
        )
        .toList();
    final hero = candidates.first;
    final heroService = profile.service(firstCancellable.serviceId);
    final depositPoints = profile.rewards.pointsFor(heroService.depositPence);
    final heroPoints =
        ((profile.rewards.threshold - depositPoints * 0.55) / 10).floor() * 10;
    customers[customers.indexOf(hero)] = hero.copyWith(points: heroPoints);

    // The other waiting customers want different services, so the hero is
    // the natural best match for the slot their cancellation opens.
    final others = _services.where((x) => x.id != heroService.id).toList();
    final longest =
        (others.toList()..sort((a, b) => b.minutes.compareTo(a.minutes))).first;
    final waitlist = [
      WaitlistEntry(
        id: 'w1',
        customerId: hero.id,
        serviceId: heroService.id,
        since: now.subtract(const Duration(days: 2, hours: 3)),
      ),
      WaitlistEntry(
        id: 'w2',
        customerId: candidates[1].id,
        serviceId: others.first.id,
        window: WaitlistWindow.mornings,
        since: now.subtract(const Duration(days: 4, hours: 6)),
      ),
      WaitlistEntry(
        id: 'w3',
        customerId: candidates[2].id,
        serviceId: longest.id,
        window: WaitlistWindow.afternoons,
        weekdaysOnly: true,
        since: now.subtract(const Duration(days: 6)),
      ),
    ];

    final payments = _payments(appointments, customers);
    return FlowState(
      profile: profile,
      now: now,
      customers: customers,
      appointments: appointments,
      waitlist: waitlist,
      payments: payments,
      activity: _activity(appointments, payments, customers, hero),
      revenueHistory: _history(),
      sequence: 100,
    );
  }

  // ---------------------------------------------------------------- people

  static const _names = [
    ('Olivia', 'Bennett'),
    ('Harry', 'Whitmore'),
    ('Amara', 'Okoye'),
    ('George', 'Pembridge'),
    ('Isla', 'McAllister'),
    ('Rohan', 'Mehta'),
    ('Freya', 'Lindsay'),
    ('Thomas', 'Ashby'),
    ('Grace', 'Adeyemi'),
    ('Oliver', 'Hastings'),
    ('Chloe', 'Barrington'),
    ('Arjun', 'Patel'),
    ('Emily', 'Carstairs'),
    ('Samuel', 'Osei'),
    ('Lucy', 'Fairbairn'),
    ('Daniel', 'Kowalski'),
    ('Hannah', 'Price'),
    ('Yusuf', 'Rahman'),
    ('Poppy', 'Sinclair'),
    ('James', 'Thornton'),
    ('Niamh', 'Gallagher'),
    ('Ethan', 'Morris'),
    ('Zara', 'Hussain'),
    ('William', 'Ellery'),
  ];

  static const _notes = {
    IndustryType.dental: [
      'Prefers early morning appointments.',
      'Mild dental anxiety — talk through each step.',
      'Interested in whitening after aligner treatment.',
      'Recall due in March. Send reminder by SMS.',
    ],
    IndustryType.fitness: [
      'Training for the Manchester 10K in May.',
      'Left knee niggle — avoid deep lunges.',
      'Prefers evening sessions with Coach Tasha.',
      'Goal: first unassisted pull-up.',
    ],
    IndustryType.beauty: [
      'Patch test completed 2 weeks ago.',
      'Likes a cooler, ashy tone.',
      'Prefers Lena for colour work.',
      'Bridal trial pencilled in for spring.',
    ],
    IndustryType.wellness: [
      'Lower back tension — focus on lumbar.',
      'Prefers medium pressure.',
      'Pregnant, second trimester — no hot stones.',
      'Enjoys lavender oil, avoid eucalyptus.',
    ],
    IndustryType.professional: [
      'Year-end is 31 March. VAT quarterly.',
      'Considering incorporation next year.',
      'Prefers video calls on Tuesdays.',
      'Raising a seed round in Q2.',
    ],
  };

  List<Customer> _customers() {
    final names = [..._names]..shuffle(_rng);
    final notes = _notes[profile.type]!;
    final avgPrice =
        _services.fold<int>(0, (s, x) => s + x.pricePence) ~/ _services.length;
    final threshold = profile.rewards.threshold;

    return List.generate(names.length, (i) {
      final (first, last) = names[i];
      final visits = 2 + _rng.nextInt(28);
      final tierRoll = _rng.nextDouble();
      final tierId = tierRoll < 0.3
          ? null
          : profile.tiers[tierRoll < 0.62 ? 0 : (tierRoll < 0.86 ? 1 : 2)].id;
      // One customer already has a reward waiting; the rest are on the way.
      final points = i == 3
          ? threshold + 80
          : ((threshold * (0.12 + _rng.nextDouble() * 0.74)) / 10).round() * 10;
      final monthly = List.generate(
        6,
        (_) => (avgPrice * (0.4 + _rng.nextDouble() * 1.6)).round(),
      );
      // Lifetime spend always covers the recent six-month history.
      final spend = monthly.fold<int>(0, (a, b) => a + b) + visits * avgPrice;
      return Customer(
        id: 'c${(i + 1).toString().padLeft(2, '0')}',
        firstName: first,
        lastName: last,
        phone: '07700 900${(120 + i * 37).toString().padLeft(3, '0')}',
        email: '${first.toLowerCase()}.${last.toLowerCase()}@example.com',
        memberSince: _today.subtract(Duration(days: 60 + _rng.nextInt(1400))),
        lastVisit: _today.subtract(
          Duration(days: i % 8 == 7 ? 70 + i : 3 + _rng.nextInt(40)),
        ),
        tierId: tierId,
        points: points,
        lifetimeSpendPence: spend,
        visits: visits,
        notes: [notes[i % notes.length]],
        monthlySpendPence: monthly,
        avatarTone: i % 7,
        rewardsRedeemed: _rng.nextInt(4),
        vip: spend > avgPrice * 22,
        atRisk: i % 8 == 7,
      );
    });
  }

  // -------------------------------------------------------------- schedule

  /// A qualified team member for [service], spread across the team.
  String _staffFor(ServiceItem service, int index) {
    final team = profile.staffFor(service);
    return team[index % team.length];
  }

  List<Appointment> _day(
    DateTime day,
    List<Customer> customers, {
    required bool isToday,
  }) {
    final rng = Random(profile.seed * 1000 + day.day * 31 + day.month);
    final out = <Appointment>[];
    var cursor = BusinessHours.open(day);
    final close = BusinessHours.close(day);
    final isSunday = day.weekday == DateTime.sunday;
    final dayEnd = isSunday ? cursor.add(const Duration(hours: 4)) : close;
    var index = 0;
    var gapped = false;
    final gapStart = DateTime(day.year, day.month, day.day, 14, 30);
    final wantsGap = isToday || rng.nextBool();

    while (true) {
      final service = _services[(index + day.day) % _services.length];
      if (cursor.add(Duration(minutes: service.minutes)).isAfter(dayEnd)) break;

      // Leave one natural gap in the afternoon so open slots always exist.
      if (wantsGap && !gapped && !cursor.isBefore(gapStart)) {
        gapped = true;
        cursor = cursor.add(const Duration(minutes: 60));
        continue;
      }

      final customer = customers[(index * 5 + day.day * 3) % customers.length];
      final end = cursor.add(Duration(minutes: service.minutes));
      final status = !end.isAfter(now)
          ? AppointmentStatus.completed
          : (!cursor.isAfter(now)
                ? AppointmentStatus.inProgress
                : AppointmentStatus.confirmed);
      final upcoming = status == AppointmentStatus.confirmed;
      final unpaid =
          upcoming &&
          day.difference(_today).inDays <= 1 &&
          (index % 4 == 2) &&
          !_isFirstCancellableCandidate(cursor, isToday);

      out.add(
        Appointment(
          id: 'a-${day.month}${day.day.toString().padLeft(2, '0')}-$index',
          customerId: customer.id,
          serviceId: service.id,
          staff: _staffFor(service, index),
          start: cursor,
          minutes: service.minutes,
          status: status,
          depositPence: service.depositPence,
          depositPaid: !unpaid,
          source: index % 3 == 1 ? BookingSource.online : BookingSource.direct,
        ),
      );
      final buffer = rng.nextInt(5) == 0 ? 15 : 0;
      cursor = end.add(Duration(minutes: buffer));
      index++;
    }
    return out;
  }

  bool _isFirstCancellableCandidate(DateTime start, bool isToday) =>
      isToday && start.difference(now).inMinutes < 120;

  // -------------------------------------------------------------- payments

  List<Payment> _payments(
    List<Appointment> appointments,
    List<Customer> customers,
  ) {
    final out = <Payment>[];
    var ref = 4180;
    String nextRef() => 'FL-${ref++}';

    final todays = appointments.where((a) => Dates.sameDay(a.start, _today));
    for (final a in todays.where(
      (a) => a.status == AppointmentStatus.completed,
    )) {
      final service = profile.service(a.serviceId);
      // The deposit was paid when booking; only the balance is due today.
      out.add(
        Payment(
          id: 'p-${a.id}',
          customerId: a.customerId,
          appointmentId: a.id,
          description: a.depositPaid
              ? '${service.name} · balance'
              : service.name,
          amountPence: a.depositPaid
              ? service.pricePence - a.depositPence
              : service.pricePence,
          status: PaymentStatus.paid,
          kind: PaymentKind.balance,
          createdAt: a.start,
          paidAt: a.end,
          method: PaymentMethod.values[a.start.hour % 3],
          reference: nextRef(),
        ),
      );
    }

    // Top up with memberships and online balances to a realistic day of
    // earned revenue. Completed bookings earn their full price: the
    // balance paid today plus the deposit paid when they booked.
    final collected = todays
        .where((a) => a.status == AppointmentStatus.completed)
        .fold<int>(0, (s, a) => s + profile.service(a.serviceId).pricePence);
    final remaining = max(0, profile.dailyRevenueTarget - collected);
    final membershipShare = (remaining * 0.42 / 100).round() * 100;
    final open = BusinessHours.open(_today);
    out.addAll([
      Payment(
        id: 'p-memberships',
        customerId: null,
        description: 'Membership renewals · ${9 + profile.seed % 7} plans',
        amountPence: membershipShare,
        status: PaymentStatus.paid,
        kind: PaymentKind.membership,
        createdAt: open.subtract(const Duration(hours: 2)),
        paidAt: open.subtract(const Duration(hours: 2)),
        method: PaymentMethod.payByLink,
        reference: nextRef(),
      ),
      Payment(
        id: 'p-online',
        customerId: null,
        description: 'Online balances & retail',
        amountPence: remaining - membershipShare,
        status: PaymentStatus.paid,
        kind: PaymentKind.retail,
        createdAt: open.add(const Duration(minutes: 40)),
        paidAt: open.add(const Duration(minutes: 40)),
        method: PaymentMethod.payByLink,
        reference: nextRef(),
      ),
    ]);

    // Outstanding: the session in progress, unpaid deposits, one overdue invoice.
    for (final a in todays.where(
      (a) => a.status == AppointmentStatus.inProgress,
    )) {
      final service = profile.service(a.serviceId);
      out.add(
        Payment(
          id: 'p-${a.id}',
          customerId: a.customerId,
          appointmentId: a.id,
          description: '${service.name} · in session',
          amountPence: a.depositPaid
              ? service.pricePence - a.depositPence
              : service.pricePence,
          status: PaymentStatus.outstanding,
          kind: PaymentKind.balance,
          createdAt: a.start,
          reference: nextRef(),
        ),
      );
    }
    for (final a in appointments.where((a) => !a.depositPaid)) {
      out.add(
        Payment(
          id: 'p-dep-${a.id}',
          customerId: a.customerId,
          appointmentId: a.id,
          description: '${profile.service(a.serviceId).name} · deposit',
          amountPence: a.depositPence,
          status: PaymentStatus.outstanding,
          kind: PaymentKind.deposit,
          createdAt: now.subtract(const Duration(hours: 20)),
          reference: nextRef(),
        ),
      );
    }
    final overdue = customers[9];
    final overdueService = _services.reduce(
      (a, b) => a.pricePence >= b.pricePence ? a : b,
    );
    out.add(
      Payment(
        id: 'p-overdue',
        customerId: overdue.id,
        description: '${overdueService.name} · invoice',
        amountPence: overdueService.pricePence,
        status: PaymentStatus.outstanding,
        kind: PaymentKind.balance,
        createdAt: _today.subtract(const Duration(days: 6)),
        reference: nextRef(),
      ),
    );
    return out;
  }

  // -------------------------------------------------------------- activity

  List<ActivityEvent> _activity(
    List<Appointment> appointments,
    List<Payment> payments,
    List<Customer> customers,
    Customer waitlistHero,
  ) {
    Customer c(String id) => customers.firstWhere((x) => x.id == id);
    final events = <ActivityEvent>[];
    final todays = appointments
        .where((a) => Dates.sameDay(a.start, _today))
        .toList();

    for (final a in todays.where(
      (a) => a.status == AppointmentStatus.inProgress,
    )) {
      events.add(
        ActivityEvent(
          id: 'e-in-${a.id}',
          kind: ActivityKind.checkIn,
          title: '${c(a.customerId).fullName} checked in',
          detail: '${profile.service(a.serviceId).name} with ${a.staff}',
          at: a.start.subtract(const Duration(minutes: 4)),
        ),
      );
    }
    for (final p in payments.where(
      (p) => p.isPaid && p.appointmentId != null,
    )) {
      events.add(
        ActivityEvent(
          id: 'e-${p.id}',
          kind: ActivityKind.payment,
          title: 'Payment from ${c(p.customerId!).shortName}',
          detail: '${p.description} · ${p.method!.label}',
          at: p.paidAt!,
          amountPence: p.amountPence,
        ),
      );
    }
    final tomorrow = appointments.firstWhere(
      (a) => Dates.sameDay(a.start, _today.add(const Duration(days: 1))),
    );
    events.addAll([
      ActivityEvent(
        id: 'e-online',
        kind: ActivityKind.booking,
        title: 'Online booking · ${c(tomorrow.customerId).shortName}',
        detail:
            '${profile.service(tomorrow.serviceId).name}, tomorrow ${Dates.time(tomorrow.start)}',
        at: now.subtract(const Duration(minutes: 26)),
      ),
      ActivityEvent(
        id: 'e-member',
        kind: ActivityKind.membership,
        title: '${customers[6].shortName} joined ${profile.tiers[1].name}',
        detail: '${Money.format(profile.tiers[1].monthlyPence)} a month',
        at: BusinessHours.open(_today).subtract(const Duration(minutes: 22)),
      ),
      ActivityEvent(
        id: 'e-wait',
        kind: ActivityKind.waitlist,
        title: '${waitlistHero.shortName} is on the waitlist',
        detail:
            'Wants the next available ${profile.terms.appointment.toLowerCase()}',
        at: now.subtract(const Duration(minutes: 48)),
      ),
    ]);
    events.sort((a, b) => b.at.compareTo(a.at));
    return events;
  }

  // ------------------------------------------------------------- analytics

  /// 364 days of plausible takings: weekly rhythm, seasonality, steady growth.
  List<int> _history() {
    const weekday = [0.95, 1.0, 1.05, 1.1, 1.16, 0.86, 0.42]; // Mon..Sun
    final rng = Random(profile.seed * 7);
    return List.generate(364, (i) {
      final day = _today.subtract(Duration(days: 364 - i));
      final growth = 0.74 + 0.26 * (i / 364);
      final season = 1 + 0.08 * sin(i / 58);
      final noise = 0.9 + rng.nextDouble() * 0.2;
      return (profile.dailyRevenueTarget *
              weekday[day.weekday - 1] *
              growth *
              season *
              noise)
          .round();
    });
  }
}
