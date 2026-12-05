import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';
import '../utils/haptics.dart';

/// Vertical bars that grow in with a stagger and animate to new heights
/// whenever [values] change. Tapping a bar highlights it and shows its value.
class AnimatedBarChart extends StatefulWidget {
  const AnimatedBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.formatValue,
    this.height = 150,
    this.color = FlowColors.creamShade,
    this.highlight = FlowColors.forest,
    this.initialHighlight,
    this.maxValue,
  });

  final List<double> values;
  final List<String> labels;
  final String Function(double) formatValue;
  final double height;
  final Color color;
  final Color highlight;
  final int? initialHighlight;

  /// Fixes the scale (e.g. 1.0 for percentages). Defaults to the data max.
  final double? maxValue;

  @override
  State<AnimatedBarChart> createState() => _AnimatedBarChartState();
}

class _AnimatedBarChartState extends State<AnimatedBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..forward();
  late List<double> _from = List.filled(widget.values.length, 0);
  late List<double> _to = widget.values;
  late int? _highlight = widget.initialHighlight;

  @override
  void didUpdateWidget(AnimatedBarChart old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length) {
      _from = List.filled(widget.values.length, 0);
      _to = widget.values;
      _highlight = widget.initialHighlight;
      _c.forward(from: 0);
    } else if (!_same(old.values, widget.values)) {
      _from = _valuesAt(_c.value);
      _to = widget.values;
      // Follow the new peak when the data set changes (e.g. a new period).
      if (old.initialHighlight != widget.initialHighlight) {
        _highlight = widget.initialHighlight;
      }
      _c.forward(from: 0);
    }
  }

  bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Each bar runs on its own interval so they rise in sequence.
  List<double> _valuesAt(double t) {
    final n = _to.length;
    return List.generate(n, (i) {
      final start = (i / n) * 0.35;
      final local = ((t - start) / 0.65).clamp(0.0, 1.0);
      return ui.lerpDouble(
        _from[i],
        _to[i],
        Motion.emphasised.transform(local),
      )!;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final values = _valuesAt(_c.value);
        final maxV =
            widget.maxValue ??
            math.max(1.0, [..._to, ..._from].reduce(math.max)) * 1.08;
        return SizedBox(
          height: widget.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selection();
                      setState(() => _highlight = i);
                    },
                    child: _Bar(
                      fraction: (values[i] / maxV).clamp(0.0, 1.0),
                      label: widget.labels[i],
                      value: widget.formatValue(_to[i]),
                      active: i == _highlight,
                      color: widget.color,
                      highlight: widget.highlight,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.fraction,
    required this.label,
    required this.value,
    required this.active,
    required this.color,
    required this.highlight,
  });

  final double fraction;
  final String label;
  final String value;
  final bool active;
  final Color color;
  final Color highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: Motion.fast,
            child: FittedBox(
              child: Text(
                value,
                style: FlowType.caption.copyWith(
                  color: FlowColors.ink,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: math.max(6, box.maxHeight * fraction),
                  decoration: BoxDecoration(
                    color: active ? highlight : color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            style: FlowType.caption.copyWith(
              fontSize: 11,
              color: active ? FlowColors.ink : FlowColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
