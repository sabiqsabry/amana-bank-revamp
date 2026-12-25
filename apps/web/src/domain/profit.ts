// Profit statement arithmetic reproduced from the stored daily balances (SCHEMA.md "profitHistory"):
//   dailyBalanceSum = sum of each day's closing balance
//   avgDailyBalance = roundHalfUp(dailyBalanceSum, days)
//   profit          = roundHalfUp(avg x poolGrossRateBps x customerRatioPct x days, 10000 x 100 x 365)   // actual/365
import { roundHalfUp } from './money';
import { averageDailyBalance, effectiveCustomerRateBps, profitForMonth } from './share';
import type { Minor, ProfitStatement, ProfitWorking } from './models';

export interface ProfitSteps {
  days: number; dailySumMinor: Minor; avgDailyMinor: Minor; profitMinor: Minor; effectiveBps: number;
  /** The numerator and denominator of the final division, so the page can print them. */ numerator: bigint; denominator: bigint;
}
export function workProfit(daily: { closingMinor: Minor }[], rate: { poolGrossRateBps: number; customerRatioPct: number }): ProfitSteps {
  const days = daily.length;
  const dailySumMinor = daily.reduce((s, d) => s + d.closingMinor, 0);
  const avgDailyMinor = averageDailyBalance(dailySumMinor, days);
  return {
    days, dailySumMinor, avgDailyMinor, profitMinor: profitForMonth(avgDailyMinor, rate.poolGrossRateBps, rate.customerRatioPct, days),
    effectiveBps: effectiveCustomerRateBps(rate.poolGrossRateBps, rate.customerRatioPct),
    numerator: BigInt(avgDailyMinor) * BigInt(rate.poolGrossRateBps) * BigInt(rate.customerRatioPct) * BigInt(days), denominator: 10000n * 100n * 365n,
  };
}

export interface ProfitCheck { id: 'days' | 'sum' | 'avg' | 'rate' | 'profit' | 'closing' | 'ratio'; stored: number; computed: number; ok: boolean }
/** Recompute everything from the daily balances and compare with the stored statement. */
export function verifyProfit(w: ProfitWorking): { ok: boolean; steps: ProfitSteps; checks: ProfitCheck[] } {
  const st = w.statement;
  const steps = workProfit(w.daily, w.rate);
  const row = (id: ProfitCheck['id'], stored: number, computed: number): ProfitCheck => ({ id, stored, computed, ok: stored === computed });
  const checks = [
    row('days', st.days, steps.days), row('sum', st.dailyBalanceSumMinor, steps.dailySumMinor), row('avg', st.avgDailyBalanceMinor, steps.avgDailyMinor),
    row('rate', st.effectiveCustomerRateBps, steps.effectiveBps), row('profit', st.profitMinor, steps.profitMinor),
    row('closing', st.closingBalanceMinor, w.daily.at(-1)?.closingMinor ?? -1), row('ratio', 100, st.customerRatioPct + st.bankRatioPct),
  ];
  return { ok: checks.every((c) => c.ok), steps, checks };
}

export interface AnnualProfit { year: string; months: number; days: number; profitMinor: Minor; avgDailyMinor: Minor; firstMonth: string; lastMonth: string; rows: ProfitStatement[] }
/** Calendar-year roll-up of announced profit that was actually credited. `avgDailyMinor` weights each month by its days. */
export function annualProfit(statements: ProfitStatement[], year: string): AnnualProfit | null {
  const rows = statements.filter((s) => s.month.startsWith(year)).sort((a, b) => a.month.localeCompare(b.month));
  if (!rows.length) return null;
  const days = rows.reduce((s, r) => s + r.days, 0);
  const sum = rows.reduce((s, r) => s + r.dailyBalanceSumMinor, 0);
  return { year, months: rows.length, days, profitMinor: rows.reduce((s, r) => s + r.profitMinor, 0), avgDailyMinor: roundHalfUp(sum, days), firstMonth: rows[0]!.month, lastMonth: rows.at(-1)!.month, rows };
}
export const profitYears = (statements: ProfitStatement[]): string[] => [...new Set(statements.map((s) => s.month.slice(0, 4)))].sort().reverse();
