# Competitors and references: Amana Bank refresh (UNOFFICIAL concept)

Researched 2026-12-24 via web search and a few page fetches. No app was installed or used, so every claim is "what the source says", not tested behaviour. Where a search found nothing, that is recorded as a **gap**, not as "absent". Search summaries on marketing and app-store pages can be stale. Third-party review sites (HalalWallet, advice.lk, mwm.ai) carry lower weight.

Conventional Sri Lankan banks and general-purpose digital banks were outside this review; the focus is faith-aware banking, Islamic-finance mechanics, web portals and identity.

## 0. Starting point: what Amana's own app is (public facts only)

- Amana Bank's mobile banking page lists: self-registration, balances/history, internal and external transfers with beneficiaries, bill payments, opening accounts, standing orders, shareable/downloadable confirmations, biometric login, OTP and dual confirmation. It describes **no Shariah-specific features in the app** and does not mention QR. Registration for non-existing e-banking customers goes through a branch form. ([Amana mobile banking](https://www.amanabank.lk/ta/personal/services/mobile-banking.html))
- Naming is inconsistent across sources: "Amãna Bank", "Your Bank", "Amana Bank Connect" (the 2026 key-fact document uses the latter). ([Digital products KFD 2026](https://www.amanabank.lk/pdf/key-fact-documents/kfd2026/key-fact-document---digital-products.pdf), [FT.lk](https://www.ft.lk/sri_lanka_adapts_digital_economy/Amana-Bank-elevates-Digital-Banking-experience-for-greater-convenience/10598-773554)). The concept uses one name.
- Also exists: WhatsApp Banking, limited to the number linked to an account ([FT.lk](https://www.ft.lk/Financial-Services/Amana-Bank-launches-WhatsApp-Banking/42-751640)); online account opening for Savings/Ladies Savings including overseas ([Amana onboarding](https://www.amanabank.lk/amana-bank-digital-onboarding.html)).
- Mudarabah savings agreements say profit is shared "in accordance with the Profit Sharing Ratio (PSR) applicable at the time of profits being distributed"; the template leaves the ratio blank. This is the key fact for the profit-share UI: the PSR is a **per-period announced figure**, not a rate. ([Amana Mudaraba agreement](https://www.amanabank.lk/pdf/application-downloads/agreements/mudaraba_agreement_savings_accounts.pdf))
- Amana is described as the only bank in Sri Lanka operating fully under Islamic principles ([Euromoney](https://www.euromoney.com/article/2d42hsd2j9mlkg64cx14w/awards/euromoney-islamic-finance-awards/sri-lankas-best-domestic-islamic-bank-amana-bank)). The opportunity is therefore: be the faith-aware reference in the country, without a local competitor to copy.
- **Gap:** Amana's current in-app profit statement, Murabaha/Musharaka account views and Zakat tooling were not found. Whether they exist is unknown.

---

## 1. Islamic and faith-aware banks and apps

### Wio Islamic (UAE), the closest "modern UX plus Shariah" model
- **What:** A Shariah-compliant window inside the existing Wio Personal app (not a separate app), launched on UAE National Day. Overseen by an internal Shariah Supervision Committee under the CBUAE Higher Shariah Authority. Stated pillars: save with purpose, spend with intention, grow responsibly, give generously. Announced features: everyday banking, Shariah-compliant investing (Wio Invest), a **built-in Zakat calculator**, **family banking** (shared money and goals). Financing products promised later. ([Khaleej Times](https://www.khaleejtimes.com/wio-bank-launches-wio-islamic-on-uae-national-day), [FF News](https://ffnews.com/news/wio-bank-debuts-wio-islamic-a-fully-digital-shariah-compliant-banking-experience-in-the-uae), [Zawya](https://www.zawya.com/en/press-release/companies-news/wio-bank-launches-wio-islamic-on-uae-national-day-2826200))
- **Why it works:** Faith is a *mode of the same product*, not a ghetto app. Four verbs give the app a values spine without religious decoration.
- **Borrow:** the four-verb structure (Save / Spend / Grow / Give) as the home architecture; family space.
- **Avoid:** announcement-level claims; I could not verify screens. Do not copy the "give generously" line literally.

### Bank Syariah Indonesia, BYOND by BSI (super-app)
- **What:** Launched as a super-app in Nov 2024 with financial, social and spiritual layers. A "Berbagi" (sharing) section covers zakat, infaq, waqf and donations, integrated with 49 official amil institutions (as of the report found); monthly auto-debit zakat; prayer times, qibla, nearest mosque, Quran, Hajj-related services. Reported: zakat transactions rose up to 56% in Ramadan; Ziswaf transactions via BSI mobile reached Rp 121bn in 2024; a recurring-infaq feature was launched. ([App Store](https://apps.apple.com/us/app/-/id6444697752), [VOI](https://voi.id/en/amp/432308), [Investortrust](https://investortrust.id/financial/52938/jadi-salah-satu-fitur-paling-diminati-transaksi-ziswaf-via-mobile-banking-bsi-capai-rp-121-miliar-di-2024), [Kontan: infaq rutin](https://keuangan.kontan.co.id/news/byond-by-bsi-luncurkan-fitur-infaq-rutin-bidik-peluang-1-juta-aktivitas-ziswaf), [Kontan: Ramadan](https://keuangan.kontan.co.id/news/transaksi-ziswaf-bsi-melonjak-jadi-rp-30-miliar-di-tiga-pekan-ramadan))
- **Why it works:** Giving is *transactional and recurring*, not a calculator toy. Usage data shows it is the feature people actually use.
- **Borrow:** a "Give" tab with vetted recipients and a recurring schedule; show receipts.
- **Avoid:** the super-app sprawl (Quran, mosque finder) inside a bank: user numbers come from news coverage and the "spiritual" bundle is largely commodity. Sri Lanka has good standalone prayer apps; a bank should not compete.

### Maybank Islamic / MAE (Malaysia)
- **What:** Zakat auto-debit for Islamic deposit and investment accounts (launched July 2023): zakat on savings is calculated and deducted automatically with no extra charge, in one consolidated statement. Setup path is in-app (Apply > Services). A 2021 report says customers can pay zakat to all state zakat bodies in the app, and a media report mentions a zakat calculator and dashboard. Round-up into "Tabung" (spare change) exists generally. ([Maybank Islamic newsroom](https://www.maybank.com/islamic/en/newsroom/2023/zakat-auto-debit.page), [Maybank2u](https://www.maybank2u.com.my/maybank2u/malaysia/en/personal/services/auto-debit-zakat.page?), [The Star 2021](https://www.thestar.com.my/business/business-news/2021/04/30/maybanks-enhanced-online-zakat))
- **Why it works:** The bank knows the user's balances, so it can do the arithmetic, which is exactly what a third-party calculator cannot.
- **Borrow:** automatic zakat *on the bank's own deposits only*, with explicit consent, an annual statement, and a clear "this excludes assets we cannot see".
- **Avoid:** auto-deducting without a visible, editable calculation; the user must be able to change the figure and the date.
- **Gap:** no confirmed Maybank sadaqah round-up or Ramadan mode.

### AEON Bank (Malaysia, digital Islamic bank), Ramadan 2026
- **What:** In-app zakat via Tulus Digital as agent for state zakat bodies, 11 zakat types, a digital aqad (contract) per payment; at launch only two state bodies. ([The Star](https://www.thestar.com.my/business/business-news/2026/03/08/aeon-bank-goes-live-with-zakat-feature-on-digital-banking-app), [Lowyat](https://www.lowyat.net/2026/385357/aeon-bank-zakat-payments/), [RinggitPlus](https://ringgitplus.com/en/blog/bank-news/aeon-bank-app-now-lets-users-pay-zakat-digitally.html))
- **Borrow:** the per-payment digital aqad as a visible, plain-language receipt step. Fits the "contract is the product" idea of Islamic finance.
- **Avoid:** partial coverage presented as complete; say which recipients are live.

### STC Bank (KSA), Smart Saver
- **What:** Savings account explicitly under **Mudarabah** with profit shared at a pre-agreed ratio; **round-up** of every transaction to the nearest SAR (or chosen increment) into savings; custom account names ("Vacation Fund"); profit applies on balances above SAR 1,000. Also Numu+, a goal-saving draw product (compliance not stated). Reviews mention login problems and a SAR 100 minimum to add funds (individual reports). ([STC Bank Smart Saver](https://stcbank.com.sa/en/smart-saver), [App Store](https://apps.apple.com/us/app/-/id6458546150))
- **Why it works:** Names the contract in the product page and still keeps the saver feeling modern.
- **Borrow:** contract name as a visible chip on every account (Mudarabah / Wadiah / Qard); the profit threshold stated in plain language.
- **Avoid:** prize-draw savings. Prize-linked savings raise gharar/maisir concerns for many scholars; do not build it without Shariah board sign-off. (General Islamic-finance caution, not from a source above.)

### Bank Jago Syariah (Indonesia): Pockets with named contracts
- **What:** Up to 60 "Pockets" (sub-accounts) on Wadiah or Mudharabah; Mudharabah Mutlaqah term deposits opened in-app; card lock/delete/replace; shared pockets with family; links to Gojek/GoPay/Bibit. ([Jago Syariah](https://www.jago.com/en/syariah), [Jago FAQ](https://www.jago.com/en/syariah/support/faq/about-jago/jago-bank/what-is-the-benefit-of-using-jago-syariah), [Jago principle](https://jago.com/en/syariah/principle))
- **Why it works:** The Monzo pots model, but the *contract* is chosen per pocket and shown, so Islamic finance is part of the data model.
- **Borrow:** pots with a contract label and a plain explanation ("Wadiah: held in trust, no profit promised").
- **Avoid:** 60 pockets; scale is wasted, 10 is plenty and gives better UI.

### Hijra Bank (Indonesia)
- **What:** Fully digital sharia bank (from a rural-bank licence). Hijra Box for income/spending, business account separation, bill payments, digital Quran, prayer times, qibla, charity donations; Wadiah savings at launch; planned halal-tagged QRIS; targets Umrah/Hajj market with a pilgrimage super-app partner. ([App Store](https://apps.apple.com/id/app/hijra-bank/id1589886086), [Republika](https://ekonomi.republika.co.id/berita/rmvzco349/hijra-bank-luncurkan-mobile-banking-dan-fitur-tabungan-wadiah), [Bisnis: Umrah/Hajj](https://finansial.bisnis.com/read/20240221/231/1743034/bank-hijra-bidik-pasar-nasabah-umrah-dan-haji-gandeng-superapp-wisata-religi))
- **Borrow:** "halal tag" on merchants as an *optional* filter (see features.md; handle carefully).
- **Avoid:** declaring merchants halal or not; only a licensed authority can. Don't build a halal/haram scorer of a customer's spending.
- **Gap:** Hijra's screens were not seen.

### Meezan Bank (Pakistan)
- **What:** Largest Islamic bank in Pakistan. Mobile app includes zakat payments and a Qibla locator per third-party listings; **zakat exemption declaration** for savings accounts can be selected during digital account opening and changed later only by a signed form at a branch (Meezan FAQ). Reviews of the classic app mention performance/login problems (third-party). ([App Store](https://apps.apple.com/us/app/-/id918489729), [Meezan digital account FAQ](https://www.meezanbank.com/wp-content/themes/mbl/downloads/meezan-digital-account-FAQs.pdf))
- **Why it matters:** In Pakistan, the state deducts zakat at source on bank balances, so the exemption declaration is a first-class flow. Sri Lanka has no state zakat deduction (general knowledge; verify). So Amana's zakat is entirely *voluntary and self-assessed*: the product can be more helpful, less bureaucratic.
- **Avoid:** requiring a branch visit to change a preference.

### Al Rajhi (KSA), Emirates Islamic, DIB, KFH, Bank Islam / BIMB, Muamalat
Search found little that is specific:
- Al Rajhi: finance calculator, instant financing, card management, Siri voice search, **seasonal themes for Ramadan and Eid** in release notes, and "Hassad" transfer profit details. No zakat/prayer/Hajj feature found. ([App Store](https://apps.apple.com/sa/app/id1472508112)). Seasonal theming is cheap and generous: borrow it as an *opt-in* skin, not a default.
- Emirates Islamic and DIB: **nothing feature-specific found**. A UK fintech supplier, Kestrl, advertises Zakat calculation, Shariah screening and saving pots to banks including Emirates Islamic ([business.gov.uk](https://www.business.gov.uk/campaign/uk-services-for-buyers-in-the-middle-east/uk-fintech-middle-east/uk-fintech-middle-east/uk-fintech-middle-east-kestrl/)), which suggests these are vendor modules, not signature design.
- KFH: only dated Ramadan ATM zakat al-Fitr service (2015/2018); in-app zakat not confirmed ([KFH news](https://www.kfh.com/en/home/Personal/news/2021/news-2018-01-274.html)).
- BIMB Mobile: generic redesign listing; no Islamic-specific feature found. Muamalat/D360: not found.
- Takeaway: **most big Islamic banks' apps are conventional apps plus a zakat link.** The gap Amana can fill is making the *contract mechanics* (profit ratio, instalment structure, ownership share) understandable.

### Wahed (investing)
- **What:** Halal screening excludes tobacco, alcohol, firearms, gambling, adult entertainment, non-compliant food, usurious institutions and excess debt, using AAOIFI methodology; **purification** (giving non-compliant income to charity) explained in product; zakat calculator for portfolios; Shariah committee named (Shariyah Review Bureau). Regulatory caution: a third-party review reports a 2022 SEC fine for misleading marketing and missing written Shariah compliance procedures (unverified on SEC records here). ([Wahed Shariah](https://wahed.com/uk/shariah), [Finextra](https://www.finextra.com/pressarticle/75985/wahed-invest-launches-halal-stock-screener-app), [HalalWallet, low weight](https://www.halalwallet.us/is-it-halal/wahed))
- **Borrow:** the purification line as a separate, explainable number; screening criteria shown in plain words, not just a badge.
- **Avoid:** "Shariah-compliant" claims without a named board and published methodology. This is the single biggest credibility risk, and why the prototype labels all Shariah content as illustrative.

### Monzo / Starling "Islamic" features, Wise
- No Islamic account or zakat feature found for Monzo or Starling. Monzo community users argue the standard account is acceptable (no interest, optional overdraft) and request an Islamic savings pot (forum opinion, unverified). A UK Muslim-focused article notes users want a zakat calculator and permissible charities, but dislike being marketed to by religion. ([Monzo community](https://community.monzo.com/t/islamic-banking/28493), [Islamic Finance Guru](https://www.islamicfinanceguru.com/articles/are-digital-challenger-banks-halal))
- Design lesson: **do not shout the faith**; make it available and calm. Wise has no Islamic feature found; its relevance is in section 2.

### Zakat tools (standalone)
- Several standalone calculators exist (cash, gold, silver, business assets) ([Zakat Calculator app](https://apps.apple.com/app/id1506559652)). Government example: DubaiNow calculates and pays zakat and zakat al-Fitr ([Gulf News](https://gulfnews.com/living-in-uae/ask-us/ramadan-in-uae-2024-how-to-pay-zakat-instantly-via-the-dubainow-app-1.1711372236049)).
- **Nisab guidance (for design, not a fatwa):** nisab is 87.48 g gold or 612.36 g silver (alternate standards 85 g / 595 g exist) ([MeltValue](https://meltvalue.com/nisab)). Scholars differ on which metal; Islamic Relief favours silver (lower threshold), others use gold, and some suggest silver for cash and gold for gold assets ([Islamic Relief AU](https://islamicrelief.org.au/our-work/islamic-giving/nisab/), [Musaffa](https://academy.musaffa.com/gold-vs-silver-nisab-explained/), [Seekers Guidance](https://seekersguidance.org/answers/hanafi-fiqh/which-nisab-value-gold-vs-silver-does-one-use-for-zakat/)). Rate 2.5%. Published dollar figures **disagree wildly** across sources and dates (Al Jazeera reports higher gold prices affecting 2026 zakat: [article](https://aljazeera.com/features/2026/2/26/how-higher-gold-prices-are-affecting-zakat-calculations-this-ramadan)).
- **Design implication:** the calculator must (a) let the user choose gold or silver with a one-line explanation, (b) show the nisab in LKR with the metal price date, (c) never hard-code a price, (d) let the user override. In the prototype the price is a labelled mock.

### Tabby / Tamara halal BNPL
- Not researched (low relevance; Sri Lanka has no equivalent and BNPL is a risk for a bank that promotes debt-averse values). Recorded as **out of scope**.

---

## 2. Best-in-class general banking UX

| Source | Specific pattern | Why it works | Borrow | Avoid |
|---|---|---|---|---|
| Up (AU) ([design blog](https://up.com.au/blog/the-evolutionary-design-of-up/), [Savers](https://up.com.au/features/savers)) | Passcode off by default; authenticate only when money leaves; **Pull-to-Save** gesture moves odd cents into a Saver; conversational form copy ("What is your mobile number?"); full-width thumb-zone buttons; up to 50 Savers with names/emoji, hide/lock; Round Ups with boost | Privacy vs security split reduces friction; delight attached to a useful act | Gentle peek balance, strong authentication for outflow; Pull-to-Save as "Pull to give" or "Pull to save" | Passcode-off default is wrong for a Sri Lankan bank; keep biometric on |
| Monzo ([pots](https://monzo.com/features/pots), [pay early](https://monzo.com/monzo-account/)) | Hot-coral identity; pots (up to 20); instant notifications, categories; Trends-derived essentials | Single hue ownership; pots are goals in the same list | Pots as "Spaces" (a common pattern) | Don't copy colour; Amana needs its own |
| Nubank ([Figma](https://www.figma.com/customers/nubank-design-system-accessible-experiences-with-figma/), [NuConta](https://building.nubank.com/es/how-we-designed-nubanks-bank-account-part-ii/)) | Server-driven UI for ~80% of screens; NuDS (100+ components); co-designed empty states and onboarding; custom typeface Nu Sans ([blog](https://blog.nubank.com.br/nu-sans/)) | Fast iteration, consistent localisation | Design empty states per product as first-class screens | Don't over-engineer; a prototype needs ~20 components |
| Revolut ([hidden accounts](https://www.revolut.com/blog/post/new-revolut-security-features/), [Secure](https://revolut.com/security)) | Hide accounts, pockets and even single transactions behind biometrics; removed from totals; single-use virtual cards | Privacy at home/in public without "hiding" a balance globally | Per-account "private" flag; hide a donation or Murabaha item from shared devices | Hidden accounts must not hide obligations (instalments) from the user themself |
| Toss (KR) ([principles](https://toss.im/tossfeed/article/tossproductprinciples), [UX writing](https://toss.im/tossfeed/article/uxwriter-interview)) | "One thing per screen"; explain the reason behind every action; UX writers decide *which information needs text at all*; writing rules inside the design system | Finance is dense; clarity is the product | A copy deck with rules; one decision per screen in transfers and zakat | Korean pages were read via summary, English guide not found |
| Wise ([fees](https://www.wise.com/help/articles/2522717/fees-for-sending-money), [disclaimer](https://wise.com/us/compare/disclaimer)) | Fee breakdown and mid-market rate shown before confirm; real-time arrival estimate | Trust through disclosed arithmetic | **Show the arithmetic** on Murabaha schedules and zakat the same way | Don't promise arrival times you can't measure |
| Apple Card ([apple.com](https://www.apple.com/apple-card/)) | Spending by colour and category by week/month/year; no number on the card | Colour = category, so a chart needs no legend lookup | Colour-coded categories, one ring/stack summary | Don't copy daily cashback (a bank-funded reward is not a Shariah-neutral concept without review) |
| PhonePe / UPI ([payment statuses](https://cms.phonepe.com/en/myhelp/understanding-payments-phonepe/bhim-upi-payments/payment-statuses-bhim), [NPCI](https://www.npci.org.in/PDF/npci/upi/Product-Booklet.pdf)) | Explicit payment statuses; collect (pull) requests; standing-instruction mandates with a PIN to approve and none to decline | Statuses remove "did it go through?" anxiety | Pending / success / failed / "money returned" states with copy; mandate list | Avoid PIN-less pull requests (scam surface) |
| bKash ([send money](https://www.bkash.com/en/products-services/send-money), [cash out](https://www.bkash.com/en/products-services/cashout)) | Priyo (favourite) numbers, group send, USSD fallback, inbox/search/statements/share | Works for feature-phone users | A "favourites" row; share receipt | Reviews report lag and dated UI (anecdotal) |
| Starling web ([press](https://www.starlingbank.com/news/starling-launches-web-app/), [online banking](https://www.starlingbank.com/online-banking/)) | Web app that mirrors the mobile app; must set up on phone first | Same mental model on desktop | Mirror, not duplicate; phone-first pairing | Requiring the phone to onboard locks out some users |

**Gaps:** Kakao Bank, N26, Bunq, Cash App, Chase, Capital One, Nordea, ING, Itaú, GrabPay: **not researched this session** (search results were not obtained). Do not cite them in the prototype's rationale.

---

## 3. South Asian and Sri Lankan context

- **LANKAQR / JustPay:** LANKAQR is the national QR standard (EMVCo-compliant), operated via LankaPay/LankaClear; JustPay and CEFTS provide interoperability. Reported: 21 banks and finance companies connected and 400,000+ merchants (2025 release). JustPay registration relies on an SMS random value sent to the registered mobile. Sri Lanka and Nepal launched cross-border QR on 12 May 2026. Q+ is cited as the first LANKAQR-certified app supporting VisaQR and UPIQR too. ([FT.lk Q+](https://www.ft.lk/Financial-Services/Q-Payment-App-opens-up-for-multi-bank-customers-via-JustPay/42-767618), [Alipay+ / LankaPay](https://www.alipayplus.com/news/detail/lankapay-and-ant-international-enhance-interoperability-for-travellers-visiting-sri-lanka-via-lankaqr-and-alipayplus), [FT.lk Nepal](https://www.ft.lk/financial-services/SL-Nepal-launch-cross-border-digital-payment-connectivity/42-791902), [CBSL Payments Bulletin 1Q2026](https://www.cbsl.gov.lk/sites/default/files/Payments_Bulletin_1Q2026_e.pdf)). **Implication:** scan-to-pay should be a prototype primary action, and *halal merchant tagging* is *not* a LANKAQR field (do not imply it is).
- **Local app landscape:** one 2026 ranking site (self-promoting, low weight) groups BOC Flex, Sampath Vishwa, People's Wave, Amana Your Bank, NDB NEOS as full banking apps and NSB Pay, HNB SOLO and ComBank Q Plus as payment-first tools ([advice.lk](https://advice.lk/best-mobile-banking-app-in-sri-lanka)). Seylan: SeylanPay scans Visa/Mastercard/LANKAQR. Store reviews cite login and OTP friction. An academic study reports security weaknesses in several Sri Lankan apps (single study).
- **Gap:** HNB, ComBank, NTB, Sampath, NDB, Seylan, People's UI were not examined in detail.
- **UPI pattern (India):** payee as a "name + VPA" with status clarity and mandates (see PhonePe row). Not applicable in full: Sri Lanka has no VPA-style addressing yet.
- **Meezan (Pakistan):** see section 1.

---

## 4. Web portal patterns

| Source | Pattern | Borrow | Avoid |
|---|---|---|---|
| Mercury ([transactions update](https://mercury.com/blog/updated-transactions-page), [Command](https://support.mercury.com/hc/en-us/articles/50304702652436-Mercury-Command-overview)) | Cashflow chart that **updates with the table's filters**; spreadsheet-like table with sort/group; a command interface | Chart tied to table filter: one data model, two views | AI chat as primary navigation; not needed. (I found **no** official Mercury keyboard-shortcut docs; do not claim any.) |
| Starling web | Mobile app in a browser | Same IA both sides | Phone-only onboarding |
| Revolut web, Wise web, Nordea, Brex, Monzo web | **Not verified.** Monzo web: forum users say full personal web is missing; business web exists (unverified) | n/a | n/a |

Web design stance for the prototype (design judgement, not a source): left rail nav at ≥1024px, a two-pane list/detail for transactions, keyboard focus order and `/` to search, tables with sticky headers and right-aligned tabular numerals, and a profit-statement "print" view. Responsive: rail collapses to a bottom bar at <768px.

---

## 5. Design inspiration beyond banking

### Pattern and architecture
- **Jami Ul-Alfar, Pettah:** Indo-Saracenic, built 1908-09; painted red-and-white brickwork described as candy-striped or swirling; pomegranate domes; clock tower ([Wikipedia](https://en.wikipedia.org/wiki/Jami_Ul-Alfar_Mosque), [Time Out](https://www.timeout.com/sri-lanka/attractions/red-mosque), [Atlas Obscura](https://atlasobscura.com/places/jami-ulalfar-masjid-red-mosque)). Sources differ on style naming and floor count. **Use:** the *banding rhythm* (alternating narrow stripes) as a rule line / progress device and tonal pair of one deep red with warm white. **Do not** draw the mosque; it is a landmark with a community and an Amana customer base who would not want it used as a logo-decoration.
- **Geoffrey Bawa tropical modernism:** whitewashed plaster, terracotta, timber, courtyards that bring in light, blurred indoor/outdoor, warm muted palette that ages well ([ArchDaily](https://www.archdaily.com/770481/spotlight-geoffrey-bawa), [Sunday Observer](https://sundayobserver.lk/2023/11/05/montage/8658/lunuganga-bawas-homage-to-nature)). **Use:** generous whitespace as "courtyard", warm off-white backgrounds, restrained terracotta accent, shaded/overlapping layers instead of drop shadows.
- **Galle Fort / Dutch-Moorish Pettah / Indian Ocean palette:** not searched; treat as hypotheses (lagoon teal, laterite/terracotta, coral lime-wash, deep indigo). Mark them as moodboard direction rather than researched fact.
- **Islamic geometry, tastefully:** use an underlying *grid* (e.g., an eight-fold tile) as a very low-contrast background in empty states, receipts and the Murabaha progress track; avoid crescent-and-mosque stock imagery, gold-on-green clichés, and arabesque fills behind data. No source was needed; this is a design stance.

### Typography (all Google Fonts, OFL)
| Need | Family | Notes |
|---|---|---|
| Latin UI | IBM Plex Sans or Inter / Noto Sans | Plex has an Arabic sibling, so metrics line up |
| Latin display | Fraunces (variable serif) | OFL per Google Fonts (not confirmed by my search; **verify on the specimen page**) |
| Arabic UI | IBM Plex Sans Arabic ([Google](https://fonts.google.com/specimen/IBM%2BPlex%2BSans%2BArabic/about)) | Credited to Mike Abbink / IBM BX&D with Bold Monday |
| Arabic text/quotations | Noto Naskh Arabic ([Fontsource](https://fontsource.org/fonts/noto-naskh-arabic/about)) | OFL 1.1; use for the short Arabic terms like "zakat" |
| Sinhala | Noto Sans Sinhala ([Fontsource](https://fontsource.org/fonts/noto-sans-sinhala/about)) | OFL 1.1; Noto Serif Sinhala also exists |
| Tamil | Noto Sans Tamil | Licence per Google Noto policy (OFL); not individually verified here |
| Numerals | Tabular figures in Plex / Inter; consider `font-variant-numeric: tabular-nums` | Needed in every money column |

Noto fonts are published under the SIL Open Font License ([Google Noto](https://fonts.google.com/noto?query=noto)). **Risk:** Sinhala and Tamil glyphs have taller line boxes; set line-height ≥1.5 and test truncation per language.

---

## 6. Summary: what to take and what not to

Take: Wio's *mode not ghetto*; STC/Jago's *named contracts*; BSI's *recurring giving*; Maybank's *bank-computed zakat with consent*; Up/Toss clarity; Wise's *disclosed arithmetic*; Mercury's *chart bound to table filters*; Revolut's *per-item privacy*; Bawa/Pettah for identity.

Avoid: prize-linked savings, auto-deduction without review, halal scoring of customers, imitation of any mosque, hard-coded gold prices, claims that anything here is actually Shariah-approved.
