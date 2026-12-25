import type { ReactNode } from 'react';
import { RotateCw, WifiOff } from 'lucide-react';
import { describeError } from '../data/errors';
import { useOnline } from '../data/connectivity';
import { useT } from '../i18n';
import { Button } from './Button';
import { cx } from './cx';
import { Rosette } from './Rosette';
import s from './States.module.css';

/** Says what is empty, why that is fine or not, and the one next step. The rosette is allowed here (direction.md section 6, place 3). */
export function EmptyState({ title, children, action, className, compact }: { title: string; children?: ReactNode; action?: ReactNode; className?: string; compact?: boolean }) {
  return (
    <section className={cx(s.empty, compact && s.compact, className)}>
      <Rosette place="empty" variant="single" opacity={0.09} className={s.emptyMark} />
      <div className={s.emptyText}>
        <h3 className={s.title}>{title}</h3>
        {children && <p className={s.body}>{children}</p>}
        {action && <div className={s.action}>{action}</div>}
      </div>
    </section>
  );
}

/** What happened, why, what to do. Keeps the person's input (the caller does not unmount the form). */
export function ErrorState({ error, title, children, onRetry, className, compact }: { error?: unknown; title?: string; children?: ReactNode; onRetry?: () => void; className?: string; compact?: boolean }) {
  const t = useT();
  const d = describeError(error);
  return (
    <div role="alert" className={cx(s.error, compact && s.compact, className)}>
      <h3 className={s.title}>{title ?? d.title}</h3>
      <p className={s.body}>{children ?? d.detail}</p>
      {onRetry && d.retryable !== false && <div className={s.action}><Button variant="secondary" icon={<RotateCw size={16} aria-hidden />} onClick={onRetry}>{t('common.retry')}</Button></div>}
    </div>
  );
}

export function OfflineBanner() {
  const online = useOnline();
  const t = useT();
  if (online) return null;
  return <div role="status" className={s.offline}><WifiOff size={18} aria-hidden /><span>{t('shell.offline')}</span></div>;
}
