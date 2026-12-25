# mock-data.json schema

UNOFFICIAL redesign concept for Amãna Bank PLC. Everything in `mock-data.json` is fictional demo data. `types.d.ts` mirrors this file field for field; `validate-mock.mjs` enforces every invariant below.

## Conventions

| Thing | Rule |
|---|---|
| Money | Integer **minor units** (LKR cents). `Rs 1,500.50` = `150050`. Fields end in `Minor`, or are `amount` / `balanceAfter` on a transaction. Never a float. |
| Signs | Transaction `amount` is signed: negative = money out (debit), positive = money in (credit). The UI must show a sign **and** the words credit/debit. |
| Rates | `Bps` = basis points (850 = 8.50 %). `Pct` = whole percent (60 = 60 %). Share of ownership uses `Bps` so two shares always sum to exactly 10000. |
| Dates | `YYYY-MM-DD` = Asia/Colombo calendar date. Timestamps are ISO with `+05:30`. `now` is the one UTC instant (`2026-12-24T04:00:00Z` = 09:30 local). Nothing is dated after `now`. |
| Hijri | Not stored per record. `calendar.hijriApprox` (13 Rajab 1448) is an anchor; Ramadan 1448 starts about `2027-02-08` (46 days away). Moon sighting can shift by a day, so label as approximate. |
| Rounding | `roundHalfUp(n, d) = floor((2n + d) / (2d))` for non-negative integers. See `finance.mjs` (reference implementation to port to Dart). |
| Ordering | `transactions` is **newest first** (ids descend). Ids ascend with time. |
| Language | `L10n = {en, si, ta}`. Sinhala and Tamil are **drafts needing native review** (`translationNote`). |

## Top level

`notice`, `translationNote`, `shariahDisclaimer: L10n` ("Illustrative. Not a Shariah ruling."), `schemaVersion` (1), `now`, `nowLocal`, `timezone`, `currency`, `calendar`, `user`, `accounts`, `contracts`, `pots`, `profitHistory`, `announcedRates`, `termInvestmentRatios`, `transactions`, `payees`, `banks`, `purposes`, `rails`, `billers`, `billAccounts`, `scheduled`, `cards`, `financing`, `charities`, `zakat`, `notifications`, `devices`, `limits`, `branches`, `help`.

## Entities

### user
Persona **Safiya Nazeer**, 34 (born 1992-05-17), accountant, Colombo 4. `username demo`, `password demo1234`, `otp 123456`. `preferences.quietWindow` (prayer-aware notification policy: `minutesAround` 15, five prayers, city picker not GPS), `preferences.giving.roundUp` (`incrementMinor` Rs 50, `monthlyCapMinor` Rs 1,500, pausable).
Invariant: `age` equals age on `calendar.today` computed from `dateOfBirth`.

### accounts[] (3)
| id | type | contract chips | balance (LKR) |
|---|---|---|---|
| `acc-sav` Amãna Savings | `savings` | mudaraba | 1,486,935.42 |
| `acc-cur` Amãna Current | `current` | wadiah + qard | 62,900.00 |
| `acc-ti` Amãna Term Investment | `term_investment` | mudaraba | 1,000,000.00 |

Fields: `id, type, name, number, branch, currency, contractIds[], status, openedOn, openingBalanceMinor, openingDate, balanceMinor, holdsMinor, availableMinor, potsTotalMinor, freeToSpendMinor, profitSharing {customerPct, bankPct, label} | null, minimumBalanceMinor, salaryAccount, private, term?`.
Invariants:
- `balanceMinor = openingBalanceMinor + Σ amount` over **completed** transactions of that account.
- `holdsMinor = Σ |amount|` of **pending** and **held** debits. `availableMinor = balanceMinor − holdsMinor`.
- `freeToSpendMinor = availableMinor − potsTotalMinor` and is ≥ 0. Balance never goes below 0 at any point of the ledger.
- `profitSharing.customerPct + bankPct = 100`.
- `term` (term investment only): `principalMinor = balanceMinor`; `maturityDate = openedOn + tenorMonths`; `ratio` sums to 100; `announcedRatesPast` holds only past months. **There is no forward profit figure anywhere.** A maturity preview, if shown, must be computed at runtime from the last announced rate and labelled illustrative.

### contracts{} (keyed by id)
Eight entries: `wadiah, qard, mudaraba, murabaha, ijara, diminishingMusharaka, wakala, tijara`. Each: `id, name:L10n, meaning:L10n, appliesTo[], explainer:L10n` (two sentences in English). Every `contractIds[]` elsewhere must resolve here.

