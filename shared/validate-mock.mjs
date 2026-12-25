// Checks every invariant documented in SCHEMA.md. Exits non-zero on any violation. Run: node shared/validate-mock.mjs
// Deliberately re-implements the arithmetic (it does not import finance.mjs) so it is an independent check.
import { readFileSync } from 'node:fs';
const path = process.argv[2] ? process.argv[2] : new URL('./mock-data.json', import.meta.url);
const d = JSON.parse(readFileSync(path, 'utf8'));
const errors = [];
let checks = 0;
const ok = (cond, msg) => { checks++; if (!cond) errors.push(msg); };
const eq = (a, b, msg) => ok(a === b, `${msg}: got ${a}, expected ${b}`);
const rhu = (n, den) => Math.floor((2 * n + den) / (2 * den));
const isInt = (n) => Number.isInteger(n);
const dn = (s) => { const [y, m, dd] = s.slice(0, 10).split('-').map(Number); return Math.round(Date.UTC(y, m - 1, dd) / 86400000); };
const dim = (y, m) => new Date(Date.UTC(y, m, 0)).getUTCDate();
const addDays = (s, n) => new Date((dn(s) + n) * 86400000).toISOString().slice(0, 10);

// ---- persona ----
eq(d.user.fullName, 'Safiya Nazeer', 'persona name'); eq(d.user.username, 'demo', 'username'); eq(d.user.password, 'demo1234', 'password'); eq(d.user.otp, '123456', 'otp');
const dob = d.user.dateOfBirth; const age = 2026 - +dob.slice(0, 4) - (d.calendar.today < `2026${dob.slice(4)}` ? 1 : 0);
eq(d.user.age, 34, 'age field'); eq(age, 34, 'age from dob');
eq(d.now, '2026-12-24T04:00:00Z', 'now');
ok(Date.parse(d.nowLocal) === Date.parse(d.now), 'nowLocal equals now');
eq(d.calendar.daysToRamadan, 46, 'days to Ramadan');

// ---- no floats in money fields (walk objects: keys ending Minor, amount, balanceAfter) ----
(function walk(o, p) {
  if (Array.isArray(o)) return o.forEach((x, i) => walk(x, `${p}[${i}]`));
  if (o && typeof o === 'object') for (const [k, v] of Object.entries(o)) {
    if ((/Minor$/.test(k) || k === 'amount' || k === 'balanceAfter') && v !== null && typeof v === 'number') ok(isInt(v), `non-integer money at ${p}.${k}=${v}`);
    walk(v, `${p}.${k}`);
  }
})(d, '$');

// ---- contracts ----
const needContracts = ['wadiah', 'qard', 'mudaraba', 'murabaha', 'ijara', 'diminishingMusharaka', 'wakala', 'tijara'];
for (const c of needContracts) {
  const x = d.contracts[c]; ok(!!x, `contract ${c} missing`); if (!x) continue;
  for (const l of ['en', 'si', 'ta']) { ok(typeof x.explainer?.[l] === 'string' && x.explainer[l].length > 40, `contract ${c} explainer ${l}`); ok(typeof x.name?.[l] === 'string', `contract ${c} name ${l}`); }
  const sentences = x.explainer.en.split(/(?<=\.)\s+/).filter(Boolean); eq(sentences.length, 2, `contract ${c} en has two sentences`);
}
ok(/native/i.test(d.translationNote), 'translation review note present');
const contractIds = (arr) => arr.forEach((o) => o.contractIds.forEach((c) => ok(!!d.contracts[c], `unknown contract ${c} on ${o.id}`)));
contractIds(d.accounts); contractIds(d.pots); contractIds(d.financing);

