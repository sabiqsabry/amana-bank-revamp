// Step 5: RESULT. Success runs the signature "Settle" (amount settles, balance recounts, rosette draws once behind the receipt);
// failure says why and what to do and keeps the input; "unknown" says money has not been confirmed as moved and blocks blind retries.
import '../accounts/print.css';
import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { CheckCircle2, CircleAlert, Clock3, Copy, Printer, TriangleAlert } from 'lucide-react';
import { Button, EmptyState, Field, Input, LinkButton, Money, PageHeader, Rosette, useToast } from '../../design';
import { usePrefsOptional } from '../../app/prefs';
import { useRepo } from '../../data/context';
import { describeError } from '../../data/errors';
import { useMeta } from '../../data/query';
import { useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatDate, formatDateLong, formatDateTime } from '../../domain/dates';
import { hijriLabel } from '../../domain/hijri';
import { formatMoney } from '../../domain/money';
import type { TransferResult } from '../../domain/models';
import { upcomingRuns } from '../../domain/pay';
import { flow, useFlow, type Draft } from './flow';
import { PayStepper, Row, useAccounts } from './PayParts';
import s from './pay.module.css';

export default function ResultPage() {
  const t = useT();
  const f = useFlow();
  if (!f.outcome || !f.draft) return <EmptyState title={t('pay.rs.emptyTitle')} action={<LinkButton to={paths.pay.hub()} variant="primary">{t('pay.title')}</LinkButton>}>{t('pay.rs.emptyBody')}</EmptyState>;
  return f.outcome.type === 'scheduled' ? <ScheduledResult draft={f.outcome.draft} firstRun={f.outcome.items[0]?.nextRunOn ?? f.outcome.draft.schedule.date!} /> : <SentResult result={f.outcome.result} draft={f.draft} />;
}

/** Counts a value from `from` to `to` once after mount (Money's `settle` does the animation). Reduced motion: straight to the value. */
function useAfterMount(from: number, to: number, delay = 260): number {
  const prefs = usePrefsOptional();
  const [v, setV] = useState(prefs?.reducedMotion ? to : from);
  useEffect(() => { const h = window.setTimeout(() => setV(to), prefs?.reducedMotion ? 0 : delay); return () => window.clearTimeout(h); }, [to, delay, prefs?.reducedMotion]);
  return v;
}

