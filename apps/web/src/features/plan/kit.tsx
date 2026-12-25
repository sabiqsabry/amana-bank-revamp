// Feature-local building blocks for Plan and Insights. Everything visual still comes from src/design; this file only composes it.
import { useEffect, useMemo, useState, type ReactNode } from 'react';
import { AlertTriangle, CheckCircle2, Circle, Clock3, Hourglass } from 'lucide-react';
import { useQuery, useMeta } from '../../data/query';
import { formatDate } from '../../domain/dates';
import { gregorianToHijri, formatHijri } from '../../domain/hijri';
import type { InstalmentState, Meta, TransferResult } from '../../domain/models';
import { Button, Dialog, ErrorState, LoadingRegion, Money, Rosette, Skeleton, Stepper, cx, type ButtonProps } from '../../design';
import { describeError } from '../../data/errors';
import { useLang, useT, type StringKey, type TFn } from '../../i18n';
import s from './plan.module.css';

/** Today in the demo world plus date formatters (Gregorian and Hijri with the data's moon-sighting offset). */
export function useWorld() {
  const meta = useMeta();
  const lang = useLang();
  const m: Meta | undefined = meta.data;
  return useMemo(() => ({
    ready: !!m, meta: m, today: m?.today ?? '2026-12-24',
    date: (ymd: string) => formatDate(ymd, lang),
    hijri: (ymd: string) => formatHijri(gregorianToHijri(ymd, m?.hijriOffsetDays ?? 0)),
  }), [m, lang]);
}

export function Demo({ children = 'demo' }: { children?: ReactNode }) { return <span className={s.demo}>{children}</span>; }
/** The standing note for Islamic-finance figures: demo values, illustrative. */
export function Fine({ children, className }: { children: ReactNode; className?: string }) { return <p className={cx(s.fine, className)}>{children}</p>; }

/** A translated sentence with components inside it: `{name}` in the string is replaced by the node given for `name`. */
export function T({ k, v }: { k: StringKey; v?: Record<string, ReactNode> }) {
  const t = useT();
  const parts = t(k).split(/\{(\w+)\}/);
  return <>{parts.map((p, i) => (i % 2 === 0 ? p : (v?.[p] ?? `{${p}}`)))}</>;
}
/** "1 month" / "12 months": two keys, because Sinhala and Tamil number words differ from English plural rules. */
export const plural = (t: TFn, n: number, one: StringKey, other: StringKey): string => t(n === 1 ? one : other, { n });

export function Skel({ rows = 3 }: { rows?: number }) {
  const t = useT();
  return <LoadingRegion label={t('common.loading')}>{Array.from({ length: rows }, (_, i) => <div key={i} className={s.skelRow}><Skeleton h="1.1em" w="40%" /><Skeleton h="0.6rem" w="100%" /><Skeleton h="0.9em" w="65%" /></div>)}</LoadingRegion>;
}
/** Shows a skeleton, an error with retry, or the data. Keeps pages thin. */
export function Async<T>({ q, children, rows }: { q: { data: T | undefined; error: unknown; isLoading: boolean; refetch: () => Promise<void> }; children: (d: T) => ReactNode; rows?: number }) {
  if (q.isLoading) return <Skel rows={rows} />;
  if (q.error && q.data === undefined) return <ErrorState error={q.error} onRetry={() => void q.refetch()} />;
  if (q.data === undefined) return null;
  return <>{children(q.data)}</>;
}

/** Definition list of facts, labels left, figures right. */
export function Facts({ items, className }: { items: { label: ReactNode; value: ReactNode }[]; className?: string }) {
  return <dl className={cx(s.facts, className)}>{items.map((i, n) => <div key={n} className={s.fact}><dt>{i.label}</dt><dd>{i.value}</dd></div>)}</dl>;
}

const STATE: Record<InstalmentState, { label: StringKey; Icon: typeof Circle }> = {
  paid: { label: 'pl.state.paid', Icon: CheckCircle2 }, due: { label: 'pl.state.due', Icon: Clock3 }, overdue: { label: 'pl.state.overdue', Icon: AlertTriangle }, upcoming: { label: 'pl.state.upcoming', Icon: Hourglass },
};
/** Icon + word, never colour alone. */
export function StateBadge({ state }: { state: InstalmentState }) {
  const t = useT();
  const { label, Icon } = STATE[state];
  return <span className={cx(s.badge, s[`st-${state}`])}><Icon size={14} aria-hidden />{t(label)}</span>;
}

/** Two-part bar with a text alternative (rent vs buy-out, paid vs remaining). Not a Share Bar: the parts are not "who owns what". */
export function SplitBar({ aMinor, bMinor, aLabel, bLabel, label }: { aMinor: number; bMinor: number; aLabel: string; bLabel: string; label: string }) {
  const t = useT();
  const total = Math.max(1, aMinor + bMinor); const a = (aMinor / total) * 100;
  return (
    <div className={s.split}>
      <div role="img" aria-label={t('pl.split.alt', { label, a: aLabel, ap: Math.round(a), b: bLabel, bp: 100 - Math.round(a) })} className={s.splitTrack}><span className={s.splitA} style={{ width: `${a}%` }} /></div>
      <div className={s.splitLegend} aria-hidden><span><i className={s.keyA} />{aLabel} <b><Money minor={aMinor} size="small" /></b></span><span><i className={s.keyB} />{bLabel} <b><Money minor={bMinor} size="small" /></b></span></div>
    </div>
  );
}

