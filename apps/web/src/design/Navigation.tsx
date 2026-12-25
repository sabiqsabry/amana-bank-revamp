import { Fragment } from 'react';
import { Link } from 'react-router';
import { ChevronRight } from 'lucide-react';
import { cx } from './cx';
import s from './Navigation.module.css';

export interface Crumb { label: string; to?: string }
export function Breadcrumb({ items, label = 'Breadcrumb', className }: { items: Crumb[]; label?: string; className?: string }) {
  return (
    <nav aria-label={label} className={cx(s.crumbs, className)}>
      <ol>
        {items.map((c, i) => (
          <Fragment key={`${c.label}-${i}`}>
            <li>{c.to && i < items.length - 1 ? <Link to={c.to}>{c.label}</Link> : <span aria-current={i === items.length - 1 ? 'page' : undefined}>{c.label}</span>}</li>
            {i < items.length - 1 && <li aria-hidden className={s.sep}><ChevronRight size={14} /></li>}
          </Fragment>
        ))}
      </ol>
    </nav>
  );
}

export interface Step { id: string; label: string }
/** Ordered steps for money flows: payee, amount, review, authorise, result. Drawn as segments, like the Share Bar. */
export function Stepper({ steps, current, className }: { steps: Step[]; current: number; className?: string }) {
  return (
    <nav aria-label="Progress" className={cx(s.stepper, className)}>
      <p className={s.compact} aria-hidden>Step {current + 1} of {steps.length}: <b>{steps[current]?.label}</b></p>
      <ol className={s.steps}>
        {steps.map((st, i) => (
          <li key={st.id} aria-current={i === current ? 'step' : undefined} className={cx(s.step, i < current && s.done, i === current && s.now)}>
            <span className={s.seg} aria-hidden />
            <span className={s.stepLabel}><span className={s.num}>{i + 1}</span> {st.label}{i < current && <span className="sr-only"> (done)</span>}</span>
          </li>
        ))}
      </ol>
    </nav>
  );
}
