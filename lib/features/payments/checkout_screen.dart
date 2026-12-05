import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/flow_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/flow_avatar.dart';
import '../../core/widgets/flow_button.dart';
import '../../core/widgets/flow_toast.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/surfaces.dart';
import '../../data/models/payment.dart';
import '../../state/flow_controller.dart';
import 'widgets/receipt.dart';
import 'widgets/slide_to_confirm.dart';

enum _Stage { review, processing, success, receipt }

/// Simulated payment collection. No payment provider is contacted.
///
/// The confirmation is one continuous object: the processing ring fills
/// lime, a check draws itself, and the badge then travels up to become the
/// seal at the top of the receipt as the receipt slides in beneath it.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.paymentId});
  final String paymentId;

  static Future<void> open(BuildContext context, String paymentId) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Motion.slow,
        reverseTransitionDuration: Motion.medium,
        pageBuilder: (_, _, _) => CheckoutScreen(paymentId: paymentId),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Motion.emphasised,
          );
          return SlideTransition(
            position: Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  PaymentMethod _method = PaymentMethod.tapToPay;
  _Stage _stage = _Stage.review;
  PaymentOutcome? _outcome;

  Future<void> _collect() async {
    setState(() => _stage = _Stage.processing);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    final outcome = ref
        .read(flowProvider.notifier)
        .collectPayment(widget.paymentId, _method);
    Haptics.success();
    setState(() {
      _outcome = outcome;
      _stage = _Stage.success;
    });
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    setState(() => _stage = _Stage.receipt);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(flowProvider);
    final payment = _outcome?.payment ?? s.payment(widget.paymentId);
    final customer = payment.customerId == null
        ? null
        : s.customer(payment.customerId!);
    final media = MediaQuery.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _stage == _Stage.review
          ? FlowTheme.systemOverlay
          : FlowTheme.systemOverlayOnDark,
      child: PopScope(
        canPop: _stage == _Stage.review || _stage == _Stage.receipt,
        child: Scaffold(
          backgroundColor: _stage == _Stage.review
              ? FlowColors.cream
              : FlowColors.forest,
          body: AnimatedContainer(
            duration: Motion.slow,
            color: _stage == _Stage.review
                ? FlowColors.cream
                : FlowColors.forest,
            child: _stage == _Stage.review
                ? _Review(
                    method: _method,
                    onMethod: (m) => setState(() => _method = m),
                    onCollect: _collect,
                    paymentId: widget.paymentId,
                  )
                : LayoutBuilder(
                    builder: (context, box) => _Confirmation(
                      stage: _stage,
                      size: box.biggest,
                      padding: media.padding,
                      method: _method,
                      amount: payment.amountPence,
                      receipt: _outcome == null
                          ? const SizedBox.shrink()
                          : Receipt(
                              outcome: _outcome!,
                              profile: s.profile,
                              customer: customer,
                              appointment: s.appointment(
                                _outcome!.payment.appointmentId,
                              ),
                            ),
                      rewardUnlocked: _outcome?.rewardUnlocked ?? false,
                      customerEmail: customer?.email,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ review

class _Review extends ConsumerWidget {
  const _Review({
    required this.method,
    required this.onMethod,
    required this.onCollect,
    required this.paymentId,
  });

  final PaymentMethod method;
  final ValueChanged<PaymentMethod> onMethod;
  final VoidCallback onCollect;
  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(flowProvider);
    final p = s.payment(paymentId);
    final customer = p.customerId == null ? null : s.customer(p.customerId!);
    final points = customer == null
        ? 0
        : s.profile.rewards.pointsFor(p.amountPence);
    final media = MediaQuery.of(context);

    return Column(
      children: [
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              Space.gutter,
              media.padding.top + Space.sm,
              Space.gutter,
              Space.lg,
            ),
            children: [
              ContentWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        RoundIconButton(
                          icon: Icons.close_rounded,
                          semanticLabel: 'Close',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: Space.md),
                        const Text('Collect payment', style: FlowType.heading),
                        const Spacer(),
                        const Pill(
                          label: 'Demo',
                          icon: Icons.science_outlined,
                          dense: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.xxl),
                    Entrance(
                      child: Column(
                        children: [
                          Text(
                            p.description.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: FlowType.overline,
                          ),
                          const SizedBox(height: Space.sm),
                          FittedBox(
                            child: Text(
                              Money.format(p.amountPence),
                              style: FlowType.figureXL.copyWith(fontSize: 56),
                            ),
                          ),
                          const SizedBox(height: Space.md),
                          if (customer != null)
                            Container(
                              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                              decoration: BoxDecoration(
                                color: FlowColors.white,
                                borderRadius: Radii.chip,
                                border: Border.all(color: FlowColors.hairline),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FlowAvatar(
                                    initials: customer.initials,
                                    tone: customer.avatarTone,
                                    size: 28,
                                  ),
                                  const SizedBox(width: Space.xs),
                                  Text(
                                    customer.fullName,
                                    style: FlowType.bodyStrong,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.xxl),
                    const Entrance(
                      index: 1,
                      child: Text('PAYMENT METHOD', style: FlowType.overline),
                    ),
                    const SizedBox(height: Space.sm),
                    Entrance(
                      index: 2,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final w = (box.maxWidth - Space.sm) / 2;
                          return Wrap(
                            spacing: Space.sm,
                            runSpacing: Space.sm,
                            children: [
                              for (final m in PaymentMethod.values)
                                SizedBox(
                                  width: w,
                                  child: _MethodCard(
                                    method: m,
                                    selected: m == method,
                                    onTap: () {
                                      Haptics.selection();
                                      onMethod(m);
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    if (points > 0) ...[
                      const SizedBox(height: Space.md),
                      Entrance(
                        index: 3,
                        child: FlowCard(
                          color: FlowColors.limeSoft,
                          border: false,
                          padding: const EdgeInsets.all(Space.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                color: FlowColors.forest,
                                size: 20,
                              ),
                              const SizedBox(width: Space.sm),
                              Expanded(
                                child: Text(
                                  '${customer!.firstName} earns +${Numbers.grouped(points)} ${s.profile.rewards.name}',
                                  style: FlowType.bodyStrong.copyWith(
                                    color: FlowColors.forest,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            media.padding.bottom + Space.md,
          ),
          child: ContentWidth(
            child: Entrance(
              index: 4,
              child: SlideToConfirm(
                label: 'Slide to collect ${Money.format(p.amountPence)}',
                onConfirmed: onCollect,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      haptic: false,
      child: AnimatedContainer(
        duration: Motion.medium,
        curve: Motion.ease,
        height: 108,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? FlowColors.forest : FlowColors.white,
          borderRadius: Radii.card,
          border: Border.all(
            color: selected ? FlowColors.forest : FlowColors.hairline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  method.icon,
                  color: selected ? FlowColors.lime : FlowColors.forest,
                ),
                const Spacer(),
                AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: Motion.medium,
                  curve: Motion.springSnappy,
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: FlowColors.lime,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              method.label,
              style: FlowType.bodyStrong.copyWith(
                color: selected ? FlowColors.white : FlowColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              method.detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FlowType.caption.copyWith(
                fontSize: 11,
                color: selected
                    ? FlowColors.textOnForestMuted
                    : FlowColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ confirmation

class _Confirmation extends StatelessWidget {
  const _Confirmation({
    required this.stage,
    required this.size,
    required this.padding,
    required this.method,
    required this.amount,
    required this.receipt,
    required this.rewardUnlocked,
    required this.customerEmail,
  });

  final _Stage stage;
  final Size size;
  final EdgeInsets padding;
  final PaymentMethod method;
  final int amount;
  final Widget receipt;
  final bool rewardUnlocked;
  final String? customerEmail;

  @override
  Widget build(BuildContext context) {
    final asReceipt = stage == _Stage.receipt;
    final badge = asReceipt ? 72.0 : 148.0;
    final badgeTop = asReceipt
        ? padding.top + 28
        : size.height * 0.36 - badge / 2;
    final receiptTop = padding.top + 28 + badge / 2;
    const dur = Duration(milliseconds: 700);

    return Stack(
      children: [
        // Receipt sheet slides up under the badge.
        AnimatedPositioned(
          duration: dur,
          curve: Motion.emphasised,
          top: asReceipt ? receiptTop : size.height,
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedOpacity(
            duration: Motion.medium,
            opacity: asReceipt ? 1 : 0,
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                Space.gutter,
                0,
                Space.gutter,
                padding.bottom + Space.lg,
              ),
              children: [
                ContentWidth(child: receipt),
                const SizedBox(height: Space.lg),
                ContentWidth(
                  child: Column(
                    children: [
                      if (rewardUnlocked) ...[
                        FlowButton(
                          label: 'View unlocked reward',
                          icon: Icons.redeem_rounded,
                          style: FlowButtonStyle.lime,
                          onPressed: () {
                            final container = ProviderScope.containerOf(
                              context,
                            );
                            container
                                .read(walletSegmentProvider.notifier)
                                .set(1);
                            container
                                .read(tabProvider.notifier)
                                .set(AppTab.wallet);
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(height: Space.sm),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: _GhostOnForest(
                              label: 'Email receipt',
                              icon: Icons.mail_outline_rounded,
                              onTap: () => showFlowToast(
                                context,
                                customerEmail == null
                                    ? 'Receipt saved'
                                    : 'Receipt sent to $customerEmail',
                                icon: Icons.mail_outline_rounded,
                              ),
                            ),
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: _GhostOnForest(
                              label: 'Done',
                              icon: Icons.check_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // The badge: processing → success → receipt seal.
        AnimatedPositioned(
          duration: dur,
          curve: Motion.spring,
          top: badgeTop,
          left: (size.width - badge) / 2,
          width: badge,
          height: badge,
          child: _Badge(stage: stage),
        ),
        // Status text under the badge before the receipt arrives.
        Positioned(
          left: Space.gutter,
          right: Space.gutter,
          top: size.height * 0.36 + 148 / 2 + Space.xl,
          child: AnimatedOpacity(
            duration: Motion.medium,
            opacity: asReceipt ? 0 : 1,
            child: AnimatedSwitcher(
              duration: Motion.medium,
              child: Column(
                key: ValueKey(stage),
                children: [
                  Text(
                    stage == _Stage.processing
                        ? 'Processing'
                        : 'Payment received',
                    style: FlowType.title.copyWith(color: FlowColors.white),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    stage == _Stage.processing
                        ? '${method.label} · simulated, no card is charged'
                        : '${Money.format(amount)} · ${method.label}',
                    textAlign: TextAlign.center,
                    style: FlowType.body.copyWith(
                      color: FlowColors.textOnForestMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GhostOnForest extends StatelessWidget {
  const _GhostOnForest({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: Radii.chip,
          border: Border.all(color: const Color(0x40FFFFFF)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: FlowColors.white),
            const SizedBox(width: Space.xs),
            Text(
              label,
              style: FlowType.bodyStrong.copyWith(color: FlowColors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatefulWidget {
  const _Badge({required this.stage});
  final _Stage stage;

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();
  late final AnimationController _check = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didUpdateWidget(_Badge old) {
    super.didUpdateWidget(old);
    if (old.stage == _Stage.processing && widget.stage != _Stage.processing) {
      _spin.stop();
      _check.forward();
      _wave.forward();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _check.dispose();
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.stage != _Stage.processing;
    return AnimatedBuilder(
      animation: Listenable.merge([_spin, _check, _wave]),
      builder: (context, _) => CustomPaint(
        painter: _BadgePainter(
          spin: _spin.value,
          check: Curves.easeOutCubic.transform(_check.value),
          wave: _wave.value,
          done: done,
        ),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  _BadgePainter({
    required this.spin,
    required this.check,
    required this.wave,
    required this.done,
  });
  final double spin;
  final double check;
  final double wave;
  final bool done;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    // One confirming shockwave as the check lands.
    if (wave > 0 && wave < 1) {
      final t = Curves.easeOut.transform(wave);
      canvas.drawCircle(
        c,
        r * (1 + 0.6 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06 * (1 - t)
          ..color = FlowColors.lime.withValues(alpha: 0.8 * (1 - t)),
      );
    }

    // Disc fills lime as the check begins to draw.
    final fill = done ? check.clamp(0.0, 1.0) : 0.0;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Color.lerp(FlowColors.forestLight, FlowColors.lime, fill)!,
    );

    if (!done) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..strokeCap = StrokeCap.round
        ..color = FlowColors.lime;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.86),
        spin * math.pi * 2,
        math.pi * 0.6,
        false,
        arc,
      );
      return;
    }

    // Check mark drawn along its own path.
    final path = Path()
      ..moveTo(c.dx - r * 0.34, c.dy + r * 0.02)
      ..lineTo(c.dx - r * 0.09, c.dy + r * 0.26)
      ..lineTo(c.dx + r * 0.36, c.dy - r * 0.24);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * check),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = FlowColors.forest,
    );
  }

  @override
  bool shouldRepaint(_BadgePainter old) => true;
}
