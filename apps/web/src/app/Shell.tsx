import { Suspense, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { Link, NavLink, Outlet, matchPath, useLocation, useNavigate } from 'react-router';
import { Bell, Eye, EyeOff, Languages, LogOut, Moon, Search, Settings, UserRound, Wallet, Banknote, QrCode, Users, Heart, CreditCard, Palette, Snowflake } from 'lucide-react';
import wordmark from '../shared/brand/amana-wordmark-white.png';
import { useQuery } from '../data/query';
import { Button, CommandPalette, Dialog, LoadingRegion, OfflineBanner, Segmented, markNavigation, Skeleton, SkeletonRows, cx, type CommandItem } from '../design';
import { LANGUAGES, useI18n } from '../i18n';
import { ErrorBoundary } from './ErrorBoundary';
import { useSmoothScroll } from './smoothScroll';
import { usePrefs } from './prefs';
import { NAV, ROUTES, paths, sectionOf } from './routes';
import { useSession } from './session';
import s from './Shell.module.css';
import type { Lang, Theme } from '../domain/models';

function useGlobalHotkey(onToggle: () => void) {
  useEffect(() => {
    const f = (e: KeyboardEvent) => { if ((e.metaKey || e.ctrlKey) && !e.altKey && e.key.toLowerCase() === 'k') { e.preventDefault(); onToggle(); } };
    window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f);
  }, [onToggle]);
}
const isMac = typeof navigator !== 'undefined' && /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent);

function TopBar({ onOpenPalette }: { onOpenPalette: () => void }) {
  const { t } = useI18n();
  const { prefs, set } = usePrefs();
  const notes = useQuery(['notifications'], (r) => r.listNotifications());
  const unread = notes.data?.filter((n) => !n.read).length ?? 0;
  const loc = useLocation();
  const section = sectionOf(loc.pathname);
  return (
    <header className={cx(s.top, 'no-print')}>
      <div className={s.topInner}>
        <Link to="/" className={s.brand} aria-label="Amãna Bank, unofficial concept. Overview"><img src={wordmark} alt="" width={140} height={18} className={s.wordmark} /></Link>
        <nav aria-label={t('nav.primary')} className={s.nav}>
          {NAV.map((n) => <NavLink key={n.section} to={n.to} end={n.to === '/'} className={cx(s.navLink, section === n.section && s.current)} aria-current={section === n.section ? 'page' : undefined}>{t(n.labelKey)}</NavLink>)}
        </nav>
        <div className={s.tools}>
          <button type="button" className={s.search} onClick={onOpenPalette} aria-haspopup="dialog" aria-keyshortcuts="Control+K Meta+K">
            <Search size={16} aria-hidden /><span className={s.searchText}>{t('nav.searchShort')}</span><kbd className={s.kbd} aria-hidden>{isMac ? '⌘' : 'Ctrl'} K</kbd>
          </button>
          <button type="button" className={s.icon} aria-pressed={prefs.hideBalances} aria-label={prefs.hideBalances ? t('shell.showBalances') : t('shell.hideBalances')} onClick={() => set({ hideBalances: !prefs.hideBalances })}>
            {prefs.hideBalances ? <EyeOff size={20} aria-hidden /> : <Eye size={20} aria-hidden />}
          </button>
          <Link to={paths.me.notifications()} className={s.icon} aria-label={unread ? t('shell.notificationsUnread', { n: unread }) : t('shell.notifications')}>
            <Bell size={20} aria-hidden />{unread > 0 && <span className={s.badge} aria-hidden>{unread}</span>}
          </Link>
          <ProfileMenu />
        </div>
      </div>
    </header>
  );
}

