// Pure arithmetic shared by generate-mock.mjs and (as a reference implementation) by the apps.
// UNOFFICIAL concept. All rates, ratios and prices used with these functions are demo values.
// Money is integer minor units (LKR cents). No floating point is used for money: every division goes
// through roundHalfUp(numerator, denominator) on non-negative integers.

/** round(n / d) with halves rounding up; n >= 0, d > 0, both integers. */
export const roundHalfUp = (n, d) => Math.floor((2 * n + d) / (2 * d));

// ---- dates (all "local" Asia/Colombo calendar dates as 'YYYY-MM-DD' strings) -----------------------
export const ymd = (y, m, d) => `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
export const parseYmd = (s) => { const [y, m, d] = s.slice(0, 10).split('-').map(Number); return { y, m, d }; };
export const daysInMonth = (y, m) => new Date(Date.UTC(y, m, 0)).getUTCDate();
export const dayNumber = (s) => { const { y, m, d } = parseYmd(s); return Math.round(Date.UTC(y, m - 1, d) / 86400000); };
export const addDays = (s, n) => new Date((dayNumber(s) + n) * 86400000).toISOString().slice(0, 10);
/** Add n calendar months to the date `anchor`, keeping the anchor's day-of-month (clamped to month end). */
export function addMonths(anchor, n) {
  const { y, m, d } = parseYmd(anchor);
  const idx = y * 12 + (m - 1) + n;
  const ny = Math.floor(idx / 12), nm = (idx % 12) + 1;
  return ymd(ny, nm, Math.min(d, daysInMonth(ny, nm)));
}
export const monthKey = (s) => s.slice(0, 7);

// ---- Mudaraba profit distribution -----------------------------------------------------------------
/**
 * profitCredited = round( avgDailyBalance * grossRateBps/10000 * customerRatioPct/100 * days/365 )
 * grossRateBps: announced annualised pool profit rate before the customer:bank split, in basis points.
 * customerRatioPct: customer's share of the profit, integer percent (bank share = 100 - this).
 * days: days in the profit period (actual/365).
 */
export const profitCredited = ({ avgDailyBalance, grossRateBps, customerRatioPct, days }) =>
  roundHalfUp(avgDailyBalance * grossRateBps * customerRatioPct * days, 10000 * 100 * 365);

/** Effective annualised customer rate in basis points (may be fractional; shown, not used for arithmetic). */
export const effectiveRateBps = (grossRateBps, customerRatioPct) => (grossRateBps * customerRatioPct) / 100;

// ---- Diminishing Musharaka ------------------------------------------------------------------------
/**
 * One row per month. The bank owns `bankUnits` of `totalUnits` equal units of the property.
 *   rent_t      = round( bankUnitsBefore * unitMinor * rentRateBps / (10000 * 12) )   (rent on the bank's remaining share)
 *   buyout_t    = unitsBought_t * unitMinor                                           (customer buys units from the bank)
 *   instalment_t= rent_t + buyout_t
 * unitsBought_t = round((targetInstalment - rent_t) / unitMinor) for t < months; the last month buys every remaining unit.
 */
export function buildDmSchedule({ unitMinor, bankUnits0, totalUnits, rentRateBps, months, firstDueDate, targetInstalment }) {
  const rows = [];
  let bank = bankUnits0;
  for (let t = 1; t <= months; t++) {
    const rent = roundHalfUp(bank * unitMinor * rentRateBps, 10000 * 12);
    let bought = t === months ? bank : Math.max(0, Math.min(bank, roundHalfUp(Math.max(0, targetInstalment - rent), unitMinor)));
    const after = bank - bought;
    const customerUnitsAfter = totalUnits - after;
    const customerShareBps = Math.round((customerUnitsAfter * 10000) / totalUnits);
    rows.push({
      no: t,
      dueDate: addMonths(firstDueDate, t - 1),
      bankUnitsBefore: bank,
      rentMinor: rent,
      unitsBought: bought,
      buyoutMinor: bought * unitMinor,
      instalmentMinor: rent + bought * unitMinor,
      bankUnitsAfter: after,
      customerUnitsAfter,
      customerShareBpsAfter: customerShareBps,
      bankShareBpsAfter: 10000 - customerShareBps,
    });
    bank = after;
  }
  return rows;
}

/** Search a target instalment (step = 100 LKR) around the annuity so the final month is as close to the others as possible. */
export function chooseDmInstalment(params) {
  const { unitMinor, bankUnits0, rentRateBps, months } = params;
  const i = rentRateBps / 10000 / 12;
  const pv = bankUnits0 * unitMinor;
  const annuity = (pv * i) / (1 - Math.pow(1 + i, -months));
  const step = 10000; // Rs 100
  const base = Math.round(annuity / step) * step;
  let best = null;
  for (let k = -80; k <= 80; k++) {
    const target = base + k * step;
    const rows = buildDmSchedule({ ...params, targetInstalment: target });
    if (rows.slice(0, -1).some((r) => r.bankUnitsAfter <= 0)) continue; // paid off early: reject
    const last = rows[rows.length - 1];
    const score = Math.abs(last.instalmentMinor - target);
    if (!best || score < best.score) best = { target, score };
  }
  return best.target;
}

// ---- Murabaha -------------------------------------------------------------------------------------
/**
 * Selling price = cost price + disclosed profit margin (fixed at contract date). Equal instalments.
 * Each instalment is split straight-line into a cost portion and a profit portion; the last row absorbs rounding.
 */
export function buildMurabahaSchedule({ costMinor, marginMinor, count, firstDueDate }) {
  const selling = costMinor + marginMinor;
  if (selling % count !== 0) throw new Error('selling price must divide evenly into instalments for the demo');
  const inst = selling / count;
  const rows = [];
  let costLeft = costMinor, profitLeft = marginMinor;
  for (let n = 1; n <= count; n++) {
    const cost = n === count ? costLeft : roundHalfUp(costMinor, count);
    const profit = inst - cost;
    costLeft -= cost; profitLeft -= profit;
    rows.push({ no: n, dueDate: addMonths(firstDueDate, n - 1), amountMinor: inst, costPortionMinor: cost, profitPortionMinor: profit });
  }
  if (costLeft !== 0 || profitLeft !== 0) throw new Error('murabaha split does not reconcile');
  return rows;
}

// ---- Zakat ----------------------------------------------------------------------------------------
/** nisab (minor units) = milligrams * price-per-gram(minor) / 1000, rounded. */
export const nisabMinor = (milligrams, pricePerGramMinor) => roundHalfUp(milligrams * pricePerGramMinor, 1000);
/** zakat = 2.5% of net zakatable wealth = round(net * 25 / 1000). */
export const zakatDue = (netMinor) => roundHalfUp(netMinor * 25, 1000);

// ---- Sadaqah round-up -----------------------------------------------------------------------------
/** Amount rounded up to the next multiple of `incrementMinor`; 0 if the spend is already a multiple. */
export const roundUpMinor = (spendMinor, incrementMinor) => (incrementMinor - (spendMinor % incrementMinor)) % incrementMinor;
