import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show IconData, Icons;

enum PaymentStatus { outstanding, paid }

enum PaymentKind { deposit, balance, membership, retail }

enum PaymentMethod {
  tapToPay(
    'Tap to Pay',
    'Contactless on this phone',
    Icons.contactless_rounded,
  ),
  cardReader(
    'Card reader',
    'Paired reader · FL-204',
    Icons.point_of_sale_rounded,
  ),
  payByLink('Pay by link', 'Secure link by SMS', Icons.link_rounded),
  cash('Cash', 'Record a cash payment', Icons.payments_rounded);

  const PaymentMethod(this.label, this.detail, this.icon);
  final String label;
  final String detail;
  final IconData icon;
}

@immutable
class Payment {
  const Payment({
    required this.id,
    required this.customerId,
    required this.description,
    required this.amountPence,
    required this.status,
    required this.kind,
    required this.createdAt,
    required this.reference,
    this.appointmentId,
    this.method,
    this.paidAt,
  });

  final String id;
  final String? customerId;
  final String? appointmentId;
  final String description;
  final int amountPence;
  final PaymentStatus status;
  final PaymentKind kind;
  final DateTime createdAt;
  final String reference;
  final PaymentMethod? method;
  final DateTime? paidAt;

  bool get isPaid => status == PaymentStatus.paid;

  Payment markPaid(PaymentMethod method, DateTime at) {
    return Payment(
      id: id,
      customerId: customerId,
      appointmentId: appointmentId,
      description: description,
      amountPence: amountPence,
      status: PaymentStatus.paid,
      kind: kind,
      createdAt: createdAt,
      reference: reference,
      method: method,
      paidAt: at,
    );
  }
}
