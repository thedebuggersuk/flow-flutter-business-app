import 'package:flutter/painting.dart';

import 'flow_colors.dart';

/// FLOW type scale.
///
/// Manrope carries the interface. Instrument Serif is reserved for
/// editorial moments: greetings, screen titles and hero figures.
abstract final class FlowType {
  static const sans = 'Manrope';
  static const serif = 'InstrumentSerif';

  static const _tabular = [FontFeature.tabularFigures()];

  // Editorial (serif)
  static const display = TextStyle(
    fontFamily: serif,
    fontSize: 44,
    height: 1.0,
    letterSpacing: -0.8,
    color: FlowColors.ink,
  );
  static const title = TextStyle(
    fontFamily: serif,
    fontSize: 34,
    height: 1.05,
    letterSpacing: -0.5,
    color: FlowColors.ink,
  );
  static const titleSmall = TextStyle(
    fontFamily: serif,
    fontSize: 26,
    height: 1.1,
    letterSpacing: -0.3,
    color: FlowColors.ink,
  );

  // Interface (sans)
  static const headline = TextStyle(
    fontFamily: sans,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    color: FlowColors.ink,
  );
  static const heading = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.2,
    color: FlowColors.ink,
  );
  static const body = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: -0.1,
    color: FlowColors.ink,
  );
  static const bodyStrong = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.35,
    letterSpacing: -0.15,
    color: FlowColors.ink,
  );
  static const caption = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: FlowColors.textSecondary,
  );
  static const overline = TextStyle(
    fontFamily: sans,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 1.1,
    color: FlowColors.textTertiary,
  );

  // Figures (tabular)
  static const figureXL = TextStyle(
    fontFamily: sans,
    fontSize: 42,
    fontWeight: FontWeight.w700,
    height: 1.0,
    letterSpacing: -1.6,
    fontFeatures: _tabular,
    color: FlowColors.ink,
  );
  static const figureL = TextStyle(
    fontFamily: sans,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -1.0,
    fontFeatures: _tabular,
    color: FlowColors.ink,
  );
  static const figureM = TextStyle(
    fontFamily: sans,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.5,
    fontFeatures: _tabular,
    color: FlowColors.ink,
  );
  static const figureS = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.2,
    fontFeatures: _tabular,
    color: FlowColors.ink,
  );
}
