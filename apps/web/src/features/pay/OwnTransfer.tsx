// Between my accounts: account to account (through the normal review, authorise and result pipeline),
// and money into / out of pots (pots are carved out of Amãna Savings, so the money never leaves the account).
import { useState, type FormEvent } from 'react';
import { ArrowRight } from 'lucide-react';
import { AmountInput, Button, Dialog, EmptyState, ErrorState, Field, Input, LoadingRegion, Money, PageHeader, Segmented, Select, SkeletonRows, useToast } from '../../design';
import { useMutation, useQuery } from '../../data/query';
import { issueText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatMoney } from '../../domain/money';
import type { Pot, QuoteIssue } from '../../domain/models';
import { limitHeadroom, validatePayment } from '../../domain/rules';
import { resumableDraft, useFlow } from './flow';
import { PayStepper, Row, payableAccounts, useAccounts } from './PayParts';
import { useGoToReview } from './usePay';
import { describeError } from '../../data/errors';
import s from './pay.module.css';

type Mode = 'accounts' | 'toPot' | 'fromPot';

export function OwnTransfer({ toParam, fromParam }: { toParam: string; fromParam: string | null }) {
  const t = useT();
  const [mode, setMode] = useState<Mode>(toParam.startsWith('pot') ? (toParam === 'pot-out' ? 'fromPot' : 'toPot') : 'accounts');
  return (
    <div className={s.flowPage}>
      <PageHeader title={t('pay.own.title')} lead={t('pay.own.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.own.title') }]} />
      <Segmented label={t('pay.own.mode')} value={mode} onChange={setMode} options={[{ value: 'accounts', label: t('pay.own.accounts') }, { value: 'toPot', label: t('pay.own.toPot') }, { value: 'fromPot', label: t('pay.own.fromPot') }]} className={s.modeSeg} />
      {mode === 'accounts' ? <BetweenAccounts toParam={toParam} fromParam={fromParam} /> : <PotMove key={mode} direction={mode === 'toPot' ? 'in' : 'out'} />}
    </div>
  );
}