function SentResult({ result, draft }: { result: TransferResult; draft: Draft }) {
  const t = useT(); const repo = useRepo(); const navigate = useNavigate(); const toast = useToast();
  const accounts = useAccounts();
  const [checking, setChecking] = useState(false);
  const [note, setNote] = useState('');
  const [retrying, setRetrying] = useState(false);
  const live = useRef<HTMLParagraphElement>(null);
  const q = result.quote; const req = q.request;
  const ok = result.outcome === 'completed'; const unknown = result.outcome === 'unknown'; const pending = result.outcome === 'pending'; const failed = result.outcome === 'failed';
  const before = q.balanceAfterMinor + q.totalDebitMinor;
  const balance = useAfterMount(before, result.balanceAfterMinor ?? q.balanceAfterMinor);

  const check = async () => {
    setChecking(true); setNote('');
    try { const r = await repo.checkTransferStatus(result.reference); flow.updateResult(r); setNote(r.outcome === 'completed' ? t('pay.rs.confirmed') : t('pay.rs.stillUnknown')); }
    catch (e) { setNote(describeError(e).detail); }
    finally { setChecking(false); }
  };
  // Same request, same key: the repository returns the first result and never debits twice.
  const retrySafely = async () => {
    setRetrying(true); setNote('');
    try { const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: draft.idempotencyKey }); flow.updateResult(r); setNote(t('pay.rs.retryResult', { ref: r.reference })); }
    catch (e) { setNote(describeError(e).detail); }
    finally { setRetrying(false); }
  };
  const tryAgain = () => { flow.freshKey(); void navigate(paths.pay.review()); };
  const change = () => { flow.setResume('amount'); void navigate(draft.editPath); };
  const receiptText = [`Amãna Bank (unofficial concept, demo)`, t('pay.rs.receiptFor', { ref: result.reference }), `${formatMoney(req.amountMinor)} → ${q.recipient.name}`, `${q.railName}${q.feeMinor ? `, fee ${formatMoney(q.feeMinor)}` : ''}`, formatDateTime(result.at), t('pay.rs.demoReceipt')].join('\n');
  const share = async () => {
    try { if (navigator.share) { await navigator.share({ title: t('pay.rs.receipt'), text: receiptText }); return; } } catch { /* cancelled */ }
    try { await navigator.clipboard.writeText(receiptText); toast.push({ title: t('pay.rs.copied'), tone: 'success' }); } catch { toast.push({ title: receiptText, tone: 'info', duration: 0 }); }
  };
  const done = (to: string) => { flow.clear(); void navigate(to); };

  const title = ok ? t('pay.rs.sent') : pending ? t('pay.rs.pending') : failed ? t('pay.rs.failed') : t('pay.rs.unknown');
  return (
    <div className={s.flowPage}>
      <PageHeader title={title} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.step.result') }]} />
      <PayStepper current="result" first={draft.kind === 'transfer' ? 'payee' : 'amount'} />
      <p ref={live} className="sr-only" role="status">{note}</p>
      <div className={s.twoCol}>
        <div className={s.mainCol}>
          {unknown && (
            <section className={cx2(s.verdict, s.vUnknown)} aria-labelledby="v-h">
              <TriangleAlert size={24} aria-hidden />
              <div>
                <h2 id="v-h" className={s.verdictTitle}>{t('pay.rs.unknownMsg')}</h2>
                <p>{t('pay.rs.unknownBody')}</p>
                <p className={s.sub}>{t('pay.rs.reference')}: <span className="mono">{result.reference}</span></p>
                <div className={s.actions}>
                  <Button variant="primary" loading={checking} onClick={() => void check()}>{t('pay.rs.check')}</Button>
                  <Button variant="secondary" loading={retrying} onClick={() => void retrySafely()}>{t('pay.rs.retrySafe')}</Button>
                </div>
                <p className={s.fine}>{t('pay.rs.retrySafeNote')}</p>
                {note && <p className={s.noteLine}>{note}</p>}
              </div>
            </section>
          )}
          {pending && (
            <section className={cx2(s.verdict, s.vPending)} aria-labelledby="v-h">
              <Clock3 size={24} aria-hidden />
              <div>
                <h2 id="v-h" className={s.verdictTitle}>{result.message}</h2>
                <p>{t('pay.rs.pendingBody')}</p>
                <div className={s.actions}><Button variant="secondary" loading={checking} onClick={() => void check()}>{t('pay.rs.check')}</Button></div>
                {note && <p className={s.noteLine}>{note}</p>}
              </div>
            </section>
          )}
          {failed && (
            <section className={cx2(s.verdict, s.vFailed)} aria-labelledby="v-h" role="alert">
              <CircleAlert size={24} aria-hidden />
              <div>
                <h2 id="v-h" className={s.verdictTitle}>{result.failureReason ?? result.message}</h2>
                {!/did not move/i.test(result.failureReason ?? result.message) && <p>{t('pay.rs.failedMoney')}</p>}
                <h3 className={s.miniTitle}>{t('pay.rs.whatToDo')}</h3>
                <p>{t('pay.rs.failedDo')}</p>
                <div className={s.actions}><Button variant="primary" onClick={tryAgain}>{t('pay.rs.tryAgain')}</Button><Button variant="secondary" onClick={change}>{t('pay.rs.editDetails')}</Button></div>
              </div>
            </section>
          )}

          <section className={cx2(s.receipt, 'receipt-sheet')} aria-labelledby="rc-h" id="receipt" data-print-area>
            {ok && <Rosette place="receipt" variant="field" draw opacity={0.1} className={s.receiptMark} />}
            {!ok && <Rosette place="receipt" variant="field" opacity={0.06} className={s.receiptMark} />}
            <div className={s.receiptBody}>
              <h2 id="rc-h" className={s.receiptKicker}>{ok && <CheckCircle2 size={18} aria-hidden className={s.okIcon} />}{t('pay.rs.receipt')} · <span className="mono">{result.reference}</span></h2>
              <p className={cx2(s.receiptAmount, ok && s.settleDrop)}><Money minor={req.amountMinor} size="balance" alwaysShow /></p>
              <p className={s.receiptTo}>{t('pay.sum.to')}: <b>{q.recipient.name}</b></p>
              <dl className={s.rows}>
                <Row label={t('pay.rv.from')}>{accounts.data?.find((a) => a.id === req.fromAccountId)?.name ?? req.fromAccountId}</Row>
                <Row label={t('pay.rv.bank')}>{q.recipient.bank}<span className={s.acct}><span className="mono">{q.recipient.account}</span></span></Row>
                <Row label={t('pay.rv.rail')}>{q.railName}</Row>
                <Row label={t('pay.rv.fee')}>{q.feeMinor ? <Money minor={q.feeMinor} /> : t('pay.rail.noFee')}</Row>
                <Row label={t('pay.rv.total')}><Money minor={q.totalDebitMinor} alwaysShow /></Row>
                {req.purpose && <Row label={t('pay.rv.purpose')}>{req.purpose}</Row>}
                {req.note && <Row label={t('pay.rv.reference')}>{req.note}</Row>}
                <Row label={t('pay.rs.at')}>{formatDateTime(result.at)}</Row>
                {ok && <Row label={t('pay.rs.balanceNow')} strong><Money minor={balance} size="lead" settle alwaysShow /></Row>}
              </dl>
              <p className={s.fine}>{t('pay.rs.demoReceipt')}</p>
            </div>
          </section>

          <div className={cx2(s.actions, 'no-print')}>
            <Button variant="secondary" icon={<Copy size={16} aria-hidden />} onClick={() => void share()}>{t('pay.rs.share')}</Button>
            <Button variant="secondary" icon={<Printer size={16} aria-hidden />} onClick={() => window.print()}>{t('pay.rs.print')}</Button>
            {result.transactionId && !failed && <LinkButton to={paths.accounts.receipt(result.transactionId)} variant="quiet">{t('pay.rs.viewActivity')}</LinkButton>}
          </div>
        </div>
        <aside className={cx2(s.sideCol, 'no-print')}>
          {(ok || pending) && draft.oneOff && <SavePayee draft={draft} />}
          {(ok || pending) && draft.unsavedBill && <SaveBill draft={draft} />}
          <div className={s.sideActions}>
            <Button variant="primary" onClick={() => { flow.clear(); void navigate(paths.pay.hub()); }}>{t('pay.rs.done')}</Button>
            {!unknown && <Button variant="secondary" onClick={() => done(paths.pay.transfer())}>{t('pay.rs.sendAnother')}</Button>}
          </div>
        </aside>
      </div>
    </div>
  );
}

