import 'package:flutter/foundation.dart';

@immutable
class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.name,
    required this.pricePence,
    required this.minutes,
    required this.tone,
    this.staff = const [0, 1, 2],
  });

  final String id;
  final String name;
  final int pricePence;
  final int minutes;

  /// Index into `FlowColors.services`.
  final int tone;

  /// Who is qualified to deliver this service, as indexes into the
  /// business's staff list (a hygienist doesn't do fillings).
  final List<int> staff;

  /// Deposit taken to secure a booking: a quarter of the price, min £20.
  int get depositPence {
    final quarter = (pricePence * 0.25 / 500).round() * 500;
    final deposit = quarter < 2000 ? 2000 : quarter;
    return deposit > pricePence ? pricePence : deposit;
  }
}
