# Design direction: "Held in trust" (UNOFFICIAL concept)

> Unofficial redesign concept. Not affiliated with Amãna Bank PLC. Demo data only. developed by novusian.

## 1. The idea

*Amãna* means something **held in trust**. Islamic banking is, structurally, a bank that holds, shares and
discloses: the customer's money is held under a named contract (Wadiah, Mudaraba, Ijara, Murabaha, Diminishing
Musharaka), profit is *shared* by a stated ratio, and ownership in a financed asset *moves* month by month.

Conventional banking apps hide all of that behind one number and the word "interest". This design does the opposite:

1. **Every figure says what it is held as.** A small *contract chip* sits on every account, pot and financing.
   Tapping it opens a two-sentence plain-language explainer (English / සිංහල / தமிழ்).
2. **Shares are always drawn.** One recurring graphic idiom, the **Share Bar** (a segmented bar, customer share in
   brand purple, Amãna's share in a neutral), appears wherever money is shared or ownership moves: profit-sharing
   ratio, Diminishing Musharaka ownership, Murabaha paid-versus-remaining, Hajj plan-versus-actual.
3. **Calculations are shown, never asserted.** Profit statements and Zakat have a "how this was worked out" view.
   Nothing forward-looking is promised: profit is *announced*, not guaranteed.

This is the product's grammar. It is not a theme.

## 2. How it differs from the Commercial Bank concept

| | Commercial Bank concept | Amãna concept |
|---|---|---|
| Mood | Calm, exact; cool blue | Deep brand plum on a quiet neutral ground |
| Home | Balance card with a stripe, circular quick actions | A full-width plum field that runs to the top edge, three actions inside it, then grouped lists |
| Mobile nav | Floating dock with a centre "+" | Five equal tabs in one glass capsule: Home, Accounts, Pay, Plan, Me |
| Web nav | Left sidebar | Top bar that continues into the hero, plus a command palette |
| Signature | none | Named contracts, Share Bar, Rosette grid |

### Structure rules

1. **One hero per screen.** Home has the plum field; other screens lead with one large title or figure.
2. **Everything else is a grouped section**: a titled surface with hairlines between rows. No card inside a card.
3. **A row is a name, one line underneath, and a value.** Longer explanations live on the screen the row opens.
4. **One accent, one primary button** per screen. No coloured side stripes, tinted icon discs or pills used as decoration.
5. **Amounts are never truncated.** They wrap.
6. **At most two columns** on the web.

## 3. Brand fit (all values from `docs/research/brand.md`)

- **Purple `#662D91`** is Amãna's colour and stays the primary (actions, selection, brand moments).
- **Green `#005941`** is the bank's legacy colour; we repurpose it as the **profit / credit** colour. Profit green is
  never used for decoration.
- The wordmark is a bold serif, so serif display type is on-brand; the website already loads Prata and Montserrat.
- The legacy logo carries an **eight-fold rosette**. The Rosette grid is derived from it, not from mosque or crescent
  clip-art. No gold-on-green, lanterns, crescents or mosque silhouettes anywhere.
- Real logo bitmaps live in `docs/research/brand-assets/`. The white wordmark used in the apps is extracted from the
  header logo and listed in NOTICE as the bank's trademarks.

## 4. Colour (contrast checked in both themes; values in `shared/tokens.json`)

Light: `bg #F4F3F7`, `surface #FFFFFF`, `ink #17121F`, `muted #5F5869`, `primary #662D91`, hero field `#3D1862`.
Dark, designed rather than inverted: `bg #0E0B13`, `surface #19151F`, `ink #F4F1F8`, `muted #ABA4B7`,
`primary #C29DEB`, hero field `#2C1247`. `profit` is the bank's legacy green; `signal` gold is for small markers only.

The ground is a cool neutral on purpose. The first version used a cream ground with a serif display face, which reads
as generic AI-generated design and was replaced.

## 5. Type

One family, **IBM Plex Sans**, for titles, figures and interface text, with tabular figures. **Noto Sans Sinhala** and
**Noto Sans Tamil** for those scripts (line height 1.6 or more), **IBM Plex Mono** for references. All bundled, no CDN.

## 6. The Rosette grid (only five places)

An eight-fold star-and-cross tessellation, drawn as a hairline pattern at 6 to 10 % opacity.
Allowed: (1) card art, (2) sign-in and splash backdrop, (3) empty states, (4) printed receipts and statements,
(5) the track behind Share Bars on financing screens. Never behind text lists, never animated as a loop.

## 7. Motion (signature + system)

- **Signature: the Settle.** When a payment completes, the amount "settles": the figure drops 6 px, the Share Bar
  or balance re-counts to its new value (480 ms, ease-out), and the rosette draws once behind the receipt
  (stroke reveal, 700 ms). Reduced motion: instant swap plus a single 120 ms fade.
- System: 120–180 ms for feedback, 240 ms for transitions, 400 ms for hero moments. Ease-out curve
  `cubic-bezier(0.22, 1, 0.36, 1)`; springs for sheets (stiffness 380, damping 34). Stagger lists at 30 ms, cap 8 items.
- Web page scrolling is smoothed with Lenis; dialogs and menus scroll natively. The overview hero recedes as it
  scrolls away (GSAP ScrollTrigger). Both are off when reduced motion is set.
- Frosted glass is used on the navigation layer only, and turns solid under reduced transparency on the web.
- Animate only transform and opacity. Press feedback `scale(0.98)` in 100 ms. Haptics on confirm, error and toggle.
- Everything respects reduce-motion, and nothing animates continuously on a money screen.

## 8. Information architecture

### Mobile (Flutter)
Five tabs: **Home · Accounts · Pay · Plan · Me**.
- **Home**: total and free to spend, Send / Pay a bill / Scan, what needs you, accounts, recent activity.
- **Accounts**: one row per account, then transactions, profit statement, statements and cards.
- **Pay**: the four ways to pay, people you pay often, scheduled payments, payees and limits.
- **Plan**: Giving (Zakat, round-up), saving and investing (pots, Mudaraba terms), financing, insights.
- **Me**: profile, security alert, then cards, safety, preferences and help.

### Web (React)
Top bar: wordmark · Overview · Accounts · Pay · Plan · Cards · search (⌘K) · hide balances · notifications · profile.
The overview is the hero and two columns of sections. Other pages are one or two columns. On phones the navigation
becomes a floating five-tab capsule. Print stylesheets for the profit statement and Zakat summary.

## 9. Scope (both platforms, same mock services)

Sign-in (username, password, OTP, biometric simulation) · language switch EN / සිං / த · Home · accounts and
history with search/filter/receipt · profit statement with working · transfers (own, Amãna, other banks via
CEFTS / SLIPS / RTGS) with review, fee, arrival time, authorise, result and the "unknown result" state · bills ·
LANKAQR scan (simulated) · payees · scheduled payments · debit card controls · Mudaraba term investment with
ratio table and maturity preview · pots with plan-versus-actual · Zakat calculator and payment with receipt ·
Give and Sadaqah round-up · Murabaha schedule · Diminishing Musharaka tracker · spending insights · notifications
and quiet windows · devices and limits · settings (theme, text size, reduced motion, hide balances) · about.

Explicitly not built: prayer-time widget, Qibla, Quran, halal merchant scoring, streaks, prize-linked savings,
AI "mufti", live gold ticker (see `features.md` section F).

## 10. Honesty rules for the prototype

- Every Islamic-finance screen carries "Illustrative. Not a Shariah ruling." (small, persistent).
- Ratios, profit rates, nisab prices and fees are **demo values** and labelled "demo".
- No forward profit promises. Copy says *announced profit*, never *interest* or *guaranteed*.
- "Unofficial redesign concept · demo data" on sign-in, About and web footer. "developed by novusian" lowercase,
  quiet, in About and footer only.

## 11. Slop checklist (run before calling any screen done)

No "Good morning, Name" header. No emoji icons. No purple-to-blue gradient. No identical icon-card grids. No nested
cards. No side stripes. No centred hero with three feature cards. No lorem. No default Material ripple look on custom controls.
Text never clipped at 130 % scale. Contrast measured, not eyeballed.
