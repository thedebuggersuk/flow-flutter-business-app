import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/motion/motion.dart';
import '../core/theme/flow_theme.dart';
import '../core/utils/haptics.dart';
import '../state/flow_controller.dart';
import 'app_state.dart';

/// Floating ink navigation capsule with a lime indicator that springs
/// between destinations.
class FlowNavBar extends ConsumerWidget {
  const FlowNavBar({super.key});

  static const _items = [
    (AppTab.home, Icons.space_dashboard_rounded, 'Home'),
    (AppTab.calendar, Icons.calendar_month_rounded, 'Calendar'),
    (AppTab.customers, Icons.people_alt_rounded, 'Customers'),
    (AppTab.payments, Icons.account_balance_wallet_rounded, 'Payments'),
    (AppTab.wallet, Icons.style_rounded, 'Wallet'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    final outstanding = ref.watch(
      flowProvider.select((s) => s.outstanding.length),
    );
    final newReward = ref.watch(
      flowProvider.select(
        (s) =>
            s.lastRewardCustomerId != null &&
            s.rewardsReady.any((c) => c.id == s.lastRewardCustomerId),
      ),
    );
    final bottom = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        0,
        Space.gutter,
        Space.navBottomGap(bottom),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            height: Space.navBarHeight,
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: FlowColors.ink,
              borderRadius: Radii.chip,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40171917),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth / _items.length;
                final index = _items.indexWhere((i) => i.$1 == tab);
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: Motion.slow,
                      curve: Motion.spring,
                      left: w * index + (w - 52) / 2,
                      top: 0,
                      bottom: 0,
                      width: 52,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: FlowColors.lime,
                          borderRadius: Radii.chip,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (t, icon, label) in _items)
                          Expanded(
                            child: _NavItem(
                              icon: icon,
                              label: label,
                              selected: t == tab,
                              badge: switch (t) {
                                AppTab.payments when outstanding > 0 =>
                                  '$outstanding',
                                AppTab.wallet when newReward => '',
                                _ => null,
                              },
                              onTap: () {
                                if (t == tab) return;
                                Haptics.selection();
                                ref.read(tabProvider.notifier).set(t);
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label tab',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(
                  end: selected ? FlowColors.ink : FlowColors.textOnForestMuted,
                ),
                duration: Motion.medium,
                builder: (context, color, _) => AnimatedScale(
                  scale: selected ? 1.0 : 0.92,
                  duration: Motion.medium,
                  curve: Motion.springSnappy,
                  child: Icon(icon, size: 24, color: color),
                ),
              ),
              if (badge != null)
                Positioned(
                  right: -9,
                  top: -7,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Motion.slow,
                    curve: Motion.springSnappy,
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: badge!.isEmpty ? 10 : 17,
                      ),
                      height: badge!.isEmpty ? 10 : 17,
                      padding: EdgeInsets.symmetric(
                        horizontal: badge!.isEmpty ? 0 : 4,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? FlowColors.forest : FlowColors.lime,
                        borderRadius: Radii.chip,
                        border: Border.all(color: FlowColors.ink, width: 2),
                      ),
                      child: badge!.isEmpty
                          ? null
                          : Text(
                              badge!,
                              style: FlowType.caption.copyWith(
                                fontSize: 9,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? FlowColors.lime
                                    : FlowColors.ink,
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
