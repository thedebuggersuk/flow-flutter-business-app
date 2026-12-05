import 'package:flutter/painting.dart';

/// FLOW colour tokens.
///
/// The palette is intentionally small: five brand colours plus a set of
/// derived tones used for surfaces, hairlines and service colour coding.
abstract final class FlowColors {
  // Brand
  static const cream = Color(0xFFF5F3E8);
  static const forest = Color(0xFF183D32);
  static const lime = Color(0xFFD4F45B);
  static const ink = Color(0xFF171917);
  static const white = Color(0xFFFFFFFF);

  // Derived surfaces
  static const creamDeep = Color(0xFFECE9DA);
  static const creamShade = Color(0xFFE3DFCC);
  static const forestLight = Color(0xFF24503F);
  static const forestMuted = Color(0xFF3D6356);
  static const limeSoft = Color(0xFFEDF9C4);
  static const inkSoft = Color(0xFF2A2D2A);

  // Text
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF5E625C);
  // At least 4.5:1 on cream, white and cream-deep (WCAG AA body text).
  static const textTertiary = Color(0xFF656962);
  static const textOnForest = Color(0xFFE9EFEA);
  static const textOnForestMuted = Color(0xFF9DB3AA);

  // Lines
  static const hairline = Color(0x14171917);
  static const hairlineStrong = Color(0x24171917);
  static const hairlineOnForest = Color(0x1FFFFFFF);

  // Semantic
  // At least 4.5:1 on white, cream and danger-soft.
  static const danger = Color(0xFFAD452E);
  static const dangerSoft = Color(0xFFF6E1D9);
  static const warning = Color(0xFFD9A441);
  static const warningSoft = Color(0xFFF6EBCF);

  /// Service colour coding. Muted, editorial tones that sit
  /// comfortably next to the brand palette.
  static const services = <ServiceTone>[
    ServiceTone(Color(0xFF183D32), Color(0xFFDCE6DF)), // forest
    ServiceTone(Color(0xFF8BA83A), Color(0xFFEDF9C4)), // lime
    ServiceTone(Color(0xFFB9744F), Color(0xFFF4E2D6)), // clay
    ServiceTone(Color(0xFF6F6A9E), Color(0xFFE6E3F3)), // iris
    ServiceTone(Color(0xFFB8913A), Color(0xFFF5EBCF)), // ochre
    ServiceTone(Color(0xFF4F7F8C), Color(0xFFDDEBEE)), // slate teal
  ];

  /// Avatar tones for customer initials.
  static const avatars = <ServiceTone>[
    ServiceTone(Color(0xFF183D32), Color(0xFFD4F45B)),
    ServiceTone(Color(0xFFF4E2D6), Color(0xFF8A4E2E)),
    ServiceTone(Color(0xFFE6E3F3), Color(0xFF4B4680)),
    ServiceTone(Color(0xFFDDEBEE), Color(0xFF2F5D69)),
    ServiceTone(Color(0xFFF5EBCF), Color(0xFF7D5E17)),
    ServiceTone(Color(0xFF171917), Color(0xFFF5F3E8)),
    ServiceTone(Color(0xFFDCE6DF), Color(0xFF183D32)),
  ];
}

/// A strong/soft colour pair used for coding services and avatars.
class ServiceTone {
  const ServiceTone(this.strong, this.soft);
  final Color strong;
  final Color soft;
}
