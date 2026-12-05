import 'package:flow_business_demo/data/demo/industries.dart';
import 'package:flow_business_demo/state/flow_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Every screen must render without overflow on a small phone and a large
/// one. Layout errors fail these tests automatically.
void main() {
  setUpAll(loadFonts);

  const sizes = {
    'small phone (375×667)': Size(375, 667),
    'large phone (430×932)': Size(430, 932),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    group(name, () {
      testWidgets('dashboard, calendar, customers, payments and wallet', (
        tester,
      ) async {
        await pumpFlow(tester, size: size);
        expect(find.textContaining('Good morning'), findsOneWidget);
        expect(find.text("TODAY'S REVENUE"), findsOneWidget);

        await tapNav(tester, 'Calendar');
        expect(find.text('Schedule'), findsOneWidget);

        await tapNav(tester, 'Customers');
        expect(find.text('Patients'), findsWidgets);

        await tapNav(tester, 'Payments');
        expect(find.text('COLLECTED TODAY'), findsOneWidget);

        await tapNav(tester, 'Wallet');
        expect(find.text('Wallet'), findsOneWidget);
        await tester.tap(find.textContaining('Rewards ·'));
        await settle(tester);
        expect(find.text('Ready to redeem'), findsOneWidget);
      });

      testWidgets('analytics switches every period', (tester) async {
        await pumpFlow(tester, size: size);
        await tester.tap(find.text("TODAY'S REVENUE"));
        await settle(tester);
        expect(find.text('Insights'), findsOneWidget);
        for (final p in ['30D', '90D', '12M', '7D']) {
          await tester.tap(find.text(p));
          await settle(tester, const Duration(milliseconds: 1200));
        }
        expect(find.text('Service performance'), findsOneWidget);
      });

      testWidgets('customer profile and membership card expansion', (
        tester,
      ) async {
        final container = await pumpFlow(tester, size: size);
        await tapNav(tester, 'Customers');
        final first = container
            .read(flowProvider)
            .customers
            .reduce((a, b) => a.firstName.compareTo(b.firstName) <= 0 ? a : b);
        await tester.tap(find.text(first.fullName).first);
        await settle(tester);
        expect(find.text('Spending'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close profile'));
        await settle(tester);

        await tapNav(tester, 'Wallet');
        final tier = container.read(flowProvider).profile.tiers.last;
        await tester.tap(find.text(tier.name));
        await settle(tester);
        expect(find.text('Member benefits'), findsOneWidget);
      });
    });
  }

  testWidgets('switching business through the UI rebuilds cleanly', (
    tester,
  ) async {
    // Regression: the outgoing dashboard used to rebuild against the new
    // business's data during the switch and throw on unknown services.
    final container = await pumpFlow(tester);
    for (final p in Industries.all.skip(1)) {
      await tester.tap(find.bySemanticsLabel(RegExp('^Switch business')));
      await settle(tester);
      await tester.tap(find.text(p.businessName));
      await settle(tester, const Duration(milliseconds: 3500));
      expect(container.read(flowProvider).profile.type, p.type);
      expect(find.text(p.businessName), findsOneWidget);
    }
  });

  testWidgets('every industry renders the dashboard with its own terms', (
    tester,
  ) async {
    for (final p in Industries.all) {
      await pumpFlow(tester, industry: p.type);
      expect(find.text(p.businessName), findsOneWidget, reason: p.label);
      await tapNav(tester, 'Customers');
      expect(find.text(p.terms.customers), findsWidgets, reason: p.label);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
