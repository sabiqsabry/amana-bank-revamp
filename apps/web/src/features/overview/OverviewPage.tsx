// OVERVIEW: one hero, then short grouped lists. The plum field holds the total, what is free to spend and the
// three things people open a bank to do. Below it: accounts and recent movements, then what needs you and pots.
// Anything longer lives one click away.
import { useMemo, useRef, useState } from 'react';
import { Link } from 'react-router';
import { useGSAP } from '@gsap/react';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { AlertTriangle, CalendarClock, Clock3, Moon, QrCode, Receipt, Send } from 'lucide-react';
import { paths, routeFor } from '../../app/routes';
import { usePrefs } from '../../app/prefs';
import { useContracts, useMeta, useQuery } from '../../data/query';
import { formatDate, formatDayMonth } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { useI18n } from '../../i18n';
import { EmptyState, ErrorState, ListRow, ListRows, LoadingRegion, Money, SectionHeader, Skeleton, SkeletonRows, useFocusOnNavigation } from '../../design';
import type { Account, AttentionItem, Lang } from '../../domain/models';
import { CONTRACT_NAMES } from '../../design/ContractPanel';
import { useMePrefs } from '../me/logic/store';
import { potPlan } from './potPlan';
import s from './overview.module.css';

gsap.registerPlugin(useGSAP, ScrollTrigger);

const ICON = { overdue: AlertTriangle, pending: Clock3, ramadan: Moon, zakat: Moon, bill: CalendarClock, instalment: CalendarClock, card: CalendarClock } as const;

