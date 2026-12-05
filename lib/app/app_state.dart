import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/industry.dart';
import '../state/flow_controller.dart';

/// Top-level destinations in the floating navigation bar.
enum AppTab { home, calendar, customers, payments, wallet }

/// UI-only state lives here; business state lives in [flowProvider].
final tabProvider = NotifierProvider<UiValue<AppTab>, AppTab>(
  () => UiValue(AppTab.home),
);

/// The day shown in the calendar.
final selectedDayProvider = NotifierProvider<UiValue<DateTime>, DateTime>(
  () => _SelectedDay(),
);

class _SelectedDay extends UiValue<DateTime> {
  _SelectedDay() : super(DateTime(0));

  @override
  DateTime build() => ref.watch(flowProvider.select((s) => s.today));
}

/// Which segment of the wallet is showing: 0 memberships, 1 rewards.
final walletSegmentProvider = NotifierProvider<UiValue<int>, int>(
  () => UiValue(0),
);

/// An industry switch in flight. The overlay plays the transition and
/// swaps the business underneath while the screen is covered.
final industrySwitchProvider =
    NotifierProvider<UiValue<IndustryType?>, IndustryType?>(
      () => UiValue(null),
    );

/// A minimal settable notifier for simple UI values.
class UiValue<T> extends Notifier<T> {
  UiValue(this._initial);
  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;
}

/// Bumped whenever the demo data is replaced (reset or industry switch) so
/// screens remount and replay their entrance choreography.
final demoEpochProvider = NotifierProvider<UiValue<int>, int>(() => UiValue(0));

/// Brings the calendar on screen at [day] and resolves once the tab
/// transition has finished, so schedule changes animate in front of the
/// viewer rather than off-screen.
///
/// Takes a [ProviderContainer] so it can be called after the sheet that
/// triggered it has been dismissed.
Future<void> focusCalendar(ProviderContainer container, DateTime day) async {
  final moved =
      container.read(tabProvider) != AppTab.calendar ||
      container.read(selectedDayProvider) != day;
  container.read(selectedDayProvider.notifier).set(day);
  container.read(tabProvider.notifier).set(AppTab.calendar);
  if (moved) await Future<void>.delayed(const Duration(milliseconds: 480));
}
