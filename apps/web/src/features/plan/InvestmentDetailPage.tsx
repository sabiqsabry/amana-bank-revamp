// One Mudaraba term: the ratio, announced PAST rates only, an explicitly illustrative maturity preview, and what early withdrawal means.
import { Link, useParams } from 'react-router';
import { paths } from '../../app/routes';
import { formatDate, formatMonth } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { splitByRatio } from '../../domain/share';
import type { TermInvestmentView } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { ContractChip, EmptyState, Money, PageHeader, PlanBar, SectionHeader, ShareBar, cx } from '../../design';
import { BarChart, ChartFrame } from './charts';
import { Async, Demo, Facts, Fine, T, useQuery } from './kit';
import { RatioTable } from './RatioTable';
import s from './plan.module.css';

export default function InvestmentDetailPage() {
  const { id = '' } = useParams();
  const t = useQuery(['term', id], (r) => r.getTermInvestment(id));
  return <Async q={t} rows={4}>{(v) => <Detail v={v} />}</Async>;
}

function Detail({ v }: { v: TermInvestmentView }) {
  const lang = useLang();
  const t = useT();
  const a = v.account; const term = a.term!;
  const ratios = useQuery(['ratios'], (r) => r.listTermRatios(), { live: false });
  const quote = useQuery(['term-quote', a.balanceMinor, term.tenorMonths], (r) => r.quoteTermInvestment({ principalMinor: a.balanceMinor, tenorMonths: term.tenorMonths }), { live: false, enabled: a.balanceMinor >= 10000000 && [3, 6, 12].includes(term.tenorMonths) });
  const past = term.announcedRatesPast;
  const per100 = splitByRatio(10000, term.ratio.customerPct);
  const rows = past.map((r) => ({ label: formatMonth(r.month, lang), value: r.annualisedRateBps, valueLabel: `${(r.annualisedRateBps / 100).toFixed(2)}%`, emphasis: r.month === past[past.length - 1]?.month }));
  const rateMax = Math.max(...past.map((r) => r.annualisedRateBps), 1000);
  return (
    <div>
      <PageHeader title={a.name} lead={t('pl.id.lead', { no: term.certificateNo, opened: formatDate(term.openedOn, lang), matures: formatDate(term.maturityDate, lang) })} shariah
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.investments'), to: paths.plan.investments() }, { label: a.name }]} />
      <div className={s.split2}>
        <div className={s.stack}>
          <section className={s.block} aria-labelledby="td-now">
            <h2 id="td-now" className="sr-only">{t('pl.id.thisTerm')}</h2>
            <div className={s.figures}>
              <div className={s.figure}><span className={s.figureLabel}>{t('pl.id.principalHeld')}</span><Money minor={a.balanceMinor} size="balance" /></div>
            </div>
            <ShareBar customerBps={term.ratio.customerPct * 100} size="lg" track="plain" description={t('pl.ratio.descDemo')} labels={{ customer: t('pl.you'), bank: t('pl.amana') }} />
            <p className={s.note}><T k="pl.id.per100" v={{ you: per100.customerMinor / 100, bank: per100.bankMinor / 100, demo: <Demo>{t('pl.demo')}</Demo> }} /></p>
            <PlanBar actualMinor={v.elapsedPct} planMinor={null} targetMinor={100} label={t('pl.iv.elapsedAlt', { n: v.elapsedPct })} />
            <p className={s.note}>{t('pl.id.passed', { n: v.elapsedPct, d: v.daysToMaturity })}</p>
          </section>

          <section className={s.block} aria-labelledby="td-rates">
            <SectionHeader title={t('pl.id.rates')} id="td-rates" note={t('pl.id.ratesNote')} />
            {past.length === 0 ? <EmptyState compact title={t('pl.id.nothing')}>{t('pl.id.nothingHint')}</EmptyState> : (
              <ChartFrame title={t('pl.id.chart')} legend={[{ label: t('pl.id.latest'), tone: 'profit' }]} caption={`${t('pl.id.chartCap')} ${term.indicativeNote}`}
                summary={t('pl.id.chartSum', { from: past[0]!.month, to: past[past.length - 1]!.month, lo: (Math.min(...past.map((r) => r.annualisedRateBps)) / 100).toFixed(2), hi: (Math.max(...past.map((r) => r.annualisedRateBps)) / 100).toFixed(2) })}
                table={<div className={s.tableWrap}><table style={{ width: '100%', fontVariantNumeric: 'tabular-nums', fontSize: 'var(--fs-label)' }}><caption className="sr-only">{t('pl.id.tblCap')}</caption><thead><tr><th scope="col" style={{ textAlign: 'start' }}>{t('pl.pd.month')}</th><th scope="col" style={{ textAlign: 'end' }}>{t('pl.id.rateYear')}</th><th scope="col" style={{ textAlign: 'end' }}>{t('pl.id.announcedOn')}</th></tr></thead><tbody>{past.map((r) => <tr key={r.month}><th scope="row" style={{ textAlign: 'start', fontWeight: 400 }}>{formatMonth(r.month, lang)}</th><td style={{ textAlign: 'end' }}>{(r.annualisedRateBps / 100).toFixed(2)}%</td><td style={{ textAlign: 'end' }}>{formatDate(r.announcedOn, lang)}</td></tr>)}</tbody></table></div>}>
                <BarChart items={rows.map((r) => ({ label: r.label, value: r.value, valueLabel: r.valueLabel, tone: 'profit', emphasis: r.emphasis }))} format={(n) => `${(n / 100).toFixed(n % 100 ? 1 : 0)}%`} yMax={rateMax} />
              </ChartFrame>
            )}
          </section>

          <section className={s.block} aria-labelledby="td-prev">
            <SectionHeader title={t('pl.id.preview')} id="td-prev" />
            <p className={cx(s.lead)}><b>{t('pl.iv.notGuaranteed')}</b> {t('pl.id.previewNote')}</p>
            {quote.data ? (
              <div className={s.figures}>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.id.principal')}</span><Money minor={a.balanceMinor} size="lead" /></div><span className={s.op} aria-hidden>+</span>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.id.illProfit')}</span><Money minor={quote.data.illustrative.profitMinor} size="lead" /></div><span className={s.op} aria-hidden>=</span>
                <div className={s.figure}><span className={s.figureLabel}>{t('pl.id.illTotal')}</span><Money minor={quote.data.illustrative.maturityMinor} size="lead" /></div>
              </div>
            ) : quote.isLoading ? <p className={s.note}>{t('pl.id.working')}</p> : <p className={s.note}>{t('pl.id.noPreview')}</p>}
            {quote.data && <Fine>{t('pl.id.formula', { amt: formatMoney(a.balanceMinor), rate: (quote.data.illustrative.lastAnnouncedRateBps / 100).toFixed(2), month: formatMonth(quote.data.illustrative.lastAnnouncedMonth, lang), n: term.tenorMonths })} {quote.data.illustrative.label}</Fine>}
          </section>

          <section className={s.block} aria-labelledby="td-early">
            <SectionHeader title={t('pl.id.early')} id="td-early" />
            <p className={s.lead}>{term.earlyWithdrawalText}</p>
            <p className={s.note}>{t('pl.id.earlyNote')}</p>
          </section>

          <section className={s.block} aria-labelledby="td-ratio">
            <SectionHeader title={t('pl.id.ratioBy')} id="td-ratio" />
            <Async q={ratios} rows={2}>{(r) => <RatioTable rows={r} highlight={`${term.tenorMonths} months`} />}</Async>
          </section>
        </div>

        <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.id.about')}>
          <SectionHeader title={t('pl.heldAs')} />
          <div>{a.contractIds.map((c) => <ContractChip key={c} id={c} />)}</div>
          <Facts items={[
            { label: t('pl.iv.cert'), value: <span className="mono">{term.certificateNo}</span> }, { label: t('pl.id.opened'), value: formatDate(term.openedOn, lang) }, { label: t('pl.iv.matures'), value: formatDate(term.maturityDate, lang) },
            { label: t('pl.term'), value: t('pl.nMonths', { n: term.tenorMonths }) }, { label: t('pl.id.profitPaid'), value: t(term.profitPayout === 'monthly' ? 'pl.id.monthly' : 'pl.id.atMaturity') }, { label: t('pl.iv.autoRenew'), value: t(term.autoRenew ? 'pl.on' : 'pl.off') },
          ]} />
          <Link to={paths.accounts.detail(a.id)}>{t('pl.id.openAcc')}</Link>
          <Fine>{term.indicativeNote}</Fine>
        </aside>
      </div>
    </div>
  );
}