function BetweenAccounts({ toParam, fromParam }: { toParam: string; fromParam: string | null }) {
  const t = useT();
  const accounts = useAccounts();
  const limits = useQuery(['limits'], (r) => r.getLimits());
  const rails = useQuery(['rails'], (r) => r.listRails(), { live: false });
  const goReview = useGoToReview();
  const accs = payableAccounts(accounts.data);
  const resumed = resumableDraft(useFlow(), 'own');
  const [fromId, setFromId] = useState(resumed?.request.fromAccountId ?? fromParam ?? 'acc-sav');
  const [toId, setToId] = useState(resumed?.request.to.type === 'ownAccount' ? resumed.request.to.id : toParam !== 'own' && !toParam.startsWith('pot') ? toParam : 'acc-cur');
  const [amount, setAmount] = useState<number | null>(resumed?.request.amountMinor ?? null);
  const [note, setNote] = useState(resumed?.request.note ?? '');
  const [submitted, setSubmitted] = useState(false);
  const [serverIssues, setServerIssues] = useState<QuoteIssue[]>([]);
  const [serverError, setServerError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);

  if (accounts.error) return <ErrorState error={accounts.error} onRetry={() => void accounts.refetch()} />;
  if (accounts.isLoading || !limits.data || !rails.data) return <LoadingRegion><SkeletonRows rows={3} cols={2} /></LoadingRegion>;
  const from = accs.find((a) => a.id === fromId) ?? accs[0]; const dest = accs.find((a) => a.id === toId && a.id !== from?.id) ?? accs.find((a) => a.id !== from?.id);
  const rail = rails.data.find((r) => r.id === 'AMANA_INTERNAL');
  if (!from || !dest || !rail) return <EmptyState title={t('pay.own.noPots')}>{t('pay.own.noPotsBody')}</EmptyState>;
  const issues = amount ? validatePayment({ amountMinor: amount, rail, limits: limits.data, availableMinor: from.availableMinor, minimumBalanceMinor: from.minimumBalanceMinor, balanceMinor: from.balanceMinor }) : [];
  const shown = [...issues, ...serverIssues.filter((i) => !issues.some((x) => x.code === i.code))];
  const head = limitHeadroom(limits.data, 'ownAccount');

  const submit = async (e: FormEvent) => {
    e.preventDefault(); setSubmitted(true); setServerIssues([]); setServerError(null);
    if (!amount || issues.length) return;
    setBusy(true);
    const r = await goReview({ kind: 'own', request: { fromAccountId: from.id, to: { type: 'ownAccount', id: dest.id }, amountMinor: amount, note: note.trim() || undefined, purpose: 'Other' }, schedule: { mode: 'now', date: null }, recipientName: dest.name, recipientNote: `••••${dest.number.slice(-4)}`, editPath: paths.pay.transfer({ to: 'own' }), railPicked: false, label: `${from.name} → ${dest.name}` });
    setBusy(false);
    if (r.issues.length) setServerIssues(r.issues);
    if (r.error) setServerError(r.error);
  };
  return (
    <>
      <PayStepper current="amount" first="amount" />
      <form className={s.twoCol} onSubmit={(e) => void submit(e)} noValidate>
        <div className={s.mainCol}>
          <section className={s.block} aria-labelledby="h-own">
            <h2 id="h-own" className={s.blockTitle}>{t('pay.am.heading')}</h2>
            <div className={s.formGrid}>
              <Field label={t('pay.am.from')}>
                <Select value={from.id} onChange={(e) => setFromId(e.target.value)}>{accs.map((a) => <option key={a.id} value={a.id}>{a.name} · ••••{a.number.slice(-4)}</option>)}</Select>
              </Field>
              <Field label={t('pay.own.to')}>
                <Select value={dest.id} onChange={(e) => setToId(e.target.value)}>{accs.filter((a) => a.id !== from.id).map((a) => <option key={a.id} value={a.id}>{a.name} · ••••{a.number.slice(-4)}</option>)}</Select>
              </Field>
            </div>
            <p className={s.availLine}>{t('pay.am.available', { amount: '' })}<Money minor={from.availableMinor} /></p>
            <Field label={t('pay.am.amount')} required error={submitted && !amount ? t('pay.am.enter') : undefined}>
              <AmountInput valueMinor={amount} onChange={(m) => { setAmount(m); setServerIssues([]); }} name="amount" />
            </Field>
            {shown.length > 0 && amount != null && amount > 0 && (
              <div role="alert" className={s.issueBox}><p className={s.issueTitle}>{t('pay.am.errorSummary')}</p><ul>{shown.map((i) => <li key={i.code}>{issueText(t, i)}</li>)}</ul><p className={s.issueKeep}>{t('pay.am.errorKeep')}</p></div>
            )}
            {serverError != null && <ErrorState error={serverError} compact />}
            <Field label={t('pay.d.reference')} optionalText={t('pay.f.optional')} hint={t('pay.d.referenceHint', { max: 35 })}>
              <Input value={note} onChange={(e) => setNote(e.target.value.slice(0, 35))} autoComplete="off" />
            </Field>
            <div className={s.actions}><Button type="submit" variant="primary" size="lg" loading={busy} iconAfter={<ArrowRight size={18} aria-hidden />}>{t('pay.continueReview')}</Button></div>
          </section>
        </div>
        <aside className={s.sideCol} aria-label={t('pay.sum.title')}>
          <h2 className={s.sideTitle}>{t('pay.sum.title')}</h2>
          <dl className={s.sumList}>
            <Row label={t('pay.sum.from')}>{from.name}</Row>
            <Row label={t('pay.sum.to')}>{dest.name}</Row>
            <Row label={t('pay.sum.amount')}>{amount ? <Money minor={amount} size="lead" alwaysShow /> : '–'}</Row>
            <Row label={t('pay.am.after')}><Money minor={from.balanceMinor - (amount ?? 0)} /></Row>
            <Row label={t('pay.am.limitLeft')}><Money minor={Math.max(0, head.remainingMinor - (amount ?? 0))} /></Row>
          </dl>
          <p className={s.fine}>{t('pay.rail.amanaNote')}</p>
        </aside>
      </form>
    </>
  );
}

