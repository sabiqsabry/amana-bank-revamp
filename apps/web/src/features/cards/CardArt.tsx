// The Visa debit card drawn in CSS: aubergine plate, Rosette hairline (card art is allowed, direction.md section 6 place 1), chip, last four digits.
import { Ban, Snowflake } from 'lucide-react';
import type { Card } from '../../domain/models';
import { maskedPan } from '../../domain/cards';
import { Rosette, cx } from '../../design';
import { useT } from '../../i18n';
import s from './cards.module.css';

export type CardState = 'active' | 'frozen' | 'blocked';
export function CardArt({ card, state, revealed }: { card: Card; state: CardState; revealed?: { number: string; cvv: string } | null }) {
  const t = useT();
  const label = `${card.productName}, ${card.network} debit, ending ${card.last4}, expires ${card.expiry}. ${state === 'frozen' ? t('cd.frozen') : state === 'blocked' ? t('cd.blocked') : t('cd.active')}.`;
  return (
    <figure className={cx(s.art, state !== 'active' && s.artOff)} role="img" aria-label={label}>
      <Rosette place="card" opacity={0.12} tile={72} />
      <div className={s.artTop}>
        <span className={s.artBank}>Amãna</span>
        <span className={s.artKind}>{t('cd.debit')}</span>
      </div>
      <span className={s.chip} aria-hidden />
      <p className={s.pan} aria-hidden>{revealed ? revealed.number : maskedPan(card.last4)}</p>
      <div className={s.artBottom} aria-hidden>
        <div><span className={s.artCap}>{t('cd.holder')}</span><span>{card.holderName}</span></div>
        <div><span className={s.artCap}>{t('cd.expires')}</span><span>{card.expiry}</span></div>
        {revealed && <div><span className={s.artCap}>CVV</span><span>{revealed.cvv}</span></div>}
        <span className={s.visa}>{card.network}</span>
      </div>
      {state !== 'active' && (
        <div className={s.artBadge} aria-hidden>{state === 'frozen' ? <Snowflake size={16} /> : <Ban size={16} />}{state === 'frozen' ? t('cd.frozen') : t('cd.blocked')}</div>
      )}
    </figure>
  );
}