const cx2 = (...a: (string | false | undefined)[]) => a.filter(Boolean).join(' ');

function SavePayee({ draft }: { draft: Draft }) {
  const t = useT(); const repo = useRepo(); const toast = useToast();
  const o = draft.oneOff!;
  const [nick, setNick] = useState(o.name.split(' ')[0] ?? o.name);
  const [state, setState] = useState<'idle' | 'busy' | 'done'>('idle');
  const [err, setErr] = useState('');
  if (state === 'done') return <section className={s.saveBox} role="status"><p><CheckCircle2 size={16} aria-hidden className={s.okIcon} /> {t('pay.rs.saved', { nickname: nick })}</p></section>;
  const save = async () => {
    if (!nick.trim()) { setErr(t('pay.f.nicknameReq')); return; }
    setState('busy'); setErr('');
    try { await repo.createPayee({ name: o.name, nickname: nick.trim(), bankName: o.bankName, branch: o.branch, accountNumber: o.accountNumber }); setState('done'); toast.push({ title: t('pay.pe.added', { name: nick.trim() }), tone: 'success' }); }
    catch (e) { setErr(describeError(e).detail); setState('idle'); }
  };
  return (
    <section className={s.saveBox} aria-labelledby="sp-h">
      <h2 id="sp-h" className={s.sideTitle}>{t('pay.rs.savePayee', { name: o.name })}</h2>
      <p className={s.sub}>{t('pay.rs.savePayeeNote')}</p>
      <Field label={t('pay.f.nickname')} error={err || undefined}><Input value={nick} onChange={(e) => setNick(e.target.value)} maxLength={30} autoComplete="off" /></Field>
      <Button variant="secondary" loading={state === 'busy'} onClick={() => void save()}>{t('pay.pe.save')}</Button>
    </section>
  );
}
function SaveBill({ draft }: { draft: Draft }) {
  const t = useT(); const repo = useRepo(); const toast = useToast();
  const b = draft.unsavedBill!;
  const [nick, setNick] = useState(b.billerName);
  const [state, setState] = useState<'idle' | 'busy' | 'done'>('idle');
  const [err, setErr] = useState('');
  if (state === 'done') return <section className={s.saveBox} role="status"><p><CheckCircle2 size={16} aria-hidden className={s.okIcon} /> {t('pay.rs.billSaved')}</p></section>;
  const save = async () => {
    setState('busy'); setErr('');
    try { await repo.createBillAccount({ billerId: b.billerId, nickname: nick.trim(), reference: b.reference, typicalAmountMinor: b.typicalAmountMinor, dueDay: b.dueDay }); setState('done'); toast.push({ title: t('pay.rs.billSaved'), tone: 'success' }); }
    catch (e) { setErr(describeError(e).detail); setState('idle'); }
  };
  return (
    <section className={s.saveBox} aria-labelledby="sb-h">
      <h2 id="sb-h" className={s.sideTitle}>{t('pay.rs.saveBill')}</h2>
      <p className={s.sub}>{t('pay.rs.saveBillNote')}</p>
      <Field label={t('pay.f.nickname')} error={err || undefined}><Input value={nick} onChange={(e) => setNick(e.target.value)} maxLength={30} autoComplete="off" /></Field>
      <Button variant="secondary" loading={state === 'busy'} onClick={() => void save()}>{t('pay.rs.saveBill')}</Button>
    </section>
  );
}

