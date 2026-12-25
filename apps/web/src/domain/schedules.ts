// TypeScript port of the schedule maths in shared/finance.mjs (the reference implementation), plus the extra-payment simulator.
// Money is integer minor units; every division goes through roundHalfUp.
import { addMonths } from './dates';
import { roundHalfUp } from './money';
import type { Bps, Minor, YmdString } from './models';

export interface DmParams { unitMinor: Minor; bankUnits0: number; totalUnits: number; rentRateBps: Bps; months: number; firstDueDate: YmdString; targetInstalment: Minor }
export interface DmCalcRow {
  no: number; dueDate: YmdString; bankUnitsBefore: number; rentMinor: Minor; unitsBought: number; buyoutMinor: Minor; instalmentMinor: Minor;
  bankUnitsAfter: number; customerUnitsAfter: number; customerShareBpsAfter: Bps; bankShareBpsAfter: Bps;
}
/** rent = round(bankUnits x unit x rentRate / (10000 x 12)); buy-out = units x unit; the last month buys every remaining unit. */
export function buildDmSchedule(p: DmParams): DmCalcRow[] {
  const rows: DmCalcRow[] = [];
  let bank = p.bankUnits0;
  for (let t = 1; t <= p.months; t++) {
    const rent = roundHalfUp(bank * p.unitMinor * p.rentRateBps, 10000 * 12);
    const bought = t === p.months ? bank : Math.max(0, Math.min(bank, roundHalfUp(Math.max(0, p.targetInstalment - rent), p.unitMinor)));
    const after = bank - bought;
    const customerUnitsAfter = p.totalUnits - after;
    const customerShareBps = Math.round((customerUnitsAfter * 10000) / p.totalUnits);
    rows.push({ no: t, dueDate: addMonths(p.firstDueDate, t - 1), bankUnitsBefore: bank, rentMinor: rent, unitsBought: bought, buyoutMinor: bought * p.unitMinor, instalmentMinor: rent + bought * p.unitMinor, bankUnitsAfter: after, customerUnitsAfter, customerShareBpsAfter: customerShareBps, bankShareBpsAfter: 10000 - customerShareBps });
    bank = after;
  }
  return rows;
}
/** Target instalment (step Rs 100) closest to the annuity so the last month is as close to the others as possible. */
export function chooseDmInstalment(p: Omit<DmParams, 'targetInstalment' | 'totalUnits'> & { totalUnits?: number }): Minor {
  const i = p.rentRateBps / 10000 / 12;
  const pv = p.bankUnits0 * p.unitMinor;
  const annuity = (pv * i) / (1 - Math.pow(1 + i, -p.months));
  const step = 10000;
  const base = Math.round(annuity / step) * step;
  let best: { target: number; score: number } | null = null;
  for (let k = -80; k <= 80; k++) {
    const target = base + k * step;
    const rows = buildDmSchedule({ ...p, totalUnits: p.totalUnits ?? p.bankUnits0, targetInstalment: target });
    if (rows.slice(0, -1).some((r) => r.bankUnitsAfter <= 0)) continue;
    const last = rows[rows.length - 1]!;
    const score = Math.abs(last.instalmentMinor - target);
    if (!best || score < best.score) best = { target, score };
  }
  return best ? best.target : base;
}

export interface MurabahaCalcRow { no: number; dueDate: YmdString; amountMinor: Minor; costPortionMinor: Minor; profitPortionMinor: Minor }
export function buildMurabahaSchedule(p: { costMinor: Minor; marginMinor: Minor; count: number; firstDueDate: YmdString }): MurabahaCalcRow[] {
  const selling = p.costMinor + p.marginMinor;
  if (selling % p.count !== 0) throw new Error('selling price must divide evenly into instalments for the demo');
  const inst = selling / p.count;
  const rows: MurabahaCalcRow[] = [];
  let costLeft = p.costMinor, profitLeft = p.marginMinor;
  for (let n = 1; n <= p.count; n++) {
    const cost = n === p.count ? costLeft : roundHalfUp(p.costMinor, p.count);
    const profit = inst - cost;
    costLeft -= cost; profitLeft -= profit;
    rows.push({ no: n, dueDate: addMonths(p.firstDueDate, n - 1), amountMinor: inst, costPortionMinor: cost, profitPortionMinor: profit });
  }
  if (costLeft !== 0 || profitLeft !== 0) throw new Error('murabaha split does not reconcile');
  return rows;
}

