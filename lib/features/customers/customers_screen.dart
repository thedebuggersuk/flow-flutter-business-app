import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/animated_diff_column.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/customer.dart';
import '../../state/flow_controller.dart';
import 'widgets/customer_card.dart';

enum _Filter { all, members, rewards, vip, atRisk }

/// Screen 03 — Customer directory.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<Customer> _visible(List<Customer> all, int threshold) {
    final q = _query.text.trim().toLowerCase();
    return all.where((c) {
      final matches =
          q.isEmpty ||
          c.fullName.toLowerCase().contains(q) ||
          c.phone.replaceAll(' ', '').contains(q.replaceAll(' ', ''));
      final passes = switch (_filter) {
        _Filter.all => true,
        _Filter.members => c.tierId != null,
        _Filter.rewards => c.points >= threshold,
        _Filter.vip => c.vip,
        _Filter.atRisk => c.atRisk,
      };
      return matches && passes;
    }).toList()..sort((a, b) => a.firstName.compareTo(b.firstName));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final terms = s.profile.terms;
    final visible = _visible(s.customers, s.profile.rewards.threshold);
    final top = MediaQuery.of(context).padding.top;
    final searching = _focus.hasFocus || _query.text.isNotEmpty;

    final filters = {
      _Filter.all: 'All',
      _Filter.members: 'Members',
      _Filter.rewards: 'Reward ready',
      _Filter.vip: 'VIP',
      _Filter.atRisk: 'At risk',
    };

    return GestureDetector(
      onTap: () => _focus.unfocus(),
      behavior: HitTestBehavior.translucent,
      child: ListView(
        key: const PageStorageKey('customers'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          top: top + Space.md,
          bottom: Space.navClearance(context),
        ),
        children: [
          ContentWidth(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The title steps aside while searching to give results room.
                  AnimatedSize(
                    duration: Motion.medium,
                    curve: Motion.emphasised,
                    child: AnimatedOpacity(
                      duration: Motion.fast,
                      opacity: searching ? 0 : 1,
                      child: searching
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(bottom: Space.lg),
                              child: ScreenHeader(
                                eyebrow:
                                    '${s.customers.length} ${terms.customers.toLowerCase()} · ${s.customers.where((c) => c.tierId != null).length} members',
                                title: terms.customers,
                              ),
                            ),
                    ),
                  ),
                  _SearchField(
                    controller: _query,
                    focus: _focus,
                    hint:
                        'Search ${terms.customers.toLowerCase()} by name or phone',
                    active: searching,
                  ),
                  const SizedBox(height: Space.md),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              children: [
                for (final (f, label) in filters.entries.map(
                  (e) => (e.key, e.value),
                ))
                  Padding(
                    padding: const EdgeInsets.only(right: Space.xs),
                    child: _FilterChip(
                      label: label,
                      selected: f == _filter,
                      onTap: () {
                        Haptics.selection();
                        setState(() => _filter = f);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          ContentWidth(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: Motion.medium,
                    child: visible.isEmpty
                        ? Padding(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.symmetric(
                              vertical: Space.xxl,
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 36,
                                  color: FlowColors.textTertiary,
                                ),
                                const SizedBox(height: Space.sm),
                                Text(
                                  'No ${terms.customers.toLowerCase()} match “${_query.text}”',
                                  style: FlowType.caption,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('results')),
                  ),
                  AnimatedDiffColumn<Customer>(
                    items: visible,
                    keyOf: (c) => c.id,
                    staggerInsertAfterRemove: const Duration(milliseconds: 120),
                    itemBuilder: (context, c, _, _) => Padding(
                      padding: const EdgeInsets.only(bottom: Space.sm),
                      child: Entrance(
                        index: visible.indexOf(c),
                        child: CustomerCard(customer: c),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focus,
    required this.hint,
    required this.active,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Motion.medium,
      curve: Motion.emphasised,
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      decoration: BoxDecoration(
        color: FlowColors.white,
        borderRadius: Radii.chip,
        border: Border.all(
          color: active ? FlowColors.forest : FlowColors.hairline,
          width: active ? 1.6 : 1,
        ),
        boxShadow: active
            ? const [
                BoxShadow(
                  color: Color(0x14183D32),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          AnimatedRotation(
            turns: active ? 0.25 : 0,
            duration: Motion.medium,
            curve: Motion.springSnappy,
            child: Icon(
              Icons.search_rounded,
              color: active ? FlowColors.forest : FlowColors.textTertiary,
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focus,
              style: FlowType.bodyStrong,
              cursorColor: FlowColors.forest,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: FlowType.body.copyWith(
                  color: FlowColors.textTertiary,
                ),
              ),
            ),
          ),
          AnimatedScale(
            scale: controller.text.isEmpty ? 0 : 1,
            duration: Motion.medium,
            curve: Motion.springSnappy,
            child: Semantics(
              button: true,
              label: 'Clear search',
              child: GestureDetector(
                onTap: controller.clear,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: FlowColors.creamDeep,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, size: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.ease,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? FlowColors.ink : FlowColors.white,
          borderRadius: Radii.chip,
          border: Border.all(
            color: selected ? FlowColors.ink : FlowColors.hairline,
          ),
        ),
        child: Text(
          label,
          style: FlowType.caption.copyWith(
            color: selected ? FlowColors.white : FlowColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Last-visit phrasing used by cards.
String lastVisitLabel(Customer c, DateTime now) =>
    'Last visit ${Dates.relative(c.lastVisit, now).toLowerCase()}';
