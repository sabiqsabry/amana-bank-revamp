// Steps 3 and 4: REVIEW (every figure, edit links, name check) then AUTHORISE (one-time code or simulated biometrics).
// Two clear steps, no hold-to-confirm. The money only moves when "Send" is pressed on the authorise step.
import { useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { ArrowLeft, ArrowRight, Fingerprint, ShieldCheck } from 'lucide-react';
import { Button, EmptyState, ErrorState, Field, Input, LinkButton, LoadingRegion, Money, PageHeader, SkeletonRows, cx } from '../../design';
import { useRepo } from '../../data/context';
import { describeError, isRepoError } from '../../data/errors';
import { useMeta } from '../../data/query';
import { issueText, arrivalText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatDate, formatDateLong } from '../../domain/dates';
import { hijriLabel } from '../../domain/hijri';
import { formatMoney } from '../../domain/money';
import type { Payee, Scheduled, ScheduledInput, TransferQuote } from '../../domain/models';
import { ONE_OFF_MARK, checkRecipientName, dayOfMonthOf, upcomingRuns } from '../../domain/pay';
import { flow, useFlow, type Draft } from './flow';
import { NameCheckLine, PayStepper, Row, payableAccounts, useAccounts, usePayees, type PayStep } from './PayParts';
import s from './pay.module.css';

const MAX_ATTEMPTS = 3;
const BIO_MS = 700;

export default function ReviewPage() {
  const t = useT(); const repo = useRepo(); const navigate = useNavigate();
  const f = useFlow();
  const draft = f.draft; const quote = f.quote;
  const meta = useMeta(); const accounts = useAccounts(); const payees = usePayees();
  const [phase, setPhase] = useState<'review' | 'authorise'>('review');
  const [requoting, setRequoting] = useState(false);
  const [quoteError, setQuoteError] = useState<unknown>(null);

  // After a reload the quote is gone; ask again.
  useEffect(() => {
    if (!draft || quote || requoting) return;
    let live = true; setRequoting(true);
    repo.quoteTransfer(draft.request).then((q) => { if (live) flow.setQuote(q); }).catch((e) => { if (live) setQuoteError(e); }).finally(() => { if (live) setRequoting(false); });
    return () => { live = false; };
  }, [draft, quote, repo]); // eslint-disable-line react-hooks/exhaustive-deps

  // Review -> Authorise happens on the same route. The button that was pressed disappears, so move focus to the new heading.
  const phaseSeen = useRef(phase);
  useEffect(() => {
    if (phaseSeen.current === phase) return;
    phaseSeen.current = phase;
    document.querySelector<HTMLElement>('[data-page-title]')?.focus({ preventScroll: true });
  }, [phase]);

  if (!draft) return <EmptyState title={t('pay.rv.emptyTitle')} action={<LinkButton to={paths.pay.hub()} variant="primary">{t('pay.title')}</LinkButton>}>{t('pay.rv.emptyBody')}</EmptyState>;
  if (quoteError) return <ErrorState error={quoteError} onRetry={() => { setQuoteError(null); }} />;
  if (!quote || meta.isLoading || accounts.isLoading || payees.isLoading) return <><PageHeader title={t('pay.rv.title')} /><LoadingRegion><SkeletonRows rows={5} cols={2} /></LoadingRegion></>;

  const from = (accounts.data ?? []).find((a) => a.id === draft.request.fromAccountId);
  const edit = (step: 'payee' | 'amount') => { flow.setResume(step); void navigate(draft.editPath); };
  const refresh = async () => {
    setRequoting(true);
    try { const q = await repo.quoteTransfer(draft.request); flow.setQuote(q); setPhase('review'); } catch (e) { setQuoteError(e); } finally { setRequoting(false); }
  };

  return (
    <div className={s.flowPage}>
      <PageHeader title={phase === 'review' ? t('pay.rv.title') : t('pay.au.title')} lead={phase === 'review' ? t('pay.rv.lead') : t('pay.au.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: phase === 'review' ? t('pay.rv.title') : t('pay.au.title') }]} />
      <PayStepper current={phase === 'review' ? 'review' : 'authorise'} first={draft.kind === 'transfer' ? 'payee' : 'amount'} />
      {phase === 'review'
        ? <ReviewBody draft={draft} quote={quote} fromName={from?.name ?? ''} payees={payees.data ?? []} today={meta.data?.today ?? ''} offset={meta.data?.hijriOffsetDays ?? 0} onEdit={edit} onContinue={() => { setPhase('authorise'); window.scrollTo?.({ top: 0 }); }} busy={requoting} onRefresh={() => void refresh()} />
        : <Authorise draft={draft} quote={quote} today={meta.data?.today ?? ''} onBack={() => setPhase('review')} onRefresh={() => void refresh()} accountsLoaded={!!accounts.data && payableAccounts(accounts.data).length > 0} />}
    </div>
  );
}

function ReviewBody({ draft, quote, fromName, payees, today, offset, onEdit, onContinue, busy, onRefresh }: {
  draft: Draft; quote: TransferQuote; fromName: string; payees: Payee[]; today: string; offset: number; onEdit: (s: 'payee' | 'amount') => void; onContinue: () => void; busy: boolean; onRefresh: () => void;
}) {
  const t = useT();
  const q = quote; const r = q.recipient; const req = draft.request;
  const scheduled = draft.schedule.mode !== 'now' && !!draft.schedule.date;
  const nameCheck = useMemo(() => (req.to.type === 'ownAccount' ? null : req.to.type === 'payee' || req.to.type === 'oneOff' ? checkRecipientName(draft.oneOff?.name ?? r.name, r.account, r.bank, payees) : null), [req.to.type, draft.oneOff, r, payees]);
  const blocked = q.issues.length > 0;
  const balanceAfter = q.balanceAfterMinor;
  return (
    <div className={s.twoCol}>
      <div className={s.mainCol}>
        {blocked && (
          <div role="alert" className={s.issueBox}>
            <p className={s.issueTitle}>{t('pay.rv.issues')}</p>
            <ul>{q.issues.map((i) => <li key={i.code}>{issueText(t, i)}</li>)}</ul>
            <div className={s.issueActions}><Button size="sm" variant="secondary" onClick={() => onEdit('amount')}>{t('pay.rv.editAmount')}</Button><Button size="sm" variant="quiet" loading={busy} onClick={onRefresh}>{t('pay.rv.refresh')}</Button></div>
          </div>
        )}
        <section className={s.block} aria-labelledby="rv-who">
          <div className={s.blockHead}><h2 id="rv-who" className={s.blockTitle}>{t('pay.rv.recipient')}</h2>{draft.kind === 'transfer' && <Button size="sm" variant="quiet" onClick={() => onEdit('payee')}>{t('pay.rv.editPayee')}</Button>}</div>
          <dl className={s.rows}>
            <Row label={t('pay.f.name')} strong><span className={s.bigName}>{r.name}</span></Row>
            <Row label={t('pay.rv.bank')}>{r.bank}{r.account && r.bank !== 'LANKAQR' && !r.bank.includes(r.name) ? <><span className={s.acct}><span className="mono">{r.account.length > 10 ? r.account.replace(/(\d{4})(?=\d)/g, '$1 ') : r.account}</span></span></> : null}{draft.recipientNote && draft.kind === 'transfer' ? <><br /><span className={s.sub}>{draft.recipientNote}</span></> : null}</Row>
            {req.to.type === 'ownAccount' && <Row label={t('pay.rv.nameCheck')}><span className={s.okText}>{t('pay.nc.own')}</span></Row>}
            {nameCheck && <Row label={t('pay.rv.nameCheck')}><NameCheckLine check={nameCheck} /></Row>}
          </dl>
        </section>
        <section className={s.block} aria-labelledby="rv-pay">
          <div className={s.blockHead}><h2 id="rv-pay" className={s.blockTitle}>{t('pay.rv.paymentHead')}</h2>{draft.kind !== 'qr' && <Button size="sm" variant="quiet" onClick={() => onEdit('amount')}>{t('pay.rv.editAmount')}</Button>}</div>
          <dl className={s.rows}>
            <Row label={t('pay.rv.from')}>{fromName}</Row>
            <Row label={t('pay.rv.amount')} strong><Money minor={req.amountMinor} size="lead" alwaysShow /></Row>
            <Row label={t('pay.rv.fee')}>{q.feeMinor ? <Money minor={q.feeMinor} /> : t('pay.rail.noFee')}</Row>
            <Row label={t('pay.rv.total')} strong><Money minor={q.totalDebitMinor} alwaysShow /></Row>
            <Row label={t('pay.rv.rail')}>{q.railName}{q.rail === 'CEFTS' || q.rail === 'SLIPS' || q.rail === 'RTGS' ? (draft.railPicked ? '' : ` · ${t('pay.rail.recommended').toLowerCase()}`) : ''}</Row>
            <Row label={t('pay.rv.arrival')}>{arrivalText(t, q.arrival)}</Row>
            {req.purpose && <Row label={t('pay.rv.purpose')}>{req.purpose}</Row>}
            {req.note && <Row label={t('pay.rv.reference')}>{req.note}</Row>}
          </dl>
        </section>
        <section className={s.block} aria-labelledby="rv-when">
          <div className={s.blockHead}><h2 id="rv-when" className={s.blockTitle}>{t('pay.rv.when')}</h2>{draft.kind === 'transfer' && <Button size="sm" variant="quiet" onClick={() => onEdit('amount')}>{t('pay.rv.editTiming')}</Button>}</div>
          <dl className={s.rows}>
            <Row label={t('pay.rv.when')}>
              {!scheduled ? t('pay.rv.whenNow') : draft.schedule.mode === 'later' ? t('pay.rv.scheduleLater', { date: formatDateLong(draft.schedule.date!), hijri: hijriLabel(draft.schedule.date!, offset) }) : t('pay.rv.scheduleMonthly', { date: formatDateLong(draft.schedule.date!), hijri: hijriLabel(draft.schedule.date!, offset) })}
              {scheduled && <><br /><span className={s.sub}>{t('pay.rv.scheduleNote')}</span></>}
            </Row>
            {scheduled && draft.schedule.mode === 'monthly' && <Row label={t('pay.sch.next')}>{upcomingRuns(draft.schedule.date!, 3).map((d) => formatDate(d)).join(', ')}</Row>}
            {!scheduled && <Row label={t('pay.rv.balanceAfter')} strong><span className={cx(balanceAfter < 0 && s.neg)}><Money minor={balanceAfter} alwaysShow /></span><br /><span className={s.sub}>{t('pay.rv.balanceAfterNote', { account: fromName })}</span></Row>}
            <Row label={t('pay.rv.limit')}><Money minor={Math.max(0, q.limit.remainingMinor - req.amountMinor)} /></Row>
          </dl>
        </section>
        <div className={s.actions}>
          <Button variant="quiet" icon={<ArrowLeft size={16} aria-hidden />} onClick={() => onEdit('amount')}>{t('common.back')}</Button>
          <Button variant="primary" size="lg" disabled={blocked} iconAfter={<ArrowRight size={18} aria-hidden />} onClick={onContinue}>{t('pay.rv.continue')}</Button>
        </div>
      </div>
      <aside className={s.sideCol} aria-label={t('pay.rv.notices')}>
        <h2 className={s.sideTitle}>{t('pay.rv.notices')}</h2>
        <ul className={s.notes}>
          <li>{t('pay.rv.twoStep')}</li>
          {q.notices.map((n) => <li key={n}>{n}</li>)}
          {today && scheduled && <li>{t('pay.rv.scheduleNote')}</li>}
        </ul>
      </aside>
    </div>
  );
}

function Authorise({ draft, quote, today, onBack, onRefresh, accountsLoaded }: { draft: Draft; quote: TransferQuote; today: string; onBack: () => void; onRefresh: () => void; accountsLoaded: boolean }) {
  const t = useT(); const repo = useRepo(); const navigate = useNavigate();
  const scheduled = draft.schedule.mode !== 'now' && !!draft.schedule.date;
  const needsOtp = quote.requiresOtp && !scheduled;
  const [method, setMethod] = useState<'otp' | 'bio'>(needsOtp ? 'otp' : 'bio');
  const [otp, setOtp] = useState('');
  const [attemptsLeft, setAttemptsLeft] = useState(MAX_ATTEMPTS);
  const [error, setError] = useState<string>('');
  const [fatal, setFatal] = useState<unknown>(null);
  const [phase, setPhase] = useState<'idle' | 'bio' | 'sending'>('idle');
  const locked = attemptsLeft <= 0;
  void accountsLoaded; void today;

  const send = async () => {
    setError(''); setFatal(null);
    if (method === 'otp' && !/^\d{6}$/.test(otp.trim())) { setError(t('pay.au.otpRequired')); return; }
    if (method === 'bio') { setPhase('bio'); await new Promise((r) => setTimeout(r, BIO_MS)); }
    setPhase('sending');
    try {
      if (scheduled) {
        const items = await createSchedule(repo, draft);
        flow.setOutcome({ type: 'scheduled', items, draft }); void navigate(paths.pay.result(), { replace: true });
      } else {
        const res = await repo.authoriseTransfer({ quoteId: quote.quoteId, otp: method === 'otp' ? otp.trim() : undefined, idempotencyKey: draft.idempotencyKey });
        flow.setOutcome({ type: 'sent', result: res }); void navigate(paths.pay.result(), { replace: true });
      }
    } catch (e) {
      setPhase('idle');
      if (isRepoError(e) && e.code === 'AUTH') { const left = attemptsLeft - 1; setAttemptsLeft(left); setError(left > 0 ? `${t('pay.au.otpWrong')} ${left === 1 ? t('pay.au.attemptsOne') : t('pay.au.attempts', { n: left })}.` : t('pay.au.locked')); setOtp(''); }
      else if (isRepoError(e) && (e.code === 'QUOTE_EXPIRED' || e.code === 'VALIDATION')) { setError(e.message); }
      else setFatal(e);
    }
  };

  return (
    <div className={s.twoCol}>
      <div className={s.mainCol}>
        <section className={s.block} aria-labelledby="au-h">
          <h2 id="au-h" className={s.blockTitle}><ShieldCheck size={20} aria-hidden className={s.titleIcon} />{scheduled ? t('pay.au.summarySchedule', { amount: formatMoney(draft.request.amountMinor), name: quote.recipient.name }) : t('pay.au.summary', { amount: formatMoney(draft.request.amountMinor), name: quote.recipient.name })}</h2>
          {needsOtp ? <p className={s.blockLead}>{t('pay.au.otpWhy')}</p> : null}
          {method === 'otp' ? (
            <Field label={t('pay.au.otp')} required hint={t('pay.au.otpHint')} error={error || undefined}>
              <Input value={otp} onChange={(e) => setOtp(e.target.value.replace(/\D/g, '').slice(0, 6))} inputMode="numeric" autoComplete="one-time-code" disabled={locked || phase !== 'idle'} maxLength={6} className="mono" onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); void send(); } }} />
            </Field>
          ) : (
            <div className={s.bioBox}>
              <Fingerprint size={28} aria-hidden />
              <div><p className={s.bioTitle}>{t('pay.au.bio')}</p><p className={s.sub}>{t('pay.au.bioNote')}</p></div>
            </div>
          )}
          {method === 'bio' && error && <p role="alert" className={s.errLine}>{error}</p>}
          {locked && <p role="alert" className={s.errLine}>{t('pay.au.locked')}</p>}
          {fatal != null && <ErrorState compact error={fatal} title={describeError(fatal).title}>{describeError(fatal).detail} {t('pay.rs.retrySafeNote')}</ErrorState>}
          {!needsOtp && !scheduled && <button type="button" className={s.linkBtn} onClick={() => { setMethod(method === 'otp' ? 'bio' : 'otp'); setError(''); }}>{method === 'otp' ? t('pay.au.useBio') : t('pay.au.useOtp')}</button>}
          <div className={s.actions}>
            <Button variant="quiet" icon={<ArrowLeft size={16} aria-hidden />} onClick={onBack} disabled={phase !== 'idle'}>{t('pay.au.back')}</Button>
            {locked
              ? <Button variant="secondary" onClick={onRefresh}>{t('pay.rv.refresh')}</Button>
              : <Button variant="primary" size="lg" loading={phase !== 'idle'} onClick={() => void send()}>{scheduled ? t('pay.au.schedule') : t('pay.au.send', { amount: formatMoney(draft.request.amountMinor) })}</Button>}
          </div>
          {phase === 'bio' && <p className="sr-only" role="status">{t('pay.au.bioChecking')}</p>}
        </section>
      </div>
      <aside className={s.sideCol}>
        <h2 className={s.sideTitle}>{t('pay.sum.title')}</h2>
        <dl className={s.sumList}>
          <Row label={t('pay.sum.to')}>{quote.recipient.name}</Row>
          <Row label={t('pay.rv.total')}><Money minor={quote.totalDebitMinor} size="lead" alwaysShow /></Row>
          <Row label={t('pay.rv.arrival')}>{arrivalText(t, quote.arrival)}</Row>
        </dl>
      </aside>
    </div>
  );
}

