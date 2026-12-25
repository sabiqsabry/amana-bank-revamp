import { useId, type CSSProperties } from 'react';
import { cx } from './cx';
import s from './Rosette.module.css';

/** The eight-fold star-and-cross tile (original geometry, shared/brand/rosette-tile.svg). */
const TILE = [
  'M96 48 L81.94 33.94 L81.94 14.06 L62.06 14.06 L48 0 L33.94 14.06 L14.06 14.06 L14.06 33.94 L0 48 L14.06 62.06 L14.06 81.94 L33.94 81.94 L48 96 L62.06 81.94 L81.94 81.94 L81.94 62.06 Z',
  'M69.04 39.28 L56.72 26.96 L39.28 26.96 L26.96 39.28 L26.96 56.72 L39.28 69.04 L56.72 69.04 L69.04 56.72 Z',
  'M63.71 41.49 L57.2 38.8 L54.51 32.29 L48 34.99 L41.49 32.29 L38.8 38.8 L32.29 41.49 L34.99 48 L32.29 54.51 L38.8 57.2 L41.49 63.71 L48 61.01 L54.51 63.71 L57.2 57.2 L63.71 54.51 L61.01 48 Z',
  'M69.04 39.28 L81.94 33.94', 'M56.72 26.96 L62.06 14.06', 'M39.28 26.96 L33.94 14.06', 'M26.96 39.28 L14.06 33.94',
  'M26.96 56.72 L14.06 62.06', 'M39.28 69.04 L33.94 81.94', 'M56.72 69.04 L62.06 81.94', 'M69.04 56.72 L81.94 62.06',
  'M22 0 L0 -22 L-22 0 L0 22 Z', 'M11 0 L0 -11 L-11 0 L0 11 Z', 'M118 0 L96 -22 L74 0 L96 22 Z', 'M107 0 L96 -11 L85 0 L96 11 Z',
  'M22 96 L0 74 L-22 96 L0 118 Z', 'M11 96 L0 85 L-11 96 L0 107 Z', 'M118 96 L96 74 L74 96 L96 118 Z', 'M107 96 L96 85 L85 96 L96 107 Z',
];

/** The only places the Rosette may appear (direction.md section 6). Passing `place` documents which one you are using. */
export type RosettePlace = 'card' | 'auth' | 'empty' | 'receipt' | 'sharebar';
export interface RosetteProps {
  place: RosettePlace; /** `field` tiles the pattern across the box; `single` draws one large rosette. */ variant?: 'field' | 'single';
  /** 0.06 to 0.10 per direction.md. */ opacity?: number; /** Stroke-reveal once (receipt). Never loops. */ draw?: boolean; tile?: number; className?: string; style?: CSSProperties;
}
export function Rosette({ variant = 'field', opacity = 0.08, draw = false, tile = 96, className, style }: RosetteProps) {
  const id = `rosette-${useId().replace(/:/g, '')}`;
  const paths = TILE.map((d, i) => <path key={i} d={d} pathLength={draw ? 1 : undefined} className={draw ? s.draw : undefined} />);
  if (variant === 'single') {
    return (
      <svg aria-hidden focusable="false" className={cx(s.rosette, className)} style={{ opacity, ...style }} viewBox="0 0 96 96" fill="none" stroke="currentColor" strokeWidth="0.75" strokeLinejoin="miter">
        <g vectorEffect="non-scaling-stroke">{paths}</g>
      </svg>
    );
  }
  return (
    <svg aria-hidden focusable="false" className={cx(s.field, className)} style={{ opacity, ...style }} width="100%" height="100%" fill="none" stroke="currentColor">
      <defs>
        <pattern id={id} width={tile} height={tile} viewBox="0 0 96 96" patternUnits="userSpaceOnUse"><g strokeWidth="0.75" vectorEffect="non-scaling-stroke">{paths}</g></pattern>
      </defs>
      <rect width="100%" height="100%" fill={`url(#${id})`} stroke="none" />
    </svg>
  );
}