export default function OverviewPage() {
  const { t, lang } = useI18n();
  const { reducedMotion } = usePrefs();
  const [mePrefs] = useMePrefs();
  const meta = useMeta().data;
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const pots = useQuery(['pots'], (r) => r.listPots());
  const attention = useQuery(['attention'], (r) => r.getAttention());
  const txns = useQuery(['txns', 'recent'], (r) => r.queryTransactions({ limit: 6 }));
  const [allDue, setAllDue] = useState(false);

  const titleRef = useRef<HTMLHeadingElement>(null);
  useFocusOnNavigation(titleRef);

  // The hero recedes as the page scrolls past it, so the lists take over. Scrubbed, never autoplaying.
  const hero = useRef<HTMLElement>(null);
  useGSAP(() => {
    if (reducedMotion) return;
    gsap.to(`.${s.heroInner}`, { yPercent: 18, autoAlpha: 0.25, ease: 'none', scrollTrigger: { trigger: hero.current, start: 'top top+=64', end: 'bottom top+=64', scrub: true } });
  }, { scope: hero, dependencies: [reducedMotion], revertOnUpdate: true });

  const totals = useMemo(() => {
    const a = accounts.data; if (!a) return null;
    return { held: a.reduce((x, y) => x + y.balanceMinor, 0), free: a.filter((y) => y.type !== 'term_investment').reduce((x, y) => x + y.freeToSpendMinor, 0) };
  }, [accounts.data]);

  const name = (id: string) => accounts.data?.find((a) => a.id === id)?.name.replace('Amãna ', '') ?? id;
  const due = attention.data ?? [];
  const loading = <LoadingRegion label={t('common.loading')}><SkeletonRows rows={3} cols={2} /></LoadingRegion>;

  return (
    <div>
      <section ref={hero} className={s.hero} aria-labelledby="held-h">
        <div className={s.heroInner}>
          <div className={s.figures}>
            <h1 id="held-h" ref={titleRef} className={s.heroLabel} tabIndex={-1} data-page-title>{t('ov.heldInTrust')}</h1>
            {accounts.error && !totals ? <ErrorState error={accounts.error} onRetry={() => void accounts.refetch()} compact />
              : totals ? <Money minor={totals.held} size="balance" className={s.total} settle />
              : <LoadingRegion label={t('common.loading')}><Skeleton h="3.25rem" w="min(22rem, 90%)" /></LoadingRegion>}
            {totals && <p className={s.free}><span>{t('ov.freeToSpend')}</span> <Money minor={totals.free} className={s.freeMoney} settle /></p>}
          </div>
          <div className={s.side}>
            <div className={s.actions}>
              <Link to={paths.pay.transfer()} className={`${s.action} ${s.actionPrimary}`}><Send size={18} aria-hidden />{t('ov.send')}</Link>
              <Link to={paths.pay.bills()} className={s.action}><Receipt size={18} aria-hidden />{t('ov.payBill')}</Link>
              <Link to={paths.pay.scan()} className={s.action}><QrCode size={18} aria-hidden />{t('ov.scan')}</Link>
            </div>
            {meta && <p className={s.dateLine}><span>{formatDate(meta.today, lang)}</span>{mePrefs.hijri && <span>{meta.hijriLabel}</span>}</p>}
          </div>
        </div>
      </section>

      <div className={s.grid}>
        <div className={s.col}>
          <section className={s.section}>
            <SectionHeader title={t('ov.accounts')} id="accounts-h" action={<Link to={paths.accounts.list()}>{t('common.viewAll')}</Link>} />
            {accounts.isLoading ? loading : accounts.error ? <ErrorState error={accounts.error} onRetry={() => void accounts.refetch()} compact /> : (
              <ListRows label={t('ov.accounts')}>
                {accounts.data?.map((a) => <ListRow key={a.id} to={paths.accounts.detail(a.id)} title={a.name} subtitle={<AccountLine account={a} />} trailing={<Money minor={a.balanceMinor} className={s.strong} />} chevron={false} />)}
              </ListRows>
            )}
          </section>
          <section className={s.section}>
            <SectionHeader title={t('ov.activity')} id="activity-h" action={<Link to={paths.accounts.history('acc-sav')}>{t('common.viewAll')}</Link>} />
            {txns.isLoading ? loading : txns.error ? <ErrorState error={txns.error} onRetry={() => void txns.refetch()} compact />
              : !txns.data?.items.length ? <EmptyState title={t('ov.emptyActivity')} compact>{t('ov.emptyActivityBody')}</EmptyState> : (
                <ListRows label={t('ov.activity')}>
                  {txns.data.items.map((x) => (
                    <ListRow key={x.id} to={paths.accounts.receipt(x.id)} title={x.description} chevron={false}
                      subtitle={<>{formatDayMonth(x.valueDate, lang)} · {name(x.accountId)}{x.status !== 'completed' && <span className={x.status === 'failed' ? s.failed : s.waiting}> · {t(x.status === 'failed' ? 'common.failed' : x.status === 'held' ? 'common.held' : 'common.pending')}</span>}</>}
                      trailing={<Money minor={x.amount} sign="always" tone={x.status === 'failed' ? 'muted' : 'default'} className={x.status === 'failed' ? s.struck : s.strong} />} />
                  ))}
                </ListRows>
              )}
          </section>
        </div>

        <div className={s.col}>
          <section className={s.section}>
            <SectionHeader title={t('ov.today')} id="today-h" action={due.length > 3 ? <button type="button" className={s.textButton} aria-expanded={allDue} onClick={() => setAllDue((v) => !v)}>{allDue ? t('ov.showFewer') : t('ov.showAll', { n: due.length })}</button> : undefined} />
            {attention.isLoading ? loading : attention.error ? <ErrorState error={attention.error} onRetry={() => void attention.refetch()} compact />
              : !due.length ? <EmptyState title={t('ov.todayEmpty')} compact /> : (
                <ListRows label={t('ov.today')}>{(allDue ? due : due.slice(0, 3)).map((a) => <DueRow key={a.id} item={a} lang={lang} />)}</ListRows>
              )}
          </section>
          <section className={s.section}>
            <SectionHeader title={t('ov.pots')} id="pots-h" action={<Link to={paths.plan.pots()}>{t('common.viewAll')}</Link>} />
            {pots.isLoading || !meta ? loading : pots.error ? <ErrorState error={pots.error} onRetry={() => void pots.refetch()} compact /> : (
              <ListRows label={t('ov.pots')}>
                {pots.data?.map((p) => {
                  const { planMinor, actualMinor } = potPlan(p, meta.today);
                  const delta = planMinor == null ? null : actualMinor - planMinor;
                  return <ListRow key={p.id} to={paths.plan.pot(p.id)} title={p.name} chevron={false} trailing={<Money minor={p.balanceMinor} className={s.strong} />}
                    subtitle={delta == null ? t('ov.noPlan') : delta === 0 ? t('ov.onPlan') : <span className={delta < 0 ? s.waiting : undefined}>{formatMoney(Math.abs(delta))} {t(delta > 0 ? 'ov.ahead' : 'ov.behind')}</span>} />;
                })}
              </ListRows>
            )}
          </section>
        </div>
      </div>
    </div>
  );
}

function AccountLine({ account }: { account: Account }) {
  const { lang } = useI18n();
  const contracts = useContracts().data;
  const names = account.contractIds.map((id) => contracts?.[id].name[lang] ?? CONTRACT_NAMES[id]).join(' · ');
  return <>{names} · •••• {account.number.slice(-4)}</>;
}

function DueRow({ item: a, lang }: { item: AttentionItem; lang: Lang }) {
  const { t } = useI18n();
  const Icon = ICON[a.kind];
  const when = a.daysAway == null || !a.on ? '' : a.daysAway < 0 ? t('ov.overdueBy', { n: -a.daysAway }) : a.daysAway === 0 ? t('ov.dueToday') : `${t('ov.inDays', { n: a.daysAway })} · ${formatDayMonth(a.on, lang)}`;
  const line = [when, a.amountMinor != null ? formatMoney(a.amountMinor) : ''].filter(Boolean).join(' · ');
  return <ListRow to={a.action ? routeFor(a.action.target) : undefined} leading={<Icon size={20} aria-hidden className={a.severity === 'high' ? s.failed : a.severity === 'warning' ? s.waiting : s.info} />} title={a.title} subtitle={line || a.detail} />;
}
