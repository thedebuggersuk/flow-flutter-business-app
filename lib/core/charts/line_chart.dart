import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';
import '../utils/haptics.dart';

/// Visual configuration for [InteractiveLineChart].
class LineChartStyle {
  const LineChartStyle({
    required this.line,
    required this.fill,
    required this.grid,
    required this.label,
    required this.tooltipBackground,
    required this.tooltipForeground,
    required this.surface,
  });

  /// Lime on forest, used by the dashboard and analytics hero cards.
  static final onForest = LineChartStyle(
    line: FlowColors.lime,
    fill: FlowColors.lime,
    grid: FlowColors.hairlineOnForest,
    label: FlowType.caption.copyWith(color: FlowColors.textOnForestMuted),
    tooltipBackground: FlowColors.lime,
    tooltipForeground: FlowColors.ink,
    surface: FlowColors.forest,
  );

  /// Forest on white, used on light cards.
  static final onLight = LineChartStyle(
    line: FlowColors.forest,
    fill: FlowColors.forest,
    grid: FlowColors.hairline,
    label: FlowType.caption.copyWith(color: FlowColors.textTertiary),
    tooltipBackground: FlowColors.ink,
    tooltipForeground: FlowColors.white,
    surface: FlowColors.white,
  );

  final Color line;
  final Color fill;
  final Color grid;
  final TextStyle label;
  final Color tooltipBackground;
  final Color tooltipForeground;

  /// Background the chart sits on, used to punch out the end-point dot.
  final Color surface;
}

/// A smooth line chart that:
///
/// * draws itself in on first appearance,
/// * morphs between datasets of any length when [values] change,
/// * tracks a finger with a guide line and an animated tooltip.
class InteractiveLineChart extends StatefulWidget {
  const InteractiveLineChart({
    super.key,
    required this.values,
    required this.labels,
    required this.formatValue,
    required this.style,
    this.height = 160,
    this.maxLabels = 7,
    this.onSelection,
  }) : assert(values.length == labels.length && values.length >= 2);

  final List<double> values;
  final List<String> labels;
  final String Function(double value) formatValue;
  final LineChartStyle style;
  final double height;
  final int maxLabels;

  /// Reports the touched index, or null when the finger lifts.
  final ValueChanged<int?>? onSelection;

  @override
  State<InteractiveLineChart> createState() => _InteractiveLineChartState();
}