### transactions[] (170 over 2026-06-24 to 2026-12-24)
`id, accountId, postedAt, valueDate, direction, amount, currency, description, counterparty, category, rail, reference, status, balanceAfter, tags[], meta{}`.
- `status`: `completed` (posted), `pending` (authorised/in flight, reduces available), `held` (a hold such as a fuel pre-authorisation, has `meta.holdExpiresAt`), `failed` (no effect, has `meta.failureReason`).
- `balanceAfter` = previous completed `balanceAfter` of the same account + `amount` (first one starts from `openingBalanceMinor`); **null** unless completed.
- `rail` ∈ `AMANA_INTERNAL, CEFTS, SLIPS, RTGS, LANKAQR, CARD_POS, CARD_ATM, BILL, STANDING, BANK` (see `rails[]`). `LANKAQR` rows carry `meta.merchant.qrId`.
- `category` ∈ `income, groceries, bills, health, transport, education, financing, giving, transfer, dining, shopping, cash, savings, fees, profit`.
- `meta`: `payeeId, billAccountId, merchant{name,city,mcc,qrId}, potId, charityId, roundUpMinor, financingId, instalmentNo, parentTxnId (fee → transfer), counterTxnId (own-account pair), failureReason, holdExpiresAt, note, purpose, profitMonth`.
Invariants: `direction` matches sign; `amount ≠ 0`; `postedAt` ascends with id; `valueDate` = date of `postedAt`; own-account pairs have identical timestamps and opposite amounts; card spend per day ≤ ATM Rs 200,000 / POS Rs 250,000; a financing instalment that is paid inside the window has a transaction whose `amount = −instalment` and `meta.instalmentNo` equals the row `no`.

### pots[] (sub-ledgers of `acc-sav`)
Money in a pot **stays in the savings account** (it is carved out, not moved). Ids: `pot-hajj` (Hajj 2031 goal), `pot-eid`, `pot-emergency`, `pot-giving`.
Fields: `id, accountId, name, kind, contractIds, targetMinor|null, targetDate|null, monthlyPlanMinor, contributionDay, startMonth, balanceMinor, planSeries|null, ledger[]`. Ledger entry: `id, potId, at, amount, kind (initial|contribution|topup|roundup|payout), txnId|null, note, balanceAfter`.
Invariants: `balanceMinor = Σ ledger.amount`; ledger running balance never negative; `Σ pot.balanceMinor = account.potsTotalMinor`.
- Round-up: every completed card/QR spend with `meta.roundUpMinor` has exactly one `roundup` ledger entry of that amount; `(spend + roundUp) % incrementMinor = 0`; monthly round-up total ≤ `monthlyCapMinor`.
- Payout: a `payout` entry has the same signed amount as the real donation transaction it points at.
- Hajj `planSeries`: 64 monthly points 2026-01 to 2031-04. `planMinor` = `min(target, monthly × n)` (reaches target at the last point; monotone). `actualMinor` = cumulative ledger sum up to and including that month, **null for months after 2026-11**.

### profitHistory[] (5 months, 2026-07 to 2026-11, account `acc-sav`)
Lets "how this was worked out" reproduce the arithmetic exactly:
```
dailyBalanceSum   = Σ over each day d of the month: closing ledger balance on d
avgDailyBalance   = roundHalfUp(dailyBalanceSum, days)
profit            = roundHalfUp(avgDailyBalance × poolGrossRateBps × customerRatioPct × days,
                                10000 × 100 × 365)         // actual/365
effectiveCustomerRateBps = poolGrossRateBps × customerRatioPct / 100
```
Fields: `id, accountId, month, periodStart, periodEnd, days, openingBalanceMinor, closingBalanceMinor, dailyBalanceSumMinor, avgDailyBalanceMinor, poolGrossRateBps, customerRatioPct, bankRatioPct, effectiveCustomerRateBps, profitMinor, creditedOn, txnId, announcedOn, note`.
Invariants: closing balance of day `d` = `balanceAfter` of the last completed transaction with `valueDate ≤ d` (or the opening balance); `customerRatioPct + bankRatioPct = 100`; `poolGrossRateBps` and ratio equal the matching `announcedRates` month; credited the day after the period; `txnId` points to a completed `profit` transaction of equal amount. `announcedRates[]` (12 months, "demo") is history of what was **announced**, never a forecast. `termInvestmentRatios[]` is the tenor ratio table (rows sum to 100).

