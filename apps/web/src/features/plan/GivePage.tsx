// Give: sadaqah (one-off and monthly), the round-up, and purification, kept as separate things. No public streaks.
import { useMemo, useState } from 'react';
import { Link } from 'react-router';
import { paths } from '../../app/routes';
import { addMonths, formatDate, monthOf } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { ROUNDUP_STEPS, simulateRoundUps } from '../../domain/planMath';
import type { Charity, GivingEntry, GivingSettings, RecurringGift } from '../../domain/models';
import { arrivalText, issueText, useLang, useT, type StringKey } from '../../i18n';
import { useMutation } from '../../data/query';
import { useRepo } from '../../data/context';
import { AmountInput, Button, EmptyState, ErrorState, Field, LinkButton, Money, PageHeader, PlanBar, Segmented, Select, SectionHeader, Switch, Table, cx, type Column } from '../../design';
import { Async, Demo, Fine, MoneyFlow, T, transferResultToFlow, useQuery, useIdemKey, useWorld, type FlowResult } from './kit';
import s from './plan.module.css';
import g from './give.module.css';

const KIND: Record<GivingEntry['kind'], StringKey> = { sadaqah: 'pl.gv.sadaqah', roundup: 'pl.roundUp', zakat: 'pl.room.zakat', purification: 'pl.gv.purification' };

export default function GivePage() {
  const t = useT();
  const giving = useQuery(['giving'], (r) => r.getGivingSettings());
  const history = useQuery(['giving-history'], (r) => r.listGivingHistory());
  const gifts = useQuery(['recurring'], (r) => r.listRecurringGifts());
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const pots = useQuery(['pots'], (r) => r.listPots());
  return (
    <div>
      <PageHeader title={t('pl.room.give')} lead={t('pl.gv.lead')} breadcrumb={[{ label: t('pl.plan'), to: paths.plan.hub() }, { label: t('pl.room.give') }]} shariah />
      <Async q={giving} rows={3}>{(gs) => (
        <div className={s.split2}>
          <div className={s.stack}>
            <YearFigures history={history.data} />
            <RoundUp gs={gs} />
            <GiveNow charities={gs.charities} accounts={accounts.data ?? []} />
            <Monthly gifts={gifts.data} charities={gs.charities} err={gifts.error} retry={() => void gifts.refetch()} />
            <History q={history} />
          </div>
          <aside className={cx(s.aside, s.sticky)} aria-label={t('pl.gv.pot')}>
            <SectionHeader title={t('pl.gv.pot')} />
            <Async q={pots} rows={1}>{(ps) => { const pot = ps.find((p) => p.id === gs.roundUp.potId); return pot ? (
              <div className={s.block}>
                <Money minor={pot.balanceMinor} size="lead" />
                <p className={s.note}>{t('pl.gv.potNote')}</p>
                <Link to={paths.plan.pot(pot.id)}>{t('pl.gv.openPot')}</Link>
              </div>) : null; }}</Async>
            <div className={g.promise}>
              <h3>{t('pl.gv.not')}</h3>
              <ul>
                <li>{t('pl.gv.not1')}</li>
                <li>{t('pl.gv.not2')}</li>
                <li>{t('pl.gv.not3')}</li>
              </ul>
            </div>
          </aside>
        </div>
      )}</Async>
    </div>
  );
}

function YearFigures({ history }: { history: GivingEntry[] | undefined }) {
  const t = useT();
  const year = '2026';
  const sum = (k: GivingEntry['kind']) => (history ?? []).filter((e) => e.kind === k && e.at.startsWith(year)).reduce((a, e) => a + e.amountMinor, 0);
  return (
    <section aria-labelledby="yr-h" className={s.block}>
      <SectionHeader title={t('pl.gv.givenIn', { year })} id="yr-h" note={t('pl.gv.fourTotals')} />
      <div className={s.figures}>
        <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.sadaqah')}</span><Money minor={sum('sadaqah')} size="lead" /></div>
        <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.roundUps')}</span><Money minor={sum('roundup')} size="lead" /></div>
        <div className={s.figure}><span className={s.figureLabel}>{t('pl.room.zakat')}</span><Money minor={sum('zakat')} size="lead" /></div>
        <div className={s.figure}><span className={s.figureLabel}>{t('pl.gv.purification')}</span><Money minor={sum('purification')} size="lead" /></div>
      </div>
      <Fine><T k="pl.gv.outside" v={{ link: <Link to={paths.plan.zakat()}>{t('pl.room.zakat')}</Link> }} /></Fine>
    </section>
  );
}

