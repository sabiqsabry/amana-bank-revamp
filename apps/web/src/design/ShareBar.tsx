import { useId } from 'react';
import { cx } from './cx';
import { Rosette } from './Rosette';
import { useT } from '../i18n';
import s from './ShareBar.module.css';

const pctText = (bps: number) => `${Number.isInteger(bps / 100) ? bps / 100 : (bps / 100).toFixed(2)}%`;

export interface ShareBarProps {
  /** Customer share in basis points (0 to 10000). The bank share is the remainder, so the two always sum to the whole. */
  customerBps: number; labels?: { customer: string; bank: string }; legend?: 'below' | 'inline' | 'none'; size?: 'sm' | 'md' | 'lg';
  /** Rosette track: only on financing screens (direction.md section 6, place 5). */ track?: 'plain' | 'rosette'; animate?: boolean;
  /** Extra sentence for the text alternative, e.g. "Profit share for this account". */ description?: string; className?: string;
}
/** The signature graphic: who holds what share. Accessible as an image with a full text alternative; legend is visible text. */
export function ShareBar({ customerBps, labels: labelsProp, legend = 'below', size = 'md', track = 'plain', animate = true, description, className }: ShareBarProps) {
  const t = useT();
  const labels = labelsProp ?? { customer: t('pl.you'), bank: t('pl.amana') };
  const c = Math.max(0, Math.min(10000, Math.round(customerBps)));
  const b = 10000 - c;
  const alt = `${description ? `${description}. ` : ''}${labels.customer} ${pctText(c)}, ${labels.bank} ${pctText(b)}.`;
  const id = useId();
  return (
    <div className={cx(s.wrap, className)}>
      <div role="img" aria-label={alt} aria-describedby={undefined} className={cx(s.track, s[size], track === 'rosette' && s.rosetteTrack)} id={id}>
        {track === 'rosette' && <Rosette place="sharebar" opacity={0.1} tile={32} />}
        <span className={cx(s.you, animate && s.animate)} style={{ width: `${c / 100}%` }} />
      </div>
      {legend !== 'none' && (
        <div aria-hidden className={cx(s.legend, legend === 'inline' && s.inline)}>
          <span><i className={s.keyYou} />{labels.customer} <b>{pctText(c)}</b></span>
          <span><i className={s.keyBank} />{labels.bank} <b>{pctText(b)}</b></span>
        </div>
      )}
    </div>
  );
}
