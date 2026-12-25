# Amãna Bank PLC — Brand Identity (as observed)
*Research date 2026-12-24. UNOFFICIAL redesign-concept research; no affiliation. Source copies of the bank's assets are kept locally and not committed.*
Confidence: **H** = read from official CSS/pixels; **M** = inferred; **?** = unknown.

## 1. Logo
| Item | Finding | Conf. |
|---|---|---|
| Current website logo | White wordmark **"Amãna Bank"** on solid purple rectangle, 776×177 JPEG (`amana-logo-new-purple.jpg`, in site header, folder `home-page-revamp-2023`). Heavy bold **Times-like serif**; note the **tilde/macron over the first "ã"** (Amãna). No symbol, no calligraphy. | H |
| Legacy logo | `main-logo.png` (208×62): white panel, **green** rectangle with white serif "Amãna Bank", a **round white rosette/medallion (8-fold floral/star motif – Islamic-geometric flavour)** on the right, and tagline **"It's *Your* Bank"** beneath (italic "Your"). Still referenced in site CSS (26 refs in `home-page-revamp.css`, 6 in `theme.css`), probably for print/legacy sections. | H (existence), M (current usage) |
| Format | Only **bitmaps** available (PNG/JPG). No SVG found. Vector master unknown. | H |
| Sub-brands | FinFit (100×100 PNG icon), GovPay, Amãna Collect, Express Cash, Amana Kids/Teen, Prestige, Vantage, Expat Gold, BusinessPlus — names only; no unified sub-brand system seen. | M |
| Arabic calligraphy | None observed in logo/icon. | M |

## 2. Colour palette
| Role | Hex | How obtained | Conf. |
|---|---|---|---|
| **Primary purple** | `#662D91` | Most frequent brand colour in `theme.css` (59×) and `home-page-revamp.css` (46×), https://www.amanabank.lk/css/theme.css | H |
| Purple (logo pixels) | `#652D90` | Dominant pixel (115,901 px) of header logo JPEG & app icon (PIL pixel count); = #662D91 within JPEG error | H |
| Purple alt/hover | `#683A93`, `#683894`, `#713B9B`, `#7D50A5`, `#764E9A` | CSS counts (theme/revamp) | H |
| Purple tint | `#B29DC4`, `#E0D5E9` | CSS (theme.css 10×; revamp 4×) | H |
| **Legacy green** | `#005941` | Dominant pixel of `main-logo.png` (6,973 px); also 22× in theme.css, 14× in revamp.css, 9× in minified site CSS (success/accents) | H |
| Legacy logo text | `#231F20` | pixel of main-logo.png | H |
| Gold/amber accent | `#FFBC00` | 4× theme.css (usage unknown) | M |
| Neutrals | `#686868`, `#4B4B4B`, `#333333`, `#EDEDED`, `#F7F7F7`, `#C7C7C7`, `#6C6C6C`, `#858585`, `#000`, `#FFF` | CSS counts | H |
| Alert red / info blue | `#BB0000`, `#2A79BE`, `#00ACED` (Twitter blue) | minified site CSS | M |
| App icon background | `#652D90` flat with faint white **network/constellation line pattern** | pixel sampling of iOS icon 512px | H |
**Not Amana:** the second iOS listing "Amana Bank App" (id1573709739, publisher "AMANA BANK LIMITED", crimson `#850037` + black icon, 0 ratings) is a different style; treat as unrelated/unverified.
Theme-color meta tag: none found. Android icon / Play Store colours: **? (Play listing not fetchable)**.

## 3. Typography
| Surface | Font | Evidence | Conf. |
|---|---|---|---|
| Website body/headings | **Montserrat** (400/500/700) with `sans-serif` fallback; **Prata** (serif display) also loaded | `<link fonts.googleapis.com/css?family=Montserrat:400,500,700|Prata>`; `font-family:'Montserrat'` 19× in theme.css | H |
| Revamped home page | `bahnschrift` (Windows system font, no webfont → falls back on Mac/mobile); 'Roboto Light' once | `home-page-revamp.css` (16 refs) | H |
| Icons | `icomoon` (custom `amana-icomoon.css`), FontAwesome | CSS | H |
| Logo | Bold Times-like serif (custom wordmark) | image | M |
| Mobile app icon | Geometric sans (Poppins-like) "Your Bank / By Amãna Bank" | visual only | M (guess) |
| Sinhala / Tamil | **No Sinhala/Tamil webfont declared** → relies on OS fallback (Iskoola Pota/Nirmala/Noto). Site has `/si/` & `/ta/` paths, language switch (த in header), and CSS comment "font-size removed due to font being too big compared to english" (Sinhala/Tamil sized separately). Body font-size forced to 16px. | H |
| Accessibility | A- / A / A+ text-size control in header | H |
| Print | Not found. **?** |

