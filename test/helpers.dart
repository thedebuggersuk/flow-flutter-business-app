import 'dart:io';

import 'package:flow_business_demo/app/flow_app.dart';
import 'package:flow_business_demo/data/models/industry.dart';
import 'package:flow_business_demo/state/flow_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A fixed Thursday morning keeps every test deterministic.
final testClock = DateTime(2026, 12, 10, 10, 42);

/// Loads the bundled fonts so layout in tests matches the real app, rather
/// than the default test font whose square glyphs distort text widths.
Future<void> loadFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  final manrope = FontLoader('Manrope');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    manrope.addFont(read('assets/fonts/Manrope-$w.ttf'));
  }
  final serif = FontLoader('InstrumentSerif')
    ..addFont(read('assets/fonts/InstrumentSerif-Regular.ttf'))
    ..addFont(read('assets/fonts/InstrumentSerif-Italic.ttf'));
  await Future.wait([manrope.load(), serif.load()]);
}

/// Pumps the full app on a phone-sized surface and returns its container.
Future<ProviderContainer> pumpFlow(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  IndustryType industry = IndustryType.dental,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      demoClockProvider.overrideWithValue(testClock),
      initialIndustryProvider.overrideWithValue(industry),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const FlowApp()),
  );
  await settle(tester);
  return container;
}

/// Advances time without waiting for idle: several FLOW widgets loop
/// gently (the live indicator, the "now" pulse), so pumpAndSettle would
/// never return.
Future<void> settle(
  WidgetTester tester, [
  Duration total = const Duration(milliseconds: 2000),
]) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < total; t += step) {
    await tester.pump(step);
  }
}

Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(RegExp('^$label tab')));
  await settle(tester, const Duration(milliseconds: 900));
}
