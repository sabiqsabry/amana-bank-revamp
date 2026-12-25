// Spending insights, computed from transactions. Plain charts with the same numbers in tables underneath. No gimmicks.
import { useMemo, useState } from 'react';
import { Link } from 'react-router';
import { paths } from '../../app/routes';
import { formatDate, formatMonth } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { PERIODS, changeBps, periodRange, previousRange, summarise, type Period } from '../../domain/insights';
import { useLang, useT, type StringKey, type TFn } from '../../i18n';
import { useQuery } from '../../data/query';
import { Money, PageHeader, SectionHeader, Segmented, Table, cx, type Column } from '../../design';
import { BarChart, ChartFrame, HBars } from '../plan/charts';
import { Async, Fine, T, useWorld } from '../plan/kit';
import s from '../plan/plan.module.css';
import i from './insights.module.css';

const catKey = (c: string): StringKey => `pl.in.cat.${c}` as StringKey;
const PERIOD_KEY: Record<Period, StringKey> = { 'this-month': 'pl.in.p.this', 'last-month': 'pl.in.p.last', '3-months': 'pl.in.p.three', window: 'pl.in.p.all' };
const changeText = (t: TFn, bps: number | null) => (bps == null ? t('pl.in.noEarlier') : Math.round(Math.abs(bps) / 100) === 0 ? t('pl.in.noChange') : t(bps > 0 ? 'pl.in.up' : 'pl.in.down', { n: Math.round(Math.abs(bps) / 100) }));