// ---- accounts & transactions ----
const ids = new Set(); const accIds = new Set(d.accounts.map((a) => a.id));
let prevId = 'txn-9999';
for (const t of d.transactions) { ok(!ids.has(t.id), `dup txn ${t.id}`); ids.add(t.id); ok(t.id < prevId, `txns not newest-first at ${t.id}`); prevId = t.id; ok(accIds.has(t.accountId), `txn ${t.id} bad account`); }
const asc = [...d.transactions].reverse();
let lastTs = '';
for (const t of asc) { ok(t.postedAt >= lastTs, `postedAt not monotone at ${t.id}`); lastTs = t.postedAt; ok(t.valueDate === t.postedAt.slice(0, 10), `valueDate ${t.id}`); ok(t.postedAt <= '2026-12-24T09:30:00+05:30', `${t.id} in the future`); ok(t.postedAt.slice(0, 10) >= d.calendar.ledgerWindowStart, `${t.id} before window`); }
const statuses = new Set(['completed', 'pending', 'held', 'failed']);
for (const t of d.transactions) {
  ok(statuses.has(t.status), `status ${t.id}`); ok(isInt(t.amount) && t.amount !== 0, `amount ${t.id}`);
  eq(t.direction, t.amount < 0 ? 'debit' : 'credit', `direction ${t.id}`);
  ok(d.rails.some((r) => r.id === t.rail), `rail ${t.id} ${t.rail}`); ok(typeof t.reference === 'string' && t.reference.length >= 8, `reference ${t.id}`);
  if (t.status === 'completed') ok(t.balanceAfter !== null, `completed ${t.id} needs balanceAfter`); else ok(t.balanceAfter === null, `${t.status} ${t.id} must have null balanceAfter`);
  if (t.status === 'failed') ok(!!t.meta.failureReason, `failed ${t.id} needs reason`);
  if (t.status === 'held') ok(!!t.meta.holdExpiresAt, `held ${t.id} needs holdExpiresAt`);
  if (t.rail === 'LANKAQR') ok(!!t.meta.merchant?.qrId, `QR ${t.id} needs merchant.qrId`);
  if (t.meta.counterTxnId) { const o = d.transactions.find((x) => x.id === t.meta.counterTxnId); ok(o && o.meta.counterTxnId === t.id && o.amount === -t.amount && o.postedAt === t.postedAt, `pair ${t.id}`); }
  if (t.meta.parentTxnId) { const o = d.transactions.find((x) => x.id === t.meta.parentTxnId); ok(!!o && o.rail === t.rail && o.accountId === t.accountId, `fee parent ${t.id}`); }
}
for (const a of d.accounts) {
  const list = asc.filter((t) => t.accountId === a.id);
  let bal = a.openingBalanceMinor; let min = bal;
  for (const t of list) if (t.status === 'completed') { bal += t.amount; eq(t.balanceAfter, bal, `running balance ${t.id}`); min = Math.min(min, bal); }
  eq(a.balanceMinor, bal, `${a.id} balance = opening + completed`); ok(min >= 0, `${a.id} went negative (${min})`);
  const holds = list.filter((t) => (t.status === 'pending' || t.status === 'held') && t.amount < 0).reduce((s, t) => s - t.amount, 0);
  eq(a.holdsMinor, holds, `${a.id} holds`); eq(a.availableMinor, a.balanceMinor - a.holdsMinor, `${a.id} available`);
  eq(a.freeToSpendMinor, a.availableMinor - a.potsTotalMinor, `${a.id} freeToSpend`);
  ok(a.freeToSpendMinor >= 0, `${a.id} pots exceed available`);
  if (a.profitSharing) eq(a.profitSharing.customerPct + a.profitSharing.bankPct, 100, `${a.id} profit-sharing sums to 100`);
}
// one salary per month, failed/pending present
ok(d.transactions.some((t) => t.status === 'pending') && d.transactions.some((t) => t.status === 'held') && d.transactions.some((t) => t.status === 'failed'), 'has pending, held, failed');
ok(d.transactions.length >= 120 && d.transactions.length <= 200, `txn count ${d.transactions.length}`);
for (const need of ['CEFTS', 'SLIPS', 'LANKAQR', 'CARD_POS', 'CARD_ATM', 'BILL']) ok(d.transactions.some((t) => t.rail === need), `rail ${need} used`);
ok(d.transactions.some((t) => t.description.startsWith('Salary')), 'salary present');
// daily card limits
const dayTot = {};
for (const t of d.transactions) if (t.status !== 'failed' && t.amount < 0 && (t.rail === 'CARD_POS' || t.rail === 'CARD_ATM')) { const k = `${t.rail}|${t.valueDate}`; dayTot[k] = (dayTot[k] || 0) - t.amount; }
for (const [k, v] of Object.entries(dayTot)) ok(v <= (k.startsWith('CARD_ATM') ? 20000000 : 25000000), `card daily limit exceeded ${k}`);
// no conventional-finance words in generated copy
const json = JSON.stringify(d);
ok(!/interest rate|guaranteed profit|late fee of|credit card/i.test(json.replace(/not guaranteed|no late-payment/gi, '')), 'forbidden vocabulary');

