// Mudaraba term investments: the list, the ratio table, and opening a new term (simulated) through review, authorise, result.
import { useState } from 'react';
import { Link } from 'react-router';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { TermInvestmentView } from '../../domain/models';
import { useLang, useT } from '../../i18n';
import { useRepo } from '../../data/context';
import { AmountInput, ContractChip, EmptyState, Field, Money, PageHeader, PlanBar, SectionHeader, Select, ShareBar, Switch, Button, LinkButton, cx } from '../../design';
import { Async, Demo, Fine, MoneyFlow, T, useQuery, useIdemKey, type FlowResult } from './kit';
import { RatioTable } from './RatioTable';
import s from './plan.module.css';

const MIN_MINOR = 10000000;
const TENORS = [3, 6, 12];

export default function InvestmentsPage() {
  const t = useT();
  const terms = useQuery(['terms'], (r) => r.listTermInvestments());
  const ratios = useQuery(['ratios'], (r) => r.listTermRatios(), { live: false });
  return (
    <div>
      <PageHeader title={t('pl.iv.title')} lead={t('pl.iv.lead')}
        breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.investments') }]} shariah />
      <div className={s.stack}>
        <section aria-labelledby="ti-h" className={s.block}>
          <SectionHeader title={t('pl.iv.yours')} id="ti-h" />
          <Async q={terms} rows={2}>{(ts) => ts.length === 0 ? <EmptyState title={t('pl.inv.none')}>{t('pl.iv.noneHint')}</EmptyState> : (
            <ul className={s.index} style={{ listStyle: 'none', padding: 0, margin: 0 }}>{ts.map((tv) => <TermRow key={tv.account.id} tv={tv} />)}</ul>
          )}</Async>
        </section>
        <section aria-labelledby="ra-h" className={s.block}>
          <SectionHeader title={t('pl.iv.how')} id="ra-h" note={t('pl.iv.howNote')} />
          <Async q={ratios} rows={3}>{(r) => <RatioTable rows={r} />}</Async>
          <Fine><T k="pl.iv.ratiosDemo" v={{ demo: <Demo>{t('pl.demo')}</Demo> }} /></Fine>
        </section>
        <OpenTerm />
      </div>
    </div>
  );
}

