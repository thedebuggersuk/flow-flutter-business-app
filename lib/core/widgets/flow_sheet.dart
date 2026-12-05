import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';

/// Presents a gesture-driven bottom sheet in the FLOW style.
///
/// Sheets follow the finger, can be flung down to dismiss, and settle with the
/// emphasised curve. Content scrolls so it never overflows on small phones.
Future<T?> showFlowSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool scrollable = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x66171917),
    elevation: 0,
    sheetAnimationStyle: const AnimationStyle(
      duration: Motion.slow,
      reverseDuration: Motion.medium,
      curve: Motion.emphasised,
    ),
    builder: (context) => _SheetFrame(
      scrollable: scrollable,
      child: Builder(builder: builder),
    ),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child, required this.scrollable});

  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final body = Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        0,
        Space.gutter,
        Space.lg + media.padding.bottom + media.viewInsets.bottom,
      ),
      child: child,
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          decoration: const BoxDecoration(
            color: FlowColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 14),
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: FlowColors.hairlineStrong,
                    borderRadius: Radii.chip,
                  ),
                ),
              ),
              Flexible(
                child: scrollable
                    ? SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: body,
                      )
                    : body,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Title block used at the top of sheets.
class SheetTitle extends StatelessWidget {
  const SheetTitle({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: FlowType.titleSmall),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: FlowType.caption),
          ],
        ],
      ),
    );
  }
}
