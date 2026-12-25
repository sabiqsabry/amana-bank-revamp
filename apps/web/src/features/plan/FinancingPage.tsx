// Financing hub: the three contracts, each with who owns what or what is left, drawn rather than only stated.
import { ArrowUpRight } from 'lucide-react';
import { Link } from 'react-router';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { Financing } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { ContractChip, LinkButton, Money, PageHeader, ShareBar } from '../../design';
import { Async, T, useQuery } from './kit';
import s from './plan.module.css';

export default function FinancingPage() {
  const t = useT();
  const fin = useQuery(['financing'], (r) => r.listFinancing());
  return (
    <div>
      <PageHeader title={t('pl.room.financing')} lead={t('pl.fn.lead')}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.financing') }]} shariah />
      <Async q={fin} rows={3}>{(fs) => <ul className={s.index} style={{ listStyle: 'none', padding: 0, margin: 0 }}>{fs.map((f) => <Row key={f.id} f={f} />)}</ul>}</Async>
    </div>
  );
}

function Row({ f }: { f: Financing }) {
  const lang = useLang();
  const t = useT();
  if (f.type === 'murabaha') {
    const paidBps = Math.round((f.paidMinor * 10000) / f.sellingPriceMinor);
    return (
      <li className={s.room}>
        <div className={s.roomHead}>
          <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.murabaha()}>{t('pl.c.murabaha')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
          <p className={s.roomDesc}>{f.asset.description}. {t('pl.fn.costPlus', { cost: formatMoney(f.costPriceMinor, { decimals: false }), margin: formatMoney(f.profitMarginMinor, { decimals: false }) })}</p>
          <div className={s.roomChips}><ContractChip id="murabaha" size="sm" /></div>
        </div>
        <div className={s.roomStatus}>
          <ShareBar customerBps={paidBps} labels={{ customer: t('pl.state.paid'), bank: t('pl.fn.stillToPay') }} track="rosette" description={t('pl.fn.murAlt')} />
          <div className={s.statusLine}>{f.overdueCount > 0 ? <b className={s.err}>{t('pl.fn.instOverdue', { no: f.schedule.find((r) => r.state === 'overdue')?.no ?? '' })}</b> : <b>{t('pl.fn.onSchedule')}</b>}<span className={s.muted}><T k="pl.fn.toGo" v={{ paid: t('pl.paidOf', { a: f.paidCount, b: f.instalmentCount }), amt: <Money minor={f.remainingMinor} size="body" /> }} /></span></div>
          {f.overdueCount > 0 && <div style={{ position: 'relative', zIndex: 1 }}><LinkButton to={paths.plan.murabaha()} variant="primary" size="sm">{t('pl.fn.payOverdue')}</LinkButton></div>}
        </div>
      </li>
    );
  }
  if (f.type === 'diminishing_musharaka') {
    return (
      <li className={s.room}>
        <div className={s.roomHead}>
          <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.musharaka()}>{t('pl.c.musharaka')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
          <p className={s.roomDesc}>{f.property.description}. {t('pl.fn.dmDesc')}</p>
          <div className={s.roomChips}><ContractChip id="diminishingMusharaka" size="sm" /></div>
        </div>
        <div className={s.roomStatus}>
          <ShareBar customerBps={f.current.customerShareBps} track="rosette" description={t('pl.fn.ownAlt')} labels={{ customer: t('pl.fn.youOwn'), bank: t('pl.fn.amanaOwns') }} />
          <div className={s.statusLine}><b>{t('pl.fn.instOf', { no: f.current.nextDueNo, n: f.termMonths })}</b><span className={s.muted}><T k="pl.fn.dueAmt" v={{ date: formatDate(f.current.nextDueDate, lang), amt: <Money minor={f.current.nextInstalmentMinor} size="body" /> }} /></span></div>
        </div>
      </li>
    );
  }
  return (
    <li className={s.room}>
      <div className={s.roomHead}>
        <h2 className={s.roomName}><Link className={s.roomLink} to={paths.plan.ijara()}>{t('pl.c.ijara')} <ArrowUpRight size={22} aria-hidden /></Link></h2>
        <p className={s.roomDesc}>{f.asset.description}. {t('pl.fn.ijDesc')}</p>
        <div className={s.roomChips}><ContractChip id="ijara" size="sm" /></div>
      </div>
      <div className={s.roomStatus}>
        <ShareBar customerBps={Math.round((f.paidCount * 10000) / f.termMonths)} labels={{ customer: t('pl.fn.rentalsPaid'), bank: t('pl.fn.toCome') }} track="rosette" description={t('pl.fn.ijAlt')} />
        <div className={s.statusLine}><b>{t('pl.rentalsPaidOf', { a: f.paidCount, b: f.termMonths })}</b><span className={s.muted}><T k="pl.fn.aMonth" v={{ amt: <Money minor={f.rentalMinor} size="body" /> }} /></span></div>
      </div>
    </li>
  );
}
