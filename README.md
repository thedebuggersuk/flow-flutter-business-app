<p align="center">
  <img src="assets/branding/app_icon_1024.png" alt="FLOW app icon" width="96">
</p>

<h1 align="center">FLOW</h1>

<p align="center">
  An open-source Flutter business management app UI by
  <a href="https://www.thedebuggers.uk">The Debuggers LTD</a>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/licence-MIT-2f5d50" alt="MIT licence"></a>
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter" alt="Flutter 3.47">
  <img src="https://img.shields.io/badge/platforms-Android%20%7C%20iOS-555" alt="Android and iOS">
</p>

> [!IMPORTANT]
> **FLOW is an interactive UI demonstration, not production software.** It
> has no backend, no accounts, no real payments and no data storage. All
> people, businesses and amounts in it are fictional, and the payment
> methods are simulated.

## Overview

FLOW is a complete business management app experience built in Flutter. It
brings scheduling, waitlists, customers, payments, memberships, loyalty and
analytics together in one connected app, where an action on one screen
updates every other screen. For example, a cancelled appointment becomes an
open slot that can be filled from the waitlist, and the deposit, dashboard
and loyalty points update with it.

FLOW runs entirely on the device, using fictional sample data that can be
reset at any time.

## Screenshots

| Dashboard | Smart calendar | Waitlist | Customer profile |
| --- | --- | --- | --- |
| <img src="screenshots/01-dashboard.png" width="200" alt="Dashboard"> | <img src="screenshots/06-open-slot.png" width="200" alt="Calendar with an open slot"> | <img src="screenshots/07-waitlist-sheet.png" width="200" alt="Waitlist"> | <img src="screenshots/11-customer-profile.png" width="200" alt="Customer profile"> |

| Payments | Checkout | Receipt | Rewards |
| --- | --- | --- | --- |
| <img src="screenshots/12-payments.png" width="200" alt="Payments"> | <img src="screenshots/13-checkout.png" width="200" alt="Checkout"> | <img src="screenshots/16-receipt.png" width="200" alt="Receipt"> | <img src="screenshots/18-reward-unlock.png" width="200" alt="Reward unlocked"> |

| Memberships | Analytics | Industry switcher | Fitness studio |
| --- | --- | --- | --- |
| <img src="screenshots/21-membership-expanded.png" width="200" alt="Membership wallet"> | <img src="screenshots/24-analytics-12m.png" width="200" alt="Analytics"> | <img src="screenshots/28-industry-switcher.png" width="200" alt="Industry switcher"> | <img src="screenshots/30-fitness-dashboard.png" width="200" alt="Fitness studio dashboard"> |

More screenshots, including iOS, are in the [`screenshots`](screenshots)
folder.

## Features

- **Dashboard:** today's revenue with an animated counter, an interactive
  seven-day chart, quick actions, upcoming appointments and a live
  activity feed.
- **Smart calendar:** a day timeline with a live "now" marker. Open slots
  are worked out automatically from gaps in the schedule.
- **Waitlist:** ranks waiting customers for an open slot by service
  length, their availability and whether a qualified team member is free.
- **Customers:** animated search and filters, and profiles with spending,
  visits, notes, membership and loyalty progress.
- **Payments:** outstanding and collected payments, deposits, a checkout
  with slide-to-confirm and a digital receipt.
- **Loyalty and memberships:** a stacked membership card wallet, points and
  redeemable rewards.
- **Analytics:** revenue over 7 days, 30 days, 90 days and 12 months, plus
  occupancy, retention and service performance.
- **Motion:** Hero transitions, charts that morph between data sets,
  spring physics, gesture-driven sheets and haptic feedback, built with
  Flutter's own animation framework and no animation packages.

## Supported industries

Switch between five sample businesses. Each has its own terminology,
services, team, membership tiers and loyalty programme.

| Industry | Sample business | Customers are called |
| --- | --- | --- |
| Dental clinic | Harbour Lane Dental | Patients |
| Fitness studio | Northside Strength Co. | Members |
| Beauty salon | Maison Rowe Salon | Clients |
| Wellness centre | Stillwater Wellness | Guests |
| Professional services | Ashworth & Lane Advisory | Clients |

All sample businesses are fictional.

## Technology stack

| Area | Choice |
| --- | --- |
| Framework | Flutter, with a custom design system on Material 3 |
| Language | Dart 3 |
| State management | [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) 3 |
| Formatting | [intl](https://pub.dev/packages/intl), for GBP and UK dates |
| Charts | Custom `CustomPainter` charts, with no chart package |
| Fonts | Manrope and Instrument Serif (SIL Open Font Licence) |

FLOW has two runtime dependencies, makes no network requests and needs no
device permissions.

## Installation

You'll need Flutter 3.47.7 (stable) or later, with Dart 3.13.5 or later.

```bash
git clone https://github.com/thedebuggersuk/flow-flutter-business-app.git
cd flow-flutter-business-app
flutter pub get
```

**iOS simulator (macOS only):**

```bash
open -a Simulator
flutter run
```

The iOS simulator only runs debug builds, so don't add `--release`.

**Android emulator:** start an emulator from Android Studio's Device
Manager, then run:

```bash
flutter run             # debug build
flutter run --release   # smoother animation
```

**Physical iPhone:** release builds need your own Apple Developer team. To
add it without committing it:

```bash
cp ios/Flutter/Signing.xcconfig.example ios/Flutter/Signing.xcconfig
# replace YOUR_TEAM_ID with your team ID, then:
flutter run --release -d <your-iphone-id>
```

## Supported platforms

| Platform | Status |
| --- | --- |
| Android phones | Tested on an Android emulator |
| iPhone | Tested on the iOS simulator |
| Tablets, landscape, web and desktop | Not supported |

## Limitations

- **A UI demonstration only.** There's no backend, persistence,
  authentication or messaging. Payments are simulated and never charge
  anyone.
- **Not yet tested on physical phones.** FLOW has been tested on an Android
  emulator and the iOS simulator.
- **Screen readers.** Icon buttons have screen-reader labels and text meets
  WCAG AA contrast, but FLOW hasn't had a full VoiceOver or TalkBack review.
- **Android signing.** Release builds use debug signing so they install
  locally. Set up your own signing before distributing a build.
- **Portrait phones only**, in English (UK) with GBP.

## Licence

FLOW's source code is released under the [MIT Licence](LICENSE).

- The bundled fonts are licensed under the SIL Open Font Licence 1.1. Their
  licence texts are in [`assets/fonts`](assets/fonts).
- Third-party packages keep their own licences. See
  [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- The MIT Licence covers the code only. It doesn't grant rights to the
  names or logos of The Debuggers LTD, so please give your own product its
  own name and branding.

To report a security issue, see [SECURITY.md](SECURITY.md).

## About The Debuggers LTD

FLOW is built and maintained by
**[The Debuggers LTD](https://www.thedebuggers.uk)**, a UK software
development studio.

- **Flutter and app development services:** [thedebuggers.uk](https://www.thedebuggers.uk)
- **Developer resources and tools:** [thedebuggersitsolutions.com](https://thedebuggersitsolutions.com)

If you need a product like FLOW built for real, with a secure backend,
payments, bookings and apps in both stores,
[get in touch](https://www.thedebuggers.uk).
