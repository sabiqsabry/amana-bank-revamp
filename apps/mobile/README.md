# Amãna (concept) — mobile app

**UNOFFICIAL redesign concept** for Amãna Bank. Demo data only; nothing here is a bank product or a Shariah ruling.
Flutter app (`com.novusian.amana_refresh`), design direction "Held in trust" (see `docs/design/direction.md`).

## Run

Needs Flutter 3.44 and Node (for the shared sync step, only after `shared/` changes).

```sh
cd apps/mobile
node ../../shared/sync.mjs        # copies shared/ tokens, mock data, brand and fonts into assets/shared
flutter pub get
flutter run                        # choose a simulator or device
flutter analyze && flutter test
```

Demo sign-in: `demo` / `demo1234`, one-time code `123456`. "Today" in the demo is 24 Dec 2026, 09:30 Colombo.
Sending exactly LKR 13,000.00 to another bank simulates an *unknown result* (held, not lost).

Debug builds accept screenshot states, for example `--dart-define=AMANA_DEMO=home-dark` or `r:/cards|dark`; the list
is in `lib/debug/demo_states.dart`. `--dart-define=AMANA_W=320` simulates a narrow screen.

## Structure (`lib/`)

| Folder | Role |
|---|---|
| `domain/` | Pure Dart: money (integer minor units), dates, Hijri (tabular plus the web's moon-sighting offset), share maths, zakat, limits/rules, models, l10n. No Flutter. |
| `data/` | `BankingRepository` interface (the whole bank) + `MockBankingRepository` (latency, in-memory mutation, idempotency, unknown-result). |
| `design/` | Tokens, theme, type, motion, haptics, page transitions, `components/` (see [design-system.md](../../docs/design/design-system.md)). |
| `l10n/` | Two systems. Typed tables (`Str`, `MeStr`, `AStr`, `PlanStr`) for core copy, and inline `tl('English text', [args])` (`tr.dart`) backed by the generated `tr_data.dart` (about 1,250 entries keyed by the English text, `{0}` placeholders, English fallback). `tlData()` translates text that comes from mock data. |
| `app/` | `AppState` (persisted prefs, idle timeout), `AppScope`, `routes.dart` (path constants, typed helpers, route table), `app.dart` (gate: splash, onboarding, sign-in, shell). |
| `debug/` | Screenshot states, debug builds only. |
| `features/` | One folder per feature: `auth`, `shell`, `home`, `accounts`, `cards`, `pay`, `plan`, `insights`, `me`. |

## Add a feature screen

1. Read data via `context.repo` (never the mock directly); read prefs via `context.app`.
2. Navigate only with typed helpers in `app/routes.dart` (`Routes.toX(context, …)`); add a path + `RouteDef` (with `demoArgs`) there for a new route. The sweep tests pick it up automatically.
3. Use `design/` components and `context.c / .t`. Wrap every user-facing string in `tl('…')` and add it to `tr_data.dart` (si, ta). `test/l10n/coverage_test.dart` fails if a `tl('literal')` has no entry.
4. Use `Flexible`/`Expanded` and natural heights: nothing may be sized to a guess of the text.

## Tests

`flutter analyze` and `flutter test` are both clean (193 tests). Beyond unit and flow tests:

- `test/sweep/text_scale_sweep_test.dart` pumps every route with the real bundled fonts at 130 % and 200 % text, en/si/ta, light/dark, 320 pt, 390 pt, 768 pt portrait and 1024 pt landscape, scrolls to the bottom, and fails on any layout overflow.
- `test/sweep/semantics_test.dart` builds the semantics tree for home, sign-in and seven key screens and fails on any tappable node without a label, or on reading order that jumps.
- `test/data/web_parity_test.dart` pins behaviour shared with the web app (Hijri sighting offset, RTGS limit range, card spent-today, money proportions).
- `test/l10n/coverage_test.dart`: si/ta must have every key `en` has, in the right script.

Widget tests that load the mock JSON must use `tester.runAsync`. Without the bundled fonts the tests use Ahem, so an overflow in a test is real.

## Motion and haptics

Reduce motion is the OS setting or Settings > Display (`Motion.reduce(context)`). Every animation reads it: page transitions (fade only), toast, money Settle (120 ms fade instead of the 6 px drop and count), rosette draw, splash, card tilt/parallax, press scale, share-bar fill. Haptics (`design/haptics.dart`) are `tick` (toggle, segment, keypad), `light` (dock, landing), `success`/`error` (outcomes), always with a visible change as well. They are not gated by reduce motion and there is no in-app haptics switch; the OS controls them.

## Platform notes

- **iOS**: deployment target 15. The launch screen is a plain light background (dark mode shows it for a moment). Simulator builds are limited to arm64 (`ios/Flutter/Debug.xcconfig`) because of an Xcode 27 packaging error. The app icon is an original mark (`shared/brand/concept-icon.svg`), not the bank's artwork.
- **Android**: `flutter build apk --debug` succeeds (155 MB debug APK). Not run on an emulator or device. The manifest opts in to `enableOnBackInvokedCallback`; the app still uses its own page transition so the system back preview animation is not shown. Status and navigation bars are transparent (edge to edge) with icon brightness following the theme. Launch colour follows light/dark. The launcher icon is the same original mark; there is no adaptive or themed variant. Sinhala and Tamil use the bundled Noto fonts, so no device fallback is needed.

## Performance (measured, simulator)

- Cold start, debug build on the iOS simulator (`--trace-startup`, 3 runs): first frame 0.39 to 0.49 s after engine start, of which about 0.22 s is app start-up including loading the 320 KB mock JSON. Debug numbers; release will be faster but profile/release cannot run on the simulator, so jank was not measured (no frame timings). The Home and History lists use `SliverList.builder`.
- Size: bundled fonts 2.15 MiB, mock data 320 KB, brand images 168 KB. Debug simulator app 111 MB, debug APK 155 MB. A release size was not measured (`flutter build ios --simulator` release is not supported; release iOS/Android builds were not made).

## Translation status

Sinhala and Tamil are drafts written in this project and not reviewed by native speakers (the notice stays in Settings). Not translated: names in mock data (payees, merchants, devices, plan names, transaction descriptions), Hijri month names, plain-text exports (receipt/statement text), the licences list.

## Dependencies

| Package | Licence |
|---|---|
| flutter_svg | MIT |
| shared_preferences | BSD-3-Clause |
| lucide_icons_flutter (icons) | ISC |
| Fonts: IBM Plex Sans/Mono, Noto Sans Sinhala/Tamil | SIL OFL 1.1 |

## Known toolchain issue

With Flutter 3.44.2 and Xcode 27.3, `flutter build ios --simulator` (both simulator architectures at once) fails with
`does not contain architectures "arm64 x86_64"`. The binary does contain both; this Xcode's `lipo -verify_arch` no
longer accepts two architectures together. `flutter run` on a chosen simulator or device is not affected.