class _InteractiveLineChartState extends State<InteractiveLineChart>
    with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();
  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: Motion.chart,
    value: 1,
  );

  late List<double> _from = widget.values;
  late List<double> _to = widget.values;
  int? _selected;

  static const _labelBand = 26.0;
  static const _topPad = 14.0;

  @override
  void didUpdateWidget(InteractiveLineChart old) {
    super.didUpdateWidget(old);
    if (!_listEquals(old.values, widget.values)) {
      // Start the morph from whatever is on screen right now.
      _from = _current;
      _to = widget.values;
      _selected = null;
      _morph.forward(from: 0);
    }
  }

  List<double> get _current {
    final t = Motion.emphasised.transform(_morph.value);
    if (t >= 1) return _to;
    final n = math.max(_from.length, _to.length);
    final a = resample(_from, n);
    final b = resample(_to, n);
    return [for (var i = 0; i < n; i++) ui.lerpDouble(a[i], b[i], t)!];
  }

  @override
  void dispose() {
    _draw.dispose();
    _morph.dispose();
    super.dispose();
  }

  void _select(Offset local, double width) {
    final n = widget.values.length;
    final i = ((local.dx / width) * (n - 1)).round().clamp(0, n - 1);
    if (i != _selected) {
      Haptics.selection();
      setState(() => _selected = i);
      widget.onSelection?.call(i);
    }
  }

  void _clear() {
    if (_selected == null) return;
    setState(() => _selected = null);
    widget.onSelection?.call(null);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          final n = widget.values.length;
          final sel = _selected;
          final selX = sel == null ? 0.0 : sel / (n - 1);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(d.localPosition, width),
            onTapUp: (_) => Future.delayed(const Duration(seconds: 2), () {
              if (mounted) _clear();
            }),
            onHorizontalDragStart: (d) => _select(d.localPosition, width),
            onHorizontalDragUpdate: (d) => _select(d.localPosition, width),
            onHorizontalDragEnd: (_) => _clear(),
            onHorizontalDragCancel: _clear,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_draw, _morph]),
                      builder: (context, _) => CustomPaint(
                        painter: _LineChartPainter(
                          values: _current,
                          labels: widget.labels,
                          progress: Motion.emphasised.transform(_draw.value),
                          selected: sel,
                          selectedCount: n,
                          style: widget.style,
                          maxLabels: widget.maxLabels,
                          labelBand: _labelBand,
                          topPad: _topPad,
                        ),
                      ),
                    ),
                  ),
                ),
                // Tooltip: Align keeps it inside the chart at both edges.
                Positioned(
                  left: 0,
                  right: 0,
                  top: -8,
                  child: AnimatedOpacity(
                    opacity: sel == null ? 0 : 1,
                    duration: Motion.fast,
                    child: AnimatedAlign(
                      alignment: Alignment(selX * 2 - 1, 0),
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOutCubic,
                      child: _Tooltip(
                        style: widget.style,
                        title: sel == null ? '' : widget.labels[sel],
                        value: sel == null
                            ? ''
                            : widget.formatValue(widget.values[sel]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.style,
    required this.title,
    required this.value,
  });

  final LineChartStyle style;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style.tooltipBackground,
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: FlowType.caption.copyWith(
              color: style.tooltipForeground.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: Motion.fast,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SizeTransition(
                sizeFactor: a,
                axis: Axis.horizontal,
                child: child,
              ),
            ),
            child: Text(
              value,
              key: ValueKey(value),
              style: FlowType.figureS.copyWith(
                color: style.tooltipForeground,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.values,
    required this.labels,
    required this.progress,
    required this.selected,
    required this.selectedCount,
    required this.style,
    required this.maxLabels,
    required this.labelBand,
    required this.topPad,
  });

  final List<double> values;
  final List<String> labels;
  final double progress;
  final int? selected;
  final int selectedCount;
  final LineChartStyle style;
  final int maxLabels;
  final double labelBand;
  final double topPad;

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Rect.fromLTRB(0, topPad, size.width, size.height - labelBand);
    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final span = (maxV - minV).abs() < 1e-6 ? 1.0 : maxV - minV;
    final lo = minV - span * 0.35;
    final hi = maxV + span * 0.12;

    Offset point(int i, int count, double v) => Offset(
      chart.left + chart.width * (i / (count - 1)),
      chart.bottom - chart.height * ((v - lo) / (hi - lo)),
    );

    // Grid
    final grid = Paint()
      ..color = style.grid
      ..strokeWidth = 1;
    for (var g = 0; g < 3; g++) {
      final y = chart.top + chart.height * (g / 2);
      _dashed(canvas, Offset(chart.left, y), Offset(chart.right, y), grid);
    }

    // Labels: an evenly spaced subset so they never collide.
    final step = math.max(1, (labels.length / maxLabels).ceil());
    for (var i = 0; i < labels.length; i += step) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: style.label.copyWith(fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = chart.left + chart.width * (i / (labels.length - 1));
      final dx = (x - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, size.height - tp.height));
    }

    // Line path
    final pts = [
      for (var i = 0; i < values.length; i++)
        point(i, values.length, values[i]),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      final mid = (b.dx - a.dx) / 2;
      path.cubicTo(a.dx + mid, a.dy, b.dx - mid, b.dy, b.dx, b.dy);
    }

    final revealX = chart.left + chart.width * progress;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, revealX + 2, size.height));

    // Gradient fill
    final fill = Path.from(path)
      ..lineTo(pts.last.dx, chart.bottom)
      ..lineTo(pts.first.dx, chart.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(chart.topCenter, chart.bottomCenter, [
          style.fill.withValues(alpha: 0.28),
          style.fill.withValues(alpha: 0.0),
        ]),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = style.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    // End point: the live value.
    if (progress > 0.98 && selected == null) {
      _dot(canvas, pts.last, 5.5);
    }

    // Selection guide
    if (selected != null && selectedCount == values.length) {
      final p = pts[selected!];
      canvas.drawLine(
        Offset(p.dx, chart.top - 4),
        Offset(p.dx, chart.bottom),
        Paint()
          ..color = style.line.withValues(alpha: 0.5)
          ..strokeWidth = 1.2,
      );
      _dot(canvas, p, 6.5);
    }
  }

  void _dot(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c,
      r + 3.5,
      Paint()..color = style.line.withValues(alpha: 0.22),
    );
    canvas.drawCircle(c, r, Paint()..color = style.surface);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = style.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 3.0;
    const gap = 5.0;
    var x = a.dx;
    while (x < b.dx) {
      canvas.drawLine(
        Offset(x, a.dy),
        Offset(math.min(x + dash, b.dx), a.dy),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => true;
}

/// Linearly resamples [src] to [n] points, preserving its endpoints.
/// Lets charts morph smoothly between datasets of different lengths.
List<double> resample(List<double> src, int n) {
  if (src.length == n) return src;
  if (src.length == 1) return List.filled(n, src.first);
  return List.generate(n, (i) {
    final pos = i * (src.length - 1) / (n - 1);
    final lo = pos.floor();
    final hi = math.min(lo + 1, src.length - 1);
    return ui.lerpDouble(src[lo], src[hi], pos - lo)!;
  });
}

bool _listEquals(List<double> a, List<double> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
