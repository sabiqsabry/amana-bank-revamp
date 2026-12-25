// Ijara: Amãna owns the asset and leases it to you; the lease summary and every rental.
import { useState } from 'react';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { Ijara, IjaraRow } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { ContractChip, EmptyState, Money, PageHeader, SectionHeader, Segmented, ShareBar, Table, cx, type Column } from '../../design';
import { Async, Facts, Fine, StateBadge, T, useQuery } from './kit';
import s from './plan.module.css';

export default function IjaraPage() {
  const t = useT();
  const q = useQuery(['financing', 'fin-ijara-scooter'], (r) => r.getFinancing('fin-ijara-scooter'));
  return <Async q={q} rows={3}>{(fin) => fin.type === 'ijara' ? <Lease l={fin} /> : <EmptyState title={t('pl.ij.not')}>{t('pl.fn.differentContract')}</EmptyState>}</Async>;
}

function Lease({ l }: { l: Ijara }) {
  const lang = useLang();
  const t = useT();
  const settle = useQuery(['early-settlement', l.id], (r) => r.quoteEarlySettlement(l.id));
  const [view, setView] = useState<'next' | 'all'>('next');
  const next = l.schedule.find((r) => r.state !== 'paid');
  const rows = view === 'next' ? l.schedule.filter((r) => r.state !== 'paid').slice(0, 12) : l.schedule;
  const cols: Column<IjaraRow>[] = [
    { id: 'n', header: t('pl.ij.rental'), primary: true, cell: (r) => <b>{t('pl.mu.noOf', { a: r.no, b: l.termMonths })}</b> },
    { id: 'd', header: t('pl.mu.due'), cell: (r) => formatDate(r.dueDate, lang) },
    { id: 'a', header: t('pl.ij.rental'), align: 'end', cell: (r) => <Money minor={r.rentalMinor} size="body" alwaysShow /> },
    { id: 's', header: t('pl.state'), cell: (r) => <StateBadge state={r.state} /> },
    { id: 'p', header: t('pl.zk.paidOn'), hideBelow: 'sm', cell: (r) => (r.paidOn ? formatDate(r.paidOn, lang) : '') },
  ];
  return (
    <div>
      <PageHeader title={t('pl.c.ijara')} lead={`${l.name}. ${t('pl.ij.from', { asset: l.asset.description, supplier: l.asset.supplier })}`} shariah meta={<ContractChip id="ijara" />}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.financing'), to: paths.plan.financing() }, { label: t('pl.c.ijara') }]} />
      <div className={s.split2}>
        <div className={s.stack}>
          <section className={s.block} aria-labelledby="ij-sum">
            <SectionHeader title={t('pl.ij.summary')} id="ij-sum" note={t('pl.ij.summaryNote')} />
            <div className={s.figures}>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.ij.each')}</span><Money minor={l.rentalMinor} size="balance" /></div>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.ij.cost')}</span><Money minor={l.assetCostMinor} size="lead" /></div>
            </div>
            <ShareBar customerBps={Math.round((l.paidCount * 10000) / l.termMonths)} size="lg" track="rosette" labels={{ customer: t('pl.fn.rentalsPaid'), bank: t('pl.fn.toCome') }} description={t('pl.rentalsPaidOf', { a: l.paidCount, b: l.termMonths })} />
            <p className={s.note}><T k="pl.ij.line" v={{ n: <b>{t('pl.mu.ofN', { a: l.paidCount, b: l.termMonths })}</b>, paid: <Money minor={l.paidMinor} size="body" />, left: <Money minor={l.remainingMinor} size="body" /> }} />{next ? ` ${t('pl.ij.next', { no: next.no, date: formatDate(next.dueDate, lang) })}` : ''}</p>
          </section>
          <section className={s.block} aria-labelledby="ij-end">
            <SectionHeader title={t('pl.ij.end')} id="ij-end" />
            <p className={s.lead}>{l.ownershipAtEnd}</p>
            <Async q={settle} rows={1}>{(q) => <p className={s.note}>{q.text} {q.howToProceed}</p>}</Async>
          </section>
          <section className={s.block} aria-labelledby="ij-rent">
            <SectionHeader title={t('pl.ij.rentals')} id="ij-rent" />
            <Segmented label={t('pl.ij.which')} value={view} onChange={setView} options={[{ value: 'next', label: t('pl.ij.still') }, { value: 'all', label: t('pl.ij.allN', { n: l.termMonths }) }]} />
            <Table<IjaraRow> caption={t('pl.ij.rentals')} columns={cols} rows={rows} getRowId={(r) => String(r.no)} density="compact" sticky rowClassName={(r) => (r.state === 'due' ? s.rowNext : undefined)} />
          </section>
        </div>
        <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.contractFacts')}>
          <SectionHeader title={t('pl.theContract')} />
          <Facts items={[{ label: t('pl.asset'), value: l.asset.description }, { label: t('pl.supplier'), value: l.asset.supplier }, { label: t('pl.started'), value: formatDate(l.startedOn, lang) }, { label: t('pl.term'), value: t('pl.nMonths', { n: l.termMonths }) }, { label: t('pl.dueDay'), value: t('pl.dueDayVal', { n: l.dueDay }) }, { label: t('pl.ij.total'), value: formatMoney(l.rentalMinor * l.termMonths) }]} />
          <Fine>{l.disclaimer.en}</Fine>
        </aside>
      </div>
    </div>
  );
}