## 4. Tone of voice & taglines
- Taglines: **"Your Bank"** (app name "Your Bank", Online Banking "'Your Bank' Internet & Mobile Banking"; app icon "Your Bank by Amãna Bank"); legacy **"It's Your Bank"**; mission line **"Enabling Growth and Enriching Lives"**; banner slogans "Colour your child's future. Start saving today." / "Beyond Age, there's living" / "Smart for Teens, Secure for Parents!" / "Enabling One, Enriching Many" / "Your Bank is now where you are!" (all from product pages).
- Recurring vocabulary: **"people friendly"** (used as the Islamic-bank differentiator: "How People Friendly Savings Works"), "fair", "ethical", "responsible", "peace of mind", "no hidden charges". Source: https://www.amanabank.lk/knowledge-center/our-model.html
- Values page ("We believe… one should not gain at the expense of another"): https://www.amanabank.lk/about-us/our-values.html
- Voice: warm, second-person, plain English, faith-adjacent but inclusive (not overtly religious on marketing pages); product contract names (Ijarah, Murabaha) appear in parentheses after the plain name.
- Vision: "admired leader in providing equitable financial solutions, not limited to numerics…" https://www.amanabank.lk/about-us/vision-mission.html

## 5. Photography / illustration / motifs
- Home page banners are `.webp/.jpg` lifestyle photos (expat family, kids, prestige customers, safety-deposit) — filenames in https://www.amanabank.lk/ . Style: warm real-people stock/campaign photography, purple overlays. **Detailed visual audit not done (images not individually viewed) → ?**
- Motifs observed: purple solid blocks; faint polygon/network lines in app icon; rosette (legacy logo). **No evidence of a systematic Islamic-geometry pattern or calligraphy in the current brand.** Opportunity for the redesign, not a replication.
- Published brand guidelines: **none found** (searched site; no brand-book link). **?**

## 6. Background
| Fact | Value | Source |
|---|---|---|
| Legal | Amãna Bank PLC, Reg. PB 3618 PQ, incorporated **Feb 2009** (Wikipedia: 5 Feb 2009), licensed by CBSL; public quoted (CSE). Commenced ops ~2010 (commonly stated; **not confirmed here**) | https://www.amanabank.lk/about-us/corporate-information.html |
| Positioning | "first and only Licensed Commercial Bank in Sri Lanka to conduct all its operations under Islamic banking principles… fully disengaged from interest" | https://www.amanabank.lk/about-us/corporate-profile.html |
| Shareholders | **IsDB Group** principal shareholder (site says 28.24%, may be dated; Wikipedia 29.97%/IB Growth Fund 24.91% conflict — treat as ?); **Senthilverl Holdings** = second-largest (19.9% per March-2025 notice); other strategic holders historically Bank Islam Malaysia, Akbar Brothers (chair Ali Asghar Akbarally), Sampath Bank (Wikipedia, unverified) | https://www.amanabank.lk/news/amana-bank-board-fortified-with-senthilverl-holdings-representation.html ; https://en.wikipedia.org/wiki/Amana_Bank_(Sri_Lanka) |
| Leadership | MD/CEO Mohamed Azmeer; Chairman Asgi Akbarally (Annual Report 2025) | https://www.amanabank.lk/pdf/investor-relations/annual-reports/amana-bank-plc-ar-2025-web-upload.pdf |
| Shariah council | Chair Dr Mufti Muhammad Imran Ashraf Usmani; Mufti M.I.M. Rizwe (ACJU President); Mufti Hassaan Kaleem; Sheikh Nazri bin Chik; resident member Sheikh Nazhan Naurooz | https://www.amanabank.lk/about-us/sharia-supervisory-council.html |
| Ratings | Fitch **BBB-(lka)** Stable; LRA **BBB+(lka)** Stable | corporate-information page |
| Scale | 450,000+ customers; deposits > Rs 150 bn; 4,500+ ATM access points; 1,000+ deposit points (Pay&Go); HQ 353 Galle Rd, Colombo 3; SWIFT AMNALKLX | corporate-profile, our-model pages |
| Awards | Global Finance "Best Up-and-Comer Islamic Bank"; Asian Banker top-25 strongest Islamic banks (claimed) | same |
| Segments | Retail (salaried, women, seniors/pensioners, kids/teens), Expat (Expat Gold), Prestige/Vantage (priority), SME/Business, Corporate, Treasury | site nav |
| Languages | English, **Sinhala, Tamil** (site, KFDs, WhatsApp banking, call centre "remembers your preferred language", explainer videos EN/SI/TA) | https://www.amanabank.lk/amana-bank-whatsapp-banking.html |
| Digital apps | **"Your Bank"/Amãna Bank mobile banking** (iOS id1562181881, publisher Amana Bank PLC, v3.2.0.54.14, Aug 2026, 2.9★/86 ratings in LK store, Finance category); **Amana Bank Connect** (info/onboarding/locator app); WhatsApp Banking (+94 70 775 6756); web portals personal & corporate; Digital Hub (Gold Safekeeping Portal, e-Statement portal); Amana Takaful has separate app | https://apps.apple.com/app/id1562181881 ; KFD digital products |
