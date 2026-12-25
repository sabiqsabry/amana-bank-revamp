import { useRef, type KeyboardEvent, type ReactNode } from 'react';
import { cx } from './cx';
import s from './Segmented.module.css';

export interface SegmentedProps<T extends string> { label: string; value: T; onChange: (v: T) => void; options: { value: T; label: ReactNode; ariaLabel?: string }[]; size?: 'sm' | 'md'; className?: string }
/** Radio group drawn as joined buttons. Arrow keys move and select; one tab stop. */
export function Segmented<T extends string>({ label, value, onChange, options, size = 'md', className }: SegmentedProps<T>) {
  const refs = useRef<(HTMLButtonElement | null)[]>([]);
  const move = (i: number, e: KeyboardEvent) => {
    const n = options.length; let j: number;
    if (e.key === 'ArrowRight' || e.key === 'ArrowDown') j = (i + 1) % n; else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') j = (i - 1 + n) % n; else if (e.key === 'Home') j = 0; else if (e.key === 'End') j = n - 1; else return;
    e.preventDefault(); onChange(options[j]!.value); refs.current[j]?.focus();
  };
  return (
    <div role="radiogroup" aria-label={label} className={cx(s.group, s[size], className)}>
      {options.map((o, i) => (
        <button key={o.value} ref={(el) => { refs.current[i] = el; }} type="button" role="radio" aria-checked={o.value === value} aria-label={o.ariaLabel} tabIndex={o.value === value ? 0 : -1} className={cx(s.seg, o.value === value && s.on)} onClick={() => onChange(o.value)} onKeyDown={(e) => move(i, e)}>{o.label}</button>
      ))}
    </div>
  );
}
