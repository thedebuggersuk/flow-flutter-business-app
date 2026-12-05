import 'dart:async';

import 'package:flutter/widgets.dart';

import '../motion/motion.dart';

/// Fades and lifts its child into place once, after a staggered delay.
///
/// Give consecutive items increasing [index] values to produce a cascading
/// list entrance. The animation only plays on first mount.
class Entrance extends StatefulWidget {
  const Entrance({
    super.key,
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 55),
    this.offset = 18,
    this.duration = Motion.slow,
  });

  final Widget child;
  final int index;
  final Duration step;
  final double offset;
  final Duration duration;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Motion.emphasised,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final delay = widget.step * widget.index.clamp(0, 12);
    if (delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, widget.offset * (1 - _t.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
