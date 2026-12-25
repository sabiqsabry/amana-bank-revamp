// One pot: plan against actual (inline SVG), projected finish at the current pace, move money in and out, edit the goal.
import { useMemo, useState } from 'react';
import { Pencil } from 'lucide-react';
import { useNavigate, useParams } from 'react-router';
import { paths } from '../../app/routes';
import { daysBetween, formatDate, formatMonth } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { buildPotSeries, currentMonthlyRate, neededMonthly, planNow, planWording, projectFinish } from '../../domain/planMath';
import type { Pot } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { useRepo } from '../../data/context';
import { AmountInput, Button, ContractChip, ErrorState, Field, Input, Money, PageHeader, PlanBar, SectionHeader, Segmented, Table, cx, type Column } from '../../design';
import { ChartFrame, LineChart } from './charts';
import { Async, Facts, Fine, MoneyFlow, T, plural, useQuery, useWorld, type FlowResult } from './kit';
import { PotForm } from './PotForm';
import s from './plan.module.css';
import p from './pots.module.css';

export default function PotDetailPage() {
  const { id = '' } = useParams();
  const pot = useQuery(['pot', id], (r) => r.getPot(id));
  const acc = useQuery(['account', 'acc-sav'], (r) => r.getAccount('acc-sav'));
  return (
    <Async q={pot} rows={4}>{(pt) => <Detail pot={pt} free={acc.data?.freeToSpendMinor ?? 0} accName={acc.data?.name ?? 'Amãna Savings'} />}</Async>
  );
}

