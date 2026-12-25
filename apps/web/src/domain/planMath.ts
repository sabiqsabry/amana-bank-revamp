// Plan maths: Zakat working, round-up, pot projection, Murabaha settlement. Pure, integer minor units, no UI, no I/O.
import { addMonths, daysBetween, monthOf } from './dates';
import { roundHalfUp } from './money';
import { zakatDue, type ZakatCalc } from './zakat';
import type { Minor, PotLedgerEntry, YmdString } from './models';

// ── Zakat ─────────────────────────────────────────────────────────────────────────────────────────
/** Value of a weight of metal. `grams` may have up to 3 decimals; the sum is done in integer milligrams. */
export function metalValueMinor(grams: number, pricePerGramMinor: Minor): Minor {
  const mg = Math.max(0, Math.round(grams * 1000));
  return roundHalfUp(mg * pricePerGramMinor, 1000);
}
export const gramsFromMg = (mg: number): number => mg / 1000;

export interface WorkingLine { id: string; label: string; valueMinor: Minor | null; text?: string; kind: 'asset' | 'liability' | 'subtotal' | 'threshold' | 'result' | 'note' }
/** Every line of the "how this was worked out" view, in order. Reads from a ZakatCalc so the view can never disagree with the result. */
export function zakatWorking(
  calc: ZakatCalc,
  o: { assets: { label: string; valueMinor: Minor }[]; liabilities: { label: string; valueMinor: Minor }[]; basis: 'gold' | 'silver'; nisabGrams: number; pricePerGramMinor: Minor; priceDate: string; ratePermille?: number },
): WorkingLine[] {
  const rate = o.ratePermille ?? 25;
  const lines: WorkingLine[] = [];
  for (const a of o.assets) lines.push({ id: `a-${lines.length}`, label: a.label, valueMinor: a.valueMinor, kind: 'asset' });
  lines.push({ id: 'assets', label: 'Total zakatable assets', valueMinor: calc.assetsMinor, kind: 'subtotal' });
  for (const l of o.liabilities) lines.push({ id: `l-${lines.length}`, label: l.label, valueMinor: -l.valueMinor, kind: 'liability' });
  lines.push({ id: 'net', label: 'Net zakatable wealth (assets minus deductions, never below zero)', valueMinor: calc.netMinor, kind: 'subtotal' });
  lines.push({ id: 'nisab', label: `Nisab on ${o.basis}: ${o.nisabGrams} g × LKR ${(o.pricePerGramMinor / 100).toLocaleString('en-US', { minimumFractionDigits: 2 })} per gram (demo price, ${o.priceDate})`, valueMinor: calc.nisabMinor, kind: 'threshold' });
  lines.push(calc.aboveNisab
    ? { id: 'rate', label: `Net wealth is at or above nisab, so ${rate / 10}% applies`, valueMinor: null, text: `${calc.netMinor} × ${rate} ÷ 1000, rounded half up`, kind: 'note' }
    : { id: 'rate', label: 'Net wealth is below nisab, so no Zakat is due on this basis', valueMinor: null, text: 'Short of nisab', kind: 'note' });
  lines.push({ id: 'due', label: 'Zakat due on these figures', valueMinor: calc.dueMinor, kind: 'result' });
  return lines;
}
export { zakatDue };

// ── Sadaqah round-up ──────────────────────────────────────────────────────────────────────────────
export const ROUNDUP_STEPS: { minor: Minor; label: string }[] = [
  { minor: 1000, label: 'Next LKR 10' }, { minor: 5000, label: 'Next LKR 50' }, { minor: 10000, label: 'Next LKR 100' },
];
/** Amount added to a spend to reach the next multiple of the step; 0 when the spend already is one. */
export const roundUpAmount = (spendMinor: Minor, stepMinor: Minor): Minor => (stepMinor <= 0 ? 0 : (stepMinor - (spendMinor % stepMinor)) % stepMinor);
/** Round-ups for a list of spends, stopping at the monthly cap. `alreadyMinor` is what the month has already given. */
export function simulateRoundUps(spendsMinor: Minor[], stepMinor: Minor, capMinor: Minor, alreadyMinor = 0): { totalMinor: Minor; count: number; reachedCap: boolean; perSpend: Minor[] } {
  let total = 0, count = 0, reached = false;
  const per: Minor[] = [];
  for (const s of spendsMinor) {
    const r = roundUpAmount(s, stepMinor);
    const room = Math.max(0, capMinor - alreadyMinor - total);
    const take = Math.min(r, room);
    if (r > 0 && take < r) reached = true;
    total += take; if (take > 0) count++; per.push(take);
  }
  return { totalMinor: total, count, reachedCap: reached || alreadyMinor + total >= capMinor, perSpend: per };
}
/** Sum of ledger entries of one kind inside a calendar year. */
export const yearTotal = (ledger: PotLedgerEntry[], kind: PotLedgerEntry['kind'], year: number): Minor => ledger.filter((e) => e.kind === kind && e.at.startsWith(String(year))).reduce((s, e) => s + e.amount, 0);

