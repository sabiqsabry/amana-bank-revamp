# Design system

The idea behind it is in [direction.md](direction.md). Values are defined in [`shared/tokens.json`](../../shared/tokens.json);
the web app turns them into CSS custom properties and the mobile app mirrors them in `lib/design/tokens.dart`
(a test keeps the two in step).

## Colour

| Token | Light | Dark | Use |
|---|---|---|---|
| `bg` | `#F4F3F7` | `#0E0B13` | Page |
| `surface` / `surfaceAlt` | `#FFFFFF` / `#EDEBF2` | `#19151F` / `#242030` | Sections and inset areas |
| `ink` / `muted` | `#17121F` / `#5F5869` | `#F4F1F8` / `#ABA4B7` | Text |
| `line` | `#E5E2EB` | `#2D2838` | Hairlines |
| `card` / `onCard` | `#3D1862` / `#FFFFFF` | `#2C1247` / `#FFFFFF` | The hero field and card art |
| `primary` / `primarySoft` | `#662D91` / `#F1EAF8` | `#C29DEB` / `#2C1E3F` | Actions, selection, the customer's share |
| `profit` | `#0A6647` | see tokens | Profit and credit only |
| `signal` | `#FFBC00` | `#FFBC00` | Small markers, never text |

Money in and out carries a sign, never colour alone.

## Type

| Role | Family |
|---|---|
| Titles, figures, interface text | IBM Plex Sans |
| References | IBM Plex Mono |
| Sinhala, Tamil | Noto Sans Sinhala, Noto Sans Tamil, line height 1.6 or more |

Sizes: 12 caption, 14 label, 16 body, 18 lead and h3, 22 h2, 32 h1, 48 balance. All fonts are bundled.

## Space and shape

Space: 4, 8, 12, 16, 24, 32, 48. Radius: 8, 12, 16, 20 (sections), 28 (the hero) and pill (buttons). Touch targets are at least 44 on mobile and 40 on web.

## Signature elements

- **Contract chip**: names the contract an account, pot or financing is held under; opens a short explainer.
- **Share Bar**: a segmented bar for anything shared or moving in ownership, with a text alternative.
- **Shown calculations**: profit statements and Zakat have a "how this was worked out" view.
- **Rosette grid**: an original eight-fold tile, used only on card art, the sign-in and splash backdrop, empty and
  status states, receipts and statements, and the financing share-bar track.

## Components

| Purpose | Web (`apps/web/src/design`) | Mobile (`apps/mobile/lib/design/components`) |
|---|---|---|
| Actions | `Button` | `button`, `tappable` |
| Money | `Money` | `money_text` |
| Contract and share | `ContractChip`, `ContractPanel`, `ShareBar`, `PlanBar` | `contract_chip`, `share_bar` |
| Sections and lists | `Page` (a section header makes a section), `ListRow`, `Table` | `group` (`Section`, `Group`, `GroupSliver`, `grouped`), `list_row` |
| Forms | `Field`, `Segmented`, `Switch` | `fields`, `controls` |
| Overlays | `Overlay` (dialog, drawer), `Toast`, `Tooltip`, `CommandPalette` | `sheet`, `dialog` |
| States | `Skeleton`, `States` (empty, error, offline) | `feedback` |
| Layout and navigation | `Page`, `Workspace`, `Navigation`, `Tabs` | `page_scaffold`, `stepper` |
| Ornament | `Rosette` | `rosette` |

## Motion

| Token | ms | Use |
|---|---|---|
| press | 100 | Press feedback (`scale 0.97`) |
| fast | 150 | Small feedback |
| base | 240 | Transitions |
| slow | 400 | Larger moments |
| settle | 480 | The Settle |
| draw | 700 | Rosette stroke reveal |

Ease-out `cubic-bezier(0.22, 1, 0.36, 1)`; sheet spring stiffness 380, damping 34; list stagger 30 ms.

**The Settle** is the one signature movement. When a payment completes, the amount drops 6 px into place, the balance
or Share Bar re-counts to its new value (480 ms, ease-out), and the rosette draws once behind the receipt (700 ms).
With reduce motion on, the values swap with a single 120 ms fade.

Nothing loops on a money screen. Reduce motion (system setting or in-app) is honoured. Mobile adds haptics on
toggles, keypad, outcomes and errors, always with a visible change as well.

## Writing

Say *profit*, not interest; *announced*, not guaranteed. Islamic-finance screens carry "Illustrative. Not a Shariah
ruling." Demo rates, ratios, prices and fees are labelled as demo values.
