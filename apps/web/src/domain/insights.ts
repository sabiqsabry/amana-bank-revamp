// Spending insights computed from transactions. Own-account moves and pot/term placements are not spending.
import { addMonths, monthOf } from './dates';
import type { Minor, Transaction, TxnCategory, YmdString } from './models';

export type Period = 'this-month' | 'last-month' | '3-months' | 'window';
export interface PeriodRange { id: Period; from: YmdString; to: YmdString; label: string }
export const PERIODS: { id: Period; label: string }[] = [
  { id: 'this-month', label: 'This month' }, { id: 'last-month', label: 'Last month' }, { id: '3-months', label: 'Last 3 months' }, { id: 'window', label: 'All 6 months' },
];
const lastDay = (ym: string): YmdString => new Date(Date.UTC(Number(ym.slice(0, 4)), Number(ym.slice(5, 7)), 0)).toISOString().slice(0, 10);
export function periodRange(id: Period, today: YmdString, windowStart: YmdString): PeriodRange {
  const thisM = monthOf(today);
  const label = PERIODS.find((p) => p.id === id)!.label;
  if (id === 'this-month') return { id, from: `${thisM}-01`, to: today, label };
  if (id === 'last-month') { const m = monthOf(addMonths(`${thisM}-01`, -1)); return { id, from: `${m}-01`, to: lastDay(m), label }; }
  if (id === '3-months') return { id, from: `${monthOf(addMonths(`${thisM}-01`, -2))}-01`, to: today, label };
  return { id, from: windowStart, to: today, label };
}
/** What to compare a period with: the same stretch of the previous month, or the three months before. null when there is no earlier data to compare. */
export const previousRange = (r: PeriodRange, windowStart: YmdString): { from: YmdString; to: YmdString } | null => {
  let prev: { from: YmdString; to: YmdString } | null = null;
  if (r.id === 'this-month' || r.id === 'last-month') {
    const m = monthOf(addMonths(`${monthOf(r.from)}-01`, -1));
    const day = Number(r.to.slice(8, 10));
    prev = { from: `${m}-01`, to: r.id === 'this-month' ? `${m}-${String(Math.min(day, Number(lastDay(m).slice(8, 10)))).padStart(2, '0')}` : lastDay(m) };
  } else if (r.id === '3-months') {
    const first = monthOf(addMonths(`${monthOf(r.from)}-01`, -3));
    prev = { from: `${first}-01`, to: lastDay(monthOf(addMonths(`${monthOf(r.from)}-01`, -1))) };
  }
  return prev && prev.to >= windowStart ? prev : null;
};

const isSpend = (t: Transaction) => t.status === 'completed' && t.amount < 0 && t.category !== 'savings' && t.category !== 'transfer' && !t.meta.counterTxnId;
export const inRange = (t: Transaction, from: YmdString, to: YmdString) => t.valueDate >= from && t.valueDate <= to;

export interface CategoryTotal { category: TxnCategory; spentMinor: Minor; count: number; shareBps: number }
export interface MerchantTotal { name: string; spentMinor: Minor; count: number }
export interface MonthTotal { month: string; spentMinor: Minor; receivedMinor: Minor }
export interface Summary {
  spentMinor: Minor; receivedMinor: Minor; byCategory: CategoryTotal[]; byMonth: MonthTotal[]; merchants: MerchantTotal[];
  giving: { zakatMinor: Minor; sadaqahMinor: Minor; purificationMinor: Minor; roundUpMinor: Minor };
}
export function summarise(txns: Transaction[], from: YmdString, to: YmdString): Summary {
  const rows = txns.filter((t) => t.status === 'completed' && inRange(t, from, to));
  const spend = rows.filter(isSpend);
  const spentMinor = spend.reduce((s, t) => s - t.amount, 0);
  const cat = new Map<TxnCategory, { spentMinor: number; count: number }>();
  const mer = new Map<string, { spentMinor: number; count: number }>();
  for (const t of spend) {
    const c = cat.get(t.category) ?? { spentMinor: 0, count: 0 }; c.spentMinor -= t.amount; c.count++; cat.set(t.category, c);
    const name = t.counterparty?.merchant?.name ?? t.counterparty?.name ?? t.description;
    if (t.category === 'fees' || t.category === 'financing' || t.category === 'giving') continue;
    const m = mer.get(name) ?? { spentMinor: 0, count: 0 }; m.spentMinor -= t.amount; m.count++; mer.set(name, m);
  }
  const mon = new Map<string, MonthTotal>();
  for (const t of rows) {
    if (t.meta.counterTxnId || t.category === 'transfer') continue;
    const k = monthOf(t.valueDate); const m = mon.get(k) ?? { month: k, spentMinor: 0, receivedMinor: 0 };
    if (isSpend(t)) m.spentMinor -= t.amount; else if (t.amount > 0 && t.category !== 'savings') m.receivedMinor += t.amount;
    mon.set(k, m);
  }
  const giving = { zakatMinor: 0, sadaqahMinor: 0, purificationMinor: 0, roundUpMinor: 0 };
  for (const t of spend) if (t.category === 'giving') {
    const p = (t.meta.purpose ?? '').toLowerCase();
    if (p.includes('zakat')) giving.zakatMinor -= t.amount; else if (p.includes('purif')) giving.purificationMinor -= t.amount; else giving.sadaqahMinor -= t.amount;
  }
  for (const t of rows) if (t.meta.roundUpMinor) giving.roundUpMinor += t.meta.roundUpMinor;
  return {
    spentMinor, receivedMinor: rows.filter((t) => t.amount > 0 && t.category !== 'savings' && t.category !== 'transfer' && !t.meta.counterTxnId).reduce((s, t) => s + t.amount, 0),
    byCategory: [...cat.entries()].map(([category, v]) => ({ category, ...v, shareBps: spentMinor ? Math.round((v.spentMinor * 10000) / spentMinor) : 0 })).sort((a, b) => b.spentMinor - a.spentMinor),
    byMonth: [...mon.values()].sort((a, b) => a.month.localeCompare(b.month)),
    merchants: [...mer.entries()].map(([name, v]) => ({ name, ...v })).sort((a, b) => b.spentMinor - a.spentMinor),
    giving,
  };
}
/** Change from one period to the next. null when there is nothing to compare against. */
export function changeBps(current: Minor, previous: Minor): number | null { return previous > 0 ? Math.round(((current - previous) * 10000) / previous) : null; }
