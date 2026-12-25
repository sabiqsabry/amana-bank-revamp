import { useEffect, useRef, useState } from 'react';
import { formatMoney, moneyParts, spokenMoney, MINUS, HIDDEN_MONEY, type FormatMoneyOptions } from '../domain/money';
import { usePrefsOptional } from '../app/prefs';
import { useT } from '../i18n';
import { cx } from './cx';
import s from './Money.module.css';

export interface MoneyProps {
  minor: number; /** balance = 52px serif, lead = 22px serif, body/small = UI face */ size?: 'balance' | 'lead' | 'body' | 'small';
  sign?: FormatMoneyOptions['sign']; tone?: 'default' | 'credit' | 'muted';
  /** Show the words "credit"/"debit" next to the figure (required for ledger rows: sign AND word). */ word?: boolean;
  /** Count the figure to its new value when `minor` changes (the Settle). Only for real data changes. */ settle?: boolean;
  /** Ignore the hide-balances switch (e.g. a figure the person just typed). Default: false. */ alwaysShow?: boolean; decimals?: boolean; className?: string;
}

/** Integer minor units -> `LKR 1,486,935.42`. Serif tabular for headline figures. Hide-balances aware. */
export function Money({ minor, size = 'body', sign = 'auto', tone = 'default', word = false, settle = false, alwaysShow = false, decimals = true, className }: MoneyProps) {
  const prefs = usePrefsOptional();
  const t = useT();
  const hidden = !!prefs?.prefs.hideBalances && !alwaysShow;
  const reduced = !!prefs?.reducedMotion;
  const [shown, setShown] = useState(minor);
  const [pulse, setPulse] = useState(0);
  const prev = useRef(minor);

  useEffect(() => {
    if (!settle || prev.current === minor) { prev.current = minor; setShown(minor); return; }
    const from = prev.current; prev.current = minor; setPulse((p) => p + 1);
    if (reduced) { setShown(minor); return; }
    let stop: (() => void) | undefined; let cancelled = false;
    void import('motion').then(({ animate }) => {
      if (cancelled) return;
      const c = animate(from, minor, { duration: 0.48, ease: [0.22, 1, 0.36, 1], onUpdate: (v) => setShown(Math.round(v)), onComplete: () => setShown(minor) });
      stop = () => c.stop();
    });
    return () => { cancelled = true; stop?.(); setShown(minor); };
  }, [minor, settle, reduced]);

  const dir = minor < 0 ? 'debit' : 'credit';
  const effTone = tone === 'default' && sign === 'always' && minor > 0 ? 'credit' : tone;
  const p = moneyParts(shown);
  const spoken = hidden ? t('common.balanceHidden') : spokenMoney(minor, { direction: word });
  const serif = size === 'balance' || size === 'lead';
  return (
    <span className={cx(s.money, s[size], serif && s.serif, s[effTone], className)} data-hidden={hidden || undefined}>
      <span aria-hidden className={cx(s.visual, settle && pulse > 0 && !reduced && s.settle, settle && pulse > 0 && reduced && s.fade)} key={pulse}>
        {hidden ? HIDDEN_MONEY : (
          <>
            {p.negative && sign !== 'never' && <span className={s.sign}>{MINUS}</span>}
            {!p.negative && sign === 'always' && minor > 0 && <span className={s.sign}>+</span>}
            <span className={s.cur}>{p.currency}</span>
            <span className={s.num}><span className={s.whole}>{p.whole}</span>{decimals && <span className={s.frac}>.{p.fraction}</span>}</span>
          </>
        )}
      </span>
      {word && !hidden && <span aria-hidden className={s.word}>{t(dir === 'debit' ? 'common.debit' : 'common.credit')}</span>}
      <span className="sr-only">{spoken}</span>
    </span>
  );
}
/** Plain text for places that cannot hold JSX (titles, aria-labels). */
export const moneyText = (minor: number, hidden = false, o?: FormatMoneyOptions) => (hidden ? HIDDEN_MONEY : formatMoney(minor, o));
