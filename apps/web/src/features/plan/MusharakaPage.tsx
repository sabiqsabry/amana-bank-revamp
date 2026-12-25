// Diminishing Musharaka tracker: who owns the home now, how ownership moves each month, what each payment is made of,
// and what an extra payment would do. The simulator only illustrates; it moves no money.
import { useMemo, useState } from 'react';
import { Download } from 'lucide-react';
import { paths } from '../../app/routes';
import { formatDate, formatMonth, weekdayOf } from '../../domain/dates';
import { gregorianToHijri, formatHijri } from '../../domain/hijri';
import { formatMoney } from '../../domain/money';
import { scheduleCsv, simulateExtraPayment, type ExtraMode } from '../../domain/schedules';
import type { DiminishingMusharaka, DmRow } from '../../domain/models';
import { useLang, useT, type StringKey } from '../../i18n';
import { AmountInput, Button, ContractChip, EmptyState, Field, Money, PageHeader, SectionHeader, Segmented, ShareBar, Table, cx, type Column } from '../../design';
import { OwnershipChart, ChartFrame } from './charts';
import { Async, Demo, Facts, Fine, SplitBar, StateBadge, T, plural, useQuery, useWorld } from './kit';
import s from './plan.module.css';
import f from './fin.module.css';

const pct = (bps: number) => `${(bps / 100).toFixed(2)}%`;
const DAYS: StringKey[] = ['pl.dow.0', 'pl.dow.1', 'pl.dow.2', 'pl.dow.3', 'pl.dow.4', 'pl.dow.5', 'pl.dow.6'];

export default function MusharakaPage() {
  const t = useT();
  const q = useQuery(['financing', 'fin-dm-home'], (r) => r.getFinancing('fin-dm-home'));
  return <Async q={q} rows={4}>{(fin) => fin.type === 'diminishing_musharaka' ? <Tracker m={fin} /> : <EmptyState title={t('pl.dm.not')}>{t('pl.fn.differentContract')}</EmptyState>}</Async>;
}