function ScheduledResult({ draft, firstRun }: { draft: Draft; firstRun: string }) {
  const t = useT(); const navigate = useNavigate();
  const meta = useMeta(); const offset = meta.data?.hijriOffsetDays ?? 0;
  return (
    <div className={s.flowPage}>
      <PageHeader title={t('pay.rs.scheduled')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.step.result') }]} />
      <PayStepper current="result" first={draft.kind === 'transfer' ? 'payee' : 'amount'} />
      <div className={s.twoCol}>
        <div className={s.mainCol}>
          <section className={cx2(s.verdict, s.vOk)} aria-labelledby="sc-h">
            <CheckCircle2 size={24} aria-hidden />
            <div>
              <h2 id="sc-h" className={s.verdictTitle}>{t('pay.rs.scheduledLead', { amount: formatMoney(draft.request.amountMinor), name: draft.recipientName })}</h2>
              <p>{t('pay.rs.nothingMoved')}</p>
            </div>
          </section>
          <section className={s.block}>
            <dl className={s.rows}>
              <Row label={t('pay.rs.firstRun')} strong>{formatDateLong(firstRun)} · <span className={s.hijri}><i aria-hidden />{hijriLabel(firstRun, offset)}</span></Row>
              {draft.schedule.mode === 'monthly' && <Row label={t('pay.sch.next')}>{upcomingRuns(firstRun, 3).map((d) => formatDate(d)).join(', ')}</Row>}
            </dl>
          </section>
          <div className={s.actions}>
            <LinkButton to={paths.pay.scheduled()} variant="primary" onClick={() => flow.clear()}>{t('pay.rs.viewScheduled')}</LinkButton>
            <Button variant="secondary" onClick={() => { flow.clear(); void navigate(paths.pay.hub()); }}>{t('pay.rs.done')}</Button>
          </div>
        </div>
      </div>
    </div>
  );
}