// ── Pots ──────────────────────────────────────────────────────────────────────────────────────────
/** Average net saved per month over the last `months` full calendar months before `today`'s month. Payouts count as negative. */
export function currentMonthlyRate(ledger: PotLedgerEntry[], today: YmdString, months = 3): Minor {
  const end = monthOf(today);
  const first = monthOf(addMonths(`${end}-01`, -months));
  const sum = ledger.filter((e) => { const m = e.at.slice(0, 7); return m >= first && m < end && e.kind !== 'initial'; }).reduce((s, e) => s + e.amount, 0);
  return Math.round(sum / months);
}
export interface Projection { reached: boolean; months: number | null; date: YmdString | null; monthlyMinor: Minor }
/** When the pot reaches its target if the person keeps saving at `monthlyMinor`. A projection of the person's own pace, never a profit forecast. */
export function projectFinish(balanceMinor: Minor, targetMinor: Minor | null, monthlyMinor: Minor, today: YmdString): Projection {
  if (targetMinor == null) return { reached: false, months: null, date: null, monthlyMinor };
  if (balanceMinor >= targetMinor) return { reached: true, months: 0, date: today, monthlyMinor };
  if (monthlyMinor <= 0) return { reached: false, months: null, date: null, monthlyMinor };
  const months = Math.ceil((targetMinor - balanceMinor) / monthlyMinor);
  return { reached: false, months, date: addMonths(today, months), monthlyMinor };
}
export type PlanState = 'ahead' | 'behind' | 'on';
export function planWording(actualMinor: Minor, planMinor: Minor, monthlyPlanMinor: Minor): { state: PlanState; deltaMinor: Minor; months: number } {
  const delta = actualMinor - planMinor;
  const months = monthlyPlanMinor > 0 ? Math.round((Math.abs(delta) / monthlyPlanMinor) * 10) / 10 : 0;
  return { state: delta === 0 ? 'on' : delta > 0 ? 'ahead' : 'behind', deltaMinor: delta, months };
}
/** Monthly amount needed from today to reach the target by the target date (rounded up to the cent). */
export function neededMonthly(balanceMinor: Minor, targetMinor: Minor | null, targetDate: YmdString | null, today: YmdString): Minor | null {
  if (targetMinor == null || targetDate == null) return null;
  const months = Math.max(1, Math.round(daysBetween(today, targetDate) / 30.4375));
  return Math.max(0, Math.ceil((targetMinor - balanceMinor) / months));
}

// ── Murabaha ──────────────────────────────────────────────────────────────────────────────────────
/** Early settlement: what is still owed, split into the cost and fixed profit still to come. Any rebate is the bank's discretion; `rebateMinor` is only what the person types in to see the effect. */
export function murabahaSettlement(rows: { state: string; costPortionMinor: number; profitPortionMinor: number; amountMinor: number }[], rebateMinor = 0) {
  const open = rows.filter((r) => r.state !== 'paid');
  const cost = open.reduce((s, r) => s + r.costPortionMinor, 0);
  const profit = open.reduce((s, r) => s + r.profitPortionMinor, 0);
  const outstanding = cost + profit;
  const rebate = Math.max(0, Math.min(rebateMinor, profit));
  return { openCount: open.length, costLeftMinor: cost, profitLeftMinor: profit, outstandingMinor: outstanding, rebateMinor: rebate, payableMinor: outstanding - rebate };
}

// ── Pot plan right now ────────────────────────────────────────────────────────────────────────────
import { planVsActual, simplePlan } from './share';
import type { Pot } from './models';
/** Plan against actual for one pot today: its series if it has one, otherwise monthly plan x months so far (capped at target). Giving pots with no target have no plan. */
export function planNow(p: Pick<Pot, 'planSeries' | 'balanceMinor' | 'monthlyPlanMinor' | 'startMonth' | 'targetMinor' | 'kind'>, today: YmdString): { planMinor: Minor | null; actualMinor: Minor } {
  const month = monthOf(today);
  const series = planVsActual(p.planSeries, month, p.balanceMinor);
  if (series) return { planMinor: series.planMinor, actualMinor: series.actualMinor };
  if (p.targetMinor == null && p.kind === 'giving') return { planMinor: null, actualMinor: p.balanceMinor };
  return { planMinor: simplePlan(p.monthlyPlanMinor, p.startMonth, month, p.targetMinor), actualMinor: p.balanceMinor };
}

export interface PotSeries { months: string[]; plan: number[]; actual: (number | null)[]; nowIndex: number }
/** Month-by-month plan and actual for a chart. Actual stops at the current month; the current month uses today's balance. */
export function buildPotSeries(p: Pick<Pot, 'planSeries' | 'ledger' | 'monthlyPlanMinor' | 'startMonth' | 'targetMinor' | 'targetDate' | 'balanceMinor'>, today: YmdString): PotSeries {
  const now = monthOf(today);
  if (p.planSeries?.length) {
    const months = p.planSeries.map((x) => x.month);
    const nowIndex = Math.max(0, months.findIndex((m) => m === now));
    return { months, plan: p.planSeries.map((x) => x.planMinor), actual: p.planSeries.map((x) => (x.month > now ? null : x.month === now ? p.balanceMinor : x.actualMinor)), nowIndex };
  }
  const months: string[] = [];
  const endMonth = p.targetDate ? monthOf(p.targetDate) : monthOf(addMonths(`${now}-01`, 12));
  for (let m = p.startMonth; m <= endMonth && months.length < 96; m = monthOf(addMonths(`${m}-01`, 1))) months.push(m);
  if (!months.includes(now)) months.push(now);
  months.sort();
  const plan = months.map((m) => simplePlan(p.monthlyPlanMinor, p.startMonth, m, p.targetMinor));
  const actual = months.map((m) => (m > now ? null : m === now ? p.balanceMinor : p.ledger.filter((e) => e.at.slice(0, 7) <= m).reduce((a, e) => a + e.amount, 0)));
  return { months, plan, actual, nowIndex: months.indexOf(now) };
}
