# Amãna Bank web portal (unofficial concept)

An **unofficial redesign concept**. Demo data only; not affiliated with Amãna Bank PLC. React 19 and TypeScript,
built with Vite. Design direction: [direction.md](../../docs/design/direction.md). How it fits together:
[architecture.md](../../docs/architecture.md).

## Run

Needs Node 22 or newer.

```sh
cd apps/web
npm install
npm run dev          # http://localhost:5173 (copies ../../shared first)
```

Demo sign-in: `demo` / `demo1234`, one-time code `123456`.

| Command | What it does |
|---|---|
| `npm run typecheck`, `npm run lint` | Static checks |
| `npm test` | Unit and component tests (Vitest) |
| `npm run build` | Sync, licence list, type check, production build |
| `npx playwright install chromium` | Once, before the first end-to-end run |
| `npm run e2e` | Playwright with axe, against a preview on port 4173 |
| `npm run shots` | Rewrites the web images in `docs/screenshots`; needs a preview on port 4173 |

Demo switches: `?sim=slow|fast|fail|offline`, `?idle=<ms>` (idle timeout); `window.__repo` exposes the mock
repository. In Pay, LKR 4,444.44 gives an unknown result and LKR 6,666.66 fails; a one-time code is asked from
LKR 100,000.

## Structure

```
src/domain/     pure TypeScript: money, Hijri, dates, share, zakat, schedules, rules, models
src/data/       BankingRepository (interface), MockBankingRepository, lazy loader, query layer
src/design/     components and CSS modules; exported from index.ts
src/app/        shell, route registry (routes.tsx), preferences, session, error boundary
src/features/   one folder per feature; pages are lazy routes
src/i18n/       English, Sinhala and Tamil dictionaries (Sinhala and Tamil are unreviewed drafts)
src/shared/     copied from ../../shared by `npm run sync`; do not edit
```

Screens call `useQuery` and `useMutation` over `useRepo()` and never read the JSON. Design tokens become CSS variables
through the `virtual:tokens.css` module. A test fails if a Sinhala or Tamil key is missing.

A Content Security Policy is added to production builds. No CDN or CSS framework is used.

## Dependencies

Runtime: React, React DOM, React Router, `motion` (MIT), `lucide-react` (ISC). Fonts are self-hosted (OFL 1.1).
The full list with versions and licences is generated into [THIRD_PARTY.md](THIRD_PARTY.md).