### financing[] (discriminated by `type`)
**`diminishing_musharaka`** `fin-dm-home` (Home Finance). Property Rs 18,000,000 = `totalUnits` 18,000 × `unitMinor` Rs 1,000. Started 2025-03-05, 240 months, due day 5, illustrative rent rate `rentRateBps` 850. `current.instalmentsPaid` = **22** (Dec 2026 paid; next due #23 on 2027-01-05).
Per schedule row `r` (bank units before = `b`):
```
rentMinor      = roundHalfUp(b × unitMinor × rentRateBps, 10000 × 12)   // rent on the bank's remaining share
buyoutMinor    = unitsBought × unitMinor
instalmentMinor= rentMinor + buyoutMinor
bankUnitsAfter = b − unitsBought ;  customerUnitsAfter = totalUnits − bankUnitsAfter
customerShareBpsAfter = round(customerUnitsAfter × 10000 / totalUnits) ; bankShareBpsAfter = 10000 − that
unitsBought (t<240) = roundHalfUp(max(0, targetInstalment − rent), unitMinor);  t=240 buys all remaining units
```
Invariants: shares always sum to 10000 bps; bank units never negative and reach exactly 0 at month 240 (customer 100 %); rent never rises; `current.*` equals row 22; the final instalment differs from the target (it clears all remaining units). Generator: `buildDmSchedule` and `chooseDmInstalment` in `finance.mjs`.

**`murabaha`** `fin-mur-solar` (Easy Payment Plan, solar water heater). `costPriceMinor` Rs 295,000 + `profitMarginMinor` Rs 41,000 (fixed, disclosed) = `sellingPriceMinor` Rs 336,000 = 24 × Rs 14,000. Each row splits into `costPortionMinor + profitPortionMinor = amountMinor` (straight line, last row absorbs rounding; portions sum to cost and margin). `state` ∈ `paid | due | overdue | upcoming`. Demo state: 11 paid, **#12 overdue** (18 Dec standing instruction failed because `acc-cur` held less than the instalment; `failedTxnId` points to it), #13 due 2027-01-18. `contractText: L10n` carries the early-settlement wording (rebate / ibra' at the bank's discretion, not a right; no late-payment fee).
Invariants: `paidMinor + remainingMinor = sellingPriceMinor`; `overdueCount` = rows in state overdue.

**`ijara`** `fin-ijara-scooter`: 36 rentals of Rs 20,500, 11 paid. Ownership transfers at end as agreed (text).

### zakat
`nisab.gold|silver`: `milligrams`, `pricePerGramMinor`, `nisabMinor = roundHalfUp(milligrams × pricePerGramMinor, 1000)`; `priceDate` 2026-12-22, `source: "demo"`. `ratePermille` 25 (zakat = `roundHalfUp(net × 25, 1000)`). `zakatDate` = 1 Ramadan (Hijri anniversary), next ≈ 2027-02-08. `lastPayment` (2026-02-16, before the ledger window so it has no transaction): `totalMinor = 2.5 % × netZakatableMinor`; recipients sum to the total and are zakat-eligible charities. `assetSuggestions[]`: entries with `sourceAccountId` must equal that account's current balance (read with consent, always editable); one liability suggestion = instalments due in the next 12 months (scholars differ; user decides). Zakat is a helper, never an automatic debit.

### charities[]
Five fictional charities, each with `registration {status:"demo", label:"demo", note}` and `zakatEligible`.

### cards[] (Visa debit only, no credit card)
`card-visa-1` ending 4417, on `acc-sav`. `controls {online, overseas, contactless, atm}`; `frozen`/`status`. `limits.atmDailyBankMaxMinor` Rs 200,000, `posDailyBankMaxMinor` Rs 250,000 (research), user limits ≤ bank maximum. `overseas` is off, which is why the 23 Dec overseas attempt failed.

### scheduled[]
`id, name, kind, fromAccountId, to{type,id}, amountMinor, amountIsVariable, frequency, dayOfMonth, nextRunOn (> today), status active|paused, lastRun, note?`.

### notifications[]
`kind, severity, createdAt, deliveredAt (≥ createdAt), read, alwaysDeliver, quiet{inWindow, prayer, delayed, reason?}, link{screen,id}`. Demo cases: a **fraud alert** created inside the Dhuhr quiet window that is delivered immediately (`alwaysDeliver true`, `delayed false`); a **profit notice** delayed to the end of the quiet window. Rule: every `security` notification is `alwaysDeliver true` and never delayed. Prayer times (`calendar.prayerTimes`) are demo values.

### Other
`payees[]` (name, nickname, `bankName`, `branch`, `accountNumber`, `isAmana`), `banks[]`, `purposes[]`, `rails[]` (demo fee, limits, arrival, cut-off), `billers[]` (CEB, LECO, SLT, Dialog, Mobitel, NWSDB, plus a fictional gas supplier), `billAccounts[]` (saved bills), `devices[]`, `limits{}` (bank maximum vs user-set vs used today), `branches[]` (head office `353 Galle Road, Colombo 3` is public; the rest are `source:"demo"`), `help{contacts, faqs[]}` (FAQ in en/si/ta; phone numbers are the bank's public ones).

## Nullability note for Dart

Generate models with these rules (use `int` for all `*Minor`, `amount`, `balanceAfter`, `*Bps`, `*Pct`; never `double` for money):

| Nullable (`T?`) | Fields |
|---|---|
| Transaction | `balanceAfter` (null unless completed), `counterparty`, `meta.*` (all optional) |
| Account | `profitSharing` (null on current), `term` (term investment only) |
| Pot | `targetMinor`, `targetDate`, `planSeries`; `PotLedgerEntry.txnId`, `.note` |
| PlanPoint | `actualMinor` (future months) |
| Financing rows | `paidOn`, `txnId`, `failedTxnId` |
| Scheduled | `lastRun`, `lastRun.txnId`, `note` |
| Rail | `cutoff` |
| Zakat suggestion | `sourceAccountId`, `milligrams`, `note` |
| Notification | `link`, `quiet.prayer`, `quiet.reason` |
| Device | `revokedOn` |
| Branch | `note` |

Everything else is non-null. Parse `postedAt` / `*At` with the offset; compare `YYYY-MM-DD` strings lexicographically for calendar dates. `financing[]` is polymorphic: switch on `type`.