function ProfileMenu() {
  const { t, lang } = useI18n();
  const { prefs, set } = usePrefs();
  const { session, signOut } = useSession();
  const [open, setOpen] = useState(false);
  const wrap = useRef<HTMLDivElement>(null);
  const btn = useRef<HTMLButtonElement>(null);
  const navigate = useNavigate();
  useEffect(() => {
    if (!open) return;
    const down = (e: MouseEvent) => { if (!wrap.current?.contains(e.target as Node)) setOpen(false); };
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') { setOpen(false); btn.current?.focus(); } };
    document.addEventListener('mousedown', down); document.addEventListener('keydown', key);
    return () => { document.removeEventListener('mousedown', down); document.removeEventListener('keydown', key); };
  }, [open]);
  return (
    <div className={s.profile} ref={wrap}>
      <button ref={btn} type="button" className={cx(s.icon, s.avatar)} aria-expanded={open} aria-haspopup="true" aria-label={t('shell.profile')} onClick={() => setOpen((o) => !o)}>
        {session?.initials ? <span aria-hidden>{session.initials}</span> : <UserRound size={20} aria-hidden />}
      </button>
      {open && (
        <div className={s.menu} role="group" aria-label={t('shell.profile')}>
          <div className={s.menuHead}><p className={s.menuName}>{session?.fullName ?? '—'}</p><p className="muted">{t('common.unofficial')}</p></div>
          <Link to={paths.me.hub()} className={s.menuItem} onClick={() => setOpen(false)}><UserRound size={18} aria-hidden />{t('nav.me')}</Link>
          <Link to={paths.me.settings()} className={s.menuItem} onClick={() => setOpen(false)}><Settings size={18} aria-hidden />{t('shell.settings')}</Link>
          <div className={s.menuField}>
            <span className={s.menuLabel}><Palette size={16} aria-hidden />{t('shell.theme')}</span>
            <Segmented<Theme> size="sm" label={t('shell.theme')} value={prefs.theme} onChange={(theme) => set({ theme })} options={[{ value: 'system', label: t('shell.themeSystem') }, { value: 'light', label: t('shell.themeLight') }, { value: 'dark', label: t('shell.themeDark') }]} />
          </div>
          <div className={s.menuField}>
            <span className={s.menuLabel}><Languages size={16} aria-hidden />{t('shell.language')}</span>
            <Segmented<Lang> size="sm" label={t('shell.language')} value={lang} onChange={(language) => set({ language })} options={LANGUAGES.map((l) => ({ value: l.id, label: l.native, ariaLabel: l.label }))} />
          </div>
          <button type="button" className={cx(s.menuItem, s.signOut)} onClick={() => { setOpen(false); void signOut('user').then(() => navigate('/sign-in?reason=signed-out', { replace: true })); }}><LogOut size={18} aria-hidden />{t('shell.signOut')}</button>
        </div>
      )}
    </div>
  );
}

function BottomBar() {
  const { t } = useI18n();
  const loc = useLocation();
  const section = sectionOf(loc.pathname);
  return (
    <nav aria-label={`${t('nav.primary')} (mobile)`} className={cx(s.bottom, 'no-print')}>
      {NAV.map((n) => {
        const Icon = n.icon; const cur = section === n.section;
        return (
          <NavLink key={n.section} to={n.to} end={n.to === '/'} aria-current={cur ? 'page' : undefined} className={cx(s.tab, cur && s.tabOn)}>
            <span className={s.tabIcon}><Icon size={22} aria-hidden /></span><span className={s.tabLabel}>{t(n.labelKey)}</span>
          </NavLink>
        );
      })}
    </nav>
  );
}

function Footer() {
  const { t } = useI18n();
  return (
    <footer className={cx(s.footer, 'no-print')}>
      <div className={s.footerInner}>
        <div>
          <p className={s.unofficial}>{t('common.unofficial')}</p>
          <p className={s.fine}>{t('common.notAffiliated')} {t('shell.footerLegal')}</p>
          <p className={s.fine}>{t('common.translationNote')}</p>
        </div>
        <div className={s.footRight}>
          <Link to={paths.me.about()}>{t('nav.me')} · About</Link>
          <p className={s.credit}>{t('common.developedBy')}</p>
        </div>
      </div>
    </footer>
  );
}

function PageFallback() {
  return (
    <LoadingRegion label="Loading page">
      <div style={{ paddingBlock: '2rem', display: 'grid', gap: '1rem' }}><Skeleton h="2.25rem" w="14rem" /><Skeleton h="1rem" w="22rem" /></div>
      <SkeletonRows rows={6} cols={4} />
    </LoadingRegion>
  );
}

function IdleDialog() {
  const { idle, signOut } = useSession();
  const { t } = useI18n();
  return (
    <Dialog open={idle.warning} onClose={idle.stay} alert modalStrict title={t('shell.idleTitle')} description={t('shell.idleBody', { s: idle.secondsLeft })}
      actions={<><Button variant="secondary" onClick={() => void signOut('user')}>{t('shell.signOut')}</Button><Button variant="primary" onClick={idle.stay}>{t('shell.idleStay')}</Button></>}>
      <p className="sr-only" aria-live="polite">{idle.secondsLeft} seconds</p>
    </Dialog>
  );
}