/** Turns a draft with a later or monthly timing into scheduled payment(s). A typed-in recipient is saved as a payee first, because schedules point at payees. */
async function createSchedule(repo: ReturnType<typeof useRepo>, d: Draft): Promise<Scheduled[]> {
  const date = d.schedule.date!; const req = d.request;
  let to: ScheduledInput['to'];
  if (req.to.type === 'payee') to = { type: 'payee', id: req.to.id };
  else if (req.to.type === 'ownAccount') to = { type: 'account', id: req.to.id };
  else if (req.to.type === 'billAccount') to = { type: 'billAccount', id: req.to.id };
  else if (req.to.type === 'oneOff') { const p = await repo.createPayee({ name: req.to.name, nickname: req.to.name.split(' ')[0] ?? req.to.name, bankName: req.to.bankName, branch: req.to.branch, accountNumber: req.to.accountNumber }); to = { type: 'payee', id: p.id }; }
  else throw new Error('This kind of payment cannot be scheduled.');
  const oneOff = d.schedule.mode === 'later';
  const item = await repo.createScheduled({
    name: d.label, kind: req.to.type === 'billAccount' ? 'bill' : 'transfer', fromAccountId: req.fromAccountId, to, amountMinor: req.amountMinor, amountIsVariable: false, frequency: 'monthly',
    dayOfMonth: dayOfMonthOf(date), nextRunOn: date, note: oneOff ? `${ONE_OFF_MARK} sends once on ${formatDate(date)}.${req.note ? ` Reference: ${req.note}` : ''}` : req.note ? `Reference: ${req.note}` : undefined,
  });
  return [item];
}

export type { PayStep };