function TermRow({ tv }: { tv: TermInvestmentView }) {
  const lang = useLang();
  const t = useT();
  const term = tv.account.term!;
  return (
    <li className={s.room}>
      <div className={s.roomHead}>
        <h3 className={s.roomName} style={{ fontSize: 'var(--fs-h3)' }}><Link className={s.roomLink} to={paths.plan.investment(tv.account.id)}>{tv.account.name}</Link></h3>
        <p className={s.roomDesc}>{t('pl.iv.certLine', { no: term.certificateNo, n: term.tenorMonths, date: formatDate(term.openedOn, lang) })}</p>
        <div className={s.roomChips}>{tv.account.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</div>
      </div>
      <div className={s.roomStatus}>
        <div className={s.statusLine}><Money minor={tv.account.balanceMinor} size="lead" /></div>
        <ShareBar customerBps={term.ratio.customerPct * 100} size="sm" description={t('pl.ratio.descDemo')} />
        <PlanBar actualMinor={tv.elapsedPct} planMinor={null} targetMinor={100} label={t('pl.iv.elapsedAlt', { n: tv.elapsedPct })} />
        <p className={s.note}>{t('pl.iv.maturesIn', { date: formatDate(term.maturityDate, lang), d: tv.daysToMaturity, n: tv.elapsedPct })}</p>
      </div>
    </li>
  );
}

function OpenTerm() {
  const lang = useLang();
  const t = useT();
  const repo = useRepo();
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const [amount, setAmount] = useState<number | null>(null);
  const [tenor, setTenor] = useState('12');
  const [from, setFrom] = useState('acc-sav');
  const [renew, setRenew] = useState(false);
  const [open, setOpen] = useState(false);
  const key = useIdemKey(open, 'ti');
  const enough = amount != null && amount >= MIN_MINOR;
  const quote = useQuery(['term-quote', amount, tenor], (r) => r.quoteTermInvestment({ principalMinor: amount ?? 0, tenorMonths: Number(tenor) }), { enabled: enough, live: false });
  const pay = accounts.data?.filter((a) => a.type !== 'term_investment') ?? [];
  const src = pay.find((a) => a.id === from);
  const tooMuch = amount != null && src && amount > src.freeToSpendMinor;
  const q = quote.data;
  const run = async (): Promise<FlowResult> => {
    const v = await repo.openTermInvestment({ principalMinor: amount ?? 0, tenorMonths: Number(tenor), fromAccountId: from, autoRenew: renew, profitPayout: 'at_maturity', idempotencyKey: key });
    const term = v.account.term!;
    return {
      tone: 'ok', title: t('pl.iv.opened'), message: t('pl.iv.openedMsg'),
      settle: src ? { label: t('pl.zk.balAfterOf', { name: src.name }), from: src.balanceMinor, to: src.balanceMinor - (amount ?? 0) } : undefined,
      facts: [{ label: t('pl.iv.cert'), value: <span className="mono">{term.certificateNo}</span> }, { label: t('pl.iv.matures'), value: formatDate(term.maturityDate, lang) }, { label: t('pl.iv.ratioDemo'), value: `${term.ratio.customerPct} : ${term.ratio.bankPct}` }],
      next: <LinkButton to={paths.plan.investment(v.account.id)} variant="secondary">{t('pl.iv.viewTerm')}</LinkButton>,
    };
  };
  return (
    <section aria-labelledby="ot-h" className={s.block}>
      <SectionHeader title={t('pl.iv.openTitle')} id="ot-h" note={t('pl.iv.openNote')} />
      <div className={s.formGrid}>
        <Field label={t('pl.iv.place')} hint={t('pl.iv.atLeast', { amt: formatMoney(MIN_MINOR, { decimals: false }) })} error={amount != null && !enough ? t('pl.iv.smallest', { amt: formatMoney(MIN_MINOR, { decimals: false }) }) : tooMuch ? t('pl.iv.tooMuch', { name: src!.name, amt: formatMoney(src!.freeToSpendMinor) }) : undefined}>
          <AmountInput valueMinor={amount} onChange={setAmount} />
        </Field>
        <Field label={t('pl.term')}><Select value={tenor} onChange={(e) => setTenor(e.target.value)}>{TENORS.map((m) => <option key={m} value={m}>{t('pl.nMonths', { n: m })}</option>)}</Select></Field>
        <Field label={t('pl.iv.placeFrom')}><Select value={from} onChange={(e) => setFrom(e.target.value)}>{pay.map((a) => <option key={a.id} value={a.id}>{t('pl.iv.freeOpt', { name: a.name, amt: formatMoney(a.freeToSpendMinor, { decimals: false }) })}</option>)}</Select></Field>
      </div>
      <Switch checked={renew} onChange={setRenew} label={t('pl.iv.renew')} hint={t('pl.iv.renewHint')} />
      <div className={cx(s.block)} aria-live="polite">
        {enough && quote.isLoading && <p className={s.note}>{t('pl.iv.working')}</p>}
        {q && enough && (
          <>
            <ShareBar customerBps={q.ratio.customerPct * 100} description={t('pl.ratio.descDemo')} labels={{ customer: t('pl.you'), bank: t('pl.amana') }} />
            <dl className={s.facts}>
              <div className={s.fact}><dt>{t('pl.iv.ratioFor', { m: t('pl.nMonths', { n: tenor }) })} <Demo>{t('pl.demo')}</Demo></dt><dd>{q.ratio.customerPct} : {q.ratio.bankPct}</dd></div>
              <div className={s.fact}><dt>{t('pl.iv.maturesOn')}</dt><dd>{formatDate(q.maturityDate, lang)}</dd></div>
              <div className={s.fact}><dt>{t('pl.iv.preview')}</dt><dd><Money minor={q.illustrative.maturityMinor} size="body" /></dd></div>
            </dl>
            <p className={s.note}><b>{t('pl.iv.notGuaranteed')}</b> {t('pl.iv.repeats', { rate: (q.illustrative.lastAnnouncedRateBps / 100).toFixed(2), month: q.illustrative.lastAnnouncedMonth, amt: formatMoney(q.illustrative.profitMinor) })}</p>
          </>
        )}
      </div>
      <div className={s.actions}><Button variant="primary" disabled={!enough || !!tooMuch || !q} onClick={() => setOpen(true)}>{t('pl.iv.review')}</Button></div>
      <MoneyFlow open={open} onClose={() => setOpen(false)} title={t('pl.iv.reviewTitle')} intro={t('pl.iv.reviewIntro')}
        rows={q ? [
          { label: t('pl.iv.placedFrom'), value: src?.name ?? '' }, { label: t('pl.amount'), value: <Money minor={q.principalMinor} size="body" alwaysShow /> }, { label: t('pl.heldAs'), value: t('pl.iv.heldMud') }, { label: t('pl.term'), value: t('pl.iv.termTo', { n: q.tenorMonths, date: formatDate(q.maturityDate, lang) }) },
          { label: t('pl.iv.ratioYou'), value: t('pl.iv.ratioVal', { c: q.ratio.customerPct, b: q.ratio.bankPct }) }, { label: t('pl.iv.profit'), value: t('pl.iv.profitVal') }, { label: t('pl.fee'), value: 'LKR 0.00' },
          { label: t('pl.balanceAfter'), value: src ? <Money minor={src.balanceMinor - q.principalMinor} size="body" alwaysShow /> : '' }, { label: t('pl.iv.autoRenew'), value: t(renew ? 'pl.on' : 'pl.off') },
        ] : []}
        notices={[t('pl.iv.earlyNotice'), t('pl.illustrative')]}
        authoriseLabel={t('pl.iv.authorise')} onAuthorise={run} />
    </section>
  );
}
