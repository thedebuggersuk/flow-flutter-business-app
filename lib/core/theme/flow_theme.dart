import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'flow_colors.dart';
import 'flow_typography.dart';

export 'flow_colors.dart';
export 'flow_spacing.dart';
export 'flow_typography.dart';

abstract final class FlowTheme {
  /// Dark status bar icons on the cream canvas, edge-to-edge.
  static const systemOverlay = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: FlowColors.cream,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Color(0x00000000),
  );

  /// Light status bar icons for full-bleed forest screens.
  static final systemOverlayOnDark = systemOverlay.copyWith(
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: FlowColors.forest,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: FlowColors.forest,
      onPrimary: FlowColors.white,
      secondary: FlowColors.lime,
      onSecondary: FlowColors.ink,
      error: FlowColors.danger,
      onError: FlowColors.white,
      surface: FlowColors.cream,
      onSurface: FlowColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: FlowColors.cream,
      fontFamily: FlowType.sans,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: FlowColors.forest,
        selectionColor: Color(0x55D4F45B),
        selectionHandleColor: FlowColors.forest,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: const TextTheme(
        bodyMedium: FlowType.body,
        bodyLarge: FlowType.body,
        titleMedium: FlowType.heading,
      ),
    );
  }
}
