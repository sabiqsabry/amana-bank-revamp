// Small helpers shared by the Me pages.
import type { ReactNode } from 'react';
import { ErrorState, LoadingRegion, SkeletonRows, cx } from '../../design';
import type { QueryState } from '../../data/query';
import { useT } from '../../i18n';
import s from './Me.module.css';

/** Loading skeleton, error with retry, or the content. */
export function Async<T>({ q, children }: { q: QueryState<T>; children: (data: T) => ReactNode }) {
  const t = useT();
  if (q.error && q.data === undefined) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />;
  if (q.data === undefined) return <LoadingRegion label={t('common.loading')}><SkeletonRows rows={4} cols={3} /></LoadingRegion>;
  return <>{children(q.data)}</>;
}
/** A short callout with a left rule. Words carry the meaning; the rule colour only reinforces it. */
export function Note({ title, children, tone }: { title?: ReactNode; children: ReactNode; tone?: 'warn' | 'err' }) {
  return <div className={cx(s.note, tone === 'warn' && s.noteWarn, tone === 'err' && s.noteErr)}>{title && <p className={s.noteTitle}>{title}</p>}<div>{children}</div></div>;
}
