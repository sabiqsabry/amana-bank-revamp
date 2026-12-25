# Amãna Bank redesign concept

A redesign concept for Amãna Bank's mobile banking app and online banking portal, built as a Flutter app and a
React and TypeScript web portal.

> **Unofficial concept.** It is not made, approved or run by Amãna Bank PLC, it is not connected to any bank system,
> and every name, account, amount and rate in it is made up. Nothing here is a Shariah ruling, a product offer or
> financial advice. See [NOTICE.md](NOTICE.md).

## Screenshots

| Home, light | Home, dark | Accounts | Payment review | Payment sent |
|---|---|---|---|---|
| ![Mobile home, light](docs/screenshots/mobile-home-light.png) | ![Mobile home, dark](docs/screenshots/mobile-home-dark.png) | ![Mobile accounts](docs/screenshots/mobile-accounts-light.png) | ![Mobile payment review](docs/screenshots/mobile-pay-review-light.png) | ![Mobile payment sent](docs/screenshots/mobile-success-light.png) |

| Zakat | Home finance, dark | Card controls, dark | Sinhala draft | Sign-in |
|---|---|---|---|---|
| ![Mobile Zakat](docs/screenshots/mobile-zakat-light.png) | ![Mobile Diminishing Musharaka](docs/screenshots/mobile-musharaka-dark.png) | ![Mobile card controls](docs/screenshots/mobile-cards-dark.png) | ![Mobile home in Sinhala](docs/screenshots/mobile-si-home.png) | ![Mobile sign-in](docs/screenshots/mobile-signin.png) |

| Web, light | Web, dark |
|---|---|
| ![Web overview, light](docs/screenshots/web-home-light.png) | ![Web overview, dark](docs/screenshots/web-home-dark.png) |
| ![Web accounts](docs/screenshots/web-accounts-light.png) | ![Web Diminishing Musharaka, dark](docs/screenshots/web-musharaka-dark.png) |
| ![Web payment review](docs/screenshots/web-pay-review-light.png) | ![Web Zakat calculator](docs/screenshots/web-zakat-light.png) |
| ![Web command palette](docs/screenshots/web-palette-light.png) | ![Web sign-in](docs/screenshots/web-signin-light.png) |

## Tech stack

| Part | Built with |
|---|---|
| Mobile app | Flutter 3.44 and Dart; `flutter_svg`, `shared_preferences`, `lucide_icons_flutter` |
| Web portal | React 19, TypeScript, Vite 7, React Router, CSS Modules; `motion`, Lenis, GSAP ScrollTrigger, Lucide |
| Shared | JSON design tokens and mock data, copied into both apps by `node shared/sync.mjs` |
| Tests | `flutter test`; Vitest, Testing Library, Playwright and axe |

## Why

On 24 December 2026 the bank's public digital channels were reviewed from outside: store listings and their
marketing screenshots, the public sign-in pages of the web portals, and the public website. Nobody signed in, so
signed-in behaviour may differ from what these sources show. Details and sources are in the
[audit](docs/research/audit.md).

- **Home screen.** In the store screenshots, the app's home is a menu of five large tiles, with no balance or recent
  activity.
- **Banners in tasks.** The same screenshots show promotional banners on the bill payment and transfer screens.
- **Contrast.** The sign-in button measured about 4.00:1, below the 4.5:1 minimum for small text. This was sampled
  from scaled screenshot pixels, so it is approximate.
- **Personal web portal.** The sign-in page disables zoom, and about 8 MB of JavaScript and CSS was served with no
  compression observed.
- **Business web portal.** Sign-in fields have no labels, the page declares no language, and password managers are
  discouraged.
- **Two apps.** Information and onboarding are in one app, banking in another, and they look unrelated.
- **Self-service.** The website routes statements and card actions through a "Message to Bank" email feature.
- **Customer reports.** Some recent Play Store reviews describe the app not loading and accounts locking repeatedly.
  Only three reviews could be read, so treat this as anecdote.

This was not a WCAG conformance test, and no screen reader or device testing of the bank's products was done.

## The idea: held in trust

*Amãna* means something held in trust. The design shows what the bank holds, under which contract, and how it is
shared, instead of reducing everything to one number.

- **Contract chips.** Every account, pot and financing names its contract (Wadiah, Mudaraba, Murabaha, Ijara,
  Diminishing Musharaka) and explains it in two sentences.
- **Share Bar.** One graphic wherever profit is shared or ownership moves.
- **Shown calculations.** Profit statements and Zakat show how the figure was worked out. Profit is described as
  announced, never guaranteed.

The layout is deliberately plain around that idea: one hero per screen, then titled, grouped sections in light and
dark. More in [direction.md](docs/design/direction.md).

## Features

| Area | What you can do |
|---|---|
| Accounts | Balances, holds, history with search and filters, receipts, profit statements, statement requests |
| Payments | Own accounts, within Amãna, other banks (CEFTS, SLIPS, RTGS), bills, payees, scheduled payments, QR (simulated) |
| Cards | Freeze, usage switches, limits, details, PIN change, report lost |
| Plan | Zakat calculator and payment, giving and round-up, savings pots, term investments, spending insights |
| Financing | Murabaha schedule and early settlement, Ijara, Diminishing Musharaka ownership and extra-payment simulator |
| Security and settings | Devices, limits, idle sign-out, notification quiet window, branches, help |
| Comfort | Light and dark, larger text, reduced motion, hidden balances, English, Sinhala and Tamil (drafts) |