// ---- profit history: reproduce the arithmetic exactly ----
const sav = asc.filter((t) => t.accountId === 'acc-sav' && t.status === 'completed');
const savAcc = d.accounts.find((a) => a.id === 'acc-sav');
const closeOn = (date) => { let b = savAcc.openingBalanceMinor; for (const t of sav) if (t.valueDate <= date) b = t.balanceAfter; return b; };
eq(d.profitHistory.length, 5, 'profit months');
for (const p of d.profitHistory) {
  const y = +p.month.slice(0, 4), m = +p.month.slice(5); const days = dim(y, m);
  eq(p.days, days, `${p.id} days`); eq(p.periodStart, `${p.month}-01`, `${p.id} start`); eq(p.periodEnd, `${p.month}-${String(days).padStart(2, '0')}`, `${p.id} end`);
  let sum = 0; for (let i = 1; i <= days; i++) sum += closeOn(`${p.month}-${String(i).padStart(2, '0')}`);
  eq(p.dailyBalanceSumMinor, sum, `${p.id} daily sum`); eq(p.avgDailyBalanceMinor, rhu(sum, days), `${p.id} avg`);
  eq(p.openingBalanceMinor, closeOn(addDays(p.periodStart, -1)), `${p.id} opening`); eq(p.closingBalanceMinor, closeOn(p.periodEnd), `${p.id} closing`);
  eq(p.customerRatioPct + p.bankRatioPct, 100, `${p.id} ratio sums to 100`);
  eq(p.profitMinor, rhu(p.avgDailyBalanceMinor * p.poolGrossRateBps * p.customerRatioPct * p.days, 10000 * 100 * 365), `${p.id} profit formula`);
  eq(p.effectiveCustomerRateBps, (p.poolGrossRateBps * p.customerRatioPct) / 100, `${p.id} effective rate`);
  const tx = d.transactions.find((t) => t.id === p.txnId); ok(!!tx && tx.amount === p.profitMinor && tx.category === 'profit' && tx.valueDate === p.creditedOn && tx.status === 'completed', `${p.id} txn link`);
  const ann = d.announcedRates.find((r) => r.month === p.month); ok(!!ann && ann.poolGrossRateBps === p.poolGrossRateBps && ann.customerRatioPct === p.customerRatioPct, `${p.id} matches announced rate`);
  ok(p.creditedOn > p.periodEnd, `${p.id} credited after period`);
}
for (const r of d.announcedRates) eq(r.customerRatioPct + r.bankRatioPct, 100, `announced ${r.month} sums`);

// ---- term investment ----
const ti = d.accounts.find((a) => a.type === 'term_investment'); const tm = ti.term;
eq(tm.ratio.customerPct + tm.ratio.bankPct, 100, 'term ratio'); eq(tm.principalMinor, ti.balanceMinor, 'term principal = balance');
const addM = (s, n) => { const [y, m, dd] = s.split('-').map(Number); const i = y * 12 + m - 1 + n; const ny = Math.floor(i / 12), nm = (i % 12) + 1; return `${ny}-${String(nm).padStart(2, '0')}-${String(Math.min(dd, dim(ny, nm))).padStart(2, '0')}`; };
eq(tm.maturityDate, addM(tm.openedOn, tm.tenorMonths), 'maturity date');
ok(tm.announcedRatesPast.every((r) => r.month < '2026-12') && !('projectedMinor' in tm), 'only past announced rates, no projection');
ok(d.termInvestmentRatios.every((r) => r.customer + r.bank === 100), 'ratio table sums');

