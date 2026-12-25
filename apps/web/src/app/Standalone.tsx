// Page chrome for screens that exist outside the signed-in shell: session expired, offline.
import { useEffect, useRef, type ReactNode } from 'react';
import { Link } from 'react-router';
import wordmark from '../shared/brand/amana-wordmark-white.png';
import { useT } from '../i18n';
import s from './Standalone.module.css';

export function Standalone({ children }: { children: ReactNode }) {
  const t = useT();
  const main = useRef<HTMLElement>(null);
  useEffect(() => { main.current?.querySelector<HTMLElement>('h1')?.focus(); }, []);
  return (
    <div className={s.page}>
      <a className="sr-only" href="#main" onFocus={(e) => e.currentTarget.classList.remove('sr-only')}>{t('nav.skip')}</a>
      <header className={s.band}><div className={s.bandInner}><Link to="/" className={s.brand} aria-label="Amãna Bank, unofficial concept"><img src={wordmark} alt="" width={140} height={18} /></Link></div></header>
      <main id="main" ref={main} className={s.main} tabIndex={-1}>{children}</main>
      <footer className={s.foot}><p>{t('common.unofficial')}</p><p>{t('common.developedBy')}</p></footer>
    </div>
  );
}