/** The Settle: the figure drops and recounts from its old value to the new one. */
export function SettleFigure({ from, to, size = 'lead' }: { from: number; to: number; size?: 'lead' | 'balance' }) {
  const [v, setV] = useState(from);
  useEffect(() => { const id = setTimeout(() => setV(to), 60); return () => clearTimeout(id); }, [to]);
  return <Money minor={v} size={size} settle alwaysShow />;
}

export interface FlowResult { tone: 'ok' | 'wait' | 'fail'; title: string; message: string; facts?: { label: string; value: ReactNode }[]; settle?: { label: string; from: number; to: number }; next?: ReactNode }
export interface FlowProps {
  open: boolean; onClose: () => void; title: string; intro?: ReactNode; loading?: boolean; loadError?: unknown; onRetry?: () => void;
  rows: { label: string; value: ReactNode }[]; notices?: string[]; issues?: string[]; authoriseLabel: string; onAuthorise: () => Promise<FlowResult>; footnote?: ReactNode;
}
/** review -> authorise -> result. A clear two-step confirm (no hold-to-confirm). Errors keep the review on screen. */
export function MoneyFlow({ open, onClose, title, intro, loading, loadError, onRetry, rows, notices, issues, authoriseLabel, onAuthorise, footnote }: FlowProps) {
  const t = useT();
  const [stage, setStage] = useState<'review' | 'working' | 'result'>('review');
  const [res, setRes] = useState<FlowResult | null>(null);
  const [err, setErr] = useState<unknown>(null);
  useEffect(() => { if (open) { setStage('review'); setRes(null); setErr(null); } }, [open]);
  const go = async () => {
    setStage('working'); setErr(null);
    try { setRes(await onAuthorise()); setStage('result'); } catch (e) { setErr(e); setStage('review'); }
  };
  const step = stage === 'review' ? 0 : stage === 'working' ? 1 : 2;
  return (
    <Dialog open={open} onClose={onClose} title={title} description={stage === 'review' ? intro : undefined}
      actions={stage === 'result'
        ? <>{res?.next}<Button variant="primary" onClick={onClose}>{t('common.done')}</Button></>
        : <><Button variant="quiet" onClick={onClose} disabled={stage === 'working'}>{t('common.cancel')}</Button><Button variant="primary" loading={stage === 'working'} disabled={loading || !!loadError || !!issues?.length} onClick={() => void go()}>{authoriseLabel}</Button></>}>
      <Stepper steps={[{ id: 'review', label: t('pl.flow.review') }, { id: 'authorise', label: t('pl.flow.authorise') }, { id: 'result', label: t('pl.flow.result') }]} current={step} />
      <div className={s.flowBody} aria-live="polite">
        {stage !== 'result' && (loading ? <Skel rows={2} /> : loadError ? <ErrorState error={loadError} onRetry={onRetry} compact /> : (
          <>
            <dl className={s.review}>{rows.map((r, i) => <div key={i}><dt>{r.label}</dt><dd>{r.value}</dd></div>)}</dl>
            {issues?.map((m) => <p key={m} role="alert" className={s.issue}><AlertTriangle size={16} aria-hidden />{m}</p>)}
            {notices?.map((m) => <p key={m} className={s.notice}>{m}</p>)}
            {footnote}
            {err != null && <ErrorState error={err} compact>{describeError(err).detail}</ErrorState>}
          </>
        ))}
        {stage === 'result' && res && (
          <div className={cx(s.result, s[`res-${res.tone}`])}>
            <Rosette place="receipt" variant="single" draw opacity={0.1} className={s.resultMark} />
            <h3 className={s.resultTitle}>{res.title}</h3>
            <p>{res.message}</p>
            {res.settle && <div className={s.settle}><span className={s.settleLabel}>{res.settle.label}</span><SettleFigure from={res.settle.from} to={res.settle.to} /></div>}
            {res.facts && <dl className={s.review}>{res.facts.map((r, i) => <div key={i}><dt>{r.label}</dt><dd>{r.value}</dd></div>)}</dl>}
          </div>
        )}
      </div>
    </Dialog>
  );
}

/** Quote then authorise through the shared pay pipeline (charity gifts, instalments). */
export function transferResultToFlow(t: TFn, r: TransferResult, o: { what: string; fromBefore: number }): FlowResult {
  const tone = r.outcome === 'completed' ? 'ok' : r.outcome === 'failed' ? 'fail' : 'wait';
  return {
    tone, title: t(r.outcome === 'completed' ? 'pl.flow.sent' : r.outcome === 'failed' ? 'pl.flow.failed' : 'pl.flow.unconfirmed', { what: o.what }), message: r.message,
    facts: [{ label: t('pl.flow.reference'), value: <span className="mono">{r.reference}</span> }, { label: t('pl.rail'), value: r.quote.railName }],
    settle: r.outcome === 'completed' && r.balanceAfterMinor != null ? { label: t('pl.balanceAfter'), from: o.fromBefore, to: r.balanceAfterMinor } : undefined,
  };
}

export function LinkLike({ children, ...p }: ButtonProps) { return <Button variant="quiet" size="sm" {...p}>{children}</Button>; }
export { useQuery };

/** A fresh idempotency key each time a flow opens, so a retry of the same review never double-posts and a new review is new. */
export function useIdemKey(open: boolean, prefix: string): string {
  const [key, setKey] = useState(() => `${prefix}-${Math.random().toString(36).slice(2)}`);
  useEffect(() => { if (open) setKey(`${prefix}-${Math.random().toString(36).slice(2)}`); }, [open, prefix]);
  return key;
}
