import 'package:flutter/foundation.dart';

@immutable
class MembershipTier {
  const MembershipTier({
    required this.id,
    required this.name,
    required this.monthlyPence,
    required this.benefits,
    required this.style,
  });

  final String id;
  final String name;
  final int monthlyPence;
  final List<String> benefits;

  /// Visual treatment of the wallet card.
  final TierStyle style;
}

enum TierStyle { cream, forest, ink }
