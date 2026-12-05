import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../theme/flow_theme.dart';

/// A compact confirmation that drops in below the status bar.
void showFlowToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_rounded,
}) {
  // Resolving through the root navigator works both from widgets inside the
  // app and from the navigator's own context (used after a sheet closes).
  final overlay = Navigator.of(context, rootNavigator: true).overlay!;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) =>
        _Toast(message: message, icon: icon, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.icon,
    required this.onDone,
  });

  final String message;
  final IconData icon;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.slow,
    reverseDuration: Motion.medium,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Motion.springSnappy,
    reverseCurve: Curves.easeIn,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _timer = Timer(const Duration(milliseconds: 2200), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top + Space.xs;
    return Positioned(
      top: top,
      left: Space.gutter,
      right: Space.gutter,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, child) => Opacity(
            opacity: _c.value,
            child: Transform.translate(
              offset: Offset(0, -24 * (1 - _t.value)),
              child: child,
            ),
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
              decoration: const BoxDecoration(
                color: FlowColors.ink,
                borderRadius: Radii.chip,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x33171917),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: FlowColors.lime,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(widget.icon, size: 16, color: FlowColors.ink),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: FlowType.bodyStrong.copyWith(
                        color: FlowColors.white,
                        fontSize: 13,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
