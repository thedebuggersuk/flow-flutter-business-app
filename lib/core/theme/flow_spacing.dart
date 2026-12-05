import 'package:flutter/widgets.dart';

/// 4pt spacing scale and shared radii.
abstract final class Space {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;

  /// Horizontal page gutter.
  static const double gutter = 20;

  /// Height of the floating navigation bar.
  static const double navBarHeight = 68;

  /// Space the floating nav bar keeps below itself: the device's bottom
  /// safe area (home indicator or gesture bar), or a margin if there's none.
  static double navBottomGap(double bottomInset) =>
      bottomInset > 0 ? bottomInset : md;

  /// Bottom padding for scrolling pages, so the last item always scrolls
  /// clear of the floating nav bar whatever the device's safe area.
  static double navClearance(BuildContext context) =>
      navBarHeight + navBottomGap(MediaQuery.paddingOf(context).bottom) + xl;

  /// Widest content column on tablets and large phones.
  static const double maxContentWidth = 560;
}

abstract final class Radii {
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double xl = 32;
  static const double pill = 999;

  static const card = BorderRadius.all(Radius.circular(lg));
  static const cardLarge = BorderRadius.all(Radius.circular(xl));
  static const chip = BorderRadius.all(Radius.circular(pill));
  static const tile = BorderRadius.all(Radius.circular(md));
}
