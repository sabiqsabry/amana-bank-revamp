# shared/

The one source of truth for the Flutter app and the React portal of the **UNOFFICIAL Amãna Bank redesign concept**. Demo data only. Not affiliated with Amãna Bank PLC.

| Path | What |
|---|---|
| `tokens.json` | Design tokens (colour, radius, space, type, motion). Maintained by hand. |
| `generate-mock.mjs` | Seeded, deterministic generator → `mock-data.json`. Same output on every run. |
| `finance.mjs` | Pure integer arithmetic (profit, Diminishing Musharaka schedule, Murabaha split, nisab, round-up). Reference implementation to port to Dart. |
| `content.mjs` | Static copy: 8 contract explainers and FAQs in English / සිංහල / தமிழ். Si/ta are drafts needing native review. |
| `mock-data.json` | Generated. Money is integer LKR cents. |
| `SCHEMA.md`, `types.d.ts` | Every entity, field, unit and invariant; TypeScript types; Dart nullability table. |
| `validate-mock.mjs` | Independent check of all invariants (about 7,700 assertions). Exits non-zero on a violation. |
| `sync.mjs` | Copies `tokens.json`, `mock-data.json`, `brand/` and fonts into the apps. |
| `fonts/` | Bundled OFL fonts. `ttf/` (Flutter), `woff2/` (web), `licenses/`, `SOURCES.md` (URLs, dates, `tnum`/`lnum` findings). |
| `brand/` | Bank wordmark bitmaps, original app icon and rosette SVGs (below). |

## Regenerate

```sh
node shared/generate-mock.mjs    # writes shared/mock-data.json
node shared/validate-mock.mjs    # must print OK
node shared/sync.mjs             # apps/web/src/shared/ and apps/mobile/assets/shared/
```
Node 20+, no npm dependencies. Edit the generator, never the JSON. If you change a rule, change `SCHEMA.md` and the validator in the same commit.

`sync.mjs` puts `types.d.ts` and woff2 fonts under `apps/web/src/shared/`, and TTF fonts under `apps/mobile/assets/shared/fonts/ttf/` (declare them in `pubspec.yaml`). In TypeScript, cast the JSON as `data as unknown as MockData` (literal types are widened on import). `apps/web` runs its own web-only copy step, `npm run sync`.

## The demo world

"Now" is 2026-12-24 09:30 Colombo (04:00Z), about 13 Rajab 1448; Ramadan 1448 starts about 2027-02-08 (46 days). Persona **Safiya Nazeer**, 34, accountant, Colombo 4. Sign in `demo` / `demo1234`, OTP `123456`.

Built-in demo states: an overdue Murabaha instalment (failed standing instruction, no late fee), a pending CEFTS transfer ("unknown result" style), a card hold, failed card and QR payments, a fraud alert that passes the prayer quiet window, and a notification delayed by it.

Honesty rules baked into the data: profit is only ever shown as **announced** past rates; nisab prices carry a date and `source: "demo"`; charities are fictional and labelled `demo`; no live gold or forward profit figures; Visa debit only.

## Fonts

See `fonts/SOURCES.md`. One sans family, IBM Plex Sans, carries titles, figures and interface text; Plex Mono and the Noto Sinhala and Tamil faces cover the rest.

## Brand

- `brand/amana-wordmark-white.png`: white wordmark on transparent, 683 x 88 px. Extracted from the 776 x 177 header logo JPG (alpha from distance to the purple, tight crop). **Native resolution, not upscaled**, and soft at large sizes; ask the bank for a vector master before any real use.
- `brand/amana-wordmark-on-purple.png`: the original header logo (lossless PNG re-save of the JPEG, same pixels).
- `brand/concept-icon.svg`, `brand/concept-icon-1024.png`: the app icon, an original eight-fold mark made for this concept. The iOS, Android and web icons are rendered from it.
- `brand/rosette-tile.svg`: our own 96 x 96 seamless eight-fold star-and-cross tile (hairline `currentColor`, `vector-effect: non-scaling-stroke`). `brand/rosette.svg`: single large rosette (512). Original geometry inspired by the legacy logo's eight-fold motif, not a copy. Per `docs/design/direction.md`, use at 6 to 10 % opacity in the five allowed places.

The wordmarks are the bank's trademarks, used for this unofficial concept only (see `NOTICE.md`). The app icon and rosettes are original work.
