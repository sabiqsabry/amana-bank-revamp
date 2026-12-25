import { useId, type ReactNode } from 'react';
import { cx } from './cx';
import s from './Switch.module.css';

export interface SwitchProps { checked: boolean; onChange: (v: boolean) => void; label: ReactNode; hint?: ReactNode; disabled?: boolean; className?: string }
export function Switch({ checked, onChange, label, hint, disabled, className }: SwitchProps) {
  const id = useId();
  return (
    <div className={cx(s.row, className)}>
      <div className={s.text}><label htmlFor={id} className={s.label}>{label}</label>{hint && <p id={`${id}-h`} className={s.hint}>{hint}</p>}</div>
      <button id={id} type="button" role="switch" aria-checked={checked} aria-describedby={hint ? `${id}-h` : undefined} disabled={disabled} className={cx(s.track, checked && s.on)} onClick={() => onChange(!checked)}>
        <span className={s.thumb} />
        <span className="sr-only">{checked ? 'On' : 'Off'}</span>
      </button>
    </div>
  );
}
