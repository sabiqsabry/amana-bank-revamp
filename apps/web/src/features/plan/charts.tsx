// Inline SVG charts. No chart library. Every chart is a figure with a text alternative and (where it matters) a table beneath it.
// Colour comes only from tokens through CSS classes. Widths are measured so text stays at its real size on phones.
import { useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { useT } from '../../i18n';
import s from './charts.module.css';

export function useWidth<T extends HTMLElement>(): [React.RefObject<T | null>, number] {
  const ref = useRef<T>(null);
  const [w, setW] = useState(0);
  useEffect(() => {
    const el = ref.current; if (!el) return;
    setW(Math.round(el.getBoundingClientRect().width));
    if (typeof ResizeObserver === 'undefined') return;
    const ro = new ResizeObserver(([e]) => { if (e) setW(Math.round(e.contentRect.width)); });
    ro.observe(el);
    return () => ro.disconnect();
  }, []);
  return [ref, w];
}

/** Compact money for axes: 3.6M, 450K. Currency is named once in the chart caption, not on every tick. */
export function compactMinor(minor: number): string {
  const v = minor / 100;
  if (Math.abs(v) >= 1_000_000) return `${+(v / 1_000_000).toFixed(v % 1_000_000 === 0 ? 0 : 1)}M`;
  if (Math.abs(v) >= 1_000) return `${+(v / 1_000).toFixed(v % 1_000 === 0 ? 0 : 1)}K`;
  return String(Math.round(v));
}
export function niceMax(max: number, ticks = 4): { max: number; step: number } {
  if (max <= 0) return { max: ticks, step: 1 };
  const raw = max / ticks; const pow = 10 ** Math.floor(Math.log10(raw)); const f = raw / pow;
  const step = (f <= 1 ? 1 : f <= 2 ? 2 : f <= 2.5 ? 2.5 : f <= 5 ? 5 : 10) * pow;
  return { max: Math.ceil(max / step) * step, step };
}

export interface ChartFrameProps { title: string; summary: string; caption?: ReactNode; legend?: { label: string; tone: 'actual' | 'plan' | 'bank' | 'profit' | 'muted' | 'warn'; dashed?: boolean }[]; table?: ReactNode; tableLabel?: string; children: ReactNode; className?: string }
/** figure > svg (role=img, labelled) + visible legend + caption + the same data as a real table in a disclosure. */
export function ChartFrame({ title, summary, caption, legend, table, tableLabel, children, className }: ChartFrameProps) {
  const id = useId();
  const t = useT();
  return (
    <figure className={`${s.frame} ${className ?? ''}`} aria-labelledby={`${id}-t`}>
      <figcaption id={`${id}-t`} className={s.title}>{title}</figcaption>
      {legend && <ul className={s.legend} aria-label={t('pl.ch.legend')}>{legend.map((l) => <li key={l.label}><i className={`${s.key} ${s[`k-${l.tone}`]} ${l.dashed ? s.keyDashed : ''}`} aria-hidden />{l.label}</li>)}</ul>}
      <div className={s.plot} role="img" aria-label={`${title}. ${summary}`}>{children}</div>
      {caption && <p className={s.caption}>{caption}</p>}
      {table && <details className={s.details}><summary>{tableLabel ?? t('pl.ch.table')}</summary>{table}</details>}
    </figure>
  );
}

export interface Series { id: string; label: string; tone: 'actual' | 'plan' | 'profit' | 'bank'; dashed?: boolean; points: (number | null)[] }
/** Line chart over evenly spaced categories (months). `markerIndex` draws a vertical "today" rule. */
export function LineChart({ xLabels, series, height = 240, markerIndex, markerLabel, target, targetLabel, format = compactMinor, xEvery }: {
  xLabels: string[]; series: Series[]; height?: number; markerIndex?: number; markerLabel?: string; target?: number; targetLabel?: string; format?: (n: number) => string; xEvery?: number;
}) {
  const [ref, w] = useWidth<HTMLDivElement>();
  const padL = 44, padR = 12, padT = 12, padB = 28;
  const all = series.flatMap((x) => x.points.filter((p): p is number => p != null));
  const { max, step } = niceMax(Math.max(target ?? 0, ...all, 1));
  const iw = Math.max(0, w - padL - padR), ih = height - padT - padB;
  const n = xLabels.length;
  const X = (i: number) => padL + (n <= 1 ? 0 : (i / (n - 1)) * iw);
  const Y = (v: number) => padT + ih - (v / max) * ih;
  const every = xEvery ?? Math.max(1, Math.ceil(n / Math.max(2, Math.floor(iw / 84))));
  const ticks: number[] = []; for (let v = 0; v <= max + 1e-6; v += step) ticks.push(v);
  const path = (pts: (number | null)[]) => { let d = ''; let pen = false; pts.forEach((p, i) => { if (p == null) { pen = false; return; } d += `${pen ? 'L' : 'M'}${X(i).toFixed(1)} ${Y(p).toFixed(1)}`; pen = true; }); return d; };
  return (
    <div ref={ref} className={s.svgWrap}>
      {w > 0 && (
        <svg width={w} height={height} viewBox={`0 0 ${w} ${height}`} aria-hidden focusable="false">
          {ticks.map((v) => <g key={v}><line x1={padL} x2={w - padR} y1={Y(v)} y2={Y(v)} className={v === 0 ? s.axis : s.grid} /><text x={padL - 8} y={Y(v) + 4} textAnchor="end" className={s.tick}>{format(v)}</text></g>)}
          {xLabels.map((l, i) => ((n - 1 - i) % every === 0 ? <text key={i} x={X(i)} y={height - 8} textAnchor={i === 0 ? 'start' : i === n - 1 ? 'end' : 'middle'} className={s.tick}>{l}</text> : null))}
          {target != null && <g><line x1={padL} x2={w - padR} y1={Y(target)} y2={Y(target)} className={s.targetLine} />{targetLabel && <text x={w - padR} y={Y(target) - 6} textAnchor="end" className={s.tick}>{targetLabel}</text>}</g>}
          {markerIndex != null && markerIndex >= 0 && <g><line x1={X(markerIndex)} x2={X(markerIndex)} y1={padT} y2={padT + ih} className={s.marker} />{markerLabel && <text x={X(markerIndex) + 4} y={padT + 10} className={s.tick}>{markerLabel}</text>}</g>}
          {series.map((x) => <path key={x.id} d={path(x.points)} className={`${s.line} ${s[`l-${x.tone}`]} ${x.dashed ? s.dashed : ''}`} fill="none" />)}
          {series.map((x) => { const last = [...x.points].map((p, i) => ({ p, i })).filter((q) => q.p != null).pop(); return last ? <circle key={`${x.id}-d`} cx={X(last.i)} cy={Y(last.p!)} r={4} className={`${s.dot} ${s[`l-${x.tone}`]}`} /> : null; })}
        </svg>
      )}
    </div>
  );
}

/** Vertical bars, one per category. Optional per-bar tone (e.g. the latest month). Value labels only when there is room. */
export function BarChart({ items, height = 220, format = compactMinor, labelValues = true, tone = 'actual', yMax }: { items: { label: string; value: number; tone?: 'actual' | 'profit' | 'plan' | 'bank'; emphasis?: boolean; valueLabel?: string }[]; height?: number; format?: (n: number) => string; labelValues?: boolean; tone?: 'actual' | 'profit'; yMax?: number }) {
  const [ref, w] = useWidth<HTMLDivElement>();
  const padL = 44, padR = 8, padT = 18, padB = 28;
  const { max, step } = niceMax(Math.max(yMax ?? 0, ...items.map((i) => i.value), 1));
  const iw = Math.max(0, w - padL - padR), ih = height - padT - padB;
  const slot = items.length ? iw / items.length : 0; const bw = Math.min(56, slot * 0.62);
  const Y = (v: number) => padT + ih - (v / max) * ih;
  const ticks: number[] = []; for (let v = 0; v <= max + 1e-6; v += step) ticks.push(v);
  const every = Math.max(1, Math.ceil(items.length / Math.max(2, Math.floor(iw / 54))));
  return (
    <div ref={ref} className={s.svgWrap}>
      {w > 0 && (
        <svg width={w} height={height} viewBox={`0 0 ${w} ${height}`} aria-hidden focusable="false">
          {ticks.map((v) => <g key={v}><line x1={padL} x2={w - padR} y1={Y(v)} y2={Y(v)} className={v === 0 ? s.axis : s.grid} /><text x={padL - 8} y={Y(v) + 4} textAnchor="end" className={s.tick}>{format(v)}</text></g>)}
          {items.map((it, i) => {
            const cx = padL + slot * i + slot / 2; const y = Y(it.value);
            return (
              <g key={it.label}>
                <rect x={cx - bw / 2} y={y} width={bw} height={Math.max(0, padT + ih - y)} rx={2} className={`${s.bar} ${s[`b-${it.tone ?? tone}`]} ${it.emphasis === false ? s.barQuiet : ''}`} />
                {labelValues && slot >= 44 && <text x={cx} y={y - 5} textAnchor="middle" className={s.valueLabel}>{it.valueLabel ?? format(it.value)}</text>}
                {(items.length - 1 - i) % every === 0 && <text x={cx} y={height - 8} textAnchor="middle" className={s.tick}>{it.label}</text>}
              </g>
            );
          })}
        </svg>
      )}
    </div>
  );
}

/** Ownership over time: customer share as a filled area under 100 %, bank share is the rest. Both always sum to the whole. */
export function OwnershipChart({ points, nowIndex, height = 220, xLabel }: { points: { label: string; customerBps: number }[]; nowIndex: number; height?: number; xLabel: (i: number) => string }) {
  const t = useT();
  const [ref, w] = useWidth<HTMLDivElement>();
  const padL = 40, padR = 12, padT = 12, padB = 28;
  const iw = Math.max(0, w - padL - padR), ih = height - padT - padB;
  const n = points.length; const X = (i: number) => padL + (n <= 1 ? 0 : (i / (n - 1)) * iw); const Y = (bps: number) => padT + ih - (bps / 10000) * ih;
  const top = points.map((p, i) => `${i ? 'L' : 'M'}${X(i).toFixed(1)} ${Y(p.customerBps).toFixed(1)}`).join('');
  const area = `${top}L${X(n - 1).toFixed(1)} ${Y(0)}L${X(0).toFixed(1)} ${Y(0)}Z`;
  const xt = [0, Math.round((n - 1) / 4), Math.round((n - 1) / 2), Math.round(((n - 1) * 3) / 4), n - 1];
  return (
    <div ref={ref} className={s.svgWrap}>
      {w > 0 && (
        <svg width={w} height={height} viewBox={`0 0 ${w} ${height}`} aria-hidden focusable="false">
          <rect x={padL} y={padT} width={iw} height={ih} className={s.bankFill} />
          {[0, 2500, 5000, 7500, 10000].map((v) => <g key={v}><line x1={padL} x2={w - padR} y1={Y(v)} y2={Y(v)} className={v === 0 ? s.axis : s.gridOnFill} /><text x={padL - 8} y={Y(v) + 4} textAnchor="end" className={s.tick}>{v / 100}%</text></g>)}
          <path d={area} className={s.youFill} /><path d={top} className={`${s.line} ${s['l-actual']}`} fill="none" />
          <line x1={X(nowIndex)} x2={X(nowIndex)} y1={padT} y2={padT + ih} className={s.marker} />
          <text x={X(nowIndex) + 5} y={padT + 12} className={s.tickOnFill}>{t('pl.today')}</text>
          {xt.map((i, k) => <text key={`${i}-${k}`} x={X(i)} y={height - 8} textAnchor={i === 0 ? 'start' : i === n - 1 ? 'end' : 'middle'} className={s.tick}>{xLabel(i)}</text>)}
        </svg>
      )}
    </div>
  );
}

/** Horizontal bars for categories: label and amount are text beside the bar, so no value depends on reading the bar. */
export function HBars({ rows, max, format }: { rows: { id: string; label: string; value: number; display: ReactNode; note?: ReactNode }[]; max?: number; format?: (n: number) => string }) {
  const m = Math.max(max ?? 0, ...rows.map((r) => r.value), 1);
  void format;
  return (
    <ul className={s.hbars}>
      {rows.map((r) => (
        <li key={r.id} className={s.hrow}>
          <span className={s.hlabel}>{r.label}</span>
          <span className={s.htrack} aria-hidden><span className={s.hfill} style={{ width: `${Math.max(1.5, (r.value / m) * 100)}%` }} /></span>
          <span className={s.hvalue}>{r.display}</span>
          {r.note && <span className={s.hnote}>{r.note}</span>}
        </li>
      ))}
    </ul>
  );
}