// ---- pots ----
for (const p of d.pots) {
  let run = 0;
  for (const l of p.ledger) { run += l.amount; eq(l.balanceAfter, run, `${p.id} ledger running ${l.id}`); ok(run >= 0, `${p.id} negative`); if (l.txnId) { const t = d.transactions.find((x) => x.id === l.txnId); ok(!!t, `${l.id} txn`); if (t && l.kind === 'payout') eq(t.amount, l.amount, `${l.id} payout equals txn`); } ok(l.at <= d.nowLocal, `${l.id} future`); }
  eq(p.balanceMinor, run, `${p.id} balance = ledger sum`);
}
eq(d.pots.reduce((s, p) => s + p.balanceMinor, 0), savAcc.potsTotalMinor, 'potsTotal');
// every round-up on a transaction has exactly one ledger entry
const giving = d.pots.find((p) => p.id === 'pot-giving');
for (const t of d.transactions) if (t.meta.roundUpMinor) { const es = giving.ledger.filter((l) => l.kind === 'roundup' && l.txnId === t.id); eq(es.length, 1, `roundup entry ${t.id}`); if (es[0]) eq(es[0].amount, t.meta.roundUpMinor, `roundup amount ${t.id}`); const inc = d.user.preferences.giving.roundUp.incrementMinor; eq((-t.amount + t.meta.roundUpMinor) % inc, 0, `roundup multiple ${t.id}`); }
const ruMonth = {}; for (const l of giving.ledger) if (l.kind === 'roundup') ruMonth[l.at.slice(0, 7)] = (ruMonth[l.at.slice(0, 7)] || 0) + l.amount;
for (const [mk, v] of Object.entries(ruMonth)) ok(v <= d.user.preferences.giving.roundUp.monthlyCapMinor, `round-up cap ${mk}`);
const hajj = d.pots.find((p) => p.id === 'pot-hajj');
for (const s of hajj.planSeries) {
  if (s.actualMinor !== null) { let a = 0; for (const l of hajj.ledger) if (l.at.slice(0, 7) <= s.month) a += l.amount; eq(s.actualMinor, a, `hajj actual ${s.month}`); ok(s.month <= '2026-11', 'no actual for future'); }
}
const last = hajj.planSeries.at(-1); eq(last.planMinor, hajj.targetMinor, 'hajj plan reaches target'); eq(hajj.planSeries.length, 64, 'hajj months');
ok(hajj.planSeries.every((s, i) => i === 0 || s.planMinor >= hajj.planSeries[i - 1].planMinor), 'plan monotone');
eq(hajj.planSeries[0].planMinor, hajj.monthlyPlanMinor, 'plan first month');

