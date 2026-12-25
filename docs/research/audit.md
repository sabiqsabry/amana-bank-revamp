# Audit — Amana Bank PLC digital banking: apps, web portals, website (UNOFFICIAL concept)

Researched 2026-12-24. Severity: **S1** blocks money or access / security harm; **S2** serious friction or accessibility failure; **S3** moderate; **S4** polish.

**Limits of this audit:** no login, no account, no live app run. Evidence is (a) the iTunes lookup API and the Google Play listing page, (b) six + nine App Store marketing screenshots (device mockups with demo data), (c) the three public Google Play reviews that rendered without JavaScript, (d) the public sign-in shell and static bundles of the web portals, fetched read-only with `curl` (no form submission, no probing), (e) the public website HTML and the bank's own Key Fact Document (22 Jul 2026). Contrast ratios are measured from pixels or CSS and are labelled as such; nothing here is a full WCAG conformance test, and no screen-reader or device testing was done. Where I could not resolve something, it is in section I.

## 0. The ecosystem at a glance

| Channel | What it is | Evidence |
|---|---|---|
| **"Amãna Bank" / "Your Bank" app** (retail mobile banking) | iOS id `1562181881`, bundle `com.amana.omnibk`, v3.2.0.54.14, updated 2026-08-19, 86 ratings, **2.92★** (LK). Play id `lk.amanabank.onlinebanking`, **2.9★ / 1.02K reviews, 100K+ downloads, updated 11 Aug 2026**, 12+ | [iTunes lookup](https://itunes.apple.com/lookup?id=1562181881&country=lk); [Play LK](https://play.google.com/store/apps/details?id=lk.amanabank.onlinebanking&hl=en&gl=LK) |
| **Amãna Bank Connect** (pre-login info / onboarding hub) | iOS id `6748635818`, v1.0.7, updated 2026-06-19, 4 ratings (5.0). Play `com.mobile.amanabank.amanaconnect`, **3.8★ / 36 reviews, 10K+, updated 11 Mar 2026** | [iTunes lookup](https://itunes.apple.com/lookup?id=6748635818&country=lk); [Play](https://play.google.com/store/apps/details?id=com.mobile.amanabank.amanaconnect&hl=en&gl=LK) |
| **Personal web portal** ("Omni Channel") | `https://onlinebanking.amanabank.lk/omni_web_portal/#/omni-login` | linked from [amanabank.lk](https://www.amanabank.lk/) header "Online Banking → Personal" |
| **Business web portal** ("AMANA Business") | `https://ebanking.amanabank.lk/Connect/Login?t=2` — a different product, different stack | same header, "Business" |
| **WhatsApp Banking** | +94 70 775 6756; balances, facilities, links, offers; OTP by SMS | [bank page](https://www.amanabank.lk/amana-bank-whatsapp-banking.html); [FT, 27 Feb 2025](https://www.ft.lk/sri_lanka_adapts_digital_economy/Amana-Bank-elevates-Digital-Banking-experience-for-greater-convenience/10598-773554) |
| **eOnboarding** | `onboarding.amanabank.lk`, video-call ID check | FT article above; [bank page](https://www.amanabank.lk/amana-bank-digital-onboarding.html) |
| Also | Gold safekeeping portal, e-statement portal (links in footer), Pay&Go deposit kiosks (1000+ points claimed) | [home](https://www.amanabank.lk/), [Pay&Go](https://www.amanabank.lk/pay-and-go.html) |

Not Amana Bank PLC (Sri Lanka), excluded: "Amana Bank App" (id `1573709739`, seller "AMANA BANK LIMITED") and "AmanaPay" (id `1615574188`) surfaced in the same App Store search; I did not confirm their country, but the Sri Lankan bank's own site only links the two apps above. "Amana Takaful Insurance App" is a separate insurer.

Observation: the app and the personal web portal share an "omni" code base (the portal's HTML title is "Omni Channel", its markup loads `cordova.js`, the app bundle id is `com.amana.omnibk`). That the app is a Cordova/Ionic-style wrapper of the same web app is my **inference**, not confirmed.

## A. Access and reliability (reported by customers)

Sample is small: the Play page rendered 3 reviews, the Apple LK review feed returned **0 entries** for this app in LK, US, GB, AU, AE, SG and IN on 2026-12-24. Treat as anecdote; the rating distribution is the stronger signal.

**Play rating distribution (LK, 24 Dec 2026):** 5★ 401 · 4★ 60 · 3★ 49 · 2★ 69 · 1★ 421. That is a polarised split: about 42% one-star, about 40% five-star. Apple LK shows 2.92 from 86 ratings.

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| A1 | S1 | App will not load / stuck on the loading screen, including after reinstall, other device and other network | Play review 20 Dec 2026: "now I need to transfer money but the app doesn't even open … just stays in the initial loading screen forever"; Play review 20 Dec 2026: "this app is not loading at all most of the time"; Play review 17 Dec 2026: "The app keeps loading and doesn't allow me to log in" | Offline-tolerant shell; visible startup state with timeout and "try again / status / call" options; remote status banner |
| A2 | S1 | Account locks repeatedly; support only "unlocks temporarily" | Play review 17 Dec 2026 (21 people marked helpful): "they only unlock my account temporarily. The next time I try to log in, it gets locked again" | Say why the account locked; show attempts left; self-service unlock with biometrics + OTP; escalate repeat locks to a human with a case number |
| A3 | S2 | No response to complaints; users feel unheard | Play review 20 Dec 2026: "no replies from the team". Contrast: the bank did reply to one 2022 review (22 Sep 2022) with an email address only | In-app "report a problem" that attaches device/version and gives a reference; public reply SLA |
| A4 | S2 | Username-already-in-use during registration | Bank reply on Play, 22 Sep 2022 ("the user name that you are entering may be already in use") — shows registration confusion existed; no recent corroboration | Real-time username availability, clear error copy |
| A5 | S2 | Self-registration needs a registered mobile **and** email; email can only be registered by phone call, mobile only by branch visit; joint accounts have a separate path | [Key Fact Document](https://www.amanabank.lk/pdf/key-fact-documents/kfd2026/key-fact-document---digital-products.pdf) p.1 (v1.1, 22 Jul 2026); [online-banking page](https://www.amanabank.lk/online-banking.html) | Tell users before they download what they need; eKYC update of contact details inside Connect/onboarding |

## B. Mobile app screens (from the App Store screenshots)

Screens: 1 login, 2 home, 3 Bill Payments, 4 Fund Transfers, 5 Beneficiary Management, 6 Other Services. Files in `docs/research/current-look/` (see `SOURCE.txt`). These are marketing frames, so spacing and sizes are approximate.

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| B1 | S2 | Home is a menu of 5 large tiles (My Accounts, My Facilities, Transfers, Bill Payments, Other Services). **No balance, no recent activity, no quick action** on first screen | mobile-2 | Overview: balances (hideable), recent transactions, Pay / Transfer / Scan actions |
| B2 | S2 | Promo banners sit between the header and the task, inside money flows: "Visa Debit Card Offers" on home, a home-finance ad on Bill Payments, an OrphanCare appeal ("Help save an Orphan…") on Transfers, Beneficiaries and Other Services. Banner is the same size on every screen | mobile-2, 3, 4, 6 | No marketing inside transactional screens; one dismissible slot on home |
| B3 | S2 | Beneficiary list shows **full account numbers**; every row's nickname reads "Add Nickname", so payees are told apart by name + number only; fields set in ~8–9 px type in the frame; "More ⌄" hides detail | mobile-5 | Nickname required at creation; mask to last 4; avatar/initials; 16 px min body |
| B4 | S2 | Menu depth: Transfers → five tiles (Own, Within Amana, Other Bank, Beneficiary Mgmt, Scheduled). User must choose the *type* of transfer before the *person* | mobile-4 | Start from payee or amount; infer rail (own / Amana / other bank); show fee and arrival |
| B5 | S3 | "Other Services" holds only **Open Term Investment** and **Branch Locator**, i.e. a catch-all with two items | mobile-6 | Move to Invest and Help; no "Other" bucket |
| B6 | S3 | Login: the *"Remember Me"* toggle and a fingerprint icon share a sparse dark card; "Forgot Password & Username" and "Sign Up For Online Banking" are small text links; headline says "Welcome to **Your Bank**" – the brand name Amana is absent from the sign-in card (appears small at the bottom) | mobile-1 | Brand on the sign-in screen; biometrics as the primary action when enrolled |
| B7 | S2 | Contrast, measured by sampling pixels in the screenshots (approximate because frames are scaled): LOGIN label ≈ `#FAF8FB` on `#9D67AC` = **4.00:1** (fails 1.4.3 for small text); "Forgot Password…" ≈ 5.08:1, placeholder ≈ 5.18:1, home tile labels ≈ 6.2:1, last-login line ≈ 7.0:1 (pass). So the dark-purple scheme is mostly legible; the main button is the failure | mobile-1, 2 | Button colour that gives ≥ 4.5:1 with white text (e.g. a deeper purple); check every state |
| B8 | S3 | Icon-only items: bell, hamburger FAB (bottom right, overlaps content), profile avatar | mobile-2…6 | Labelled nav; bottom tab bar |
| B9 | S3 | The product calls itself "Your Bank" in-app, "Amãna Bank" in stores (with the *ã*), "Online Banking" on the web and "Omni Channel" in the portal title. Searching "Amana bank" on the Play Store lists the app under "Amãna Bank" | listings, portal title | One name and one icon across all channels; ASCII-safe store name or keywords |
| B10 | S4 | The "last login" lines in the frames appear to read 25/07/2022 (small text, my reading), suggesting the listing screenshots were captured in 2022 | mobile-2…6 | Refresh screenshots with releases |

### Amãna Bank Connect (9 screenshots, connect-1…9)
Connect is a light, white-and-purple app that is visibly a different design from the dark "Your Bank" app. Home has four cards (Why Amana?, Open an Account, Retail Online Banking, Corporate Online Banking) and a list (Debit Card Offers, Get Financing Support, WhatsApp Banking). Its "Open an Account Online" path opens the web onboarding (`onboarding.amanabank.lk`) in an in-app browser (connect-4). Its "Retail Online Banking" item is a link out to the web portal, not to the other app, per the store description ("Seamlessly access the online banking web portal").

| # | Sev | Problem | Redesign response |
|---|---|---|---|
| B11 | S2 | Two separate apps for one customer: sign-in is in one, branch locator / offers / onboarding / WhatsApp link in the other; Connect's "Online Banking" sends users to a browser portal rather than into the banking app. The two apps look unrelated | One app with a pre-login home (locator, rates, offers, open account) and a signed-in mode |
| B12 | S3 | Connect's open-account step hands off to a web form inside a browser sheet (connect-4) | Native, resumable onboarding steps |

## C. Web portals (public sign-in pages)

### C1. Personal portal (`onlinebanking.amanabank.lk/omni_web_portal/`)

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| C1.1 | S2 | **Zoom is disabled** on the sign-in shell | `<meta name="viewport" … minimum-scale=1.0, maximum-scale=1.0, user-scalable=no>` in the served `index.html` (fetched 24 Dec 2026, `Last-Modified` 6 Mar 2025). Conflicts with WCAG 1.4.4 Resize Text | Never block zoom |
| C1.2 | S2 | **~8.0 MB of JavaScript/CSS, uncompressed.** `main-es2015…js` is 7,460,012 bytes; the other bundles add ≈0.56 MB (total ≈ 8,019,694 bytes). A request with `Accept-Encoding: gzip` returned the same byte count, so I observed **no compression**. Arithmetic only: ≈ 8 MB is ≈ 40 s at 1.6 Mbit/s before anything renders | Per-bundle sizes via `curl` 24 Dec 2026 | Enable gzip/brotli (a 7 MB bundle typically shrinks several-fold), lazy-load routes, split the bundle; budget ≤ 300 KB before login |
| C1.3 | S2 | Page is an empty `<app-root>` until JavaScript runs; title is the generic **"Omni Channel"**; no `<noscript>` message | `index.html` | Meaningful title/landmarks; fallback message |
| C1.4 | S3 | Third-party calls from the sign-in shell: Google Fonts (Roboto) and Google Material Icons stylesheets (render-blocking `<link>`s) | `index.html` | Self-host fonts; fewer requests |
| C1.5 | S2 | Password field is configured `autocomplete: 'new-password'` in the shipped bundle, i.e. a hint that tells browsers/password managers this is a *new* password, not a saved one. The username field also sets an `autocomplete` value I could not decode (the bundle is string-obfuscated). Input handlers call a `preventInput` routine on several events; I could **not** tell whether that blocks paste | literal `'autocomplete':'new-password'` next to `labelKey:'password_key'` in `main-es2015…js` | `username` / `current-password`; allow paste ([WCAG 3.3.8](https://www.w3.org/WAI/WCAG22/Understanding/accessible-authentication-minimum.html)) |
| C1.6 | S3 | Fields use a `labelKey` **and** a `placeHolder` that for the password is the same translation key (`password_key`), so label and hint are duplicated or the label is only a floating placeholder. Not rendered, so unverified | bundle config | Persistent visible label; hint text separate |
| C1.7 | S3 | Hybrid-app leftovers on the web: `cordova.js` is referenced; it 404s on the web host (checked 24 Dec 2026), `apple-mobile-web-app-capable` meta present | `index.html`; curl | Clean web build |
| C1.10 | S4 | `lang="en"` is set; there is no Sinhala/Tamil toggle visible in the shell (the app bundle contains many locale strings, but whether sign-in is offered in Sinhala/Tamil is unverified) | `index.html` | Trilingual sign-in (the WhatsApp channel already is) |

### C2. Business portal (`ebanking.amanabank.lk/Connect/Login?t=2`, "AMANA Business")

Server-rendered HTML (8,843 bytes) from an older JSP-style stack (comment `v. 13.5.0.474.593.0`).

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| C2.1 | S2 | `<form autocomplete="off">` and `autocomplete="off"` on Corporate ID, User Name and Password | page source | Allow password managers |
| C2.2 | S2 | No `<label>` elements; the three fields are identified only by `placeholder` ("Corporate ID", "User Name", "Password") plus a non-standard `label="…"` attribute that assistive tech ignores | page source | Real `<label for>` |
| C2.3 | S2 | `<html dir="ltr">` has **no `lang` attribute** (WCAG 3.1.1) | page source | Set `lang` |
| C2.4 | S3 | Right-click is disabled (`oncontextmenu="return false"`), and a script swallows F12 and Ctrl+Shift+I. That does not stop anyone; it only blocks users (copy/paste, accessibility tools) | page source | Remove |
| C2.5 | S3 | The Login control is `<input type="button">` with inline `onclick`; Enter is handled by `submitenter()` script. An on-screen keyboard script/CSS is included | page source | Real `<button type="submit">` |
| C2.6 | S3 | Deprecated `<marquee>` news ticker that is **empty** (three blank `<strong>` tags); empty `latest-news` div | page source | Remove or use a static notice |
| C2.8 | S3 | Encoding conflict: HTTP header `charset=windows-1256` vs `<meta http-equiv="content-type" content="…ISO-8859-1">`. Placeholder `<meta name="description" content="this is my page">` and keywords `keyword1,keyword2,keyword3` ship in production | headers / page source | Clean up |
| C2.10 | S2 | Viewport is `width=device-width, initial-scale=1` (zoom allowed; good). Bootstrap 3 responsive classes in the markup suggest mobile layout, **not tested** | page source | — |

### C3. Where the portals leave the customer
Business and personal sign-in are two unrelated looks and URLs; the website header presents them as "Online Banking → Personal / Business", and "REGISTER" goes to `online-banking.html#newUser`, which tells the user to register **in the app**. A person who wants the web portal and has no app installed is routed through the app first.

## D. Public website (amanabank.lk): digital-banking entry points

Site HTML is 81 KB raw, 15 KB gzipped for the home page; Cloudflare in front; 34 images on the home page, all with `alt` (none missing). Fine fundamentals; a "Skip to main content" link and A- / A / A+ text-size buttons are present, and a [UserWay](https://cdn.userway.org) accessibility overlay script loads on every page checked.

| # | Sev | Problem | Evidence | Redesign response |
|---|---|---|---|---|
| D1 | S2 | **Digital entry points are scattered**: header "Online Banking → Personal / Business" + "REGISTER"; footer "Access to mobile App"; "Amana Bank Connect"; "WhatsApp Banking"; "Digital Onboarding"; "Gold Safe Keeping Portal"; e-statement portal; an extra `digital-services.html` that rendered only footer content when fetched. A visitor must choose between ≥ 6 doors | [home](https://www.amanabank.lk/) link inventory, 24 Dec 2026 | One "Digital banking" hub: sign in, register, download, WhatsApp, onboarding |
| D2 | S2 | Rates pages show **profit-sharing ratios** only (e.g. Savings 30:70 customer:bank; 1-year term, monthly, 60:40; 2-year term, maturity, 70:30), with a separate "Past Profits Paid" link. There is no single "indicative annual rate" figure on the page | [local-currency ratios](https://www.amanabank.lk/profit-sharing-ratios/local-currency-accounts.html) | Pair each ratio with the last paid annualised profit; month-stamped |
| D3 | S3 | Investment Profit Calculator: account list includes "**24 Months Term Investment only on app**" and "18 Months … only on app"; an "Apply Now" lead form (name, email, phone, ID No., branch) sits on the same page. The amount field is placeholder-only (no `<label for>` for `#amount`; 13 `<label>` tags exist but none use `for` — whether they wrap inputs I did not check) | [calculator](https://www.amanabank.lk/profit-calculator.html) | Labelled fields; money format; clear app-only products |
| D4 | S3 | Financing calculators exist per product (vehicle, home, easy payment, education, bike/three-wheel): five+ separate URLs | sitemap | One financing calculator with product selector |
| D5 | S3 | Stale content: the e-statement page still shows a "Ladies Shopping Bonanza" promotion dated **1–28 Feb 2021** | [e-statement page](https://www.amanabank.lk/register-for-e-statement.html) | Retire dated promos |
| D6 | S3 | Branch page uses a `<select id="location-list">` and Google-Maps direction links; page text mentions ATM once. ATMs / self-banking centres are separate pages. I did not verify a map or "near me" feature | [branches](https://www.amanabank.lk/branch-network/branches.html) | Single locator: branches, ATMs, CDMs, Pay&Go; open-now; near me |
| D8 | S3 | Self-service requests are routed through the "Message to Bank" **email** feature: balance/tax confirmations, debit/credit advices, bank statements, cheque books, card activate/deactivate, limits, ATM PIN, FX-transactions switch, term-investment placement/withdrawal | [online-banking page](https://www.amanabank.lk/online-banking.html) | Native self-service for card controls and statements |
| D9 | S4 | Shariah content: a [Sharia Supervisory Council](https://www.amanabank.lk/about-us/sharia-supervisory-council.html) page, and "Our Model" under Knowledge Centre. I did not find per-product contract explainers (Wakalah/Mudarabah etc.) on product pages; not exhaustively searched | sitemap, home nav | Add "How this account works" with contract, ratio and Shariah-board note, at the point of choosing |

## E. Features vs expectation

"Listed" means in the app-store description, the Key Fact Document or the website. Absence from a listing is not proof the feature is absent.

| Feature | Status | Source |
|---|---|---|
| Own / within-bank / other-bank transfers, scheduled, beneficiaries | Present | App screens 4, 5 |
| Bill payment (favourites, one-time, report) | Present | App screen 3 |
| Standing orders | Listed | Store listing; KFD |
| Open term investment in app | Present | App screen 6; calculator "only on app" |
| Open account online (new customers) | Present (web onboarding, video KYC) | Connect; FT 2025 |
| Branch locator | Present in both apps (Connect and "Other Services") | listings |
| Share / download transaction confirmations | Listed | listing |
| Bank statements | **By "Message to Bank" email**; e-statement registration form on web | online-banking page; register page |
| Card controls (freeze, limits, foreign use, PIN) | **Not listed as in-app controls**; routed through "Message to Bank" | online-banking page |
| QR pay (LankaQR) | **Not listed** anywhere I read | listings, KFD, website |
| Biometric login, OTP | Listed | listing |
| Profit-rate / tax certificates | "Balance / Tax Confirmations" by message; no certificate centre found | online-banking page |
| Zakat calculator | **Not found** (no URL in the 2,041-URL sitemap, no mention on the home page) | sitemap |
| Remittance | **Inbound only** via partners (Ria, Western Union, LMT, Al Zaman, Ceylon Exchange, Lulu, Maldives Islamic Bank); no in-app remittance listed | [remittance page](https://www.amanabank.lk/personal/remittance/) |
| Chat support | **No chat**; phone (24×7 Customer Solutions Centre, 011 7 756 756), email, WhatsApp Banking (menu bot: balance, facilities, links, offers), Connect "call us" | KFD; WhatsApp page |
| Financial wellness | "FinFit" score in Knowledge Centre | [home](https://www.amanabank.lk/) news item |
| Trilingual (EN/SI/TA) | Website: yes; WhatsApp: yes; app/portal: unverified | pages |

## F. Content accuracy

| # | Sev | Problem | Evidence | Response |
|---|---|---|---|---|
| F1 | S3 | Store descriptions say "Open new accounts"; the screen under that heading (screenshot 6) offers **Open Term Investment** and **Branch Locator**, not account opening; the "Open an Account" journey is in Connect | listing vs mobile-6 | Align copy with screens |
| F2 | S4 | Play "What's new" for v3.2 says only "SSL certification renewal" (also the iOS release note on 2026-08-19); no change log users can act on | listings | Real release notes |
| F3 | S4 | The Play listing declares "Data can't be deleted" and shows the developer contact as an individual-looking staff email address rather than a role mailbox; the support mailbox is separate (`ebankingcentre@amana.lk`) | Play LK page | Use a role mailbox as the developer contact |

## G. Accessibility verdicts (what I could actually measure)

| Item | Verdict | Basis |
|---|---|---|
| Personal portal zoom | **Fails** 1.4.4 intent | viewport meta |
| Business portal lang | **Fails** 3.1.1 | no `lang` on `<html>` |
| Business portal labels | **Fails** 1.3.1 / 3.3.2 (placeholder-only) | markup |
| App LOGIN button | **Fails** 1.4.3 (4.00:1) for small text | pixel sample, approximate |
| App other sampled text | Passes 1.4.3 (5.08–7.0:1) | pixel sample, approximate |
| Password managers / paste | Business: autofill off → 3.3.8 risk; personal: `new-password`, paste unverified | markup, bundle |
| Website images | All 34 home images have `alt` (presence only, not quality) | markup |
| Website skip link, text resize | Present | markup |
| Touch-target size, focus order, screen-reader behaviour | **Not measured** | — |

## H. What to fix — prioritised for a designer

1. **Make sign-in dependable (A1, A2).** Loading/error states with a timeout and a way out; explain locks; self-service unlock. This is where the one-star reviews are.
2. **One app, one name** (B9, B11): merge "Your Bank" and Connect into a single app with a pre-login home and a signed-in home; sign-in card branded Amana; biometrics first.
3. **Signed-in home with substance** (B1): balances (hideable), recent activity, three primary actions; kill the 5-tile menu.
4. **No banners in money flows** (B2); one promo slot on home.
5. **Transfer from the payee, not the rail** (B4, B3): nickname required, masked accounts, fee and arrival time shown up front.
6. **Self-service for cards and statements** (D8, section E): freeze, limits, foreign-use switch, PIN, statement and certificate download instead of "email the bank".
7. **Add the missing expected features** (section E): LankaQR scan/pay, Zakat calculator, profit certificate, in-app chat or at least a message thread with a reference number.
8. **Portal fundamentals** (C1.1, C1.2, C2.1–C2.3, C2.5): allow zoom, compress and split the bundle, labels, `lang`, password-manager support, remove right-click and devtools blocking.
9. **One digital hub on the website** (D1): one page for sign-in, register, download, WhatsApp, onboarding; unify the two portals' look.
10. **Rates with context** (D2, D3, D5): ratio plus last paid rate, dated; label calculator fields; retire the 2021 promo.
11. **Fix the 4.00:1 primary button** (B7) and verify all states.

## I. What I could NOT verify

- Any signed-in screen. The screenshots are marketing frames; the real app may differ, and features not listed (QR pay, card controls) might exist.
- Apple LK written reviews: the RSS returned zero entries in 7 storefronts. Play: only 3 reviews rendered without JavaScript, plus the rating histogram. No clustering beyond these.
- Whether paste is blocked on the personal portal's fields (bundle is obfuscated), and the username field's `autocomplete` value.
- Rendered colours, font sizes and layout of both portals (not rendered; the personal portal's theme CSS under `assets/branding/` was not fetched). The in-app contrast figures come from scaled screenshot pixels.
- Whether the app is a Cordova/Ionic wrapper of the web portal (inference only).
- Session timeout length, device-binding rules, OTP delivery times, transfer limits and fees (limits are not in the KFD; fees are in the [tariff page](https://www.amanabank.lk/tariff-services.html), which I did not parse).
- ATM finder behaviour and whether a map/near-me exists.
- Whether Sinhala/Tamil are available in the app and personal portal.
- Whether any Zakat tool or product-level Shariah explainer exists in page bodies I did not read (I searched the sitemap URL list and the home page text only).
- Apps with similar names (ids `1573709739`, `1615574188`): country and ownership not confirmed; excluded.
- Business-portal contrast and mobile layout.
