import type { CSSProperties } from 'react';
import { cx } from './cx';
import s from './Skeleton.module.css';

/** Static placeholder in the shape of the content. No shimmer; it fades in after 150 ms so quick loads never flash. */
export function Skeleton({ w, h = '1em', radius, className, style }: { w?: string | number; h?: string | number; radius?: string; className?: string; style?: CSSProperties }) {
  return <span aria-hidden className={cx(s.sk, className)} style={{ width: w, height: h, borderRadius: radius, ...style }} />;
}
export function SkeletonText({ lines = 3, className }: { lines?: number; className?: string }) {
  return <span className={cx(s.text, className)} aria-hidden>{Array.from({ length: lines }, (_, i) => <Skeleton key={i} h="0.85em" w={i === lines - 1 ? '60%' : '100%'} />)}</span>;
}
/** Wrap a loading region: announces "Loading" once, marks the region busy. */
export function LoadingRegion({ label = 'Loading', children, className }: { label?: string; children: React.ReactNode; className?: string }) {
  return <div role="status" aria-busy="true" className={className}><span className="sr-only">{label}</span>{children}</div>;
}
export function SkeletonRows({ rows = 5, cols = 3 }: { rows?: number; cols?: number }) {
  return (
    <div className={s.rows} aria-hidden>
      {Array.from({ length: rows }, (_, r) => (
        <div key={r} className={s.row} style={{ gridTemplateColumns: `2fr ${'1fr '.repeat(cols - 1)}` }}>
          {Array.from({ length: cols }, (_, c) => <Skeleton key={c} h="0.9em" w={c === 0 ? '70%' : '55%'} style={c === cols - 1 ? { justifySelf: 'end' } : undefined} />)}
        </div>
      ))}
    </div>
  );
}
