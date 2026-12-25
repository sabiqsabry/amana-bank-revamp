// Share maths: profit sharing, ownership movement, plan versus actual. Integers only.
import { mulDivRound, roundHalfUp } from './money';
import type { Bps, DmRow, Minor, MurabahaRow, Pct, PlanPoint } from './models';

/** Two shares that always sum to exactly the whole (basis points = 10 000). */
export interface Shares { customerBps: Bps; bankBps: Bps }
export const sharesFromPct = (customerPct: Pct): Shares => ({ customerBps: customerPct * 100, bankBps: 10000 - customerPct * 100 });
export function sharesFromUnits(customerUnits: number, totalUnits: number): Shares {
  const customerBps = Math.min(10000, roundHalfUp(customerUnits * 10000, totalUnits));
  return { customerBps, bankBps: 10000 - customerBps };
}
/** Split an amount by a customer percentage; customer gets the rounded half-up part, the bank the remainder, so parts always sum. */
export function splitByRatio(amountMinor: Minor, customerPct: Pct): { customerMinor: Minor; bankMinor: Minor } {
  const customerMinor = roundHalfUp(amountMinor * customerPct, 100);
  return { customerMinor, bankMinor: amountMinor - customerMinor };
}
/** Effective rate the customer sees = pool rate x customer ratio. */
export const effectiveCustomerRateBps = (poolGrossRateBps: Bps, customerRatioPct: Pct): number => roundHalfUp(poolGrossRateBps * customerRatioPct, 100);

/** Savings profit exactly as SCHEMA.md: actual/365. */
export function profitForMonth(avgDailyBalanceMinor: Minor, poolGrossRateBps: Bps, customerRatioPct: Pct, days: number): Minor {
  return mulDivRound(avgDailyBalanceMinor * customerRatioPct * days, poolGrossRateBps, 10000 * 100 * 365);
}
export function averageDailyBalance(dailyBalanceSumMinor: Minor, days: number): Minor { return roundHalfUp(dailyBalanceSumMinor, days); }

/** Illustrative maturity preview from the LAST announced rate only. Never a promise. */
export function illustrativeTermProfit(principalMinor: Minor, lastAnnouncedRateBps: Bps, tenorMonths: number): Minor {
  return mulDivRound(principalMinor * lastAnnouncedRateBps * tenorMonths, 1, 10000 * 12);
}

/** Murabaha: paid versus remaining, with the disclosed margin split. */
export function murabahaProgress(rows: MurabahaRow[]) {
  const paid = rows.filter((r) => r.state === 'paid');
  const paidMinor = paid.reduce((s, r) => s + r.amountMinor, 0);
  const totalMinor = rows.reduce((s, r) => s + r.amountMinor, 0);
  return { paidCount: paid.length, paidMinor, remainingMinor: totalMinor - paidMinor, totalMinor, paidBps: totalMinor ? roundHalfUp(paidMinor * 10000, totalMinor) : 0 };
}
/** Diminishing Musharaka: ownership moves each month. */
export const musharakaOwnership = (row: Pick<DmRow, 'customerShareBpsAfter' | 'bankShareBpsAfter'>): Shares => ({ customerBps: row.customerShareBpsAfter, bankBps: row.bankShareBpsAfter });

/** Plan versus actual for a pot. Positive `deltaMinor` = ahead of plan. */
export function planVsActual(series: PlanPoint[] | null, month: string, balanceMinor: Minor) {
  if (!series) return null;
  const point = series.find((p) => p.month === month) ?? [...series].reverse().find((p) => p.month <= month) ?? series[0];
  if (!point) return null;
  const actual = point.actualMinor ?? balanceMinor;
  return { planMinor: point.planMinor, actualMinor: actual, deltaMinor: actual - point.planMinor, month: point.month };
}
/** Pot without a series: plan = monthly plan x months elapsed since start (inclusive), capped at target. */
export function simplePlan(monthlyPlanMinor: Minor, startMonth: string, month: string, targetMinor: Minor | null): Minor {
  const [sy, sm] = startMonth.split('-').map(Number) as [number, number];
  const [y, m] = month.split('-').map(Number) as [number, number];
  const n = Math.max(0, (y - sy) * 12 + (m - sm) + 1);
  const plan = monthlyPlanMinor * n;
  return targetMinor == null ? plan : Math.min(plan, targetMinor);
}