function Detail({ pot, free, accName }: { pot: Pot; free: number; accName: string }) {
  const w = useWorld();
  const lang = useLang();
  const t = useT();
  const repo = useRepo();
  const nav = useNavigate();
  const [edit, setEdit] = useState(false);
  const [dir, setDir] = useState<'in' | 'out'>('in');
  const [amount, setAmount] = useState<number | null>(null);
  const [note, setNote] = useState('');
  const [flow, setFlow] = useState(false);
  const [closeErr, setCloseErr] = useState<unknown>(null);

  const np = planNow(pot, w.today);
  const series = useMemo(() => buildPotSeries(pot, w.today), [pot, w.today]);
  const rate = currentMonthlyRate(pot.ledger, w.today);
  const proj = projectFinish(pot.balanceMinor, pot.targetMinor, rate, w.today);
  const need = neededMonthly(pot.balanceMinor, pot.targetMinor, pot.targetDate, w.today);
  const wording = np.planMinor != null ? planWording(np.actualMinor, np.planMinor, pot.monthlyPlanMinor) : null;
  const monthsEarly = proj.date && pot.targetDate ? Math.round(daysBetween(proj.date, pot.targetDate) / 30.4375) : null;
  const label = (m: string) => formatMonth(m, lang);
  const limit = dir === 'in' ? free : pot.balanceMinor;
  const issue = amount != null && amount > limit ? (dir === 'in' ? t('pl.pd.onlyFree', { amt: formatMoney(free) }) : t('pl.pd.holds', { amt: formatMoney(pot.balanceMinor) })) : null;
  const valid = amount != null && amount > 0 && !issue;
  const after = dir === 'in' ? pot.balanceMinor + (amount ?? 0) : pot.balanceMinor - (amount ?? 0);

  const run = async (): Promise<FlowResult> => {
    const input = { potId: pot.id, amountMinor: amount ?? 0, note: note.trim() || undefined };
    const upd = dir === 'in' ? await repo.addToPot(input) : await repo.releaseFromPot(input);
    setAmount(null); setNote('');
    return {
      tone: 'ok', title: t(dir === 'in' ? 'pl.pd.setAside' : 'pl.pd.released'), message: t(dir === 'in' ? 'pl.pd.inMsg' : 'pl.pd.outMsg'),
      settle: { label: t('pl.pd.newBal', { name: pot.name }), from: pot.balanceMinor, to: upd.balanceMinor },
    };
  };
  const close = async () => { try { await repo.closePot(pot.id); nav(paths.plan.pots()); } catch (e) { setCloseErr(e); } };

  const cols: Column<Pot['ledger'][number]>[] = [
    { id: 'd', header: t('pl.date'), cell: (e) => formatDate(e.at.slice(0, 10), lang) },
    { id: 'k', header: t('pl.pd.what'), primary: true, cell: (e) => <span>{t(({ initial: 'pl.pd.k.initial', contribution: 'pl.pd.k.contribution', topup: 'pl.pd.k.topup', roundup: 'pl.roundUp', payout: 'pl.pd.k.payout' } as const)[e.kind])}{e.note && <span className={s.note} style={{ display: 'block' }}>{e.note}</span>}</span> },
    { id: 'a', header: t('pl.amount'), align: 'end', cell: (e) => <Money minor={e.amount} size="body" sign="always" word /> },
    { id: 'b', header: t('pl.pd.balance'), align: 'end', hideBelow: 'sm', cell: (e) => <Money minor={e.balanceAfter} size="body" /> },
  ];

  return (
    <div>
      <PageHeader title={pot.name} breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.pots'), to: paths.plan.pots() }, { label: pot.name }]} shariah
        lead={pot.targetMinor != null ? `${t('pl.pd.target', { amt: formatMoney(pot.targetMinor) })}${pot.targetDate ? t('pl.pd.byDate', { date: formatDate(pot.targetDate, lang) }) : ''}. ${pot.includedNote ?? ''}`.trim() : t('pl.pd.noTargetLead')}
        actions={<Button variant="secondary" icon={<Pencil size={16} aria-hidden />} onClick={() => setEdit(true)}>{t('pl.pd.edit')}</Button>} />
      <div className={s.split2}>
        <div className={s.stack}>
          <section className={s.block} aria-labelledby="pd-now">
            <h2 id="pd-now" className="sr-only">{t('pl.pd.stands')}</h2>
            <div className={s.figures}>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.pd.inPot')}</span><Money minor={pot.balanceMinor} size="balance" /></div>
              {np.planMinor != null && <div className={s.figure}><span className={s.figureLabel}>{t('pl.pd.planMonth')}</span><Money minor={np.planMinor} size="lead" /></div>}
            </div>
            <PlanBar actualMinor={np.actualMinor} planMinor={np.planMinor} targetMinor={pot.targetMinor} label={np.planMinor != null ? t('pl.pt.barAlt', { name: pot.name, actual: formatMoney(np.actualMinor), plan: formatMoney(np.planMinor) }) : t('pl.pt.barAltNoPlan', { name: pot.name, actual: formatMoney(np.actualMinor) })} />
            {wording && <p className={s.lead}>{wording.state === 'on' ? t('pl.pd.exactly') : <T k="pl.pd.youAre" v={{ gap: <b className={wording.state === 'behind' ? s.warn : s.good}>{t(wording.state === 'ahead' ? 'pl.hub.pots.ahead' : 'pl.hub.pots.behind', { amt: formatMoney(Math.abs(wording.deltaMinor)) })}</b>, m: plural(t, wording.months, 'pl.nMonth', 'pl.nMonths'), amt: formatMoney(pot.monthlyPlanMinor, { decimals: false }) }} />}</p>}
          </section>

          {pot.targetMinor != null && (
            <section className={s.block} aria-labelledby="pd-proj">
              <SectionHeader title={t('pl.pd.proj')} id="pd-proj" />
              <p className={s.lead}>
                {proj.reached ? t('pl.pd.reached')
                  : proj.date ? <><T k="pl.pd.pace" v={{ rate: <b>{formatMoney(rate)}</b>, date: <b>{formatDate(proj.date, lang)}</b> }} />{monthsEarly != null && pot.targetDate ? (monthsEarly > 0 ? t('pl.pd.before', { m: plural(t, monthsEarly, 'pl.nMonth', 'pl.nMonths') }) : monthsEarly < 0 ? t('pl.pd.after', { m: plural(t, -monthsEarly, 'pl.nMonth', 'pl.nMonths') }) : t('pl.pd.right')) : null}.</>
                  : t('pl.pd.noPace')}
              </p>
              <p className={s.note}>{t('pl.pd.paceNote')} {need != null && pot.targetDate ? <><T k="pl.pd.need" v={{ date: formatDate(pot.targetDate, lang), amt: <b>{formatMoney(need)}</b> }} /> </> : null}{t('pl.pd.ownOnly')}</p>
            </section>
          )}

          <section className={s.block} aria-labelledby="pd-chart">
            <h2 id="pd-chart" className="sr-only">{t('pl.pd.chart')}</h2>
            <ChartFrame title={t('pl.pd.chart')} legend={[{ label: t('pl.pd.yourBal'), tone: 'actual' }, { label: t('pl.plan'), tone: 'plan', dashed: true }]}
              summary={`${t('pl.pd.chartSum', { plan: formatMoney(np.planMinor ?? 0), actual: formatMoney(np.actualMinor), month: label(series.months[series.nowIndex] ?? '') })}${pot.targetMinor ? ` ${t('pl.pd.target', { amt: formatMoney(pot.targetMinor) })}.` : ''}`}
              caption={t('pl.pd.chartCap')}
              table={<div className={s.tableWrap}><table className={p.dataTable}><caption className="sr-only">{t('pl.pd.tblCap')}</caption><thead><tr><th scope="col">{t('pl.pd.month')}</th><th scope="col">{t('pl.plan')}</th><th scope="col">{t('pl.pd.actual')}</th></tr></thead><tbody>{series.months.filter((_, i) => i <= series.nowIndex || i === series.months.length - 1).map((m, i) => <tr key={m}><th scope="row">{label(m)}</th><td>{formatMoney(series.plan[i] ?? 0)}</td><td>{series.actual[i] == null ? t('pl.pd.notYet') : formatMoney(series.actual[i]!)}</td></tr>)}</tbody></table></div>}>
              <LineChart xLabels={series.months.map(label)} markerIndex={series.nowIndex} markerLabel={t('pl.today')} target={pot.targetMinor ?? undefined} targetLabel={t('pl.pd.targetWord')}
                series={[{ id: 'plan', label: t('pl.plan'), tone: 'plan', dashed: true, points: series.plan }, { id: 'actual', label: t('pl.pd.actual'), tone: 'actual', points: series.actual }]} />
            </ChartFrame>
          </section>

          <section className={s.block} aria-labelledby="pd-move">
            <SectionHeader title={t('pl.pd.move')} id="pd-move" note={t('pl.pd.moveNote', { acc: accName })} />
            <Segmented label={t('pl.pd.direction')} value={dir} onChange={(v) => { setDir(v); setAmount(null); }} options={[{ value: 'in', label: t('pl.pd.addTo') }, { value: 'out', label: t('pl.pd.takeOut') }]} />
            <div className={s.formGrid}>
              <Field label={t('pl.amount')} hint={dir === 'in' ? t('pl.pd.freeHint', { amt: formatMoney(free) }) : t('pl.pd.inPotHint', { amt: formatMoney(pot.balanceMinor) })} error={issue}><AmountInput valueMinor={amount} onChange={setAmount} /></Field>
              <Field label={t('pl.pd.note')} optionalText={t('pl.optional')}><Input value={note} onChange={(e) => setNote(e.target.value)} maxLength={60} /></Field>
            </div>
            <div className={s.actions}><Button variant="primary" disabled={!valid} onClick={() => setFlow(true)}>{t('pl.flow.review')}</Button>
              {pot.balanceMinor === 0 && <Button variant="quiet" onClick={() => void close()}>{t('pl.pd.closeEmpty')}</Button>}</div>
            {closeErr != null && <ErrorState error={closeErr} compact />}
          </section>

          <section className={s.block} aria-labelledby="pd-led">
            <SectionHeader title={t('pl.pd.ledger')} id="pd-led" />
            <Table caption={t('pl.pd.ledgerCap', { name: pot.name })} columns={cols} rows={[...pot.ledger].reverse().slice(0, 40)} getRowId={(e) => e.id} density="compact" />
            {pot.ledger.length > 40 && <Fine>{t('pl.pd.latest', { n: pot.ledger.length })}</Fine>}
          </section>
        </div>

        <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.pd.about')}>
          <SectionHeader title={t('pl.heldAs')} />
          <div className={s.roomChips} style={{ position: 'static' }}>{pot.contractIds.map((c) => <ContractChip key={c} id={c} />)}</div>
          <p className={s.note}>{t('pl.pd.subLedger', { acc: accName })}</p>
          <Facts items={[
            { label: t('pl.pf.monthly'), value: <Money minor={pot.monthlyPlanMinor} size="body" /> }, { label: t('pl.pf.day'), value: `${pot.contributionDay}` }, { label: t('pl.started'), value: label(pot.startMonth) },
            { label: t('pl.pd.targetWord'), value: pot.targetMinor != null ? <Money minor={pot.targetMinor} size="body" /> : t('pl.none') }, { label: t('pl.pf.targetDate'), value: pot.targetDate ? formatDate(pot.targetDate, lang) : t('pl.none') },
          ]} />
          <Fine>{t('pl.pd.dayFine')}</Fine>
        </aside>
      </div>

      <PotForm key={`${edit}-${pot.id}`} open={edit} onClose={() => setEdit(false)} initial={pot} title={t('pl.pd.edit')} saveLabel={t('pl.pd.saveChanges')} onSave={async (i) => { await repo.updatePot(pot.id, i); }} />
      <MoneyFlow open={flow} onClose={() => setFlow(false)} title={t(dir === 'in' ? 'pl.pd.addToName' : 'pl.pd.takeOutName', { name: pot.name })}
        rows={[
          { label: t(dir === 'in' ? 'pl.from' : 'pl.to'), value: t('pl.pd.freeToSpend', { acc: accName }) }, { label: t(dir === 'in' ? 'pl.to' : 'pl.from'), value: pot.name }, { label: t('pl.amount'), value: <Money minor={amount ?? 0} size="body" alwaysShow /> }, { label: t('pl.fee'), value: 'LKR 0.00' },
          { label: t('pl.pd.nameAfter', { name: pot.name }), value: <Money minor={after} size="body" alwaysShow /> }, { label: t('pl.pd.freeAfter'), value: <Money minor={dir === 'in' ? free - (amount ?? 0) : free + (amount ?? 0)} size="body" alwaysShow /> }, { label: t('pl.arrives'), value: t('pl.pd.immediately') },
        ]}
        authoriseLabel={t(dir === 'in' ? 'pl.pd.setAside' : 'pl.pd.release')} onAuthorise={run} />
    </div>
  );
}
