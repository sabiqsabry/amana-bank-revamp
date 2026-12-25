import { cx } from './cx';
import s from './PlanBar.module.css';

export interface PlanBarProps { actualMinor: number; planMinor: number | null; targetMinor: number | null; label: string; className?: string }
/** Plan against actual: the fill is what you have, the tick is where the plan says you should be, the end is the target. Text alternative included. */
export function PlanBar({ actualMinor, planMinor, targetMinor, label, className }: PlanBarProps) {
  const max = Math.max(targetMinor ?? 0, planMinor ?? 0, actualMinor, 1);
  const pct = (n: number) => `${Math.min(100, (n / max) * 100)}%`;
  const state = planMinor == null ? 'no plan' : actualMinor >= planMinor ? 'on or ahead of plan' : 'behind plan';
  return (
    <div className={cx(s.bar, className)} role="img" aria-label={`${label}: ${state}`}>
      <span className={s.fill} style={{ width: pct(actualMinor) }} />
      {planMinor != null && <span className={s.tick} style={{ insetInlineStart: pct(planMinor) }} />}
    </div>
  );
}
