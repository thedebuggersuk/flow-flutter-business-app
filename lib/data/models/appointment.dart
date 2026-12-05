import 'package:flutter/foundation.dart';

enum AppointmentStatus { completed, inProgress, confirmed, cancelled }

enum BookingSource { direct, online, waitlist }

@immutable
class Appointment {
  const Appointment({
    required this.id,
    required this.customerId,
    required this.serviceId,
    required this.staff,
    required this.start,
    required this.minutes,
    required this.status,
    required this.depositPence,
    required this.depositPaid,
    this.source = BookingSource.direct,
  });

  final String id;
  final String customerId;
  final String serviceId;
  final String staff;
  final DateTime start;
  final int minutes;
  final AppointmentStatus status;
  final int depositPence;
  final bool depositPaid;
  final BookingSource source;

  DateTime get end => start.add(Duration(minutes: minutes));
  bool get isActive => status != AppointmentStatus.cancelled;

  Appointment copyWith({AppointmentStatus? status, bool? depositPaid}) {
    return Appointment(
      id: id,
      customerId: customerId,
      serviceId: serviceId,
      staff: staff,
      start: start,
      minutes: minutes,
      status: status ?? this.status,
      depositPence: depositPence,
      depositPaid: depositPaid ?? this.depositPaid,
      source: source,
    );
  }
}

/// A free period in the schedule, derived from the gaps between bookings.
@immutable
class OpenSlot {
  const OpenSlot({required this.start, required this.minutes});

  final DateTime start;
  final int minutes;

  DateTime get end => start.add(Duration(minutes: minutes));
  String get id => 'slot-${start.toIso8601String()}';

  @override
  bool operator ==(Object other) =>
      other is OpenSlot && other.start == start && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(start, minutes);
}

/// When a waitlisted customer can come in.
enum WaitlistWindow {
  anyTime('Any time'),
  mornings('Mornings only'),
  afternoons('After 2pm');

  const WaitlistWindow(this.label);
  final String label;
}

@immutable
class WaitlistEntry {
  const WaitlistEntry({
    required this.id,
    required this.customerId,
    required this.serviceId,
    required this.since,
    this.window = WaitlistWindow.anyTime,
    this.weekdaysOnly = false,
  });

  final String id;
  final String customerId;
  final String serviceId;
  final DateTime since;
  final WaitlistWindow window;
  final bool weekdaysOnly;

  /// Human-readable availability, e.g. "Weekdays, after 2pm".
  String get availability =>
      weekdaysOnly ? 'Weekdays, ${window.label.toLowerCase()}' : window.label;

  /// Whether a booking starting at [start] falls inside their availability.
  bool isAvailableAt(DateTime start) {
    if (weekdaysOnly && start.weekday >= DateTime.saturday) return false;
    return switch (window) {
      WaitlistWindow.anyTime => true,
      WaitlistWindow.mornings => start.hour < 12,
      WaitlistWindow.afternoons => start.hour >= 14,
    };
  }
}
