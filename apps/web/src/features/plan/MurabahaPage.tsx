// Murabaha tracker: cost, a fixed disclosed margin, the selling price, and every instalment with its state.
import { useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import { paths } from '../../app/routes';
import { daysBetween, formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { murabahaSettlement } from '../../domain/planMath';
import type { Murabaha, MurabahaRow } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { AmountInput, Button, ContractChip, EmptyState, Field, Money, PageHeader, SectionHeader, ShareBar, Table, cx, type Column } from '../../design';
import { Async, Demo, Facts, Fine, StateBadge, T, useQuery, useWorld } from './kit';
import { PayInstalment } from './PayInstalment';
import s from './plan.module.css';
import f from './fin.module.css';

export default function MurabahaPage() {
  const t = useT();
  const q = useQuery(['financing', 'fin-mur-solar'], (r) => r.getFinancing('fin-mur-solar'));
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  return <Async q={q} rows={4}>{(fin) => fin.type === 'murabaha' ? <Tracker m={fin} accounts={accounts.data ?? []} /> : <EmptyState title={t('pl.mu.not')}>{t('pl.fn.differentContract')}</EmptyState>}</Async>;
}

function Tracker({ m, accounts }: { m: Murabaha; accounts: import('../../domain/models').Account[] }) {
  const w = useWorld();
  const lang = useLang();
  const t = useT();
  const [pay, setPay] = useState<number | null>(null);
  const [rebate, setRebate] = useState<number | null>(null);
  const settle = useQuery(['early-settlement', m.id], (r) => r.quoteEarlySettlement(m.id));
  const overdue = m.schedule.filter((r) => r.state === 'overdue');
  const nextDue = m.schedule.find((r) => r.state === 'due');
  const sel = pay != null ? m.schedule.find((r) => r.no === pay) : undefined;
  const calc = murabahaSettlement(m.schedule, rebate ?? 0);
  const paidBps = Math.round((m.paidMinor * 10000) / m.sellingPriceMinor);
  const cols: Column<MurabahaRow>[] = [
    { id: 'n', header: t('pl.no'), primary: true, cell: (r) => <b>{t('pl.mu.noOf', { a: r.no, b: m.instalmentCount })}</b> },
    { id: 'd', header: t('pl.mu.due'), cell: (r) => formatDate(r.dueDate, lang) },
    { id: 'a', header: t('pl.mu.instalment'), align: 'end', cell: (r) => <Money minor={r.amountMinor} size="body" alwaysShow /> },
    { id: 'c', header: t('pl.mu.ofCost'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.costPortionMinor} size="body" alwaysShow /> },
    { id: 'p', header: t('pl.mu.ofMargin'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.profitPortionMinor} size="body" alwaysShow /> },
    { id: 's', header: t('pl.state'), cell: (r) => <><StateBadge state={r.state} />{r.state === 'overdue' && w.today && <span className={s.note} style={{ display: 'block' }}>{t('pl.mu.daysLate', { n: daysBetween(r.dueDate, w.today) })}</span>}{r.state === 'paid' && r.paidOn && <span className={s.note} style={{ display: 'block' }}>{t('pl.hub.zakat.on', { date: formatDate(r.paidOn, lang) })}</span>}</> },
    { id: 'x', header: '', label: '', align: 'end', cell: (r) => (r.state === 'overdue' || r.state === 'due') ? <Button size="sm" variant={r.state === 'overdue' ? 'primary' : 'secondary'} onClick={() => setPay(r.no)} aria-label={t('pl.pi.title', { no: r.no })}>{t('pl.mu.pay')}</Button> : null },
  ];
  return (
    <div>
      <PageHeader title={t('pl.c.murabaha')} lead={`${m.name}. ${t('pl.mu.supplied', { asset: m.asset.description, supplier: m.asset.supplier })}`} shariah
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.financing'), to: paths.plan.financing() }, { label: t('pl.c.murabaha') }]} meta={<ContractChip id="murabaha" />} />
      {overdue.map((r) => (
        <div key={r.no} className={f.alert} role="status">
          <AlertTriangle size={20} aria-hidden />
          <div>
            <p className={f.alertTitle}>{t('pl.mu.overdueBy', { no: r.no, n: daysBetween(r.dueDate, w.today) })}</p>
            <p className={s.note}>{t('pl.mu.failed', { date: formatDate(r.dueDate, lang) })}</p>
          </div>
          <Button variant="primary" onClick={() => setPay(r.no)}>{t('pl.pi.title', { no: r.no })}</Button>
        </div>
      ))}
      <div className={s.split2}>
        <div className={s.stack}>
          <section className={s.block} aria-labelledby="mp-price">
            <SectionHeader title={t('pl.mu.costs')} id="mp-price" note={t('pl.mu.costsNote')} />
            <div className={s.figures}>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.costPrice')}</span><Money minor={m.costPriceMinor} size="lead" /></div><span className={s.op} aria-hidden>+</span>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.margin')}</span><Money minor={m.profitMarginMinor} size="lead" /></div><span className={s.op} aria-hidden>=</span>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.selling')}</span><Money minor={m.sellingPriceMinor} size="lead" /></div>
            </div>
            <p className={s.note}><T k="pl.mu.paidIn" v={{ n: m.instalmentCount, amt: <b>{formatMoney(m.instalmentMinor)}</b>, day: m.dueDay, date: formatDate(m.schedule[0]!.dueDate, lang) }} /></p>
          </section>

          <section className={s.block} aria-labelledby="mp-prog">
            <SectionHeader title={t('pl.mu.progress')} id="mp-prog" />
            <ShareBar customerBps={paidBps} size="lg" track="rosette" labels={{ customer: t('pl.state.paid'), bank: t('pl.fn.stillToPay') }} description={t('pl.mu.instPaidOf', { a: m.paidCount, b: m.instalmentCount })} />
            <p className={s.note}><T k="pl.mu.progLine" v={{ n: <b>{t('pl.mu.ofN', { a: m.paidCount, b: m.instalmentCount })}</b>, paid: <Money minor={m.paidMinor} size="body" />, left: <Money minor={m.remainingMinor} size="body" /> }} /></p>
          </section>

          <section className={s.block} aria-labelledby="mp-sched">
            <SectionHeader title={t('pl.mu.instalments')} id="mp-sched" note={nextDue ? t('pl.mu.nextDue', { no: nextDue.no, date: formatDate(nextDue.dueDate, lang) }) : undefined} />
            <Table<MurabahaRow> caption={t('pl.mu.schedCap')} columns={cols} rows={m.schedule} getRowId={(r) => String(r.no)} sticky rowClassName={(r) => (r.state === 'overdue' ? s.rowOverdue : r.state === 'due' ? s.rowNext : undefined)} density="compact" />
            <Fine>{t('pl.mu.split')}</Fine>
          </section>

          <section className={s.block} aria-labelledby="mp-early">
            <SectionHeader title={t('pl.mu.early')} id="mp-early" note={t('pl.mu.earlyNote')} />
            <div className={s.figures}>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.costLeft')}</span><Money minor={calc.costLeftMinor} size="lead" /></div><span className={s.op} aria-hidden>+</span>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.marginLeft')}</span><Money minor={calc.profitLeftMinor} size="lead" /></div><span className={s.op} aria-hidden>=</span>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.owed')}</span><Money minor={calc.outstandingMinor} size="lead" /></div>
            </div>
            <div className={s.formGrid}>
              <Field label={t('pl.mu.rebate')} optionalText={t('pl.optional')} hint={t('pl.mu.rebateHint', { amt: formatMoney(calc.profitLeftMinor) })}><AmountInput valueMinor={rebate} onChange={setRebate} /></Field>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.wouldPay')}</span><Money minor={calc.payableMinor} size="lead" /><span className={s.note}>{t('pl.mu.closed', { n: calc.openCount })}</span></div>
            </div>
            <Async q={settle} rows={1}>{(q) => (
              <blockquote className={f.quote}>
                <p className={f.quoteLabel}>{t('pl.mu.rule')}</p>
                <p>{m.contractText.en}</p>
                <p className={s.note}>{q.howToProceed}</p>
              </blockquote>
            )}</Async>
          </section>
        </div>
        <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.mu.about')}>
          <SectionHeader title={t('pl.theContract')} />
          <Facts items={[
            { label: t('pl.asset'), value: m.asset.description }, { label: t('pl.supplier'), value: m.asset.supplier }, { label: t('pl.started'), value: formatDate(m.startedOn, lang) }, { label: t('pl.dueDay'), value: t('pl.dueDayVal', { n: m.dueDay }) },
            { label: t('pl.mu.paidSoFar'), value: <Money minor={m.paidMinor} size="body" /> }, { label: t('pl.fn.stillToPay'), value: <Money minor={m.remainingMinor} size="body" /> },
          ]} />
          <p className={s.note}><T k="pl.mu.demoVals" v={{ demo: <Demo>{t('pl.demo')}</Demo> }} /></p>
        </aside>
      </div>
      {sel && <PayInstalment financingId={m.id} no={sel.no} amountMinor={sel.amountMinor} dueDate={sel.dueDate} accounts={accounts} open onClose={() => setPay(null)} name={m.name} />}
    </div>
  );
}
