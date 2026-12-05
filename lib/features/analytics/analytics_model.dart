import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/appointment.dart';
import '../../data/models/service_item.dart';
import '../../state/flow_controller.dart';
import '../../state/flow_state.dart';

enum AnalyticsPeriod {
  week('7D', 'Last 7 days'),
  month('30D', 'Last 30 days'),
  quarter('90D', 'Last 90 days'),
  year('12M', 'Last 12 months');

  const AnalyticsPeriod(this.short, this.long);
  final String short;
  final String long;
}

class ServicePerformance {
  const ServicePerformance(
    this.service,
    this.revenuePence,
    this.share,
    this.bookings,
  );
  final ServiceItem service;
  final int revenuePence;
  final double share;
  final int bookings;
}

/// Everything the analytics screen shows for one period.
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.period,
    required this.revenue,
    required this.labels,
    required this.totalPence,
    required this.previousTotalPence,
    required this.occupancy,
    required this.retention,
    required this.returningCustomers,
    required this.newCustomers,
    required this.returningTrend,
    required this.services,
    required this.bookings,
  });

  final AnalyticsPeriod period;

  /// Revenue series in pence, oldest first; the last point is live.
  final List<double> revenue;
  final List<String> labels;
  final int totalPence;
  final int previousTotalPence;

  /// Average occupancy by weekday, Monday first.
  final List<double> occupancy;
  final double retention;
  final int returningCustomers;
  final int newCustomers;
  final List<double> returningTrend;
  final List<ServicePerformance> services;
  final int bookings;

  double get change => previousTotalPence == 0
      ? 0
      : (totalPence - previousTotalPence) / previousTotalPence;

  int get averageTicketPence => bookings == 0 ? 0 : totalPence ~/ bookings;
}

final analyticsProvider = Provider.family<AnalyticsSnapshot, AnalyticsPeriod>(
  (ref, period) => buildAnalytics(ref.watch(flowProvider), period),
);

/// Pure function so analytics can be unit tested without widgets.
AnalyticsSnapshot buildAnalytics(FlowState s, AnalyticsPeriod period) {
  final daily = [...s.revenueHistory, s.revenueToday];
  final today = s.today;
  final rng = math.Random(s.profile.seed + period.index * 97);

  late List<int> series;
  late List<String> labels;
  late int previous;

  switch (period) {
    case AnalyticsPeriod.week:
      series = daily.sublist(daily.length - 7);
      labels = [
        for (var i = 6; i >= 0; i--)
          Dates.weekday(today.subtract(Duration(days: i))),
      ];
      previous = _sum(daily.sublist(daily.length - 14, daily.length - 7));
    case AnalyticsPeriod.month:
      series = daily.sublist(daily.length - 30);
      labels = [
        for (var i = 29; i >= 0; i--)
          Dates.dayMonth(today.subtract(Duration(days: i))),
      ];
      previous = _sum(daily.sublist(daily.length - 60, daily.length - 30));
    case AnalyticsPeriod.quarter:
      series = _chunks(daily.sublist(daily.length - 91), 7);
      labels = [
        for (var i = 12; i >= 0; i--)
          Dates.dayMonth(today.subtract(Duration(days: i * 7 + 6))),
      ];
      previous = _sum(daily.sublist(daily.length - 182, daily.length - 91));
    case AnalyticsPeriod.year:
      series = _chunks(daily.sublist(daily.length - 360), 30);
      labels = [
        for (var i = 11; i >= 0; i--)
          Dates.monthShort(today.subtract(Duration(days: i * 30))),
      ];
      // History covers one year; the prior year follows the same growth curve.
      previous = (_sum(series) / 1.21).round();
  }

  final total = _sum(series);

  // Occupancy: real schedule data for the last week, modelled beyond that.
  final occupancy = List<double>.filled(7, 0);
  if (period == AnalyticsPeriod.week) {
    for (var i = 0; i < 7; i++) {
      final day = today.subtract(Duration(days: i));
      occupancy[day.weekday - 1] = s.occupancyOn(day);
    }
  } else {
    const base = [0.74, 0.79, 0.83, 0.86, 0.91, 0.84, 0.48];
    for (var i = 0; i < 7; i++) {
      occupancy[i] = (base[i] - period.index * 0.02 + rng.nextDouble() * 0.06)
          .clamp(0.0, 1.0);
    }
  }

  // Service mix from the appointments on the books, priced per service.
  final counts = <String, int>{};
  for (final a in s.appointments.where(
    (a) => a.status != AppointmentStatus.cancelled,
  )) {
    counts[a.serviceId] = (counts[a.serviceId] ?? 0) + 1;
  }
  final weights = {
    for (final svc in s.profile.services)
      svc.id:
          (counts[svc.id] ?? 1) *
          svc.pricePence *
          (0.85 + rng.nextDouble() * 0.3),
  };
  final weightTotal = weights.values.fold<double>(0, (a, b) => a + b);
  final services = [
    for (final svc in s.profile.services)
      ServicePerformance(
        svc,
        (total * weights[svc.id]! / weightTotal).round(),
        weights[svc.id]! / weightTotal,
        (total * weights[svc.id]! / weightTotal / svc.pricePence).round(),
      ),
  ]..sort((a, b) => b.revenuePence.compareTo(a.revenuePence));
  final bookings = services.fold<int>(0, (n, x) => n + x.bookings);

  final retention =
      (s.retentionRate - period.index * 0.025 + rng.nextDouble() * 0.02)
          .clamp(0.0, 1.0)
          .toDouble();
  final returning = (bookings * retention * 0.82).round();

  return AnalyticsSnapshot(
    period: period,
    revenue: [for (final v in series) v.toDouble()],
    labels: labels,
    totalPence: total,
    previousTotalPence: previous,
    occupancy: occupancy,
    retention: retention,
    returningCustomers: returning,
    newCustomers: math.max(
      1,
      (returning * (1 - retention) / retention).round(),
    ),
    returningTrend: [
      for (var i = 0; i < 10; i++)
        retention * (0.9 + 0.1 * math.sin(i / 1.7 + period.index) + i * 0.006),
    ],
    services: services,
    bookings: bookings,
  );
}

int _sum(List<int> v) => v.fold(0, (a, b) => a + b);

List<int> _chunks(List<int> v, int size) => [
  for (var i = 0; i + size <= v.length; i += size) _sum(v.sublist(i, i + size)),
];
