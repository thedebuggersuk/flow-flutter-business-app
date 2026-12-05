import 'package:flow_business_demo/data/demo/industries.dart';
import 'package:flow_business_demo/data/models/appointment.dart';
import 'package:flow_business_demo/data/models/industry.dart';
import 'package:flow_business_demo/data/models/payment.dart';
import 'package:flow_business_demo/state/flow_controller.dart';
import 'package:flow_business_demo/state/flow_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A fixed Thursday keeps every assertion deterministic.
final _clock = DateTime(2026, 12, 10, 10, 42);

ProviderContainer _container([IndustryType type = IndustryType.dental]) {
  final container = ProviderContainer(
    overrides: [
      demoClockProvider.overrideWithValue(_clock),
      initialIndustryProvider.overrideWithValue(type),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Pairs of active bookings where one team member is in two places.
List<(Appointment, Appointment)> _doubleBooked(FlowState s) => [
  for (final a in s.appointments.where((a) => a.isActive))
    for (final b in s.appointments.where((b) => b.isActive))
      if (a.id.compareTo(b.id) < 0 &&
          a.staff == b.staff &&
          a.start.isBefore(b.end) &&
          b.start.isBefore(a.end))
        (a, b),
];

void main() {
  group('Connected booking → payment → loyalty workflow', () {
    for (final profile in Industries.all) {
      test('runs end to end for ${profile.label}', () {
        final container = _container(profile.type);
        final flow = container.read(flowProvider.notifier);
        FlowState s() => container.read(flowProvider);

        final today = s().today;
        final revenueBefore = s().revenueToday;
        final takingsBefore = s().takingsToday;
        final slotsBefore = s().openSlotsOn(today).length;
        final occupancyBefore = s().occupancyOn(today);

        // 1. The next confirmed appointment is cancelled.
        final target = s()
            .appointmentsOn(today)
            .firstWhere((a) => a.status == AppointmentStatus.confirmed);
        expect(target.serviceId, s().waitlist.first.serviceId);
        flow.cancelAppointment(target.id);
        expect(s().appointment(target.id)!.status, AppointmentStatus.cancelled);
        expect(
          s().appointmentsOn(today).map((a) => a.id),
          isNot(contains(target.id)),
        );

        // 2. An empty slot appears where the booking was.
        final slots = s().openSlotsOn(today);
        expect(slots.length, greaterThanOrEqualTo(slotsBefore));
        final slot = slots.firstWhere(
          (sl) =>
              !sl.start.isAfter(target.start) && !sl.end.isBefore(target.end),
        );
        expect(s().occupancyOn(today), lessThan(occupancyBefore));

        // 3. The best match for the slot is the customer waiting for the
        //    cancelled service.
        final entry = s().bestMatchFor(slot)!;
        expect(entry.id, s().waitlist.first.id);
        final customerId = entry.customerId;
        final pointsBefore = s().customer(customerId).points;
        expect(pointsBefore, lessThan(profile.rewards.threshold));

        // 4. The customer books the available slot.
        final apptId = flow.bookFromWaitlist(waitlistId: entry.id, slot: slot);
        expect(apptId, isNotNull);
        final booked = s().appointment(apptId)!;
        expect(booked.customerId, customerId);
        expect(booked.start, slot.start);
        expect(booked.source, BookingSource.waitlist);
        // Booked with a qualified team member who is free at that time.
        final service = s().profile.service(booked.serviceId);
        expect(s().profile.staffFor(service), contains(booked.staff));
        expect(_doubleBooked(s()), isEmpty);
        expect(s().waitlist.map((w) => w.id), isNot(contains(entry.id)));
        expect(s().lastBookedAppointmentId, apptId);

        // A deposit is now owed.
        final deposit = s().outstanding.firstWhere(
          (p) => p.appointmentId == apptId,
        );
        expect(deposit.kind, PaymentKind.deposit);

        // 5. A simulated deposit is collected.
        final outcome = flow.collectPayment(
          deposit.id,
          PaymentMethod.tapToPay,
        )!;
        expect(outcome.payment.isPaid, isTrue);
        expect(s().appointment(apptId)!.depositPaid, isTrue);
        expect(s().outstanding.map((p) => p.id), isNot(contains(deposit.id)));

        // 6. The dashboard shows the deposit as money held. It is not
        //    earned revenue until the visit happens.
        expect(s().revenueToday, revenueBefore);
        expect(s().depositsHeldToday, deposit.amountPence);
        expect(s().takingsToday, takingsBefore + deposit.amountPence);
        expect(s().lastSevenDays.last, s().revenueToday);
        expect(s().activity.any((e) => e.title.contains('Payment')), isTrue);

        // 7. Customer loyalty points increase.
        final pointsAfter = s().customer(customerId).points;
        expect(pointsAfter, greaterThan(pointsBefore));
        expect(pointsAfter - pointsBefore, outcome.pointsEarned);

        // 8. A reward becomes available.
        expect(outcome.rewardUnlocked, isTrue);
        expect(s().rewardsReady.map((c) => c.id), contains(customerId));
        expect(s().lastRewardCustomerId, customerId);
        expect(s().completedSteps, containsAll(WorkflowStep.values));
      });
    }
  });

  group('Guards', () {
    test('a waitlist entry that does not fit the slot is refused', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final s = container.read(flowProvider);
      final tiny = OpenSlot(
        start: s.now.add(const Duration(hours: 1)),
        minutes: 15,
      );
      expect(flow.bookFromWaitlist(waitlistId: 'w1', slot: tiny), isNull);
    });

    test('a payment cannot be collected twice', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final id = container.read(flowProvider).outstanding.first.id;
      expect(flow.collectPayment(id, PaymentMethod.cash), isNotNull);
      expect(flow.collectPayment(id, PaymentMethod.cash), isNull);
    });

    test('redeeming spends points and needs enough of them', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final s = container.read(flowProvider);
      final ready = s.rewardsReady.first;
      expect(flow.redeemReward(ready.id), isTrue);
      final after = container.read(flowProvider).customer(ready.id);
      expect(after.points, ready.points - s.profile.rewards.threshold);
      expect(after.rewardsRedeemed, ready.rewardsRedeemed + 1);
      expect(flow.redeemReward(ready.id), isFalse);
    });
  });

  group('Demo mode', () {
    test('reset restores identical sample data', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final fresh = container.read(flowProvider);
      flow.cancelAppointment(fresh.upNext.last.id);
      flow.collectPayment(fresh.outstanding.first.id, PaymentMethod.cash);
      flow.resetDemo();
      final reset = container.read(flowProvider);
      expect(reset.revenueToday, fresh.revenueToday);
      expect(reset.appointments.length, fresh.appointments.length);
      expect(reset.outstanding.length, fresh.outstanding.length);
      expect(reset.completedSteps, isEmpty);
    });

    test('switching industry adapts terminology and services', () {
      final container = _container();
      container
          .read(flowProvider.notifier)
          .switchIndustry(IndustryType.fitness);
      final s = container.read(flowProvider);
      expect(s.profile.terms.customer, 'Member');
      expect(s.profile.terms.appointment, 'Session');
      final serviceIds = s.profile.services.map((x) => x.id).toSet();
      expect(
        s.appointments.every((a) => serviceIds.contains(a.serviceId)),
        isTrue,
      );
    });

    test(
      'today has upcoming bookings, open slots and outstanding payments',
      () {
        for (final p in Industries.all) {
          final s = _container(p.type).read(flowProvider);
          expect(s.upNext.length, greaterThanOrEqualTo(3), reason: p.label);
          expect(s.openSlotsOn(s.today), isNotEmpty, reason: p.label);
          expect(
            s.outstanding.length,
            greaterThanOrEqualTo(2),
            reason: p.label,
          );
          expect(s.revenueToday, greaterThan(0), reason: p.label);
          expect(s.rewardsReady, isNotEmpty, reason: p.label);
        }
      },
    );
  });

  group('Scheduling and waitlist matching', () {
    for (final p in Industries.all) {
      test('${p.label}: staff are qualified and never double-booked', () {
        final s = _container(p.type).read(flowProvider);
        for (final a in s.appointments) {
          final service = s.profile.service(a.serviceId);
          expect(
            s.profile.staffFor(service),
            contains(a.staff),
            reason: '${a.staff} cannot deliver ${service.name}',
          );
          expect(a.minutes, service.minutes);
        }
        expect(_doubleBooked(s), isEmpty);
      });
    }

    test('slot length, availability and weekdays are all respected', () {
      final s = _container().read(flowProvider);
      final day = s.today; // Thursday 10 December 2026
      WaitlistEntry entry(WaitlistWindow window, {bool weekdays = false}) =>
          WaitlistEntry(
            id: 'x',
            customerId: s.customers.first.id,
            serviceId: s.profile.services.first.id, // 30 minutes
            since: s.now,
            window: window,
            weekdaysOnly: weekdays,
          );
      final morning = OpenSlot(
        start: day.add(const Duration(hours: 9)),
        minutes: 60,
      );
      final afternoon = OpenSlot(
        start: day.add(const Duration(hours: 15)),
        minutes: 60,
      );
      final short = OpenSlot(
        start: day.add(const Duration(hours: 9)),
        minutes: 15,
      );
      final saturday = OpenSlot(
        start: day.add(const Duration(days: 2, hours: 15)),
        minutes: 60,
      );

      expect(
        s.waitlistMismatch(entry(WaitlistWindow.anyTime), short),
        contains('too short'),
      );
      expect(
        s.waitlistMismatch(entry(WaitlistWindow.mornings), morning),
        isNull,
      );
      expect(
        s.waitlistMismatch(entry(WaitlistWindow.mornings), afternoon),
        isNotNull,
      );
      expect(
        s.waitlistMismatch(entry(WaitlistWindow.afternoons), afternoon),
        isNull,
      );
      expect(
        s.waitlistMismatch(entry(WaitlistWindow.afternoons), morning),
        isNotNull,
      );
      expect(
        s.waitlistMismatch(
          entry(WaitlistWindow.afternoons, weekdays: true),
          saturday,
        ),
        isNotNull,
      );
      expect(
        s.waitlistMismatch(entry(WaitlistWindow.afternoons), saturday),
        isNull,
      );
    });

    test('ranking: same service as the cancellation, then longest wait', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      var s = container.read(flowProvider);
      // Before any cancellation, a later gap goes to whoever waited longest
      // among those who fit.
      final gap = s.openSlotsOn(s.today).last;
      final fitting = s.waitlistFor(gap);
      for (var i = 1; i < fitting.length; i++) {
        expect(fitting[i - 1].since.isAfter(fitting[i].since), isFalse);
      }
      // After a cancellation, the customer wanting that service comes first.
      final target = s
          .appointmentsOn(s.today)
          .firstWhere((a) => a.status == AppointmentStatus.confirmed);
      flow.cancelAppointment(target.id);
      s = container.read(flowProvider);
      final slot = s
          .openSlotsOn(s.today)
          .firstWhere(
            (o) =>
                !o.start.isAfter(target.start) && o.end.isAfter(target.start),
          );
      expect(s.freedBy(slot)!.id, target.id);
      expect(s.bestMatchFor(slot)!.serviceId, target.serviceId);
      // The freed team member is offered the slot first when qualified.
      expect(
        s.clinicianFor(s.profile.service(target.serviceId), slot.start),
        target.staff,
      );
    });

    test('a slot cannot be booked twice, or outside availability', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      var s = container.read(flowProvider);
      final target = s
          .appointmentsOn(s.today)
          .firstWhere((a) => a.status == AppointmentStatus.confirmed);
      flow.cancelAppointment(target.id);
      s = container.read(flowProvider);
      final slot = s
          .openSlotsOn(s.today)
          .firstWhere(
            (o) =>
                !o.start.isAfter(target.start) && o.end.isAfter(target.start),
          );
      final first = s.bestMatchFor(slot)!;
      expect(
        flow.bookFromWaitlist(waitlistId: first.id, slot: slot),
        isNotNull,
      );
      final other = container.read(flowProvider).waitlist.first;
      expect(flow.bookFromWaitlist(waitlistId: other.id, slot: slot), isNull);
    });
  });

  group('Deposit accounting', () {
    for (final p in Industries.all) {
      test('${p.label}: deposits are never charged twice', () {
        final s = _container(p.type).read(flowProvider);
        for (final pay in s.payments.where(
          (x) => x.appointmentId != null && x.kind == PaymentKind.balance,
        )) {
          final a = s.appointment(pay.appointmentId)!;
          expect(pay.amountPence, s.balanceFor(a), reason: pay.description);
        }
        // Earned revenue = full price of completed visits + other income;
        // takings = what was paid today.
        final completed = s
            .appointmentsOn(s.today)
            .where((a) => a.status == AppointmentStatus.completed);
        final applied = completed
            .where((a) => a.depositPaid)
            .fold<int>(0, (t, a) => t + a.depositPence);
        expect(s.revenueToday, s.takingsToday + applied);
      });
    }

    test('a deposit is held until the visit, then earned with the balance', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final s0 = container.read(flowProvider);
      final balance = s0.outstanding.firstWhere(
        (p) => p.kind == PaymentKind.balance && p.appointmentId != null,
      );
      final visit = s0.appointment(balance.appointmentId)!;
      expect(visit.status, AppointmentStatus.inProgress);

      flow.collectPayment(balance.id, PaymentMethod.cardReader);
      final s1 = container.read(flowProvider);
      expect(s1.appointment(visit.id)!.status, AppointmentStatus.completed);
      final price = s1.profile.service(visit.serviceId).pricePence;
      // The whole price is now earned: balance today plus the deposit.
      expect(s1.revenueToday - s0.revenueToday, price);
      expect(s1.takingsToday - s0.takingsToday, balance.amountPence);
    });

    test('cancelling drops an unpaid deposit request', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final s = container.read(flowProvider);
      final unpaid = s.appointments.firstWhere(
        (a) => a.status == AppointmentStatus.confirmed && !a.depositPaid,
      );
      flow.cancelAppointment(unpaid.id);
      expect(
        container.read(flowProvider).outstanding.map((p) => p.appointmentId),
        isNot(contains(unpaid.id)),
      );
    });
  });

  group('Rewards', () {
    test('points are earned per pound paid, rounded to the nearest point', () {
      final r = Industries.all.first.rewards;
      expect(r.pointsFor(10000), 100 * r.pointsPerPound);
      expect(r.pointsFor(1050), (10.5 * r.pointsPerPound).round());
      expect(r.pointsFor(0), 0);
    });

    test('a reward unlocks only when the threshold is crossed', () {
      final container = _container();
      final flow = container.read(flowProvider.notifier);
      final s = container.read(flowProvider);
      // Someone already over the threshold doesn't "unlock" it again.
      final ready = s.rewardsReady.first;
      final pay = s.outstanding
          .where((p) => p.customerId == ready.id)
          .firstOrNull;
      if (pay != null) {
        expect(
          flow.collectPayment(pay.id, PaymentMethod.cash)!.rewardUnlocked,
          isFalse,
        );
      }
      // Points on the receipt match the rule.
      final next = container
          .read(flowProvider)
          .outstanding
          .firstWhere((p) => p.customerId != null);
      final outcome = flow.collectPayment(next.id, PaymentMethod.cash)!;
      expect(
        outcome.pointsEarned,
        s.profile.rewards.pointsFor(next.amountPence),
      );
      expect(outcome.pointsAfter, outcome.pointsBefore + outcome.pointsEarned);
      expect(
        outcome.rewardUnlocked,
        outcome.pointsBefore < s.profile.rewards.threshold &&
            outcome.pointsAfter >= s.profile.rewards.threshold,
      );
    });
  });
}
