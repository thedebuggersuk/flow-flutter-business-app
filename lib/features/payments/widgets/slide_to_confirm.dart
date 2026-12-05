import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/haptics.dart';

/// A deliberate, gesture-driven confirmation: drag the knob to the end.
/// Releasing early springs the knob back; completing locks it in place.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });
  final String label;
  final VoidCallback onConfirmed;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  static const _height = 64.0;
  static const _knob = 52.0;
  static const _pad = 6.0;

  late final AnimationController _c = AnimationController(
    vsync: this,
    value: 0,
  );
  bool _done = false;
  double _travel = 1;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails d) {
    if (_done) return;
    final before = _c.value;
    _c.value = (_c.value + d.delta.dx / _travel).clamp(0.0, 1.0);
    // A light tick as the knob passes each quarter.
    if ((before * 4).floor() != (_c.value * 4).floor()) Haptics.selection();
  }

  void _end(DragEndDetails d) {
    if (_done) return;
    final fling = d.velocity.pixelsPerSecond.dx > 900;
    if (_c.value > 0.82 || (fling && _c.value > 0.4)) {
      _done = true;
      Haptics.confirm();
      _c
          .animateTo(1, duration: Motion.fast, curve: Curves.easeOut)
          .whenComplete(widget.onConfirmed);
    } else {
      _c.animateTo(0, duration: Motion.slow, curve: Motion.springSnappy);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        _travel = box.maxWidth - _knob - _pad * 2;
        return GestureDetector(
          onHorizontalDragUpdate: _update,
          onHorizontalDragEnd: _end,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              return Container(
                height: _height,
                decoration: const BoxDecoration(
                  color: FlowColors.forest,
                  borderRadius: Radii.chip,
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Lime fill trails the knob.
                    Positioned(
                      left: _pad,
                      top: _pad,
                      bottom: _pad,
                      width: _knob + _travel * t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: FlowColors.lime.withValues(
                            alpha: 0.18 + 0.2 * t,
                          ),
                          borderRadius: Radii.chip,
                        ),
                      ),
                    ),
                    Center(
                      child: Opacity(
                        opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                        child: Padding(
                          padding: const EdgeInsets.only(left: _knob),
                          child: Text(
                            widget.label,
                            style: FlowType.bodyStrong.copyWith(
                              color: FlowColors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: _pad + _travel * t,
                      child: Container(
                        width: _knob,
                        height: _knob,
                        decoration: const BoxDecoration(
                          color: FlowColors.lime,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          t >= 1
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          color: FlowColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