function Tracker({ m }: { m: DiminishingMusharaka }) {
  const w = useWorld();
  const lang = useLang();
  const t = useT();
  const off = w.meta?.hijriOffsetDays ?? 0;
  const cur = m.current;
  const next = m.schedule.find((r) => r.no === cur.nextDueNo)!;
  const [extra, setExtra] = useState<number | null>(null);
  const [mode, setMode] = useState<ExtraMode>('shorten');
  const [view, setView] = useState<'next' | 'paid' | 'all'>('next');
  const settle = useQuery(['early-settlement', m.id], (r) => r.quoteEarlySettlement(m.id));
  const sim = useMemo(() => simulateExtraPayment({ unitMinor: m.property.unitMinor, totalUnits: m.property.totalUnits, rentRateBps: m.rentRateBps, bankUnitsNow: cur.bankUnits, nextDueDate: cur.nextDueDate, remainingMonths: m.termMonths - cur.instalmentsPaid, targetInstalment: m.targetInstalmentMinor, extraMinor: extra ?? 0, mode }), [m, cur, extra, mode]);
  const ownership = useMemo(() => m.schedule.map((r) => ({ label: r.dueDate, customerBps: r.customerShareBpsAfter })), [m.schedule]);
  const rows = view === 'next' ? m.schedule.filter((r) => r.no >= cur.nextDueNo).slice(0, 24) : view === 'paid' ? m.schedule.filter((r) => r.no <= cur.instalmentsPaid) : m.schedule;
  const cols: Column<DmRow>[] = [
    { id: 'n', header: t('pl.no'), primary: true, cell: (r) => <b>{r.no}</b> },
    { id: 'd', header: t('pl.mu.due'), cell: (r) => formatDate(r.dueDate, lang) },
    { id: 'r', header: t('pl.dm.rentOn'), label: t('pl.dm.rent'), align: 'end', cell: (r) => <Money minor={r.rentMinor} size="body" alwaysShow /> },
    { id: 'u', header: t('pl.dm.unitsBought'), align: 'end', hideBelow: 'md', cell: (r) => r.unitsBought.toLocaleString('en-US') },
    { id: 'b', header: t('pl.dm.buyout'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.buyoutMinor} size="body" alwaysShow /> },
    { id: 'i', header: t('pl.mu.instalment'), align: 'end', cell: (r) => <b><Money minor={r.instalmentMinor} size="body" alwaysShow /></b> },
    { id: 'o', header: t('pl.dm.ownAfter'), align: 'end', hideBelow: 'sm', cell: (r) => pct(r.customerShareBpsAfter) },
    { id: 's', header: t('pl.state'), cell: (r) => <StateBadge state={r.state} /> },
  ];
  const download = () => {
    const csv = scheduleCsv([t('pl.no'), t('pl.dm.csvDue'), t('pl.dm.csvRent'), t('pl.dm.unitsBought'), t('pl.dm.csvBuyout'), t('pl.dm.csvInst'), t('pl.dm.csvYou'), t('pl.dm.csvBank'), t('pl.state')],
      m.schedule.map((r) => [r.no, r.dueDate, (r.rentMinor / 100).toFixed(2), r.unitsBought, (r.buyoutMinor / 100).toFixed(2), (r.instalmentMinor / 100).toFixed(2), (r.customerShareBpsAfter / 100).toFixed(2), (r.bankShareBpsAfter / 100).toFixed(2), r.state]));
    const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' }));
    const a = document.createElement('a'); a.href = url; a.download = 'amana-home-finance-schedule-demo.csv'; a.click(); URL.revokeObjectURL(url);
  };
  const calendar = m.schedule.filter((r) => r.no >= cur.nextDueNo).slice(0, 12);
  const milestone = m.schedule.filter((_r, i) => (i + 1) % 24 === 0 || i + 1 === cur.instalmentsPaid);
  return (
    <div>
      <PageHeader title={t('pl.c.musharaka')} lead={`${m.name}. ${m.property.description}.`} shariah meta={<ContractChip id="diminishingMusharaka" />}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.financing'), to: paths.plan.financing() }, { label: t('pl.c.musharaka') }]} />
      <div className={s.stack}>
        <section className={s.block} aria-labelledby="dm-own">
          <h2 id="dm-own" className="sr-only">{t('pl.dm.whoOwns')}</h2>
          <div className={s.figures}>
            <div className={s.figure}><span className={s.figureLabel}>{t('pl.fn.youOwn')}</span><span className="figure" style={{ fontSize: 'var(--fs-balance)', lineHeight: 1.05 }}>{pct(cur.customerShareBps)}</span></div>
            <div className={s.figure}><span className={s.figureLabel}>{t('pl.fn.amanaOwns')}</span><span className="figure" style={{ fontSize: 'var(--fs-h2)' }}>{pct(cur.bankShareBps)}</span></div>
          </div>
          <ShareBar customerBps={cur.customerShareBps} size="lg" track="rosette" labels={{ customer: t('pl.fn.youOwn'), bank: t('pl.fn.amanaOwns') }} description={t('pl.dm.ownAlt', { n: cur.instalmentsPaid })} />
          <p className={s.note}>{t('pl.dm.units', { total: m.property.totalUnits.toLocaleString('en-US'), unit: formatMoney(m.property.unitMinor, { decimals: false }), value: formatMoney(m.property.valueMinor, { decimals: false }), you: cur.customerUnits.toLocaleString('en-US'), bank: cur.bankUnits.toLocaleString('en-US'), paid: cur.instalmentsPaid, term: m.termMonths })}</p>
        </section>

        <div className={s.split2}>
          <div className={s.stack}>
            <section className={s.block} aria-labelledby="dm-split">
              <SectionHeader title={t('pl.dm.splitTitle', { no: cur.nextDueNo })} id="dm-split" note={t('pl.dm.splitNote', { date: formatDate(cur.nextDueDate, lang) })} />
              <SplitBar aMinor={cur.nextBuyoutMinor} bMinor={cur.nextRentMinor} aLabel={t('pl.dm.buyoutUnits')} bLabel={t('pl.dm.rentOn')} label={t('pl.dm.splitAlt')} />
              <div className={s.figures}>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.dm.rent')}</span><Money minor={next.rentMinor} size="lead" /></div><span className={s.op} aria-hidden>+</span>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.dm.nUnits', { n: next.unitsBought })}</span><Money minor={next.buyoutMinor} size="lead" /></div><span className={s.op} aria-hidden>=</span>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.mu.instalment')}</span><Money minor={next.instalmentMinor} size="lead" /></div>
              </div>
              <p className={s.note}><b>{t('pl.dm.preview')}</b> <T k="pl.dm.previewText" v={{ no: next.no, own: <b>{pct(next.customerShareBpsAfter)}</b>, from: pct(cur.customerShareBps), next: next.no + 1, rent: formatMoney(m.schedule[next.no]?.rentMinor ?? 0), rate: pct(m.rentRateBps), demo: <Demo>{t('pl.dm.demoRate')}</Demo> }} /></p>
            </section>

            <section className={s.block} aria-labelledby="dm-chart">
              <h2 id="dm-chart" className="sr-only">{t('pl.dm.overTime')}</h2>
              <ChartFrame title={t('pl.dm.wholeTerm')} legend={[{ label: t('pl.you'), tone: 'actual' }, { label: t('pl.amana'), tone: 'bank' }]}
                summary={t('pl.dm.chartSum', { pct: pct(cur.customerShareBps), term: m.termMonths, month: formatMonth(m.schedule[m.termMonths - 1]!.dueDate.slice(0, 7), lang) })}
                caption={t('pl.dm.chartCap')}
                table={<div className={s.tableWrap}><table className={f.compare}><caption className="sr-only">{t('pl.dm.milestones')}</caption><thead><tr><th scope="col">{t('pl.dm.afterInst')}</th><th scope="col">{t('pl.date')}</th><th scope="col">{t('pl.fn.youOwn')}</th><th scope="col">{t('pl.fn.amanaOwns')}</th></tr></thead><tbody>{milestone.map((r) => <tr key={r.no}><th scope="row">{r.no}{r.no === cur.instalmentsPaid ? ` (${t('pl.dm.latestPaid')})` : ''}</th><td>{formatMonth(r.dueDate.slice(0, 7), lang)}</td><td>{pct(r.customerShareBpsAfter)}</td><td>{pct(r.bankShareBpsAfter)}</td></tr>)}</tbody></table></div>}>
                <OwnershipChart points={ownership} nowIndex={cur.instalmentsPaid - 1} xLabel={(i) => formatMonth(m.schedule[i]!.dueDate.slice(0, 7), lang)} />
              </ChartFrame>
            </section>

            <section className={s.block} aria-labelledby="dm-sim">
              <SectionHeader title={t('pl.dm.extra')} id="dm-sim" note={t('pl.dm.extraNote')} />
              <div className={f.sim}>
                <div className={s.formGrid}>
                  <Field label={t('pl.dm.extraAmt')} hint={t('pl.dm.wholeUnits', { unit: formatMoney(m.property.unitMinor, { decimals: false }) })}><AmountInput valueMinor={extra} onChange={setExtra} /></Field>
                  <Field label={t('pl.dm.useTo')}><Segmented label={t('pl.dm.whatExtra')} value={mode} onChange={setMode} options={[{ value: 'shorten', label: t('pl.dm.sooner') }, { value: 'lower', label: t('pl.dm.lower') }]} /></Field>
                </div>
                <div className={f.chips} role="group" aria-label={t('pl.dm.quick')}>{[500000, 1000000, 2500000].map((n) => <Button key={n} size="sm" variant="secondary" onClick={() => setExtra(n * 100)}>+ {formatMoney(n * 100, { decimals: false })}</Button>)}<Button size="sm" variant="quiet" onClick={() => setExtra(null)}>{t('pl.dm.clear')}</Button></div>
                <div aria-live="polite">
                  {sim.extraUnits === 0 ? <p className={s.note}>{t('pl.dm.enterAtLeast', { unit: formatMoney(m.property.unitMinor, { decimals: false }) })}</p> : (
                    <>
                      <p className={f.verdict}><T k="pl.dm.verdict" v={{ amt: formatMoney(sim.usedMinor, { decimals: false }), n: sim.extraUnits.toLocaleString('en-US'), after: <b>{pct(sim.after.customerBps)}</b>, before: pct(sim.before.customerBps) }} />{sim.monthsSaved > 0 && mode === 'shorten' ? ` ${t('pl.dm.endsSooner', { m: plural(t, sim.monthsSaved, 'pl.nMonth', 'pl.nMonths') })}` : ''}</p>
                      <ShareBar customerBps={sim.after.customerBps} track="rosette" labels={{ customer: t('pl.dm.youWould'), bank: t('pl.dm.amanaWould') }} description={t('pl.dm.afterAlt')} />
                      <div className={s.tableWrap}>
                        <table className={f.compare}>
                          <caption className="sr-only">{t('pl.dm.beforeAfter')}</caption>
                          <thead><tr><th scope="col">&nbsp;</th><th scope="col">{t('pl.dm.now')}</th><th scope="col">{t('pl.dm.withExtra')}</th></tr></thead>
                          <tbody>
                            <tr><th scope="row">{t('pl.fn.youOwn')}</th><td>{pct(sim.before.customerBps)}</td><td className={f.better}>{pct(sim.after.customerBps)}</td></tr>
                            <tr><th scope="row">{t('pl.dm.rentNext')}</th><td>{formatMoney(next.rentMinor)}</td><td className={f.better}>{formatMoney(sim.after.nextRentMinor)}</td></tr>
                            <tr><th scope="row">{t('pl.dm.monthlyInst')}</th><td>{formatMoney(sim.before.instalmentMinor)}</td><td className={mode === 'lower' ? f.better : undefined}>{formatMoney(sim.after.instalmentMinor)}</td></tr>
                            <tr><th scope="row">{t('pl.dm.monthsLeft')}</th><td>{sim.before.remainingMonths}</td><td className={mode === 'shorten' ? f.better : undefined}>{sim.after.remainingMonths}</td></tr>
                            <tr><th scope="row">{t('pl.dm.lastInst')}</th><td>{formatDate(sim.before.endDate, lang)}</td><td>{sim.after.remainingMonths ? formatDate(sim.after.endDate, lang) : t('pl.dm.noneLeft')}</td></tr>
                            <tr><th scope="row">{t('pl.dm.rentLeft')}</th><td>{formatMoney(sim.before.rentLeftMinor)}</td><td className={f.better}>{formatMoney(sim.after.rentLeftMinor)}</td></tr>
                          </tbody>
                        </table>
                      </div>
                      <p className={s.note}><T k="pl.dm.saved" v={{ amt: <b>{formatMoney(sim.rentSavedMinor)}</b> }} />{sim.leftoverMinor > 0 ? ` ${t('pl.dm.leftover', { amt: formatMoney(sim.leftoverMinor) })}` : ''}</p>
                    </>
                  )}
                </div>
                <Fine>{t('pl.illustrative')} {m.earlySettlementText}</Fine>
              </div>
            </section>
          </div>

          <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.contractFacts')}>
            <SectionHeader title={t('pl.theContract')} />
            <Facts items={[
              { label: t('pl.dm.propValue'), value: <Money minor={m.property.valueMinor} size="body" /> }, { label: t('pl.started'), value: formatDate(m.startedOn, lang) }, { label: t('pl.term'), value: t('pl.nMonths', { n: m.termMonths }) }, { label: t('pl.dueDay'), value: t('pl.dueDayVal', { n: m.dueDay }) },
              { label: t('pl.dm.rentRate'), value: pct(m.rentRateBps) }, { label: t('pl.dm.rentPaid'), value: <Money minor={cur.paidRentMinor} size="body" /> }, { label: t('pl.dm.boughtSoFar'), value: <Money minor={cur.paidBuyoutMinor} size="body" /> },
            ]} />
            <p className={s.note}>{m.scheduleNote}</p>
            <Async q={settle} rows={1}>{(q) => (
              <div className={s.block}>
                <h3 style={{ fontSize: 'var(--fs-lead)' }}>{t('pl.dm.buyAll')}</h3>
                <p className={s.note}><T k="pl.dm.buyAllLine" v={{ n: cur.bankUnits.toLocaleString('en-US'), unit: formatMoney(m.property.unitMinor, { decimals: false }), amt: <b>{formatMoney(q.outstandingMinor)}</b> }} /> {q.howToProceed}</p>
              </div>
            )}</Async>
          </aside>
        </div>

        <section className={s.block} aria-labelledby="dm-cal">
          <SectionHeader title={t('pl.dm.calendar')} id="dm-cal" note={`${t('pl.dm.calNote')} ${t('pl.hijriNote')}`} />
          <Table<DmRow> caption={t('pl.dm.calCap')} density="compact" rows={calendar} getRowId={(r) => String(r.no)}
            columns={[
              { id: 'n', header: t('pl.no'), primary: true, cell: (r) => <b>{r.no}</b> },
              { id: 'g', header: t('pl.dm.gregorian'), cell: (r) => `${t(DAYS[weekdayOf(r.dueDate)]!)}, ${formatDate(r.dueDate, lang)}` },
              { id: 'h', header: t('pl.dm.hijri'), cell: (r) => <span><i className={f.hijriDot} aria-hidden />{formatHijri(gregorianToHijri(r.dueDate, off))}</span> },
              { id: 'a', header: t('pl.mu.instalment'), align: 'end', cell: (r) => <Money minor={r.instalmentMinor} size="body" alwaysShow /> },
              { id: 'r', header: t('pl.dm.ofRent'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.rentMinor} size="body" alwaysShow /> },
            ]} />
        </section>

        <section className={s.block} aria-labelledby="dm-sched">
          <SectionHeader title={t('pl.dm.full')} id="dm-sched" action={<Button variant="secondary" size="sm" icon={<Download size={16} aria-hidden />} onClick={download}>{t('pl.dm.csv')}</Button>} note={t('pl.dm.fullNote')} />
          <Segmented label={t('pl.dm.which')} value={view} onChange={setView} options={[{ value: 'next', label: t('pl.dm.next24') }, { value: 'paid', label: t('pl.dm.paidN', { n: cur.instalmentsPaid }) }, { value: 'all', label: t('pl.ij.allN', { n: m.termMonths }) }]} />
          <Table<DmRow> caption={t('pl.dm.fullCap')} columns={cols} rows={rows} getRowId={(r) => String(r.no)} sticky density="compact" rowClassName={(r) => (r.no === cur.nextDueNo ? s.rowNext : undefined)} />
        </section>
      </div>
    </div>
  );
}
