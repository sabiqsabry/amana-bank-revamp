import { useEffect, useId, useMemo, useRef, useState, type KeyboardEvent, type ReactNode } from 'react';
import { CornerDownLeft, Search } from 'lucide-react';
import { useT } from '../i18n';
import { cx } from './cx';
import { Dialog } from './Overlay';
import s from './CommandPalette.module.css';

export interface CommandItem { id: string; group: string; label: string; hint?: string; keywords?: string[]; icon?: ReactNode; run: () => void }

/** Rank: exact start > word start > substring > in-order letters. 0 = no match. */
export function score(query: string, item: Pick<CommandItem, 'label' | 'keywords' | 'hint'>): number {
  const q = query.trim().toLowerCase(); if (!q) return 1;
  const hay = [item.label, ...(item.keywords ?? []), item.hint ?? ''].join(' ').toLowerCase();
  const label = item.label.toLowerCase();
  if (label.startsWith(q)) return 100;
  if (label.split(/\s+/).some((w) => w.startsWith(q))) return 80;
  if (label.includes(q)) return 60;
  if (hay.split(/\s+/).some((w) => w.startsWith(q))) return 50;
  if (hay.includes(q)) return 40;
  if (q.length < 4) return 0;
  let i = 0; for (const ch of hay) { if (ch === q[i]) i++; if (i === q.length) return 10; }
  return 0;
}

export interface CommandPaletteProps { open: boolean; onClose: () => void; items: CommandItem[]; groupOrder?: string[]; groupLabels?: Record<string, string> }
/** ARIA combobox + listbox in a modal. Fully operable by keyboard: type, Up/Down/Home/End, Enter, Esc. Focus returns to the opener. */
export function CommandPalette({ open, onClose, items, groupOrder, groupLabels }: CommandPaletteProps) {
  const t = useT();
  const [q, setQ] = useState('');
  const [active, setActive] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);
  const listId = useId();
  // Reset on CLOSE so the field is already empty when the next open lets people type immediately.
  useEffect(() => { if (open) { requestAnimationFrame(() => inputRef.current?.focus()); } else { setQ(''); setActive(0); } }, [open]);

  const results = useMemo(() => {
    const scored = items.map((it) => ({ it, sc: score(q, it) })).filter((x) => x.sc > 0);
    const order = groupOrder ?? [...new Set(items.map((i) => i.group))];
    scored.sort((a, b) => (q ? b.sc - a.sc : 0) || order.indexOf(a.it.group) - order.indexOf(b.it.group));
    // Keep groups together, ordered by their best match.
    const byGroup = new Map<string, typeof scored>();
    for (const x of scored) { const l = byGroup.get(x.it.group) ?? []; l.push(x); byGroup.set(x.it.group, l); }
    const groups = [...byGroup.entries()].sort((a, b) => (q ? b[1][0]!.sc - a[1][0]!.sc : 0) || order.indexOf(a[0]) - order.indexOf(b[0]));
    return groups.map(([g, l]) => ({ group: g, items: l.slice(0, 8).map((x) => x.it) }));
  }, [items, q, groupOrder]);
  const flat = results.flatMap((g) => g.items);
  const idx = Math.min(active, Math.max(0, flat.length - 1));
  useEffect(() => { document.getElementById(`${listId}-o-${idx}`)?.scrollIntoView?.({ block: 'nearest' }); }, [idx, listId]);

  const run = (it: CommandItem | undefined) => { if (!it) return; onClose(); setTimeout(it.run, 0); };
  const onKey = (e: KeyboardEvent) => {
    if (e.key === 'ArrowDown') { e.preventDefault(); setActive((idx + 1) % Math.max(1, flat.length)); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setActive((idx - 1 + flat.length) % Math.max(1, flat.length)); }
    else if (e.key === 'Home') { e.preventDefault(); setActive(0); }
    else if (e.key === 'End') { e.preventDefault(); setActive(flat.length - 1); }
    else if (e.key === 'Enter') { e.preventDefault(); run(flat[idx]); }
  };
  let n = -1;
  return (
    <Dialog open={open} onClose={onClose} title={t('pal.title')} bare className={s.palette}>
      <div className={s.box}>
        <div className={s.inputRow}>
          <Search size={18} aria-hidden />
          <input
            ref={inputRef} role="combobox" aria-expanded="true" aria-controls={listId} aria-autocomplete="list" aria-activedescendant={flat.length ? `${listId}-o-${idx}` : undefined} aria-label={t('pal.placeholder')}
            className={s.input} placeholder={t('pal.placeholder')} value={q} onChange={(e) => { setQ(e.target.value); setActive(0); }} onKeyDown={onKey} autoComplete="off" spellCheck={false}
          />
        </div>
        <div id={listId} role="listbox" aria-label={t('pal.title')} className={s.list}>
          {results.map((g) => (
            <div key={g.group} role="group" aria-label={groupLabels?.[g.group] ?? g.group}>
              <p className={s.group} aria-hidden>{groupLabels?.[g.group] ?? g.group}</p>
              {g.items.map((it) => {
                const i = ++n;
                return (
                  <div key={it.id} id={`${listId}-o-${i}`} role="option" aria-selected={i === idx} className={cx(s.option, i === idx && s.active)} onMouseMove={() => setActive(i)} onClick={() => run(it)}>
                    <span className={s.icon} aria-hidden>{it.icon}</span>
                    <span className={s.label}>{it.label}{it.hint && <span className={s.hint}>{it.hint}</span>}</span>
                    {i === idx && <CornerDownLeft size={14} aria-hidden className={s.enter} />}
                  </div>
                );
              })}
            </div>
          ))}
          {flat.length === 0 && <p className={s.empty} role="status">{t('pal.empty', { q })}</p>}
        </div>
        <p className={s.foot} aria-hidden>{t('pal.hint')}</p>
        <p className="sr-only" role="status" aria-live="polite">{flat.length} results</p>
      </div>
    </Dialog>
  );
}
