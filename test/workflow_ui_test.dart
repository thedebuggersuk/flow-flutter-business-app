import 'package:flow_business_demo/data/models/appointment.dart';
import 'package:flow_business_demo/features/payments/widgets/slide_to_confirm.dart';
import 'package:flow_business_demo/state/flow_controller.dart';
import 'package:flow_business_demo/state/flow_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Drives the recorded demo through the real UI: taps, sheets, the slide
/// gesture and the receipt. Asserts against shared state at every step.
void main() {
  setUpAll(loadFonts);

  testWidgets('cancel → waitlist booking → deposit → loyalty reward', (
    tester,
  ) async {
    final container = await pumpFlow(tester);
    FlowState s() => container.read(flowProvider);
    final revenueBefore = s().revenueToday;
    final takingsBefore = s().takingsToday;

    // 1–2. Cancel the next booking from the calendar.
    await tapNav(tester, 'Calendar');
    final target = s()
        .appointmentsOn(s().today)
        .firstWhere((a) => a.status == AppointmentStatus.confirmed);
    final targetName = s().customer(target.customerId).fullName;
    await tester.tap(find.text(targetName).first);
    await settle(tester);
    await tester.tap(find.text('Cancel appointment'));
    await settle(tester, const Duration(milliseconds: 400));
    await tester.tap(find.text('Yes, cancel appointment'));
    await settle(tester);
    expect(s().appointment(target.id)!.status, AppointmentStatus.cancelled);
    expect(find.text('Available'), findsWidgets);

    // 3–4. Offer the open slot to the best-matched waitlisted customer.
    final entry = s().waitlist.first;
    final hero = s().customer(entry.customerId);
    await tester.tap(find.textContaining('Fill ·').first);
    await settle(tester);
    expect(find.text('Best match'), findsOneWidget);
    await tester.tap(find.textContaining('Offer '));
    await settle(tester, const Duration(milliseconds: 3500));
    final bookedId = s().lastBookedAppointmentId;
    expect(bookedId, isNotNull);
    expect(s().appointment(bookedId)!.customerId, hero.id);
    expect(find.text(hero.fullName), findsWidgets);

    // 5. Collect the deposit with the slide gesture.
    await tapNav(tester, 'Payments');
    final row = find.text(hero.fullName).first;
    await tester.ensureVisible(row);
    await settle(tester, const Duration(milliseconds: 500));
    await tester.tap(row);
    await settle(tester);
    await tester.drag(find.byType(SlideToConfirm), const Offset(420, 0));
    await settle(tester, const Duration(milliseconds: 4000));

    // 6–8. Revenue, points and reward all reflect the payment.
    final deposit = s().payments.firstWhere((p) => p.appointmentId == bookedId);
    expect(deposit.isPaid, isTrue);
    // A deposit is held, not earned: revenue is unchanged and the
    // dashboard shows it as a deposit held.
    expect(s().revenueToday, revenueBefore);
    expect(s().takingsToday, takingsBefore + deposit.amountPence);
    expect(s().depositsHeldToday, deposit.amountPence);
    expect(
      s().customer(hero.id).points,
      greaterThanOrEqualTo(s().profile.rewards.threshold),
    );
    expect(find.textContaining('Reward unlocked'), findsOneWidget);
    expect(s().completedSteps, containsAll(WorkflowStep.values));

    // The receipt links straight to the unlocked reward in the wallet.
    await tester.tap(find.text('View unlocked reward'));
    await settle(tester);
    expect(find.text('Just unlocked'), findsOneWidget);

    // The dashboard shows the deposit as held, not as revenue.
    await tapNav(tester, 'Home');
    expect(find.textContaining('deposits held'), findsOneWidget);
  });
}