[features.md](docs/research/features.md) lists what was proposed and not built.

## Run it

You need [Node](https://nodejs.org) 22 or newer for the web, and the [Flutter SDK](https://docs.flutter.dev/get-started/install)
3.44 for mobile (with Xcode for iOS, or the Android SDK for Android).

```sh
git clone https://github.com/sabiqsabry/amana-bank-revamp.git
cd amana-bank-revamp
```

**Web portal:**

```sh
cd apps/web
npm install
npm run dev          # http://localhost:5173
```

**Mobile app:**

```sh
cd apps/mobile
flutter pub get
flutter run          # choose a simulator or device
```

**Demo sign-in:** username `demo`, password `demo1234`, one-time code `123456`.

Special amounts for trying failure states are listed in the [web](apps/web/README.md) and
[mobile](apps/mobile/README.md) READMEs.

## Architecture

```mermaid
flowchart LR
  S["shared/<br/>tokens + mock data"] --> M["apps/mobile<br/>Flutter"]
  S --> W["apps/web<br/>React + TypeScript"]
  M --> R["BankingRepository<br/>interface"]
  W --> R
  R --> K["Mock repository<br/>(today)"]
  R -.-> B["Bank APIs<br/>(not built)"]
```

Screens talk to a `BankingRepository` interface in each app. Money is stored as whole cents.
[architecture.md](docs/architecture.md) covers layering and what connecting a real backend would involve.

| Folder | Contents |
|---|---|
| `apps/mobile/` | Flutter app |
| `apps/web/` | Web portal |
| `shared/` | Design tokens, mock data, contract explainers and fonts (`node shared/sync.mjs` copies them into the apps) |
| `docs/` | Architecture, design and research |

## Tests

```sh
cd apps/web
npm run typecheck && npm run lint && npm test && npm run build
npx playwright install chromium    # once
npm run e2e

cd apps/mobile
flutter analyze && flutter test
```

## Documentation

- [Architecture](docs/architecture.md)
- [Design direction](docs/design/direction.md), [design system](docs/design/design-system.md),
  [review](docs/design/review.md)
- Research: [audit](docs/research/audit.md), [brand](docs/research/brand.md),
  [products](docs/research/products.md), [competitors](docs/research/competitors.md),
  [features](docs/research/features.md), [third-party](docs/research/third-party.md)
- [Mock data schema](shared/SCHEMA.md)

## What is simulated

- All data, accounts, people, charities, devices and branch details. The clock is fixed at 24 December 2026.
- Sign-in, one-time codes, biometrics and passkeys. There is no authentication or server.
- Payments and transfers, including arrival times, name checks and failures. Changes are held in memory and are lost
  on restart or reload.
- QR scanning (no camera is used), push, SMS and email notifications, secure messages, PIN change and card reporting.
- Statements and certificates, which are not bank documents.
- Fees, limits, profit ratios and rates, nisab metal prices and prayer times, which are demo values.

## Known limitations

- **Not production software.** It has no security, encryption, audit logging or backend. Bank rules run on the client.
- **No Shariah review.** Contract explanations and calculations have not been checked by the bank or a scholar.
- **Translations.** Sinhala and Tamil are machine-assisted drafts awaiting native review. Text that comes from the
  data (names, descriptions, some contract wording and notices) and Hijri month names stay in English; on mobile,
  text exports and the licence list do too.
- **Testing.** The Android build was never run on an emulator or device. No physical phone was used. No real screen
  reader was used. The web portal was checked in Chromium only, and printing was not checked in Safari or on paper.
- **Performance.** Not profiled on a device or in a release build.
- **Sharing.** The mobile app copies receipts to the clipboard only; there is no share sheet or PDF export. The web
  uses the browser share sheet where available.
- **Things recorded but not run.** Monthly gifts and scheduled payments do not execute, and reminders are not sent.
- **Dates.** Hijri dates are calculated and can differ by a day from moon sighting.
- **Not built.** See [features.md](docs/research/features.md).
- **Brand assets.** The wordmark is a low-resolution bitmap; a vector master would be needed.

## Credits and licences

Original code, design and artwork, including the app icon and rosette, are © 2026 novusian. All rights reserved,
with a free permission for Amãna Bank PLC set out in [NOTICE.md](NOTICE.md). The bank's name and logos belong to
Amãna Bank PLC, and Visa is a trademark of Visa.

Fonts (IBM Plex, Noto Sans Sinhala and Tamil) are under the SIL Open Font License 1.1. GSAP is under GreenSock's own
Standard No Charge licence.
Libraries keep their own licences: see [third-party.md](docs/research/third-party.md) and
[apps/web/THIRD_PARTY.md](apps/web/THIRD_PARTY.md).

developed by novusian
