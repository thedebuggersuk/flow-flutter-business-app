import 'package:flutter/material.dart';

import '../../../core/theme/flow_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/flow_avatar.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../data/models/payment.dart';
import '../../../state/flow_state.dart';

/// A single payment in the outstanding or collected list.
class PaymentTile extends StatelessWidget {
  const PaymentTile({
    super.key,
    required this.payment,
    required this.state,
    this.onTap,
  });
  final Payment payment;
  final FlowState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = payment;
    final customer = p.customerId == null
        ? null
        : state.customer(p.customerId!);
    final daysOld = state.today.difference(Dates.dateOnly(p.createdAt)).inDays;
    final overdue = !p.isPaid && daysOld > 2;
    final status = p.isPaid
        ? '${p.method!.label} · ${Dates.time(p.paidAt!)}'
        : (overdue
              ? '$daysOld days overdue'
              : (p.kind == PaymentKind.deposit
                    ? 'Deposit requested'
                    : 'Due today'));

    return Pressable(
      onTap: onTap,
      child: FlowCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            if (customer != null)
              FlowAvatar(
                initials: customer.initials,
                tone: customer.avatarTone,
                size: 42,
              )
            else
              IconTile(
                icon: p.kind == PaymentKind.membership
                    ? Icons.workspace_premium_outlined
                    : Icons.storefront_outlined,
                size: 42,
                circle: true,
                foreground: FlowColors.forest,
              ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer?.fullName ?? p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.bodyStrong,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    customer == null ? p.reference : p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.caption,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (!p.isPaid)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: overdue
                                ? FlowColors.danger
                                : FlowColors.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FlowType.caption.copyWith(
                            fontSize: 11,
                            color: overdue
                                ? FlowColors.danger
                                : FlowColors.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.format(p.amountPence),
                  style: FlowType.figureS.copyWith(
                    fontSize: 15,
                    color: p.isPaid ? FlowColors.forest : FlowColors.ink,
                  ),
                ),
                if (!p.isPaid) ...[
                  const SizedBox(height: 6),
                  const Pill(
                    label: 'Collect',
                    dense: true,
                    background: FlowColors.lime,
                    foreground: FlowColors.forest,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
