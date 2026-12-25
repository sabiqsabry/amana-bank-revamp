import { useEffect, useId, useRef, type ReactNode } from 'react';
import { X } from 'lucide-react';
import { useT } from '../i18n';
import { cx } from './cx';
import { BP, useMediaQuery, useScrollLock } from './hooks';
import s from './Overlay.module.css';

interface BaseProps {
  open: boolean; onClose: () => void; title: ReactNode; description?: ReactNode; children?: ReactNode; /** Footer actions. */ actions?: ReactNode;
  /** Visually hide the title (it is still the accessible name). */ hideTitle?: boolean; className?: string; /** Role alertdialog for confirmations that need an answer. */ alert?: boolean;
  /** Do not close on backdrop click (e.g. idle warning). Esc still closes unless `onClose` ignores it. */ modalStrict?: boolean; /** No header or padding: caller draws everything (command palette). Title stays as the accessible name. */ bare?: boolean;
}
/** Native <dialog> + showModal(): inert background, built-in focus containment, Esc handled; we restore focus and lock scroll. */
function Overlay({ open, onClose, title, description, children, actions, hideTitle, className, alert, modalStrict, bare, variant }: BaseProps & { variant: 'dialog' | 'drawer' | 'sheet' }) {
  const t = useT();
  const ref = useRef<HTMLDialogElement>(null);
  const returnTo = useRef<HTMLElement | null>(null);
  const titleId = useId(), descId = useId();
  useScrollLock(open);

  useEffect(() => {
    const el = ref.current; if (!el) return;
    if (open && !el.open) { returnTo.current = document.activeElement as HTMLElement | null; el.showModal(); }
    if (!open && el.open) { el.close(); }
    return undefined;
  }, [open]);
  useEffect(() => () => { returnTo.current?.focus?.(); }, []);
  const wasOpen = useRef(false);
  useEffect(() => { if (wasOpen.current && !open) returnTo.current?.focus?.(); wasOpen.current = open; }, [open]);

  return (
    <dialog
      ref={ref} className={cx(s.dialog, s[variant], className)} role={alert ? 'alertdialog' : 'dialog'} aria-labelledby={titleId} aria-describedby={description ? descId : undefined}
      onCancel={(e) => { e.preventDefault(); onClose(); }}
      onMouseDown={(e) => { if (!modalStrict && e.target === ref.current) onClose(); }}
    >
      {open && (
        <div className={cx(s.panel, bare && s.bare)}>
          {bare && <h2 id={titleId} className="sr-only">{title}</h2>}
          {!bare && <header className={s.header}>
            <h2 id={titleId} className={cx(s.title, hideTitle && 'sr-only')}>{title}</h2>
            <button type="button" className={s.close} onClick={onClose} aria-label={t('common.close')}><X size={20} aria-hidden /></button>
          </header>}
          {description && <p id={descId} className={s.description}>{description}</p>}
          <div className={cx(s.body, bare && s.bareBody)}>{children}</div>
          {actions && <footer className={s.actions}>{actions}</footer>}
        </div>
      )}
    </dialog>
  );
}
export const Dialog = (p: BaseProps) => <Overlay {...p} variant="dialog" />;
/** Side drawer on wide screens, bottom sheet under 640 px. */
export function Drawer(p: BaseProps) {
  const phone = useMediaQuery(BP.phone);
  return <Overlay {...p} variant={phone ? 'sheet' : 'drawer'} />;
}
