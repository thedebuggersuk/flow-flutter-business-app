import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../motion/motion.dart';
import 'line_chart.dart' show resample;

/// A compact trend line without axes. Morphs between datasets.
class Sparkline extends StatefulWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.height = 44,
    this.strokeWidth = 2.2,
  });

  final List<double> values;
  final Color color;
  final double height;
  final double strokeWidth;

  @override
  State<Sparkline> createState() => _SparklineState();
}

class _SparklineState extends State<Sparkline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.chart,
  )..forward();
  late List<double> _from = List.filled(
    widget.values.length,
    widget.values.reduce(math.min),
  );
  late List<double> _to = widget.values;

  @override
  void didUpdateWidget(Sparkline old) {
    super.didUpdateWidget(old);
    if (old.values != widget.values) {
      _from = _at(_c.value);
      _to = widget.values;
      _c.forward(from: 0);
    }
  }

  List<double> _at(double t) {
    final n = math.max(_from.length, _to.length);
    final a = resample(_from, n);
    final b = resample(_to, n);
    final e = Motion.emphasised.transform(t);
    return [for (var i = 0; i < n; i++) ui.lerpDouble(a[i], b[i], e)!];
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _SparkPainter(
            _at(_c.value),
            widget.color,
            widget.strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.stroke);
  final List<double> values;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1 : hi - lo;
    final pad = stroke * 2;
    Offset p(int i) => Offset(
      size.width * i / (values.length - 1),
      pad + (size.height - pad * 2) * (1 - (values[i] - lo) / span),
    );
    final path = Path()..moveTo(p(0).dx, p(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = p(i - 1);
      final b = p(i);
      final mid = (b.dx - a.dx) / 2;
      path.cubicTo(a.dx + mid, a.dy, b.dx - mid, b.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      p(values.length - 1),
      stroke * 1.6,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => true;
}