export default function InsightsPage() {
  const w = useWorld();
  const lang = useLang();
  const t = useT();
  const [period, setPeriod] = useState<Period>('3-months');
  const windowStart = '2026-06-24';
  const txns = useQuery(['insights-txns'], (r) => r.queryTransactions({ status: ['completed'], limit: 2000, sort: 'oldest' }));
  const zakat = useQuery(['zakat-settings'], (r) => r.getZakatSettings());
  const range = useMemo(() => periodRange(period, w.today, windowStart), [period, w.today]);
  const prevR = useMemo(() => previousRange(range, windowStart), [range]);
  return (
    <div>
      <PageHeader title={t('pl.in.title')} lead={t('pl.in.lead')}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.in.crumb') }]}
        actions={<div className={s.scrollX}><Segmented label={t('pl.in.period')} value={period} onChange={setPeriod} options={PERIODS.map((p) => ({ value: p.id, label: t(PERIOD_KEY[p.id]) }))} /></div>} />
      <Async q={txns} rows={4}>{(page) => {
        const all = page.items;
        const cur = summarise(all, range.from, range.to);
        const prev = prevR ? summarise(all, prevR.from, prevR.to) : null;
        const monthLabel = (m: string) => formatMonth(m, lang);
        const nowMonth = w.today.slice(0, 7);
        const monthRows = cur.byMonth.map((m) => ({ ...m, label: monthLabel(m.month), partial: m.month === nowMonth && range.to === w.today }));
        const catRows = cur.byCategory;
        const prevCat = new Map((prev?.byCategory ?? []).map((c) => [c.category, c.spentMinor]));
        const periodName = t(PERIOD_KEY[range.id]);
        const range1 = t('pl.in.fromTo', { a: formatDate(range.from, lang), b: formatDate(range.to, lang) });
        const colsMonth: Column<(typeof monthRows)[number]>[] = [
          { id: 'm', header: t('pl.pd.month'), primary: true, cell: (r) => <>{r.label}{r.partial && <span className={s.note}> ({t('pl.in.to', { date: formatDate(w.today, lang) })})</span>}</> },
          { id: 's', header: t('pl.in.spent'), align: 'end', cell: (r) => <Money minor={r.spentMinor} size="body" alwaysShow /> },
          { id: 'r', header: t('pl.in.moneyIn'), align: 'end', cell: (r) => <Money minor={r.receivedMinor} size="body" alwaysShow /> },
        ];
        const colsCat: Column<(typeof catRows)[number]>[] = [
          { id: 'c', header: t('pl.in.category'), primary: true, cell: (r) => t(catKey(r.category)) },
          { id: 's', header: t('pl.in.spent'), align: 'end', cell: (r) => <Money minor={r.spentMinor} size="body" alwaysShow /> },
          { id: 'p', header: t('pl.in.share'), align: 'end', cell: (r) => `${(r.shareBps / 100).toFixed(1)}%` },
          { id: 'n', header: t('pl.in.payments'), align: 'end', hideBelow: 'sm', cell: (r) => r.count },
          { id: 'v', header: prevR ? t('pl.in.before') : '', label: t('pl.in.before'), align: 'end', hideBelow: 'md', cell: (r) => (prevR ? <Money minor={prevCat.get(r.category) ?? 0} size="body" alwaysShow /> : '') },
        ];
        const colsMer: Column<(typeof cur.merchants)[number]>[] = [
          { id: 'n', header: t('pl.in.merchant'), primary: true, cell: (r) => r.name },
          { id: 's', header: t('pl.in.spent'), align: 'end', cell: (r) => <Money minor={r.spentMinor} size="body" alwaysShow /> },
          { id: 'c', header: t('pl.in.payments'), align: 'end', cell: (r) => r.count },
        ];
        const mom = prev ? changeBps(cur.spentMinor, prev.spentMinor) : null;
        return (
          <div className={s.split2}>
            <div className={s.stack}>
              <section className={s.block} aria-labelledby="in-sum" aria-live="polite">
                <h2 id="in-sum" className="sr-only">{t('pl.in.summaryFor', { p: periodName })}</h2>
                <p className={s.note}>{periodName}: {range1}.</p>
                <div className={s.figures}>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.in.spent')}</span><Money minor={cur.spentMinor} size="balance" alwaysShow /></div>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.in.moneyIn')}</span><Money minor={cur.receivedMinor} size="lead" alwaysShow /></div>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.in.kept')}</span><Money minor={cur.receivedMinor - cur.spentMinor} size="lead" alwaysShow /></div>
                </div>
                <p className={s.note}>{prev && prevR ? <T k="pl.in.compare" v={{ change: <b>{changeText(t, mom)}</b>, a: formatDate(prevR.from, lang), b: formatDate(prevR.to, lang), amt: <Money minor={prev.spentMinor} size="body" alwaysShow /> }} /> : t('pl.in.chooseCompare')}</p>
              </section>

              <section className={s.block} aria-labelledby="in-trend">
                <SectionHeader title={t('pl.in.monthly')} id="in-trend" />
                {monthRows.length === 0 ? <p className={s.note}>{t('pl.in.none')}</p> : (
                  <>
                    <ChartFrame title={t('pl.in.eachMonth', { p: periodName })} summary={monthRows.map((m) => `${m.label} ${formatMoney(m.spentMinor)}`).join('; ')} caption={t('pl.in.chartCap')}>
                      <BarChart items={monthRows.map((m) => ({ label: m.label.replace(/ 20\d\d$/, ''), value: m.spentMinor, emphasis: !m.partial }))} />
                    </ChartFrame>
                    <Table caption={t('pl.in.tblMonth')} columns={colsMonth} rows={monthRows} getRowId={(r) => r.month} density="compact" />
                  </>
                )}
              </section>

              <section className={s.block} aria-labelledby="in-cat">
                <SectionHeader title={t('pl.in.byCat')} id="in-cat" note={t('pl.in.byCatNote')} />
                {catRows.length === 0 ? <p className={s.note}>{t('pl.in.none')}</p> : (
                  <>
                    <HBars rows={catRows.map((c) => ({ id: c.category, label: t(catKey(c.category)), value: c.spentMinor, display: <span><Money minor={c.spentMinor} size="body" alwaysShow /> <span className={s.muted}>· {(c.shareBps / 100).toFixed(0)}%</span></span>, note: prevR ? t('pl.in.onBefore', { change: changeText(t, changeBps(c.spentMinor, prevCat.get(c.category) ?? 0)) }) : undefined }))} />
                    <Table caption={t('pl.in.tblCat')} columns={colsCat} rows={catRows} getRowId={(r) => r.category} density="compact" />
                  </>
                )}
              </section>

              <section className={s.block} aria-labelledby="in-mer">
                <SectionHeader title={t('pl.in.topMer')} id="in-mer" note={t('pl.in.topMerNote')} />
                {cur.merchants.length === 0 ? <p className={s.note}>{t('pl.in.nothing')}</p> : <Table caption={t('pl.in.topMer')} columns={colsMer} rows={cur.merchants.slice(0, 8)} getRowId={(r) => r.name} density="compact" />}
              </section>

              <section className={s.block} aria-labelledby="in-give">
                <SectionHeader title={t('pl.in.giving')} id="in-give" note={t('pl.in.givingNote')} />
                <div className={s.figures}>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.sadaqah')}</span><Money minor={cur.giving.sadaqahMinor} size="lead" alwaysShow /></div>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.roundUps')}</span><Money minor={cur.giving.roundUpMinor} size="lead" alwaysShow /></div>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.purification')}</span><Money minor={cur.giving.purificationMinor} size="lead" alwaysShow /></div>
                  <div className={s.figure}><span className={s.figureLabel}>{t('pl.in.zakatPaid')}</span><Money minor={cur.giving.zakatMinor} size="lead" alwaysShow /></div>
                </div>
                {zakat.data && <p className={s.note}><T k="pl.in.lastZakat" v={{ amt: <Money minor={zakat.data.lastPayment.totalMinor} size="body" alwaysShow />, date: formatDate(zakat.data.lastPayment.paidOn, lang) }} /> <Link to={paths.plan.zakat()}>{t('pl.in.openZakat')}</Link> · <Link to={paths.plan.give()}>{t('pl.in.openGive')}</Link></p>}
              </section>
            </div>
            <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.in.how')}>
              <SectionHeader title={t('pl.in.counted')} />
              <ul className={i.rules}>
                <li>{t('pl.in.r1')}</li>
                <li>{t('pl.in.r2')}</li>
                <li>{t('pl.in.r3')}</li>
                <li>{t('pl.in.r4', { date: formatDate(w.today, lang) })}</li>
              </ul>
              <Fine>{t('pl.in.computed')}</Fine>
            </aside>
          </div>
        );
      }}</Async>
    </div>
  );
}
