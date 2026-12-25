# Architecture

Unofficial redesign concept. Demo data only.

Two front ends, a Flutter app (`apps/mobile`) and a React portal (`apps/web`), share design tokens, a mock dataset,
contract explainer copy and fonts from `shared/`. There is no server.

```mermaid
flowchart TD
  S["shared/<br/>tokens, mock data, copy, fonts"]
  subgraph App["Each app"]
    F["features (screens)"] --> D["design (components, tokens, motion)"]
    F --> R["BankingRepository (interface)"]
    F --> P["domain (pure rules and maths)"]
    R --> P
    R --> M["MockBankingRepository"]
  end
  S --> App
  R -.-> A["Bank APIs (not built)"]
```

## Layers

| Layer | Holds | Rules |
|---|---|---|
| `domain/` | Money, dates, Hijri, share maths, zakat, schedules, limits, models | No UI and no I/O |
| `data/` | `BankingRepository` and `MockBankingRepository` | Screens never read the mock JSON |
| `design/` | Tokens, theme, type, motion, components | Features do not hard-code colours |
| `features/` | One folder per feature | State and layout; maths lives in `domain/` |

The web app also has `app/` (shell, route registry, preferences, session) and `i18n/`. The mobile app has `app/`
(`AppState`, routes), `l10n/` and `debug/` (screenshot states, debug builds only).

## Money

Money is always an integer number of minor units (LKR cents), in the data and in every calculation. Formatting to
`LKR 1,486,935.42` happens at the edge. Ratios and rates are integers too (percentages and basis points).
`shared/finance.mjs` is the reference implementation of profit, Diminishing Musharaka, Murabaha, nisab and round-up
arithmetic; `shared/SCHEMA.md` lists every field, unit and invariant, and `shared/validate-mock.mjs` checks them.

"Today" is the `now` value in the mock data (24 Dec 2026, 09:30 Colombo), not the system clock.

## Repository interface

| | Web | Mobile |
|---|---|---|
| Interface | `apps/web/src/data/BankingRepository.ts` | `apps/mobile/lib/data/banking_repository.dart` |
| Mock | `MockBankingRepository.ts`, loaded on first use by `lazyRepository.ts` | `mock_banking_repository.dart`, loaded at start-up |
| Reads | Every method returns a promise; screens use `useQuery` and `useMutation` | Synchronous getters over a loaded snapshot; the repository is a `ChangeNotifier` |
| Writes | Promises | Futures |

Both mocks add latency, keep changes in memory, and can simulate failure, offline and an "unknown result" transfer.
Money movements take an idempotency key, so a retry cannot pay twice.

## Connecting a real backend

1. **Implement the interface.** On the web, write an HTTP implementation of `BankingRepository` and supply it where
   `createLazyMockRepository()` is used. On mobile, extend `BankingRepository` and pass it to `AppState` in
   `lib/main.dart` in place of `MockBankingRepository()`.
2. **Mind the mobile read model.** Because reads are synchronous, a real mobile implementation must fetch into a
   local cache in `load()` and `refresh()` and notify listeners. Large histories would need paging added to the interface.
3. **Keep money as integer minor units** across the API. Do not send floating-point amounts.
4. **Keep the idempotency contract** and return an explicit "unknown" outcome when the result cannot be confirmed.
5. **Move rules to the server.** Limits, fees, rails, OTP thresholds and profit figures are computed or invented on the
   client here. A real service must own and enforce them.
6. **Add what the mock does not have:** real authentication, session and device binding, secure storage, certificate
   handling, audit logging, and server-supplied translations for data-sourced text (names, descriptions, notices).
7. **Remove demo behaviour:** demo credentials on the sign-in screens, the web `?sim=` and `?idle=` switches and
   `window.__repo`, and the magic amounts listed in the app READMEs.

The mock has not been run against any real API, so treat the interface as a starting point rather than a contract.