// ---- Diminishing Musharaka ----
const dm = d.financing.find((f) => f.type === 'diminishing_musharaka');
{
  const { totalUnits, unitMinor, valueMinor } = dm.property; eq(valueMinor, totalUnits * unitMinor, 'dm value = units x unit');
  eq(dm.initial.customerUnits + dm.initial.bankUnits, totalUnits, 'dm initial units'); eq(dm.initial.customerShareBps + dm.initial.bankShareBps, 10000, 'dm initial shares sum 100%');
  eq(dm.schedule.length, 240, 'dm months'); let bank = dm.initial.bankUnits;
  for (const r of dm.schedule) {
    eq(r.bankUnitsBefore, bank, `dm ${r.no} units before`);
    eq(r.rentMinor, rhu(bank * unitMinor * dm.rentRateBps, 10000 * 12), `dm ${r.no} rent`);
    eq(r.buyoutMinor, r.unitsBought * unitMinor, `dm ${r.no} buyout`); eq(r.instalmentMinor, r.rentMinor + r.buyoutMinor, `dm ${r.no} instalment`);
    eq(r.bankUnitsAfter, bank - r.unitsBought, `dm ${r.no} units after`); eq(r.customerUnitsAfter, totalUnits - r.bankUnitsAfter, `dm ${r.no} customer units`);
    eq(r.customerShareBpsAfter, Math.round((r.customerUnitsAfter * 10000) / totalUnits), `dm ${r.no} share bps`); eq(r.customerShareBpsAfter + r.bankShareBpsAfter, 10000, `dm ${r.no} shares sum`);
    ok(r.unitsBought >= 0 && r.bankUnitsAfter >= 0, `dm ${r.no} nonneg`);
    const m0 = dm.schedule[0].dueDate; const idx = r.no - 1; eq(r.dueDate, addM(m0, idx), `dm ${r.no} date`);
    eq(r.state, r.no <= dm.current.instalmentsPaid ? 'paid' : r.state, `dm ${r.no} state`);
    if (r.txnId) { const t = d.transactions.find((x) => x.id === r.txnId); ok(t.amount === -r.instalmentMinor && t.meta.instalmentNo === r.no && t.valueDate === r.dueDate, `dm ${r.no} txn link`); }
    bank = r.bankUnitsAfter;
  }
  eq(bank, 0, 'dm ends at zero bank units'); eq(dm.schedule[239].customerShareBpsAfter, 10000, 'dm ends at 100%');
  const paid = dm.schedule.slice(0, dm.current.instalmentsPaid); const row = paid.at(-1);
  eq(dm.current.bankUnits, row.bankUnitsAfter, 'dm current bank units'); eq(dm.current.customerShareBps, row.customerShareBpsAfter, 'dm current share');
  eq(dm.current.customerShareBps + dm.current.bankShareBps, 10000, 'dm current shares sum');
  eq(dm.current.paidRentMinor, paid.reduce((s, r) => s + r.rentMinor, 0), 'dm paid rent'); eq(dm.current.paidBuyoutMinor, paid.reduce((s, r) => s + r.buyoutMinor, 0), 'dm paid buyout');
  ok(dm.schedule.slice(dm.current.instalmentsPaid).every((r) => r.state !== 'paid'), 'dm unpaid rows not paid');
  ok(dm.current.instalmentsPaid >= 20 && dm.current.instalmentsPaid <= 24, 'dm month index near 22');
  const monotone = dm.schedule.every((r, i) => i === 0 || r.rentMinor <= dm.schedule[i - 1].rentMinor); ok(monotone, 'dm rent never rises');
}
// ---- Murabaha ----
const mu = d.financing.find((f) => f.type === 'murabaha');
{
  eq(mu.sellingPriceMinor, mu.costPriceMinor + mu.profitMarginMinor, 'murabaha selling = cost + margin'); eq(mu.instalmentMinor * mu.instalmentCount, mu.sellingPriceMinor, 'murabaha equal instalments');
  eq(mu.schedule.length, 24, 'murabaha rows'); eq(mu.schedule.reduce((s, r) => s + r.amountMinor, 0), mu.sellingPriceMinor, 'murabaha schedule total');
  eq(mu.schedule.reduce((s, r) => s + r.costPortionMinor, 0), mu.costPriceMinor, 'murabaha cost portions'); eq(mu.schedule.reduce((s, r) => s + r.profitPortionMinor, 0), mu.profitMarginMinor, 'murabaha profit portions');
  for (const r of mu.schedule) { eq(r.costPortionMinor + r.profitPortionMinor, r.amountMinor, `murabaha ${r.no} split`); ok(['paid', 'due', 'overdue', 'upcoming'].includes(r.state), `murabaha ${r.no} state`); if (r.txnId) { const t = d.transactions.find((x) => x.id === r.txnId); ok(t.amount === -r.amountMinor && t.status === 'completed' && t.meta.instalmentNo === r.no, `murabaha ${r.no} txn`); } }
  eq(mu.paidCount, mu.schedule.filter((r) => r.state === 'paid').length, 'murabaha paidCount'); eq(mu.paidMinor + mu.remainingMinor, mu.sellingPriceMinor, 'murabaha paid + remaining');
  eq(mu.overdueCount, mu.schedule.filter((r) => r.state === 'overdue').length, 'murabaha overdue count'); ok(mu.overdueCount >= 1, 'has an overdue murabaha demo row');
  const od = mu.schedule.find((r) => r.state === 'overdue'); const ft = d.transactions.find((t) => t.id === od.failedTxnId); ok(!!ft && ft.status === 'failed', 'overdue row links failed txn');
  if (ft) { const cur = asc.filter((t) => t.accountId === ft.accountId && t.status === 'completed' && t.id < ft.id); const b = cur.length ? cur.at(-1).balanceAfter : d.accounts.find((a) => a.id === ft.accountId).openingBalanceMinor; ok(b < -ft.amount, 'failed SI really had insufficient balance'); }
  ok(/ibra/i.test(mu.contractText.en) && /discretion/i.test(mu.contractText.en), 'early-settlement ibra wording');
}
// ---- Ijara ----
const ij = d.financing.find((f) => f.type === 'ijara');
eq(ij.schedule.length, ij.termMonths, 'ijara rows'); eq(ij.paidMinor + ij.remainingMinor, ij.rentalMinor * ij.termMonths, 'ijara total');
for (const r of ij.schedule) if (r.txnId) { const t = d.transactions.find((x) => x.id === r.txnId); ok(t.amount === -r.rentalMinor && t.meta.instalmentNo === r.no, `ijara ${r.no} txn`); }
eq(ij.schedule.filter((r) => r.state === 'paid').length, ij.paidCount, 'ijara paid count');
// every window instalment has a txn
for (const f of d.financing) for (const r of f.schedule) if (r.state === 'paid' && r.dueDate >= d.calendar.ledgerWindowStart) ok(!!r.txnId, `${f.id} #${r.no} paid in window needs txn`);

