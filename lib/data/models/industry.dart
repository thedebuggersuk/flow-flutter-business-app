import 'package:flutter/widgets.dart';

import 'membership.dart';
import 'service_item.dart';

enum IndustryType { dental, fitness, beauty, wellness, professional }

/// The words a business uses for its own domain. FLOW never hard-codes
/// "patient" or "client": every screen reads from here.
@immutable
class Terminology {
  const Terminology({
    required this.customer,
    required this.customers,
    required this.appointment,
    required this.appointments,
    required this.staff,
  });

  final String customer;
  final String customers;
  final String appointment;
  final String appointments;
  final String staff;
}

@immutable
class RewardProgramme {
  const RewardProgramme({
    required this.name,
    required this.rewardName,
    required this.threshold,
    required this.pointsPerPound,
  });

  /// e.g. "Smile Points".
  final String name;

  /// What a customer receives when they reach [threshold].
  final String rewardName;
  final int threshold;
  final int pointsPerPound;

  int pointsFor(int pence) => (pence / 100 * pointsPerPound).round();
}

/// Everything that makes one demo business distinct from another.
@immutable
class IndustryProfile {
  const IndustryProfile({
    required this.type,
    required this.label,
    required this.businessName,
    required this.location,
    required this.ownerName,
    required this.icon,
    required this.terms,
    required this.services,
    required this.staff,
    required this.tiers,
    required this.rewards,
    required this.dailyRevenueTarget,
    required this.tagline,
    required this.seed,
  });

  final IndustryType type;
  final String label;
  final String businessName;
  final String location;
  final String ownerName;
  final IconData icon;
  final Terminology terms;
  final List<ServiceItem> services;
  final List<String> staff;
  final List<MembershipTier> tiers;
  final RewardProgramme rewards;

  /// Approximate takings for a typical day, in pence.
  final int dailyRevenueTarget;
  final String tagline;
  final int seed;

  String get initials => businessName
      .split(' ')
      .where((w) => w.isNotEmpty && w[0].toUpperCase() == w[0] && w != '&')
      .take(2)
      .map((w) => w[0])
      .join();

  ServiceItem service(String id) => services.firstWhere((s) => s.id == id);

  /// The team members qualified to deliver [service].
  List<String> staffFor(ServiceItem service) => [
    for (final i in service.staff) staff[i],
  ];

  MembershipTier? tier(String? id) {
    if (id == null) return null;
    for (final t in tiers) {
      if (t.id == id) return t;
    }
    return null;
  }
}
