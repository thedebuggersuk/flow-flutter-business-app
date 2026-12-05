import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/animated_counter.dart';
import '../../data/demo/industries.dart';
import '../../data/models/industry.dart';
import '../../state/flow_controller.dart';

/// Plays the business-switch transition over the whole app.
///
/// A forest circle grows from the business selector, the new business is
/// introduced while the screen is covered, and the data is swapped underneath
/// so the reveal lands on a fully adapted app — terminology, services,
/// schedule and figures included.
class IndustrySwitchOverlay extends ConsumerStatefulWidget {
  const IndustrySwitchOverlay({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<IndustrySwitchOverlay> createState() =>
      _IndustrySwitchOverlayState();
}

class _IndustrySwitchOverlayState extends ConsumerState<IndustrySwitchOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    reverseDuration: const Duration(milliseconds: 560),
  );
  IndustryProfile? _incoming;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _run(IndustryType type) async {
    setState(() => _incoming = Industries.of(type));
    Haptics.confirm();
    await _c.forward(from: 0);
    if (!mounted) return;

    ref.read(flowProvider.notifier).switchIndustry(type);
    AnimatedCounter.forgetAll();
    ref.read(demoEpochProvider.notifier).set(ref.read(demoEpochProvider) + 1);

    await Future<void>.delayed(const Duration(milliseconds: 720));
    if (!mounted) return;
    await _c.reverse();
    if (!mounted) return;
    setState(() => _incoming = null);
    ref.read(industrySwitchProvider.notifier).set(null);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(industrySwitchProvider, (_, next) {
      if (next != null && !_c.isAnimating) _run(next);
    });

    return Stack(
      children: [
        widget.child,
        if (_incoming != null)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = Motion.emphasised.transform(_c.value);
                return ClipPath(
                  clipper: _CircleReveal(t),
                  child: _Curtain(profile: _incoming!, progress: t),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CircleReveal extends CustomClipper<Path> {
  _CircleReveal(this.t);
  final double t;

  @override
  Path getClip(Size size) {
    // Grows from roughly where the business selector sits.
    final origin = Offset(size.width * 0.18, size.height * 0.09);
    final radius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    return Path()..addOval(Rect.fromCircle(center: origin, radius: radius * t));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.t != t;
}

class _Curtain extends StatelessWidget {
  const _Curtain({required this.profile, required this.progress});
  final IndustryProfile profile;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final content = ((progress - 0.55) / 0.45).clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: FlowTheme.systemOverlayOnDark,
      child: Material(
        color: FlowColors.forest,
        child: Center(
          child: Opacity(
            opacity: content,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - content)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.xxl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: FlowColors.lime,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        profile.icon,
                        size: 34,
                        color: FlowColors.forest,
                      ),
                    ),
                    const SizedBox(height: Space.xl),
                    Text(
                      profile.label.toUpperCase(),
                      style: FlowType.overline.copyWith(color: FlowColors.lime),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      profile.businessName,
                      textAlign: TextAlign.center,
                      style: FlowType.title.copyWith(color: FlowColors.white),
                    ),
                    const SizedBox(height: Space.xs),
                    Text(
                      '${profile.tagline} · ${profile.location}',
                      textAlign: TextAlign.center,
                      style: FlowType.caption.copyWith(
                        color: FlowColors.textOnForestMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
