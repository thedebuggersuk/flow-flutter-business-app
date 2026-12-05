import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/motion/motion.dart';
import '../core/theme/flow_theme.dart';
import '../core/widgets/surfaces.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/customers/customers_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/loyalty/wallet_screen.dart';
import '../features/payments/payments_screen.dart';
import 'app_state.dart';
import 'flow_nav_bar.dart';

/// Hosts the five primary destinations and the floating navigation bar.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    // Rebuild every tab when the business changes so entrances replay.
    final business = ref.watch(demoEpochProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: FlowTheme.systemOverlay,
      child: Scaffold(
        backgroundColor: FlowColors.cream,
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // A new business (or a reset) replaces the whole tree at once,
            // under the switch curtain: the outgoing tab must never rebuild
            // against data from a different business.
            Positioned.fill(
              key: ValueKey(business),
              child: AnimatedSwitcher(
                duration: Motion.medium,
                switchInCurve: Motion.emphasised,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: _fadeThrough,
                child: KeyedSubtree(
                  key: ValueKey(tab),
                  child: switch (tab) {
                    AppTab.home => const DashboardScreen(),
                    AppTab.calendar => const CalendarScreen(),
                    AppTab.customers => const CustomersScreen(),
                    AppTab.payments => const PaymentsScreen(),
                    AppTab.wallet => const WalletScreen(),
                  },
                ),
              ),
            ),
            const StatusBarScrim(),
            const Positioned(left: 0, right: 0, bottom: 0, child: FlowNavBar()),
          ],
        ),
      ),
    );
  }

  /// Incoming page fades up from 98% scale; outgoing page simply fades.
  static Widget _fadeThrough(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: 0.985, end: 1.0).animate(animation),
        child: child,
      ),
    );
  }
}
