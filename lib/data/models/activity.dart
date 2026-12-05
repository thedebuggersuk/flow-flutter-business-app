import 'package:flutter/foundation.dart';

enum ActivityKind {
  payment,
  booking,
  cancellation,
  waitlist,
  checkIn,
  membership,
  reward,
  redemption,
}

@immutable
class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.at,
    this.amountPence,
  });

  final String id;
  final ActivityKind kind;
  final String title;
  final String detail;
  final DateTime at;
  final int? amountPence;
}
