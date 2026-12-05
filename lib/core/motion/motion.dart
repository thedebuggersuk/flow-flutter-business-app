import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Shared motion tokens. Every animation in FLOW draws its timing from here
/// so the whole product moves with one consistent personality.
abstract final class Motion {
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);
  static const counter = Duration(milliseconds: 1100);
  static const chart = Duration(milliseconds: 900);

  /// Default easing for UI state changes.
  static const ease = Curves.easeOutCubic;

  /// Emphasised easing for large surfaces and hero moments.
  static const emphasised = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Gentle spring for card expansion: settles with a small overshoot.
  static const spring = SpringCurve();

  /// Snappier spring for small controls.
  static const springSnappy = SpringCurve(stiffness: 420, damping: 26);
}

/// A [Curve] backed by a real spring simulation.
///
/// Useful wherever an [AnimationController] or implicit animation should feel
/// physical without hand-tuning cubic curves. The simulation runs from 0 to 1
/// and is normalised so that `transform(1.0) == 1.0`.
class SpringCurve extends Curve {
  const SpringCurve({this.stiffness = 220, this.damping = 22, this.mass = 1});

  final double stiffness;
  final double damping;
  final double mass;

  /// Seconds of simulated time mapped onto the curve's 0..1 range.
  static const double _span = 1.0;

  @override
  double transformInternal(double t) {
    final sim = SpringSimulation(
      SpringDescription(mass: mass, stiffness: stiffness, damping: damping),
      0,
      1,
      0,
    );
    return sim.x(t * _span);
  }

  @override
  double transform(double t) => t == 1.0 ? 1.0 : super.transform(t);
}