export function Shell() {
  const { t, lang } = useI18n();
  const loc = useLocation();
  const navigate = useNavigate();
  const { prefs, cycleTheme, set } = usePrefs();
  const { signOut } = useSession();
  const [palette, setPalette] = useState(false);
  const [everOpened, setEverOpened] = useState(false);
  const toggle = useMemo(() => () => setPalette((o) => { if (!o) setEverOpened(true); return !o; }), []);
  useGlobalHotkey(toggle);
  useSmoothScroll();
  const main = useRef<HTMLElement>(null);
  const first = useRef(true);

  // Document title and focus move on navigation (not on first load). The heading may belong to a lazily loaded route that has not
  // mounted yet, so the move is requested here and carried out by whichever PageHeader mounts next (see design/focus.ts).
  useLayoutEffect(() => {
    if (first.current) return;
    markNavigation();
  }, [loc.pathname]);
  useEffect(() => {
    const r = ROUTES.find((x) => matchPath({ path: x.path, end: true }, loc.pathname));
    document.title = `${r?.title ?? '404'} · Amãna (unofficial concept)`;
    if (first.current) { first.current = false; return; }
    window.scrollTo({ top: 0 });
    // Pages without a PageHeader (or that are still loading): park focus on the main region so keyboard users start at the top.
    if (!main.current?.querySelector('[data-page-title]')) main.current?.focus({ preventScroll: true });
  }, [loc.pathname]);

  const accounts = useQuery(['accounts'], (r) => r.listAccounts(), { enabled: everOpened });
  const payees = useQuery(['payees'], (r) => r.listPayees(), { enabled: everOpened });
  const items = useMemo<CommandItem[]>(() => {
    const go = (to: string) => () => navigate(to);
    const pages: CommandItem[] = ROUTES.filter((r) => r.palette).map((r) => ({ id: `page-${r.id}`, group: 'pages', label: r.title, hint: r.path, keywords: r.keywords, run: go(r.path) }));
    const actions: CommandItem[] = [
      { id: 'act-send', group: 'actions', label: 'Send money', icon: <Banknote size={18} />, keywords: ['transfer', 'pay', 'payee'], run: go(paths.pay.transfer()) },
      { id: 'act-bill', group: 'actions', label: 'Pay a bill', icon: <Wallet size={18} />, keywords: ['electricity', 'water', 'mobile'], run: go(paths.pay.bills()) },
      { id: 'act-scan', group: 'actions', label: 'Scan to pay', icon: <QrCode size={18} />, keywords: ['lankaqr', 'qr'], run: go(paths.pay.scan()) },
      { id: 'act-payee', group: 'actions', label: 'Add a payee', icon: <Users size={18} />, run: go(paths.pay.payees()) },
      { id: 'act-zakat', group: 'actions', label: 'Work out Zakat', icon: <Heart size={18} />, keywords: ['nisab', 'give'], run: go(paths.plan.zakat()) },
      { id: 'act-freeze', group: 'actions', label: 'Freeze or unfreeze my card', icon: <Snowflake size={18} />, keywords: ['card', 'lost'], run: go(paths.cards()) },
      { id: 'act-theme', group: 'actions', label: t('pal.toggleTheme'), icon: <Moon size={18} />, keywords: ['dark', 'light'], run: cycleTheme },
      { id: 'act-balances', group: 'actions', label: t('pal.toggleBalances'), icon: prefs.hideBalances ? <Eye size={18} /> : <EyeOff size={18} />, keywords: ['privacy'], run: () => set({ hideBalances: !prefs.hideBalances }) },
      { id: 'act-lang', group: 'actions', label: t('pal.nextLanguage'), icon: <Languages size={18} />, keywords: ['sinhala', 'tamil', 'english'], run: () => set({ language: (LANGUAGES[(LANGUAGES.findIndex((l) => l.id === lang) + 1) % LANGUAGES.length]!.id) }) },
      { id: 'act-out', group: 'actions', label: t('shell.signOut'), icon: <LogOut size={18} />, run: () => { void signOut('user'); } },
    ];
    const acc: CommandItem[] = (accounts.data ?? []).map((a) => ({ id: `acc-${a.id}`, group: 'accounts', label: a.name, hint: `•••• ${a.number.slice(-4)}`, icon: <CreditCard size={18} />, keywords: [a.type, a.number], run: go(paths.accounts.detail(a.id)) }));
    const pay: CommandItem[] = (payees.data ?? []).map((p) => ({ id: `pay-${p.id}`, group: 'payees', label: p.nickname === p.name ? p.name : `${p.nickname} · ${p.name}`, hint: p.bankName, icon: <Users size={18} />, keywords: [p.name, p.nickname, p.bankName], run: go(paths.pay.transfer({ payee: p.id })) }));
    return [...pages, ...actions, ...acc, ...pay];
  }, [navigate, t, cycleTheme, prefs.hideBalances, set, lang, signOut, accounts.data, payees.data]);
  const groupLabels: Record<string, string> = { pages: t('pal.pages'), actions: t('pal.actions'), accounts: t('pal.accounts'), payees: t('pal.payees') };

  return (
    <>
      <a className={cx(s.skip, 'no-print')} href="#main" onClick={(e) => { e.preventDefault(); main.current?.focus(); main.current?.scrollIntoView(); }}>{t('nav.skip')}</a>
      <TopBar onOpenPalette={toggle} />
      <OfflineBanner />
      <main id="main" ref={main} tabIndex={-1} className={s.main}>
        <div className={s.page}>
          <ErrorBoundary resetKey={loc.pathname} lang={lang}>
            <Suspense fallback={<PageFallback />}><Outlet /></Suspense>
          </ErrorBoundary>
        </div>
      </main>
      <Footer />
      <BottomBar />
      <CommandPalette open={palette} onClose={() => setPalette(false)} items={items} groupOrder={['actions', 'pages', 'accounts', 'payees']} groupLabels={groupLabels} />
      <IdleDialog />
    </>
  );
}
