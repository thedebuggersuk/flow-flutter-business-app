// On-device tour of FLOW: the full connected workflow plus every screen,
// run against the real app on a simulator, emulator or phone.
//
//   flutter test integration_test -d <device-id>
//
// It pauses on each screen so you can watch it (or capture it).
import 'package:flow_business_demo/app/flow_app.dart';
import 'package:flow_business_demo/data/models/appointment.dart';
import 'package:flow_business_demo/features/payments/widgets/slide_to_confirm.dart';
import 'package:flow_business_demo/state/flow_controller.dart';
import 'package:flow_business_demo/state/flow_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Lets real time pass while rendering every frame, so animations play
/// exactly as they would for a user.
Future<void> hold(WidgetTester tester, [int ms = 1500]) async {
  final clock = Stopwatch()..start();
  while (clock.elapsedMilliseconds < ms) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^$label tab')));
  await hold(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('FLOW device tour: workflow, every screen, industry switch', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const FlowApp()),
    );
    FlowState s() => container.read(flowProvider);
    await hold(tester, 2500);

    // Dashboard: scrub the revenue chart.
    expect(find.textContaining('Good morning'), findsOneWidget);
    final chart = tester.getCenter(find.text("TODAY'S REVENUE"));
    final gesture = await tester.startGesture(chart + const Offset(40, 150));
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(8, 0));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await hold(tester, 800);
    await gesture.up();
    await hold(tester, 800);

    // 1–2. Cancel the next booking.
    final revenueBefore = s().revenueToday;
    final takingsBefore = s().takingsToday;
    await tapNav(tester, 'Calendar');
    final target = s()
        .appointmentsOn(s().today)
        .firstWhere((a) => a.status == AppointmentStatus.confirmed);
    final name = s().customer(target.customerId).fullName;
    final card = find.text(name).first;
    await tester.ensureVisible(card);
    await hold(tester, 600);
    await tester.tap(card);
    await hold(tester);
    await tester.tap(find.text('Cancel appointment'));
    await hold(tester, 700);
    await tester.tap(find.textContaining('Yes, cancel'));
    await hold(tester, 2000);
    expect(s().appointment(target.id)!.status, AppointmentStatus.cancelled);

    // 3–4. Fill the slot from the waitlist.
    final hero = s().customer(s().waitlist.first.customerId);
    await tester.tap(find.textContaining('Fill ·').first);
    await hold(tester);
    await tester.tap(find.textContaining('Offer '));
    await hold(tester, 4000);
    final bookedId = s().lastBookedAppointmentId;
    expect(s().appointment(bookedId)!.customerId, hero.id);

    // Customers and a profile Hero.
    await tapNav(tester, 'Customers');
    await tester.tap(find.text(hero.fullName).first);
    await hold(tester, 2000);
    expect(find.text('Spending'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close profile'));
    await hold(tester);

    // 5. Collect the deposit.
    await tapNav(tester, 'Payments');
    final row = find.text(hero.fullName).first;
    await tester.ensureVisible(row);
    await hold(tester, 500);
    await tester.tap(row);
    await hold(tester);
    await tester.timedDrag(
      find.byType(SlideToConfirm),
      const Offset(420, 0),
      const Duration(milliseconds: 500),
    );
    await hold(tester, 5000);

    // 6–8. Revenue, points and reward.
    final deposit = s().payments.firstWhere((p) => p.appointmentId == bookedId);
    expect(deposit.isPaid, isTrue);
    // A deposit is held, not earned: revenue is unchanged and the
    // dashboard shows it as a deposit held.
    expect(s().revenueToday, revenueBefore);
    expect(s().takingsToday, takingsBefore + deposit.amountPence);
    expect(s().depositsHeldToday, deposit.amountPence);
    expect(s().completedSteps, containsAll(WorkflowStep.values));
    expect(find.textContaining('Reward unlocked'), findsOneWidget);

    // Wallet: redeem the unlocked reward.
    await tester.tap(find.text('View unlocked reward'));
    await hold(tester, 2000);
    expect(find.text('Just unlocked'), findsOneWidget);
    await tester.tap(find.text('Redeem').first);
    await hold(tester, 2000);
    await tester.tap(find.textContaining(RegExp(r'^Redeem [\d,]+ points')));
    await hold(tester, 1800);
    await tester.tap(find.text('Done').last);
    await hold(tester);

    // Memberships: expand a card.
    await tester.tap(find.text('Memberships'));
    await hold(tester);
    await tester.tap(find.text(s().profile.tiers[1].name).first);
    await hold(tester, 2000);
    expect(find.text('Member benefits'), findsOneWidget);

    // Dashboard reflects everything; open analytics.
    await tapNav(tester, 'Home');
    await hold(tester, 1000);
    await tester.tap(find.text("TODAY'S REVENUE"));
    await hold(tester, 2000);
    for (final period in ['30D', '12M']) {
      await tester.tap(find.text(period));
      await hold(tester, 1800);
    }
    await tester.tap(find.bySemanticsLabel('Back'));
    await hold(tester);

    // Industry switch: dental → fitness → beauty.
    for (final business in ['Northside Strength Co.', 'Maison Rowe Salon']) {
      await tester.tap(find.bySemanticsLabel(RegExp('^Switch business')));
      await hold(tester);
      await tester.tap(find.text(business));
      await hold(tester, 3500);
      expect(s().profile.businessName, business);
    }

    // Demo mode: reset.
    await tester.tap(find.bySemanticsLabel(RegExp('^Demo controls')));
    await hold(tester);
    await tester.tap(find.text('Reset demo data'));
    await hold(tester, 2000);
    expect(s().completedSteps, isEmpty);
  });
}
