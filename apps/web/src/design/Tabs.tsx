import { useId, useRef, type KeyboardEvent, type ReactNode } from 'react';
import { cx } from './cx';
import s from './Tabs.module.css';

export interface TabItem { id: string; label: ReactNode; count?: number }
/** Automatic-activation tabs: arrow keys move focus and select, Home/End jump. Panels are rendered by the caller with `TabPanel`. */
export function Tabs({ items, value, onChange, label, idPrefix, className }: { items: TabItem[]; value: string; onChange: (id: string) => void; label: string; idPrefix?: string; className?: string }) {
  const auto = useId(); const prefix = idPrefix ?? auto;
  const refs = useRef<(HTMLButtonElement | null)[]>([]);
  const onKey = (i: number, e: KeyboardEvent) => {
    const n = items.length; let j: number;
    if (e.key === 'ArrowRight') j = (i + 1) % n; else if (e.key === 'ArrowLeft') j = (i - 1 + n) % n; else if (e.key === 'Home') j = 0; else if (e.key === 'End') j = n - 1; else return;
    e.preventDefault(); onChange(items[j]!.id); refs.current[j]?.focus();
  };
  return (
    <div role="tablist" aria-label={label} className={cx(s.list, className)}>
      {items.map((it, i) => (
        <button key={it.id} ref={(el) => { refs.current[i] = el; }} role="tab" type="button" id={`${prefix}-tab-${it.id}`} aria-controls={`${prefix}-panel-${it.id}`} aria-selected={it.id === value} tabIndex={it.id === value ? 0 : -1} className={cx(s.tab, it.id === value && s.on)} onClick={() => onChange(it.id)} onKeyDown={(e) => onKey(i, e)}>
          {it.label}{it.count != null && <span className={s.count}>{it.count}</span>}
        </button>
      ))}
    </div>
  );
}
export function TabPanel({ id, value, idPrefix, children, className }: { id: string; value: string; idPrefix: string; children: ReactNode; className?: string }) {
  return <div role="tabpanel" id={`${idPrefix}-panel-${id}`} aria-labelledby={`${idPrefix}-tab-${id}`} hidden={id !== value} tabIndex={0} className={className}>{id === value && children}</div>;
}