function RoundUp({ gs }: { gs: GivingSettings }) {
  const w = useWorld();
  const t = useT();
  const ru = gs.roundUp;
  const upd = useMutation((r, p: Parameters<typeof r.updateRoundUp>[0]) => r.updateRoundUp(p));
  const [cap, setCap] = useState<number | null>(ru.monthlyCapMinor);
  const [streak, setStreak] = useState(false);
  const history = useQuery(['giving-history'], (r) => r.listGivingHistory());
  const lastMonth = monthOf(addMonths(`${monthOf(w.today)}-01`, -1));
  const spends = useQuery(['rail-spend', lastMonth], (r) => r.queryTransactions({ accountId: 'acc-sav', from: `${lastMonth}-01`, to: `${lastMonth}-31`, rails: ['CARD_POS', 'LANKAQR'], status: ['completed'], direction: 'debit', limit: 500 }), { enabled: w.ready });
  const thisMonth = monthOf(w.today);
  const ruEntries = (history.data ?? []).filter((e) => e.kind === 'roundup');
  const monthSoFar = ruEntries.filter((e) => monthOf(e.at) === thisMonth).reduce((a, e) => a + e.amountMinor, 0);
  const yearTotal = ruEntries.filter((e) => e.at.startsWith('2026')).reduce((a, e) => a + e.amountMinor, 0);
  const preview = useMemo(() => spends.data ? simulateRoundUps(spends.data.items.map((t) => -t.amount), ru.incrementMinor, ru.monthlyCapMinor) : null, [spends.data, ru.incrementMinor, ru.monthlyCapMinor]);
  const months = new Set((history.data ?? []).filter((e) => e.at >= `${monthOf(addMonths(`${thisMonth}-01`, -5))}-01`).map((e) => monthOf(e.at)));
  const live = ru.enabled && !ru.paused;
  const capDirty = cap != null && cap !== ru.monthlyCapMinor;
  return (
    <section aria-labelledby="ru-h" className={s.block}>
      <SectionHeader title={t('pl.gv.ruTitle')} id="ru-h" note={t('pl.gv.ruNote')} />
      <div className={g.settings}>
        <Switch checked={ru.enabled} onChange={(v) => void upd.mutate({ enabled: v })} label={t('pl.gv.ruOn')} hint={t('pl.gv.ruOnHint')} />
        <Switch checked={ru.paused} disabled={!ru.enabled} onChange={(v) => void upd.mutate({ paused: v })} label={t('pl.gv.pause')} hint={t('pl.gv.pauseHint')} />
        <Field label={t('pl.gv.step')}>
          <Segmented label={t('pl.gv.stepLabel')} value={String(ru.incrementMinor)} onChange={(v) => void upd.mutate({ incrementMinor: Number(v) })} options={ROUNDUP_STEPS.map((x) => ({ value: String(x.minor), label: formatMoney(x.minor, { decimals: false }) }))} />
        </Field>
        <Field label={t('pl.gv.cap')} hint={t('pl.gv.capHint')}>
          <div className={g.capRow}><AmountInput valueMinor={cap} onChange={(m) => setCap(m)} /><Button variant="secondary" disabled={!capDirty} loading={upd.isPending} onClick={() => cap != null && void upd.mutate({ monthlyCapMinor: cap })}>{t('pl.gv.saveCap')}</Button></div>
        </Field>
      </div>
      {upd.error != null && <ErrorState error={upd.error} compact />}
      <div className={g.meter}>
        <div className={g.meterHead}><span>{t(live ? 'pl.gv.collected' : 'pl.gv.collectedPaused')}</span><span><T k="pl.gv.of" v={{ a: <Money minor={monthSoFar} size="body" />, b: <Money minor={ru.monthlyCapMinor} size="body" /> }} /></span></div>
        <PlanBar actualMinor={monthSoFar} planMinor={null} targetMinor={ru.monthlyCapMinor} label={t('pl.gv.meterAlt')} />
      </div>
      <dl className={s.facts}>
        <div className={s.fact}><dt>{t('pl.gv.soFar')}</dt><dd><Money minor={yearTotal} size="body" /></dd></div>
        {preview && <div className={s.fact}><dt>{t('pl.gv.wouldHave')}</dt><dd><T k="pl.gv.fromSpends" v={{ amt: <Money minor={preview.totalMinor} size="body" />, n: preview.count }} />{preview.reachedCap ? t('pl.gv.reachingCap') : ''}</dd></div>}
      </dl>
      <Switch checked={streak} onChange={setStreak} label={t('pl.gv.streak')} hint={t('pl.gv.streakHint')} />
      {streak && <p className={g.streak} role="status">{t('pl.gv.streakText', { n: months.size })}</p>}
    </section>
  );
}

