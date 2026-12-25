import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { CheckCircle2, Info, TriangleAlert, X } from 'lucide-react';
import { useT } from '../i18n';
import { cx } from './cx';
import s from './Toast.module.css';

export interface ToastInput { title: string; body?: string; tone?: 'info' | 'success' | 'error'; action?: { label: string; onClick: () => void }; /** ms; 0 = stays until dismissed. Default 6000. */ duration?: number }
interface Item extends ToastInput { id: number }
const Ctx = createContext<{ push: (t: ToastInput) => number; dismiss: (id: number) => void } | null>(null);

/** Toasts are for small things. Money movement gets a persistent receipt, never only a toast. */
export function ToastProvider({ children }: { children: ReactNode }) {
  const [items, setItems] = useState<Item[]>([]);
  const seq = useRef(0);
  const dismiss = useCallback((id: number) => setItems((l) => l.filter((x) => x.id !== id)), []);
  const push = useCallback((t: ToastInput) => { const id = ++seq.current; setItems((l) => [...l.slice(-2), { ...t, id }]); return id; }, []);
  const v = useMemo(() => ({ push, dismiss }), [push, dismiss]);
  return (
    <Ctx.Provider value={v}>
      {children}
      <div className={s.region} aria-label="Notifications" role="region">
        <div aria-live="polite" aria-atomic="false" className={s.stack}>
          {items.filter((i) => i.tone !== 'error').map((i) => <ToastCard key={i.id} item={i} onDismiss={dismiss} />)}
        </div>
        <div aria-live="assertive" aria-atomic="false" className={s.stack}>
          {items.filter((i) => i.tone === 'error').map((i) => <ToastCard key={i.id} item={i} onDismiss={dismiss} />)}
        </div>
      </div>
    </Ctx.Provider>
  );
}
function ToastCard({ item, onDismiss }: { item: Item; onDismiss: (id: number) => void }) {
  const t = useT();
  const [paused, setPaused] = useState(false);
  const d = item.duration ?? 6000;
  useEffect(() => {
    if (!d || paused) return;
    const h = window.setTimeout(() => onDismiss(item.id), d);
    return () => window.clearTimeout(h);
  }, [d, paused, item.id, onDismiss]);
  const tone = item.tone ?? 'info';
  const Icon = tone === 'success' ? CheckCircle2 : tone === 'error' ? TriangleAlert : Info;
  return (
    <div className={cx(s.toast, s[tone])} role={tone === 'error' ? 'alert' : 'status'} onMouseEnter={() => setPaused(true)} onMouseLeave={() => setPaused(false)} onFocus={() => setPaused(true)} onBlur={() => setPaused(false)}>
      <Icon size={20} aria-hidden className={s.icon} />
      <div className={s.text}><p className={s.title}>{item.title}</p>{item.body && <p className={s.body}>{item.body}</p>}</div>
      {item.action && <button type="button" className={s.action} onClick={() => { item.action!.onClick(); onDismiss(item.id); }}>{item.action.label}</button>}
      <button type="button" className={s.x} aria-label={t('common.close')} onClick={() => onDismiss(item.id)}><X size={16} aria-hidden /></button>
    </div>
  );
}
export function useToast() {
  const c = useContext(Ctx);
  if (!c) throw new Error('ToastProvider missing');
  return c;
}
