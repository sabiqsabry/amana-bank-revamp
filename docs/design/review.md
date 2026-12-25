# Design and quality review

A self-review of both apps by their builder, done on 24 December 2026. It is not an independent audit and no users
tested either app.

## 25 December 2026: redesign after feedback

The first version was judged cluttered. What changed and why:

- Cream ground and serif display replaced by a neutral ground and one sans family.
- Paragraph-length rows, per-row share bars, tinted chips and side stripes removed; every screen rebuilt from grouped sections.
- Mobile: notched centre Pay key replaced by five equal tabs. Web: three-column overview replaced by a hero and two columns.
- Fixed while reviewing: a truncated "behind plan by" amount, a status-bar band cutting the hero pattern, Tamil and
  Sinhala overflows at 200 %, and history filters filling a phone screen.

Re-run after the changes: mobile analyzer and tests; web typecheck, lint, unit, build and end-to-end (including axe).
Android was built but not run on an emulator or device, and no physical phone or screen reader was used.

The sections below describe the review of the first version on 24 December.

## What was checked

| | Web | Mobile |
|---|---|---|
| Screens | 40 routes in light and dark at 1440 and 390 px (Chromium) | All routes plus sign-in, onboarding and splash on an iPhone simulator, light and dark |
| Large text and scripts | Sinhala and Tamil at 320 px and largest text on the main pages | 130 % viewed for 15 screens; a test renders every route at 130 and 200 %, in three languages, at several widths |
| Accessibility | axe (WCAG 2.0 A/AA, 2.1 AA, 2.2 AA tags) on the routes listed in `tests/e2e/axe-all.spec.ts`; keyboard-only transfer test; accessibility tree on five pages | Semantics-tree test on home, sign-in and seven key screens |
| Motion | Frame sampling of five interactions: longest frame 17 ms, none over 50 ms | Reviewed in captures and widget tests |
| Performance | Production bundle sizes and layout shift | Debug cold start on a simulator only |
| Print | Chromium print-to-PDF for Zakat summary, profit statement and account statement | Not applicable |

Scored against [direction.md](direction.md), the web app rated 4 of 5 for its design grammar, distinctiveness, rosette
use, motion and the "generic design" checklist. Automated checks finding nothing is not the same as conformance.

## What was fixed

**Web**
- Collapsed filter selects in account history; clipped card face and wrapping payee rows in Sinhala and Tamil at 320 px.
- Focus now moves to the new page heading after lazy route loads and between review and authorise.
- Footer layout shift; empty columns on the Me hub, transfer, Notifications and Settings.
- Mixed "Rs" and "LKR"; a Hijri date that disagreed with the Ramadan start; split decimals in money figures.
- A hidden balance leaking into the Settings preview.
- Zakat summary printed with four blank pages; print now hides controls.
- Plan and Insights moved into translatable strings with Sinhala and Tamil drafts.

**Mobile**
- Overflows at 130 and 200 % text and 320 pt width in lists, headers, chips and pots.
- Toggles that screen readers saw as two controls, one unlabelled.
- Gap above large titles; missing Share Bar on the Musharaka row; not-found screen without a Home button.
- Money proportions now match the web; white flash at launch replaced by the background colour.
- The home-screen icon, which used the bank's own app artwork, is replaced on iOS, Android and web by an original
  mark (`shared/brand/concept-icon.svg`).

## Performance figures

| Web, gzip | |
|---|---|
| App shell / vendor | about 72 kB / 83 kB |
| Animation library, mock data layer | about 24 kB, 57 kB |
| Route chunks | 2 to 8 kB each |
| First English visit, total JavaScript | roughly 240 to 250 kB (estimated from chunk sizes) |
| Layout shift, sign-in to overview | 0.0001 |

Chunk sizes are from the latest production build; layout shift is from the review. Both will drift. Mobile: first frame 0.39 to 0.49 s after engine start in a
debug simulator build; release performance and frame timings were not measured.

## What remains

- Sinhala and Tamil are drafts that no native speaker has reviewed. Data-sourced text stays in English.
- No real screen reader (VoiceOver, TalkBack, NVDA) has been used.
- Web checked in Chromium only; print not checked in Safari or on paper; the pay receipt print not rendered.
- Android was built but not run; no physical device was used.
- Mobile: the date line is tight in Sinhala at 130 %; long financing product names wrap to four lines; the overdue
  instalment sentence is heavy in alarm red; the Me, Settings and Help screens are plain next to the rest; 200 % text
  does not overflow but several screens become long and awkward; iOS dark mode flashes cream at launch.
- Mobile icon: no Android adaptive or themed icon.
- Web: Pots repeats the Mudaraba chip on every row; small layout shift (0.025) when transfer options load.
