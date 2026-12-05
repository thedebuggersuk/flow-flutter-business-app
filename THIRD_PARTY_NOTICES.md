# Third-party notices

FLOW's own source code is MIT licensed (see [LICENSE](LICENSE)). It
includes or depends on the third-party components below, each under its
own licence.

## Bundled assets

| Component | Files | Licence | Source |
| --- | --- | --- | --- |
| Manrope typeface | `assets/fonts/Manrope-*.ttf` | SIL Open Font Licence 1.1. Full text in [`assets/fonts/OFL-Manrope.txt`](assets/fonts/OFL-Manrope.txt) | https://github.com/googlefonts/manrope (Copyright 2018–2019 The Manrope Project Authors; the licence text says 2018, the font files 2019) |
| Instrument Serif typeface | `assets/fonts/InstrumentSerif-*.ttf` | SIL Open Font Licence 1.1. Full text in [`assets/fonts/OFL-InstrumentSerif.txt`](assets/fonts/OFL-InstrumentSerif.txt) | https://github.com/Instrument/instrument-serif (Copyright 2022 The Instrument Serif Project Authors) |
| Material Icons | Shipped by the Flutter SDK (`uses-material-design: true`) | Apache License 2.0 | https://github.com/google/material-design-icons |

The fonts are bundled unmodified. Under the OFL they may be bundled with
software but not sold on their own.

The FLOW app icon (`assets/branding/app_icon_1024.png`, the launcher icons
and `android/.../drawable/ic_launcher_foreground.xml`) and the screenshots
in `screenshots` were made for this project and are covered by the MIT
Licence. They contain no logos of The Debuggers LTD.

## Dart and Flutter packages

Direct runtime dependencies:

| Package | Licence |
| --- | --- |
| [flutter](https://github.com/flutter/flutter) (SDK) | BSD 3-Clause |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | MIT |
| [intl](https://pub.dev/packages/intl) | BSD 3-Clause |

Transitive runtime dependencies (resolved in `pubspec.lock`):

| Package | Licence |
| --- | --- |
| riverpod, state_notifier | MIT |
| uuid | MIT |
| async, characters, collection, crypto, fixnum, meta, path, stack_trace, stream_channel, source_span, string_scanner, term_glyph, boolean_selector, matcher, test_api | BSD 3-Clause |
| listen, material_ui, cupertino_ui, flutter_localizations, sky_engine, vector_math | BSD 3-Clause (Flutter/Dart authors) and, for sky_engine, the licences of the Flutter engine's own components |
| clock, material_color_utilities | Apache License 2.0 |

Development-only dependencies (not shipped in the app): `flutter_test` and
`integration_test` (BSD 3-Clause, part of the Flutter SDK), `flutter_lints` and `lints` (BSD 3-Clause), and the
`leak_tracker` packages (BSD 3-Clause).

Flutter collects the full licence text of every package in a build. You
can see it in the running app through Flutter's `LicenseRegistry`, or run
`flutter pub deps` to list the exact resolved versions.

This list was checked against `pubspec.lock` for FLOW 1.0.0. If you change
dependencies, check their licences again.
