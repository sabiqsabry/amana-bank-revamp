// Plan hub: an editorial index of the five rooms, each with its live status. Not an icon-card grid.
import { ArrowUpRight } from 'lucide-react';
import { Link } from 'react-router';
import { paths, routeFor } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { Money, PageHeader, SectionHeader, ShareBar, ContractChip, EmptyState, formatMoneyText } from './planDesign';
import { planNow } from '../../domain/planMath';
import { Async, useQuery, useWorld, Demo, T } from './kit';
import { useLang, useT } from '../../i18n';
import s from './plan.module.css';

export default function PlanHubPage() {
  const w = useWorld();
  const lang = useLang();
  const t = useT();
  const zakat = useQuery(['zakat-settings'], (r) => r.getZakatSettings());
  const giving = useQuery(['giving'], (r) => r.getGivingSettings());
  const pots = useQuery(['pots'], (r) => r.listPots());
  const terms = useQuery(['terms'], (r) => r.listTermInvestments());
  const fin = useQuery(['financing'], (r) => r.listFinancing());
  const attention = useQuery(['attention'], (r) => r.getAttention());
  const d = (ymd: string) => formatDate(ymd, lang);

  return (
    <div>
      <PageHeader title={t('pl.hub.title')} lead={t('pl.hub.lead')} shariah />
      <div className={s.split2}>
        <div>
          <ol className={s.index} aria-label={t('pl.hub.rooms')} style={{ listStyle: 'none', margin: 0 }}>
            <li className={s.room}>
              <div className={s.roomHead}>
                <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.zakat()}>{t('pl.room.zakat')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
                <p className={s.roomDesc}>{t('pl.hub.zakat.desc')}</p>
              </div>
              <div className={s.roomStatus}>
                <Async q={zakat} rows={1}>{(z) => (
                  <>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.zakat.date')}</span><b>{z.zakatDate.label}</b><span>{t('pl.hub.when', { date: d(z.zakatDate.nextGregorianApprox), n: z.zakatDate.daysAway })}</span></div>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.zakat.lastPaid')}</span><Money minor={z.lastPayment.totalMinor} /><span className={s.muted}>{t('pl.hub.zakat.on', { date: d(z.lastPayment.paidOn) })}</span></div>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.zakat.nisab', { basis: t(z.basis === 'gold' ? 'pl.basis.gold' : 'pl.basis.silver') })}</span><Money minor={z.nisab[z.basis].nisabMinor} /><Demo /><span className={s.muted}>{t('pl.hub.zakat.priceDate', { date: d(z.nisab.priceDate) })}</span></div>
                  </>
                )}</Async>
              </div>
            </li>

            <li className={s.room}>
              <div className={s.roomHead}>
                <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.give()}>{t('pl.room.give')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
                <p className={s.roomDesc}>{t('pl.hub.give.desc')}</p>
              </div>
              <div className={s.roomStatus}>
                <Async q={giving} rows={1}>{(g) => (
                  <>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.give.month')}</span><Money minor={g.monthToDateMinor} /></div>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.roundUp')}</span>{g.roundUp.enabled && !g.roundUp.paused ? <b className={s.good}>{t('pl.on')}</b> : <b className={s.warn}>{t(g.roundUp.paused ? 'pl.paused' : 'pl.off')}</b>}<span><T k="pl.hub.give.step" v={{ step: formatMoneyText(g.roundUp.incrementMinor), cap: <Money minor={g.roundUp.monthlyCapMinor} size="body" /> }} /></span></div>
                    <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.give.since')}</span><Money minor={g.allTimeMinor} /></div>
                  </>
                )}</Async>
              </div>
            </li>

            <li className={s.room}>
              <div className={s.roomHead}>
                <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.pots()}>{t('pl.room.pots')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
                <p className={s.roomDesc}>{t('pl.hub.pots.desc')}</p>
                <div className={s.roomChips}><ContractChip id="mudaraba" size="sm" /></div>
              </div>
              <div className={s.roomStatus}>
                <Async q={pots} rows={1}>{(ps) => {
                  const total = ps.reduce((a, p) => a + p.balanceMinor, 0);
                  const hajj = ps.find((p) => p.id === 'pot-hajj');
                  const np = hajj ? planNow(hajj, w.today) : null;
                  const delta = np && np.planMinor != null ? np.actualMinor - np.planMinor : null;
                  return (
                    <>
                      <div className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.pots.hold', { n: ps.length })}</span><Money minor={total} /></div>
                      {hajj && delta != null && <div className={s.statusLine}><span className={s.statusKey}>{hajj.name}</span><span className={delta >= 0 ? s.good : s.warn}>{delta === 0 ? t('pl.onPlanLower') : <T k={delta > 0 ? 'pl.hub.pots.ahead' : 'pl.hub.pots.behind'} v={{ amt: <Money minor={Math.abs(delta)} size="body" /> }} />}</span></div>}
                      <div className={s.statusLine}><span className={s.statusKey}>{t('pl.ramadan')}</span><span>{t('pl.hub.when', { date: d(w.meta?.ramadanStart ?? '2027-02-08'), n: w.meta?.daysToRamadan ?? 46 })}</span></div>
                    </>
                  );
                }}</Async>
              </div>
            </li>

            <li className={s.room}>
              <div className={s.roomHead}>
                <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.investments()}>{t('pl.room.investments')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
                <p className={s.roomDesc}>{t('pl.hub.inv.desc')}</p>
                <div className={s.roomChips}><ContractChip id="mudaraba" size="sm" /></div>
              </div>
              <div className={s.roomStatus}>
                <Async q={terms} rows={1}>{(ts) => ts.length === 0 ? <EmptyState compact title={t('pl.inv.none')}>{t('pl.hub.inv.open')}</EmptyState> : ts.slice(0, 2).map((tm) => (
                  <div key={tm.account.id} className={s.roomStatus}>
                    <div className={s.statusLine}><Money minor={tm.account.balanceMinor} /><span>{t('pl.hub.inv.matures', { n: tm.account.term!.tenorMonths, date: d(tm.account.term!.maturityDate) })}</span></div>
                    <ShareBar customerBps={tm.account.term!.ratio.customerPct * 100} size="sm" description={t('pl.ratio.desc')} labels={{ customer: t('pl.you'), bank: t('pl.amana') }} />
                  </div>
                ))}</Async>
              </div>
            </li>

            <li className={s.room}>
              <div className={s.roomHead}>
                <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.financing()}>{t('pl.room.financing')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
                <p className={s.roomDesc}>{t('pl.hub.fin.desc')}</p>
                <div className={s.roomChips}><ContractChip id="murabaha" size="sm" /><ContractChip id="diminishingMusharaka" size="sm" /><ContractChip id="ijara" size="sm" /></div>
              </div>
              <div className={s.roomStatus}>
                <Async q={fin} rows={1}>{(fs) => (
                  <>
                    {fs.map((f) => {
                      if (f.type === 'murabaha') return <div key={f.id} className={s.statusLine}><span className={s.statusKey}>{t('pl.c.murabaha')}</span>{f.overdueCount ? <b className={s.err}>{t('pl.hub.fin.overdue', { n: f.overdueCount })}</b> : <b>{t('pl.paidOf', { a: f.paidCount, b: f.instalmentCount })}</b>}<span className={s.muted}>{t('pl.paidOf', { a: f.paidCount, b: f.instalmentCount })}</span></div>;
                      if (f.type === 'diminishing_musharaka') return <div key={f.id} className={s.statusLine}><span className={s.statusKey}>{t('pl.hub.fin.home')}</span><b>{t('pl.hub.fin.youOwn', { pct: (f.current.customerShareBps / 100).toFixed(2) })}</b><span className={s.muted}>{t('pl.hub.fin.next', { date: d(f.current.nextDueDate) })}</span></div>;
                      return <div key={f.id} className={s.statusLine}><span className={s.statusKey}>{t('pl.c.ijara')}</span><b>{t('pl.rentalsPaidOf', { a: f.paidCount, b: f.termMonths })}</b></div>;
                    })}
                  </>
                )}</Async>
              </div>
            </li>
          </ol>
          <p className={s.note} style={{ marginTop: 'var(--s-xl)' }}><T k="pl.hub.insightsNote" v={{ link: <Link to={paths.insights()}>{t('pl.hub.insightsLink')}</Link> }} /></p>
        </div>

        <aside className={s.aside} aria-label={t('pl.hub.coming')}>
          <SectionHeader title={t('pl.hub.coming')} level={2} />
          <Async q={attention} rows={3}>{(items) => (
            <ul className={s.upList}>
              {items.filter((i) => i.on).slice(0, 6).map((i) => (
                <li key={i.id} className={s.up}>
                  <span className={s.upWhen}>{i.daysAway != null && i.daysAway < 0 ? <span className={s.err}>{t('pl.hub.daysOverdue', { n: -i.daysAway })}</span> : i.daysAway === 0 ? t('pl.today') : t('pl.hub.inDays', { n: i.daysAway ?? 0 })} · {i.on ? formatDate(i.on, lang) : ''}</span>
                  <span className={s.upTitle}>{i.action ? <Link to={routeFor(i.action.target)}>{i.title}</Link> : i.title}</span>
                  {i.hijri && <span className={s.upSub}>{i.hijri}</span>}
                </li>
              ))}
            </ul>
          )}</Async>
          <p className={s.fine}>{t('pl.hijriNote')} {w.ready ? t('pl.hub.todayIs', { hijri: w.hijri(w.today) }) : ''}</p>
        </aside>
      </div>
    </div>
  );
}
