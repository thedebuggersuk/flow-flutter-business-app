import 'package:flutter/material.dart';

import '../theme/flow_theme.dart';

/// Initials avatar. FLOW never uses photographs of people, so every avatar
/// is generated from a name and a tone from the palette.
///
/// Initials are wrapped in a [FittedBox] so the avatar scales cleanly while
/// flying between sizes in a Hero transition.
class FlowAvatar extends StatelessWidget {
  const FlowAvatar({
    super.key,
    required this.initials,
    required this.tone,
    this.size = 44,
    this.ring = false,
  });

  final String initials;
  final int tone;
  final double size;

  /// Draws a lime ring, used to highlight a customer with a reward waiting.
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final t = FlowColors.avatars[tone % FlowColors.avatars.length];
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: t.strong, shape: BoxShape.circle),
      padding: EdgeInsets.all(size * 0.26),
      child: FittedBox(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: FlowType.sans,
            fontWeight: FontWeight.w800,
            color: t.soft,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
    if (!ring) return avatar;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        color: FlowColors.lime,
        shape: BoxShape.circle,
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: FlowColors.cream,
          shape: BoxShape.circle,
        ),
        child: avatar,
      ),
    );
  }
}

/// A row of overlapping avatars, e.g. members of a tier.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.people,
    this.size = 28,
    this.border = FlowColors.white,
    this.extra = 0,
  });

  final List<(String initials, int tone)> people;
  final double size;
  final Color border;
  final int extra;

  @override
  Widget build(BuildContext context) {
    final step = size * 0.68;
    final count = people.length + (extra > 0 ? 1 : 0);
    return SizedBox(
      height: size,
      width: count == 0 ? 0 : step * (count - 1) + size,
      child: Stack(
        children: [
          for (var i = 0; i < people.length; i++)
            Positioned(
              left: i * step,
              child: _ring(
                FlowAvatar(
                  initials: people[i].$1,
                  tone: people[i].$2,
                  size: size - 3,
                ),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: people.length * step,
              child: _ring(
                Container(
                  width: size - 3,
                  height: size - 3,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: FlowColors.lime,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: FittedBox(
                      child: Text(
                        '+$extra',
                        style: const TextStyle(
                          fontFamily: FlowType.sans,
                          fontWeight: FontWeight.w800,
                          color: FlowColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ring(Widget child) => Container(
    padding: const EdgeInsets.all(1.5),
    decoration: BoxDecoration(color: border, shape: BoxShape.circle),
    child: child,
  );
}
