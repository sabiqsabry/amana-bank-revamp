# Features: proposed and built

The research phase produced a prioritised list (24 December 2026). This table records what the two apps actually
contain. "Demo" means it works against mock data only. Sources for the ideas are in [competitors.md](competitors.md).
Priority: **M** must, **S** should, **C** could.

## Everyday banking

| P | Feature | Web | Mobile |
|---|---|---|---|
| M | Sign-in with OTP, simulated biometrics, device list | Built | Built |
| M | English, Sinhala, Tamil (drafts) | Built | Built |
| M | Home with total, accounts, pots, recent activity, today's items | Built | Built |
| M | Transfer with review (fee, rail, arrival, recipient), authorise, result, unknown result | Built | Built |
| M | History with search, filters, receipt | Built | Built |
| S | Scan to pay (LANKAQR) | Built (paste or upload, no camera) | Built (simulated, no camera) |
| S | Card freeze, toggles, limits, PIN, report lost | Built | Built |
| S | Private accounts with biometric reveal | Not built | Not built |
| C | Pull-to-save | Not built | Not built |

## Islamic banking

| P | Feature | Web | Mobile |
|---|---|---|---|
| M | Contract chip with explainer | Built | Built |
| M | Profit statement with shown working | Built, printable | Built, copy as text |
| M | Profit-sharing ratio and announced past rates | Built | Built |
| S | "Why no interest?" tooltip | Not built as such (contract explainers cover it) | Not built as such |
| C | Compare ratios across tenors | Built (ratio table) | Built (ratio table) |
| M | Zakat calculator, dated demo nisab, gold or silver, overrides | Built | Built |
| S | Zakat date reminder | Not built | Toggle only; nothing is sent |
| S | Pay Zakat to a chosen recipient, receipt | Built (demo) | Built (demo) |
| C | Annual Zakat summary | Built (printable) | Not built |
| C | Automatic Zakat debit | Not built | Not built |
| M | Give: one-off and monthly gifts, receipts | Built; monthly gifts do not run | Built; monthly gifts do not run |
| S | Sadaqah round-up with cap and pause | Built (demo) | Built (demo) |
| S | Purification as its own entry | Built | Built |
| S | Ramadan mode | Countdown only | Countdown only |
| C | Eid pot | Pots with target dates | Pots with target dates |
| C | Waqf information page | Not built | Not built |
| M | Hajj or Umrah pot with plan against actual | Built | Built |
| S | Document checklist for pilgrimage | Not built | Not built |
| M | Shariah badge with contract, council and review date | Not built (contract chips only; no review has happened) | Not built |
| M | "Illustrative, not a Shariah ruling" notes | Built | Built |
| S | Halal merchant filter on QR | Not built | Not built |
| M | Murabaha schedule, paying an overdue instalment, early settlement | Built (calculator) | Built (calculator) |
| M | Diminishing Musharaka tracker with extra-payment simulator | Built | Built |
| S | Instalment calendar with Hijri dates | Built | Built |
| C | Late-payment charity handling | Not built; the demo states no late fee | Same |
| S | Prayer-aware quiet window (demo times; fraud alerts always pass) | Built | Built |
| C | Prayer times widget, Qibla, Friday banner | Not built | Not built |
| C | Family space, joint approvals | Not built | Not built |

## Portal and interaction

| P | Feature | Status |
|---|---|---|
| M | Workspace panes, sticky tables, tabular figures (web) | Built, with a top bar rather than the proposed left rail |
| M | Printable profit statement and Zakat summary (web) | Built |
| S | Keyboard: `/` searches history, command palette (web) | Built; `g` shortcuts and a `?` overlay not built |
| S | CSV export (web) | Built |
| C | Pair-with-phone sign-in | Not built |
| M | Empty, loading, offline and failure states | Built |
| M | Light and dark themes, larger text | Built |
| S | Haptics (mobile), reduce motion (both) | Built |
| S | Search across accounts, payees and pages | Web command palette; not on mobile |
| C | Seasonal themes | Not built |

## Deliberately left out

Prayer-time and Qibla widgets, Quran or mosque finder, prize-linked savings, "spending purity" scores, public giving
streaks or badges, crescent and mosque clip art, AI "mufti" chat, a live gold ticker, and hard-coded nisab or profit
rates presented as real.

## Open questions for the bank

- The real contract mix and the fields an app may show for profit statements, Murabaha and Musharaka.
- Whether a late-payment charity policy applies.
- Which Zakat channels and organisations would be suitable.
- Which languages the current app offers.