function PotMove({ direction }: { direction: 'in' | 'out' }) {
  const t = useT(); const toast = useToast();
  const pots = useQuery(['pots'], (r) => r.listPots());
  const accounts = useAccounts();
  const [potId, setPotId] = useState('');
  const [amount, setAmount] = useState<number | null>(null);
  const [note, setNote] = useState('');
  const [submitted, setSubmitted] = useState(false);
  const [confirm, setConfirm] = useState(false);
  const [done, setDone] = useState<{ pot: Pot; amount: number; before: number } | null>(null);
  const move = useMutation((r, a: { potId: string; amountMinor: number; note?: string }) => (direction === 'in' ? r.addToPot(a) : r.releaseFromPot(a)));

  if (pots.error) return <ErrorState error={pots.error} onRetry={() => void pots.refetch()} />;
  if (pots.isLoading || accounts.isLoading) return <LoadingRegion><SkeletonRows rows={3} cols={2} /></LoadingRegion>;
  const list = pots.data ?? [];
  if (list.length === 0) return <EmptyState title={t('pay.own.noPots')} action={<Button variant="secondary" onClick={() => undefined}>{t('pay.back')}</Button>}>{t('pay.own.noPotsBody')}</EmptyState>;
  const pot = list.find((p) => p.id === potId) ?? list[0]!;
  const sav = accounts.data?.find((a) => a.id === pot.accountId);
  const free = sav?.freeToSpendMinor ?? 0;
  const cap = direction === 'in' ? free : pot.balanceMinor;
  const over = amount != null && amount > cap;
  const err = submitted && !amount ? t('pay.own.potAmountReq') : over ? (direction === 'in' ? `Only ${formatMoney(free)} is free to spend in ${sav?.name ?? 'the account'}.` : `${pot.name} holds ${formatMoney(pot.balanceMinor)}.`) : undefined;

  const run = async () => {
    if (!amount) return;
    const before = pot.balanceMinor;
    const r = await move.mutate({ potId: pot.id, amountMinor: amount, note: note.trim() || undefined });
    setConfirm(false);
    if (r) { setDone({ pot: r, amount, before }); toast.push({ title: t('pay.own.potDone', { amount: formatMoney(amount), pot: r.name, balance: formatMoney(r.balanceMinor) }), tone: 'success' }); }
  };
  const submit = (e: FormEvent) => { e.preventDefault(); setSubmitted(true); if (amount && !over) setConfirm(true); };
  const reset = () => { setDone(null); setAmount(null); setNote(''); setSubmitted(false); move.reset(); };

  if (done) {
    return (
      <section className={s.block} aria-live="polite" aria-labelledby="h-potdone">
        <h2 id="h-potdone" className={s.blockTitle}>{t('pay.own.potDone', { amount: formatMoney(done.amount), pot: done.pot.name, balance: formatMoney(done.pot.balanceMinor) })}</h2>
        <dl className={s.calc}>
          <Row label={done.pot.name}><Money minor={done.pot.balanceMinor} size="lead" settle /></Row>
          <Row label={t('pay.own.freeToSpend', { amount: '' })}><Money minor={(sav?.freeToSpendMinor ?? 0)} settle /></Row>
        </dl>
        <div className={s.actions}><Button variant="secondary" onClick={reset}>{t('pay.rs.sendAnother')}</Button><Button variant="primary" onClick={() => history.back()}>{t('pay.rs.done')}</Button></div>
      </section>
    );
  }
  return (
    <form className={s.twoCol} onSubmit={submit} noValidate>
      <div className={s.mainCol}>
        <section className={s.block} aria-labelledby="h-pot">
          <h2 id="h-pot" className={s.blockTitle}>{direction === 'in' ? t('pay.own.toPot') : t('pay.own.fromPot')}</h2>
          <p className={s.blockLead}>{t('pay.own.potNote')}</p>
          <Field label={t('pay.own.pot')}>
            <Select value={pot.id} onChange={(e) => setPotId(e.target.value)}>{list.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}</Select>
          </Field>
          <p className={s.availLine}>{direction === 'in' ? t('pay.own.freeToSpend', { amount: '' }) : t('pay.own.potAvailable', { amount: '' })}<Money minor={cap} /></p>
          <Field label={t('pay.am.amount')} required error={err}><AmountInput valueMinor={amount} onChange={(m) => setAmount(m)} name="amount" /></Field>
          <Field label={t('pay.d.reference')} optionalText={t('pay.f.optional')}><Input value={note} onChange={(e) => setNote(e.target.value.slice(0, 35))} autoComplete="off" /></Field>
          {move.error != null && <ErrorState compact error={move.error}>{describeError(move.error).detail}</ErrorState>}
          <div className={s.actions}><Button type="submit" variant="primary" size="lg">{direction === 'in' ? t('pay.own.potBtnIn') : t('pay.own.potBtnOut')}</Button></div>
        </section>
      </div>
      <aside className={s.sideCol}>
        <h2 className={s.sideTitle}>{pot.name}</h2>
        <dl className={s.sumList}>
          <Row label={t('pay.own.pot')}><Money minor={pot.balanceMinor} size="lead" /></Row>
          <Row label={sav?.name ?? ''}><Money minor={sav?.balanceMinor ?? 0} /></Row>
        </dl>
      </aside>
      <Dialog open={confirm} onClose={() => setConfirm(false)} title={direction === 'in' ? t('pay.own.potConfirmIn', { amount: formatMoney(amount ?? 0), pot: pot.name }) : t('pay.own.potConfirmOut', { amount: formatMoney(amount ?? 0), pot: pot.name })} description={t('pay.own.potConfirmBody')}
        actions={<><Button variant="quiet" onClick={() => setConfirm(false)}>{t('common.cancel')}</Button><Button variant="primary" loading={move.isPending} onClick={() => void run()}>{t('pay.own.confirm')}</Button></>} />
    </form>
  );
}
