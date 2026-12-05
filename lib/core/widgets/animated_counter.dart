import 'package:flutter/widgets.dart';

import '../motion/motion.dart';

/// Animates a number between values, formatting every frame.
///
/// Counters remember the last value they displayed (keyed by [memoryKey]),
/// so when a screen is rebuilt after the underlying figure has changed —
/// say, revenue after a payment — it counts up from what the viewer last
/// saw rather than from zero.
class AnimatedCounter extends StatefulWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    required this.format,
    required this.style,
    this.memoryKey,
    this.duration = Motion.counter,
    this.startFraction = 0.82,
    this.textAlign,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle style;
  final String? memoryKey;
  final Duration duration;

  /// On first appearance the counter starts at this fraction of [value].
  final double startFraction;
  final TextAlign? textAlign;

  static final Map<String, double> _memory = {};

  /// Clears remembered values, e.g. when the demo is reset.
  static void forgetAll() => _memory.clear();

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late Animation<double> _value;

  @override
  void initState() {
    super.initState();
    final remembered = widget.memoryKey == null
        ? null
        : AnimatedCounter._memory[widget.memoryKey];
    _animate(from: remembered ?? widget.value * widget.startFraction);
  }

  @override
  void didUpdateWidget(AnimatedCounter old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _animate(from: _value.value);
  }

  void _animate({required double from}) {
    _value = Tween(
      begin: from,
      end: widget.value,
    ).animate(CurvedAnimation(parent: _controller, curve: Motion.emphasised));
    if (widget.memoryKey != null) {
      AnimatedCounter._memory[widget.memoryKey!] = widget.value;
    }
    if (from == widget.value) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _value,
      builder: (context, _) => Text(
        widget.format(_value.value),
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
      ),
    );
  }
}
