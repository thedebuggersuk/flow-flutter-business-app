import 'package:flutter/foundation.dart';

@immutable
class Customer {
  const Customer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.memberSince,
    required this.lastVisit,
    required this.tierId,
    required this.points,
    required this.lifetimeSpendPence,
    required this.visits,
    required this.notes,
    required this.monthlySpendPence,
    required this.avatarTone,
    this.rewardsRedeemed = 0,
    this.vip = false,
    this.atRisk = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final String email;
  final DateTime memberSince;
  final DateTime lastVisit;

  /// Membership tier id, or null for pay-as-you-go customers.
  final String? tierId;
  final int points;
  final int lifetimeSpendPence;
  final int visits;
  final List<String> notes;

  /// Spend for each of the last six months, oldest first.
  final List<int> monthlySpendPence;
  final int avatarTone;
  final int rewardsRedeemed;
  final bool vip;
  final bool atRisk;

  String get fullName => '$firstName $lastName';
  String get shortName => '$firstName ${lastName[0]}.';
  String get initials => '${firstName[0]}${lastName[0]}';

  Customer copyWith({
    DateTime? lastVisit,
    int? points,
    int? lifetimeSpendPence,
    int? visits,
    List<String>? notes,
    List<int>? monthlySpendPence,
    int? rewardsRedeemed,
  }) {
    return Customer(
      id: id,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      email: email,
      memberSince: memberSince,
      lastVisit: lastVisit ?? this.lastVisit,
      tierId: tierId,
      points: points ?? this.points,
      lifetimeSpendPence: lifetimeSpendPence ?? this.lifetimeSpendPence,
      visits: visits ?? this.visits,
      notes: notes ?? this.notes,
      monthlySpendPence: monthlySpendPence ?? this.monthlySpendPence,
      avatarTone: avatarTone,
      rewardsRedeemed: rewardsRedeemed ?? this.rewardsRedeemed,
      vip: vip,
      atRisk: atRisk,
    );
  }
}
