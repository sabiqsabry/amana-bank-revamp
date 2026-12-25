import { monthOf } from '../../domain/dates';
import { planVsActual, simplePlan } from '../../domain/share';
import type { Pot } from '../../domain/models';

/** Plan against actual for one pot (series if the pot has one, otherwise monthly plan x months so far, capped at target). */
export function potPlan(p: Pot, today: string) {
  const month = monthOf(today);
  const series = planVsActual(p.planSeries, month, p.balanceMinor);
  if (series) return { planMinor: series.planMinor, actualMinor: series.actualMinor };
  if (p.targetMinor == null && p.monthlyPlanMinor <= 100000 && p.kind === 'giving') return { planMinor: null as number | null, actualMinor: p.balanceMinor };
  return { planMinor: simplePlan(p.monthlyPlanMinor, p.startMonth, month, p.targetMinor) as number | null, actualMinor: p.balanceMinor };
}