// ── Extra-payment simulator (Diminishing Musharaka) ───────────────────────────────────────────────
export type ExtraMode = 'shorten' | 'lower';
export interface ExtraSim {
  extraUnits: number; usedMinor: Minor; leftoverMinor: Minor;
  before: { customerBps: Bps; bankBps: Bps; remainingMonths: number; rentLeftMinor: Minor; instalmentMinor: Minor; endDate: YmdString };
  after: { customerBps: Bps; bankBps: Bps; remainingMonths: number; rentLeftMinor: Minor; instalmentMinor: Minor; endDate: YmdString; nextRentMinor: Minor };
  rentSavedMinor: Minor; monthsSaved: number; rowsAfter: DmCalcRow[];
}
/** What happens to ownership, rent and the end date if the person buys extra units now. Illustrative; the contract and the bank decide. */
export function simulateExtraPayment(o: {
  unitMinor: Minor; totalUnits: number; rentRateBps: Bps; bankUnitsNow: number; nextDueDate: YmdString; remainingMonths: number; targetInstalment: Minor; extraMinor: Minor; mode: ExtraMode;
}): ExtraSim {
  const maxUnits = o.bankUnitsNow;
  const extraUnits = Math.max(0, Math.min(maxUnits, Math.floor(o.extraMinor / o.unitMinor)));
  const base = { unitMinor: o.unitMinor, totalUnits: o.totalUnits, rentRateBps: o.rentRateBps, months: o.remainingMonths, firstDueDate: o.nextDueDate };
  const beforeRows = buildDmSchedule({ ...base, bankUnits0: o.bankUnitsNow, targetInstalment: o.targetInstalment });
  const bankAfter = o.bankUnitsNow - extraUnits;
  let target = o.targetInstalment;
  let rowsAfter: DmCalcRow[];
  if (bankAfter === 0) rowsAfter = [];
  else if (o.mode === 'lower') {
    target = chooseDmInstalment({ ...base, bankUnits0: bankAfter });
    rowsAfter = buildDmSchedule({ ...base, bankUnits0: bankAfter, targetInstalment: target });
  } else {
    const all = buildDmSchedule({ ...base, bankUnits0: bankAfter, targetInstalment: target });
    const end = all.findIndex((r) => r.bankUnitsAfter === 0);
    rowsAfter = end >= 0 ? all.slice(0, end + 1) : all;
  }
  const sumRent = (rs: DmCalcRow[]) => rs.reduce((s, r) => s + r.rentMinor, 0);
  const shares = (units: number) => { const c = Math.round(((o.totalUnits - units) * 10000) / o.totalUnits); return { customerBps: c, bankBps: 10000 - c }; };
  const endOf = (rs: DmCalcRow[], fallback: YmdString) => rs.length ? rs[rs.length - 1]!.dueDate : fallback;
  const lastBefore = beforeRows[beforeRows.length - 1]!;
  const beforeInst = beforeRows[0]?.instalmentMinor ?? 0;
  return {
    extraUnits, usedMinor: extraUnits * o.unitMinor, leftoverMinor: o.extraMinor - extraUnits * o.unitMinor,
    before: { ...shares(o.bankUnitsNow), remainingMonths: beforeRows.length, rentLeftMinor: sumRent(beforeRows), instalmentMinor: beforeInst, endDate: lastBefore.dueDate },
    after: { ...shares(bankAfter), remainingMonths: rowsAfter.length, rentLeftMinor: sumRent(rowsAfter), instalmentMinor: rowsAfter[0]?.instalmentMinor ?? 0, endDate: endOf(rowsAfter, o.nextDueDate), nextRentMinor: rowsAfter[0]?.rentMinor ?? 0 },
    rentSavedMinor: sumRent(beforeRows) - sumRent(rowsAfter), monthsSaved: beforeRows.length - rowsAfter.length, rowsAfter,
  };
}

/** CSV text for a schedule download. Plain text, no network. */
export function scheduleCsv(header: string[], rows: (string | number)[][]): string {
  const esc = (v: string | number) => { const s = String(v); return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s; };
  return [header, ...rows].map((r) => r.map(esc).join(',')).join('\n');
}