// ---- zakat ----
const z = d.zakat; const zr = (mg, ppg) => rhu(mg * ppg, 1000);
eq(z.nisab.gold.nisabMinor, zr(z.nisab.gold.milligrams, z.nisab.gold.pricePerGramMinor), 'gold nisab'); eq(z.nisab.silver.nisabMinor, zr(z.nisab.silver.milligrams, z.nisab.silver.pricePerGramMinor), 'silver nisab');
eq(z.nisab.source, 'demo', 'nisab source demo'); ok(!!z.nisab.priceDate, 'nisab price date');
eq(z.lastPayment.totalMinor, rhu(z.lastPayment.netZakatableMinor * 25, 1000), 'last zakat = 2.5%'); eq(z.lastPayment.recipients.reduce((s, r) => s + r.amountMinor, 0), z.lastPayment.totalMinor, 'last zakat recipients sum');
for (const r of z.lastPayment.recipients) { const c = d.charities.find((x) => x.id === r.charityId); ok(c && c.zakatEligible, `zakat recipient ${r.charityId}`); }
for (const s of z.assetSuggestions) if (s.sourceAccountId) eq(s.valueMinor, d.accounts.find((a) => a.id === s.sourceAccountId).balanceMinor, `zakat suggestion ${s.id} equals balance`);
ok(z.zakatDate.nextGregorianApprox === '2027-02-08' && z.zakatDate.daysAway === 46, 'zakat date');
for (const c of d.charities) eq(c.registration.label, 'demo', `charity ${c.id} label`);

// ---- cards, notifications, misc ----
ok(d.cards.length >= 1 && d.cards.every((c) => c.kind === 'debit' && c.network === 'Visa'), 'debit Visa only');
for (const c of d.cards) { eq(c.limits.atmDailyBankMaxMinor, 20000000, 'atm bank max'); eq(c.limits.posDailyBankMaxMinor, 25000000, 'pos bank max'); ok(c.limits.atmDailyUserMinor <= c.limits.atmDailyBankMaxMinor && c.limits.posDailyUserMinor <= c.limits.posDailyBankMaxMinor, 'user limits within bank max'); for (const k of ['online', 'overseas', 'contactless']) ok(typeof c.controls[k] === 'boolean', `control ${k}`); ok(accIds.has(c.accountId), 'card account'); }
ok(d.notifications.some((n) => n.kind === 'security' && n.alwaysDeliver && n.quiet.inWindow && !n.quiet.delayed), 'fraud alert passes quiet window');
ok(d.notifications.some((n) => n.quiet.delayed && n.deliveredAt > n.createdAt), 'a delayed notification demo');
for (const n of d.notifications) { ok(n.deliveredAt >= n.createdAt, `${n.id} delivery order`); if (n.kind === 'security') ok(n.alwaysDeliver && !n.quiet.delayed, `${n.id} security always delivers`); if (n.link?.id && n.link.screen === 'transaction') ok(!!d.transactions.find((t) => t.id === n.link.id), `${n.id} link`); }
for (const s of d.scheduled) { ok(accIds.has(s.fromAccountId), `${s.id} from`); ok(s.nextRunOn > d.calendar.today, `${s.id} next run in future`); }
for (const b of d.billAccounts) ok(d.billers.some((x) => x.id === b.billerId), `bill ${b.id}`);
for (const nm of ['CEB', 'LECO', 'SLT', 'Dialog', 'Mobitel', 'NWSDB']) ok(d.billers.some((b) => b.short === nm), `biller ${nm}`);
for (const p of d.payees) ok(p.bankName && p.branch && p.accountNumber, `payee ${p.id}`);
ok(d.payees.some((p) => !p.isAmana), 'other-bank payee');
ok(d.help.faqs.every((f) => ['en', 'si', 'ta'].every((l) => f.q[l] && f.a[l])), 'faq trilingual');
ok(d.branches.some((b) => b.address.includes('353 Galle Road')), 'HQ address');
const mm = d.limits.otherBank; ok(mm.dailyUserMinor <= mm.dailyMaxMinor, 'limits');

if (errors.length) { console.error(`FAILED: ${errors.length} violation(s) in ${checks} checks`); for (const e of errors.slice(0, 60)) console.error(' - ' + e); process.exit(1); }
console.log(`OK: ${checks} checks passed (${d.transactions.length} transactions, ${d.accounts.length} accounts, ${d.pots.length} pots, ${d.financing.length} financings).`);
