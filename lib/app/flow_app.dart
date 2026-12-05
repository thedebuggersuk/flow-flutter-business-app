import 'package:flutter/material.dart';

import '../core/theme/flow_theme.dart';
import '../features/industry/industry_switch_overlay.dart';
import 'app_shell.dart';

class FlowApp extends StatelessWidget {
  const FlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FLOW',
      debugShowCheckedModeBanner: false,
      theme: FlowTheme.light(),
      // Keep typography crisp and layouts stable for recording: honour the
      // user's text size, within limits the layouts are designed for.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.15,
            ),
          ),
          child: IndustrySwitchOverlay(child: child!),
        );
      },
      home: const AppShell(),
    );
  }
}
