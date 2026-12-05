import 'package:flutter/services.dart';

/// Thin wrapper over platform haptics so intent is explicit at call sites.
/// Platforms without haptic hardware simply ignore these calls.
abstract final class Haptics {
  static void selection() => HapticFeedback.selectionClick();
  static void tap() => HapticFeedback.lightImpact();
  static void confirm() => HapticFeedback.mediumImpact();
  static void success() => HapticFeedback.heavyImpact();
}
