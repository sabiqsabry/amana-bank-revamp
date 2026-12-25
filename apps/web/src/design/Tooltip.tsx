import { cloneElement, useEffect, useId, useRef, useState, type ReactElement } from 'react';
import { cx } from './cx';
import s from './Tooltip.module.css';

/** Describes (not names) its single child. Opens on hover after 350 ms and instantly on focus; Esc closes. */
export function Tooltip({ text, children, side = 'top' }: { text: string; children: ReactElement<{ 'aria-describedby'?: string }>; side?: 'top' | 'bottom' }) {
  const id = useId();
  const [open, setOpen] = useState(false);
  const timer = useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(timer.current), []);
  useEffect(() => {
    if (!open) return;
    const f = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    document.addEventListener('keydown', f); return () => document.removeEventListener('keydown', f);
  }, [open]);
  return (
    <span className={s.wrap} onMouseEnter={() => { timer.current = window.setTimeout(() => setOpen(true), 350); }} onMouseLeave={() => { window.clearTimeout(timer.current); setOpen(false); }} onFocus={() => setOpen(true)} onBlur={() => setOpen(false)}>
      {cloneElement(children, { 'aria-describedby': id })}
      <span role="tooltip" id={id} className={cx(s.tip, s[side], open && s.open)}>{text}</span>
    </span>
  );
}