function GiveNow({ charities, accounts }: { charities: Charity[]; accounts: { id: string; name: string; availableMinor: number; balanceMinor: number; type: string }[] }) {
  const [kind, setKind] = useState<'sadaqah' | 'purification'>('sadaqah');
  const [charity, setCharity] = useState(charities[0]?.id ?? '');
  const [amount, setAmount] = useState<number | null>(null);
  const from = accounts.filter((a) => a.type !== 'term_investment');
  const [fromId, setFromId] = useState('acc-sav');
  const repo = useRepo();
  const [open, setOpen] = useState(false);
  const t = useT();
  const key = useIdemKey(open, 'gift');
  const acc = from.find((a) => a.id === fromId);
  const req = { fromAccountId: fromId, to: { type: 'charity' as const, id: charity }, amountMinor: amount ?? 0, purpose: kind === 'purification' ? 'Purification' : 'Charity (Sadaqah)' };
  const quote = useQuery(['gift-quote', JSON.stringify(req), open], (r) => r.quoteTransfer(req), { enabled: open && (amount ?? 0) > 0, live: false });
  const ch = charities.find((c) => c.id === charity);
  const bad = amount == null || amount <= 0;
  const run = async (): Promise<FlowResult> => {
    const res = await repo.authoriseTransfer({ quoteId: quote.data!.quoteId, idempotencyKey: key });
    const f = transferResultToFlow(t, res, { what: t(kind === 'purification' ? 'pl.gv.purification' : 'pl.gv.gift'), fromBefore: acc?.balanceMinor ?? 0 });
    return { ...f, next: res.transactionId ? <LinkButton to={paths.accounts.receipt(res.transactionId)} variant="secondary">{t('pl.viewReceipt')}</LinkButton> : undefined };
  };
  return (
    <section aria-labelledby="gn-h" className={s.block}>
      <SectionHeader title={t('pl.gv.giveNow')} id="gn-h" note={t('pl.gv.giveNowNote')} />
      <Segmented label={t('pl.gv.whatKind')} value={kind} onChange={setKind} options={[{ value: 'sadaqah', label: t('pl.gv.sadaqah') }, { value: 'purification', label: t('pl.gv.purification') }]} />
      <p className={s.note}>{t(kind === 'sadaqah' ? 'pl.gv.sadaqahNote' : 'pl.gv.purifNote')}</p>
      <div className={s.formGrid}>
        <Field label={t('pl.gv.charity')}><Select value={charity} onChange={(e) => setCharity(e.target.value)}>{charities.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select></Field>
        <Field label={t('pl.amount')}><AmountInput valueMinor={amount} onChange={setAmount} /></Field>
        <Field label={t('pl.from')}><Select value={fromId} onChange={(e) => setFromId(e.target.value)}>{from.map((a) => <option key={a.id} value={a.id}>{a.name} · {formatMoney(a.availableMinor, { decimals: false })}</option>)}</Select></Field>
      </div>
      {ch && <p className={s.note}>{ch.cause}: {ch.description} {t('pl.gv.regStatus')} <Demo>{ch.registration.label}</Demo> ({ch.registration.note})</p>}
      <div className={s.actions}><Button variant="primary" disabled={bad} onClick={() => setOpen(true)}>{t('pl.gv.reviewGift')}</Button></div>
      <MoneyFlow open={open} onClose={() => setOpen(false)} title={t(kind === 'purification' ? 'pl.gv.reviewPurif' : 'pl.gv.reviewYour')} loading={quote.isLoading} loadError={quote.error} onRetry={() => void quote.refetch()}
        rows={quote.data ? [
          { label: t('pl.gv.type'), value: t(kind === 'purification' ? 'pl.gv.purifNotSadaqah' : 'pl.gv.sadaqah') }, { label: t('pl.to'), value: quote.data.recipient.name }, { label: t('pl.amount'), value: <Money minor={quote.data.request.amountMinor} size="body" alwaysShow /> },
          { label: t('pl.fee'), value: <Money minor={quote.data.feeMinor} size="body" alwaysShow /> }, { label: t('pl.rail'), value: quote.data.railName }, { label: t('pl.arrives'), value: arrivalText(t, quote.data.arrival) }, { label: t('pl.from'), value: acc?.name ?? '' }, { label: t('pl.balanceAfter'), value: <Money minor={quote.data.balanceAfterMinor} size="body" alwaysShow /> },
        ] : []}
        issues={quote.data?.issues.map((i) => issueText(t, i))} notices={quote.data?.notices} authoriseLabel={t('pl.gv.authorise')} onAuthorise={run} />
    </section>
  );
}

function Monthly({ gifts, charities, err, retry }: { gifts: RecurringGift[] | undefined; charities: Charity[]; err: unknown; retry: () => void }) {
  const lang = useLang();
  const t = useT();
  const [kind, setKind] = useState<'sadaqah' | 'purification'>('sadaqah');
  const [charity, setCharity] = useState(charities[0]?.id ?? '');
  const [amount, setAmount] = useState<number | null>(null);
  const [day, setDay] = useState('1');
  const create = useMutation((r, i: Parameters<typeof r.createRecurringGift>[0]) => r.createRecurringGift(i));
  const cancel = useMutation((r, id: string) => r.cancelRecurringGift(id));
  const cols: Column<RecurringGift>[] = [
    { id: 'c', header: t('pl.gv.charity'), primary: true, cell: (x) => <span><b>{x.charityName}</b><span className={s.note} style={{ display: 'block' }}>{t(x.kind === 'purification' ? 'pl.gv.purification' : 'pl.gv.sadaqah')}</span></span> },
    { id: 'a', header: t('pl.gv.eachMonth'), align: 'end', cell: (x) => <Money minor={x.amountMinor} size="body" /> },
    { id: 'd', header: t('pl.gv.nextGift'), cell: (x) => `${formatDate(x.nextRunOn, lang)}` },
    { id: 'x', header: '', label: '', align: 'end', cell: (x) => <Button size="sm" variant="quiet" onClick={() => void cancel.mutate(x.id)} aria-label={t('pl.gv.cancelTo', { name: x.charityName })}>{t('common.cancel')}</Button> },
  ];
  return (
    <section aria-labelledby="mg-h" className={s.block}>
      <SectionHeader title={t('pl.gv.monthly')} id="mg-h" note={t('pl.gv.monthlyNote')} />
      {err != null ? <ErrorState error={err} onRetry={retry} compact /> : !gifts ? null : gifts.length === 0
        ? <EmptyState compact title={t('pl.gv.noMonthly')}>{t('pl.gv.noMonthlyHint')}</EmptyState>
        : <Table caption={t('pl.gv.monthly')} columns={cols} rows={gifts} getRowId={(x) => x.id} />}
      <div className={s.formGrid}>
        <Field label={t('pl.gv.charity')}><Select value={charity} onChange={(e) => setCharity(e.target.value)}>{charities.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}</Select></Field>
        <Field label={t('pl.gv.eachMonth')}><AmountInput valueMinor={amount} onChange={setAmount} /></Field>
        <Field label={t('pl.gv.onDay')}><Select value={day} onChange={(e) => setDay(e.target.value)}>{Array.from({ length: 28 }, (_, i) => <option key={i + 1} value={i + 1}>{i + 1}</option>)}</Select></Field>
        <Field label={t('pl.kind')}><Segmented label={t('pl.gv.kindOf')} value={kind} onChange={setKind} options={[{ value: 'sadaqah', label: t('pl.gv.sadaqah') }, { value: 'purification', label: t('pl.gv.purification') }]} /></Field>
      </div>
      {create.error != null && <ErrorState error={create.error} compact />}
      <div className={s.actions}><Button variant="secondary" loading={create.isPending} disabled={!amount} onClick={() => void create.mutate({ charityId: charity, amountMinor: amount ?? 0, dayOfMonth: Number(day), kind }).then((r) => { if (r) setAmount(null); })}>{t('pl.gv.addMonthly')}</Button></div>
      <Fine>{t('pl.gv.monthlyDemo')}</Fine>
    </section>
  );
}

function History({ q }: { q: { data: GivingEntry[] | undefined; error: unknown; isLoading: boolean; refetch: () => Promise<void> } }) {
  const lang = useLang();
  const t = useT();
  const [f, setF] = useState<'all' | GivingEntry['kind']>('all');
  const cols: Column<GivingEntry>[] = [
    { id: 'd', header: t('pl.date'), cell: (e) => formatDate(e.at.slice(0, 10), lang) },
    { id: 'k', header: t('pl.kind'), cell: (e) => <span className={cx(s.tag, e.kind === 'zakat' && s.tagGood, e.kind === 'purification' && s.tagWarn)}>{t(KIND[e.kind])}</span> },
    { id: 'c', header: t('pl.to'), primary: true, cell: (e) => e.charityName },
    { id: 'a', header: t('pl.amount'), align: 'end', cell: (e) => <Money minor={e.amountMinor} size="body" /> },
    { id: 'r', header: t('pl.receipt'), label: t('pl.receipt'), align: 'end', cell: (e) => e.kind !== 'roundup' && e.id.startsWith('txn-') ? <Link to={paths.accounts.receipt(e.id)}>{t('pl.receipt')}</Link> : <span className={s.muted}>{t('pl.gv.inPot')}</span> },
  ];
  return (
    <section aria-labelledby="gh-h" className={s.block}>
      <SectionHeader title={t('pl.gv.history')} id="gh-h" />
      <div className={s.scrollX}><Segmented label={t('pl.gv.filter')} value={f} onChange={setF} options={[{ value: 'all', label: t('pl.gv.all') }, { value: 'sadaqah', label: t('pl.gv.sadaqah') }, { value: 'roundup', label: t('pl.roundUp') }, { value: 'zakat', label: t('pl.room.zakat') }, { value: 'purification', label: t('pl.gv.purification') }]} /></div>
      <Async q={q} rows={3}>{(rows) => {
        const shown = rows.filter((e) => f === 'all' || e.kind === f);
        return <Table caption={t('pl.gv.historyCap')} columns={cols} rows={shown} getRowId={(e) => e.id} empty={<EmptyState compact title={t('pl.gv.nothing')}>{t('pl.gv.nothingHint')}</EmptyState>} />;
      }}</Async>
    </section>
  );
}
