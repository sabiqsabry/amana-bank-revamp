// Send money: step 1 (payee) and step 2 (amount, rail, details, timing). Review, authorise and result live on their own routes.
import { useEffect, useMemo, useRef, useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router';
import { ArrowRight, Star, UserPlus } from 'lucide-react';
import { AmountInput, Button, EmptyState, ErrorState, Field, Input, LoadingRegion, Money, PageHeader, Segmented, Select, SkeletonRows, cx } from '../../design';
import { useMeta, useQuery } from '../../data/query';
import { issueText, arrivalText, keyText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { formatDate, formatDateLong } from '../../domain/dates';
import { hijriLabel } from '../../domain/hijri';
import { formatMoney } from '../../domain/money';
import type { Account, PaymentRequest, Payee, QuoteIssue, RailId } from '../../domain/models';
import { REFERENCE_MAX, arrivalFor, checkAccountNumber, dayOfMonthOf, earliestScheduleDate, initialsOf, railOptions, upcomingRuns, scheduleIssue, validateSchedule, type ScheduleChoice, type ScheduleMode } from '../../domain/pay';
import { limitHeadroom, limitKindForRail, validatePayment } from '../../domain/rules';
import { flow, resumableDraft, useFlow } from './flow';
import { PayStepper, PayeeForm, Row, emptyPayeeForm, payableAccounts, useAccounts, usePayees, useRecentPayees, validatePayeeForm, type PayeeFormErrors, type PayeeFormValue } from './PayParts';
import { OwnTransfer } from './OwnTransfer';
import { useGoToReview } from './usePay';
import s from './pay.module.css';

export default function TransferPage() {
  const [params] = useSearchParams();
  const to = params.get('to');
  return to ? <OwnTransfer key={params.toString()} toParam={to} fromParam={params.get('from')} /> : <SendFlow key={params.toString()} />;
}

type Step = 'payee' | 'amount';

function SendFlow() {
  const t = useT();
  const [params] = useSearchParams();
  const f = useFlow();
  const meta = useMeta(); const accounts = useAccounts(); const payeesQ = usePayees(); const recent = useRecentPayees();
  const banks = useQuery(['banks'], (r) => r.listBanks(), { live: false });
  const purposes = useQuery(['purposes'], (r) => r.listPurposes(), { live: false });
  const rails = useQuery(['rails'], (r) => r.listRails(), { live: false });
  const limits = useQuery(['limits'], (r) => r.getLimits());
  const goReview = useGoToReview();

  // A finished payment must not leak into the next one.
  useEffect(() => { if (f.outcome && !f.resume) flow.clear(); }, []); // eslint-disable-line react-hooks/exhaustive-deps
  const resumed = resumableDraft(f, 'transfer');
  const resumedTo = resumed?.request.to;

  const [step, setStep] = useState<Step>(() => (f.resume === 'payee' ? 'payee' : resumed || params.get('payee') ? 'amount' : 'payee'));
  const [choice, setChoice] = useState<string | 'new' | null>(() => (resumedTo?.type === 'payee' ? resumedTo.id : resumedTo?.type === 'oneOff' ? 'new' : params.get('payee')));
  const [form, setForm] = useState<PayeeFormValue>(() => (resumedTo?.type === 'oneOff' ? { ...emptyPayeeForm, name: resumedTo.name, bankName: resumedTo.bankName, branch: resumedTo.branch, accountNumber: resumedTo.accountNumber } : emptyPayeeForm));
  const [formErrors, setFormErrors] = useState<PayeeFormErrors>({});
  const [choiceError, setChoiceError] = useState('');
  const [q, setQ] = useState('');

  const [fromId, setFromId] = useState<string>(() => resumed?.request.fromAccountId ?? params.get('from') ?? 'acc-sav');
  const [amount, setAmount] = useState<number | null>(() => resumed?.request.amountMinor ?? (params.get('amountMinor') ? Number(params.get('amountMinor')) : null));
  const [railPick, setRailPick] = useState<RailId | null>(() => (resumed?.railPicked ? resumed.request.rail ?? null : null));
  const [purpose, setPurpose] = useState(resumed?.request.purpose ?? '');
  const [note, setNote] = useState(resumed?.request.note ?? '');
  const [schedule, setSchedule] = useState<ScheduleChoice>(resumed?.schedule ?? { mode: 'now', date: null });
  const [submitted, setSubmitted] = useState(false);
  const [serverIssues, setServerIssues] = useState<QuoteIssue[]>([]);
  const [serverError, setServerError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);
  const errorRef = useRef<HTMLDivElement>(null);
  useEffect(() => { flow.setResume(null); }, []);

  const payees = payeesQ.data ?? [];
  const today = meta.data?.today ?? '2026-12-24';
  const time = meta.data?.nowLocal.slice(11, 16) ?? '09:30';
  const offset = meta.data?.hijriOffsetDays ?? 0;
  const payee: Payee | null = choice && choice !== 'new' ? payees.find((p) => p.id === choice) ?? null : null;
  const recipient = choice === 'new' ? { name: form.name.trim(), bankName: form.bankName, isAmana: form.bankName === 'Amãna Bank', account: checkAccountNumber(form.accountNumber).normalized, branch: form.branch } : payee ? { name: payee.name, bankName: payee.bankName, isAmana: payee.isAmana, account: payee.accountNumber, branch: payee.branch } : null;
  const accs = payableAccounts(accounts.data);
  const from: Account | undefined = accs.find((a) => a.id === fromId) ?? accs[0];

  // Rail: Amãna payees use the internal rail; other banks get CEFTS / SLIPS / RTGS with availability for the amount.
  const options = useMemo(() => (rails.data ? railOptions(rails.data, { amountMinor: amount, time }) : []), [rails.data, amount, time]);
  const rec = options.find((o) => o.recommended);
  const picked = options.find((o) => o.rail.id === railPick && o.available);
  const railId: RailId = recipient?.isAmana ? 'AMANA_INTERNAL' : (picked ?? rec)?.rail.id ?? 'CEFTS';
  const rail = rails.data?.find((r) => r.id === railId);

  const issues = useMemo(() => (rail && from && limits.data && amount ? validatePayment({ amountMinor: amount, rail, limits: limits.data, availableMinor: from.availableMinor, minimumBalanceMinor: from.minimumBalanceMinor, balanceMinor: from.balanceMinor }) : []), [rail, from, limits.data, amount]);
  const scheduleIss = scheduleIssue(schedule, today); const scheduleError = scheduleIss ? issueText(t, scheduleIss) : null;
  const fee = rail?.feeMinor ?? 0;
  const total = (amount ?? 0) + fee;
  const kind = rail ? limitKindForRail(rail.id) : 'otherBank';
  const headroom = limits.data ? limitHeadroom(limits.data, kind) : null;
  const shownIssues = [...issues, ...serverIssues.filter((i) => !issues.some((x) => x.code === i.code))];

  const loading = meta.isLoading || accounts.isLoading || payeesQ.isLoading || rails.isLoading || limits.isLoading || banks.isLoading;
  const loadErr = meta.error ?? accounts.error ?? payeesQ.error ?? rails.error ?? limits.error ?? banks.error;
  if (loadErr) return <ErrorState error={loadErr} onRetry={() => { void accounts.refetch(); void payeesQ.refetch(); }} />;
  if (loading || !from) return <><PageHeader title={t('pay.tr.title')} /><LoadingRegion><SkeletonRows rows={4} cols={2} /></LoadingRegion></>;

  const toPayee = () => {
    if (!choice) { setChoiceError(t('pay.payee.required')); return; }
    if (choice === 'new') { const e = validatePayeeForm(form, { needNickname: false }, t); setFormErrors(e); if (Object.keys(e).length) return; }
    setChoiceError(''); setStep('amount'); window.scrollTo?.({ top: 0 });
  };

  const submit = async (e: FormEvent) => {
    e.preventDefault(); setSubmitted(true); setServerIssues([]); setServerError(null);
    if (!recipient || !rail || amount == null || amount <= 0 || issues.length || scheduleError) { requestAnimationFrame(() => (errorRef.current ?? document.getElementById('pay-amount'))?.focus?.()); return; }
    const to: PaymentRequest['to'] = choice === 'new' ? { type: 'oneOff', name: recipient.name, bankName: recipient.bankName, branch: recipient.branch, accountNumber: recipient.account } : { type: 'payee', id: payee!.id };
    const request: PaymentRequest = { fromAccountId: from.id, to, amountMinor: amount, purpose: purpose || undefined, note: note.trim() || undefined, rail: railId };
    setBusy(true);
    const r = await goReview({ kind: 'transfer', request, schedule, recipientName: payee ? payee.nickname : recipient.name, recipientNote: recipient.branch || undefined, oneOff: choice === 'new' ? { name: recipient.name, bankName: recipient.bankName, branch: recipient.branch, accountNumber: recipient.account } : undefined, editPath: paths.pay.transfer(), railPicked: !!picked && !recipient.isAmana, label: `${t('pay.tr.title')}: ${payee ? payee.nickname : recipient.name}` });
    setBusy(false);
    if (r.issues.length) { setServerIssues(r.issues); requestAnimationFrame(() => errorRef.current?.focus()); }
    if (r.error) setServerError(r.error);
  };

  return (
    <div className={s.flowPage}>
      <PageHeader title={t('pay.tr.title')} lead={t('pay.tr.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.tr.title') }]} />
      <PayStepper current={step} />
      {step === 'payee' ? (
        <div className={s.twoCol}>
        <PayeeStep payees={payees} recentIds={(recent.data ?? []).map((x) => x.payeeId)} q={q} setQ={setQ} choice={choice} setChoice={(c) => { setChoice(c); setChoiceError(''); }} form={form} setForm={setForm} formErrors={formErrors} banks={banks.data ?? []} error={choiceError} onNext={toPayee} />
          <aside className={s.sideCol} aria-label={t('pay.side.title')}>
            <h2 className={s.blockTitle}>{t('pay.side.title')}</h2>
            <ol className={s.nextList}>
              <li>{t('pay.side.1')}</li><li>{t('pay.side.2')}</li><li>{t('pay.side.3')}</li><li>{t('pay.side.4')}</li>
            </ol>
            {limits.data && <p className={s.sub}>{t('pay.side.limit')} <Money minor={limitHeadroom(limits.data, 'otherBank').remainingMinor} size="body" /></p>}
          </aside>
        </div>
      ) : (
        <form className={s.twoCol} onSubmit={(e) => void submit(e)} noValidate aria-label={t('pay.am.heading')}>
          <div className={s.mainCol}>
            <section className={s.block} aria-labelledby="h-amount">
              <h2 id="h-amount" className={s.blockTitle}>{t('pay.am.heading')}</h2>
              <Field label={t('pay.am.from')}>
                <Select value={from.id} onChange={(e) => { setFromId(e.target.value); setServerIssues([]); }}>
                  {accs.map((a) => <option key={a.id} value={a.id}>{a.name} · {`••••${a.number.slice(-4)}`}</option>)}
                </Select>
              </Field>
              <p className={s.availLine}>{t('pay.am.available', { amount: '' })}<Money minor={from.availableMinor} size="body" /></p>
              <Field label={t('pay.am.amount')} required error={submitted && amount == null ? t('pay.am.enter') : undefined}>
                <AmountInput valueMinor={amount} onChange={(m) => { setAmount(m); setServerIssues([]); }} name="amount" />
              </Field>
              {shownIssues.length > 0 && (submitted || serverIssues.length > 0 || (amount ?? 0) > 0) && (
                <div ref={errorRef} tabIndex={-1} role="alert" className={s.issueBox}>
                  <p className={s.issueTitle}>{t('pay.am.errorSummary')}</p>
                  <ul>{shownIssues.map((i) => <li key={i.code}>{issueText(t, i)}</li>)}</ul>
                  <p className={s.issueKeep}>{t('pay.am.errorKeep')}</p>
                </div>
              )}
              {serverError != null && <ErrorState error={serverError} compact />}
              {amount != null && amount > 0 && rail && (
                <dl className={s.calc} aria-label={t('pay.sum.title')}>
                  <Row label={t('pay.am.fee')}>{fee === 0 ? t('pay.rail.noFee') : <Money minor={fee} />}</Row>
                  <Row label={t('pay.am.total')}><Money minor={total} /></Row>
                  <Row label={t('pay.am.after')}><span className={cx(from.balanceMinor - total < 0 && s.neg)}><Money minor={from.balanceMinor - total} /></span></Row>
                  {headroom && <Row label={t('pay.am.limitLeft')}><Money minor={Math.max(0, headroom.remainingMinor - amount)} /></Row>}
                </dl>
              )}
            </section>

            <section className={s.block} aria-labelledby="h-rail">
              <h2 id="h-rail" className={s.blockTitle}>{t('pay.rail.heading')}</h2>
              {recipient?.isAmana ? (
                <div className={s.railFixed}><b>{t('pay.rail.amana')}</b><span>{t('pay.rail.amanaNote')}</span></div>
              ) : (
                <>
                  <p className={s.blockLead}>{t('pay.rail.lead')}</p>
                  <div role="radiogroup" aria-label={t('pay.rail.label')} className={s.rails}>
                    {options.map((o) => {
                      const on = o.rail.id === railId;
                      return (
                        <label key={o.rail.id} className={cx(s.railOpt, on && s.railOn, !o.available && s.railOff)}>
                          <input type="radio" name="rail" value={o.rail.id} checked={on} disabled={!o.available} onChange={() => setRailPick(o.rail.id)} />
                          <span className={s.railHead}>
                            <b>{o.rail.name}</b>
                            {o.recommended && <span className={s.tag}>{t('pay.rail.recommended')}</span>}
                            <span className={s.railFee}>{o.rail.feeMinor ? t('pay.rail.fee', { amount: formatMoney(o.rail.feeMinor) }) : t('pay.rail.noFee')}</span>
                          </span>
                          <span className={s.railLine}>{t('pay.rail.arrives', { when: arrivalText(t, o.arrival) })}{o.rail.cutoff ? ` · ${t('pay.rail.cutoff', { time: o.rail.cutoff })}` : ''}</span>
                          <span className={s.railLine}>{keyText(t, o.limitsKey, o.limitsParams, o.limitsText)}</span>
                          {!o.available && <span className={s.railWhy}>{keyText(t, o.reasonKey, o.reasonParams, o.reason)}</span>}
                        </label>
                      );
                    })}
                  </div>
                  <p className={s.fine}>{t('pay.rail.demoNote')}</p>
                </>
              )}
            </section>

            <section className={s.block} aria-labelledby="h-details">
              <h2 id="h-details" className={s.blockTitle}>{t('pay.rv.purpose')} / {t('pay.rv.reference')}</h2>
              <div className={s.formGrid}>
                <Field label={t('pay.d.purpose')} hint={t('pay.d.purposeHint')} optionalText={t('pay.f.optional')}>
                  <Select value={purpose} onChange={(e) => setPurpose(e.target.value)}>
                    <option value="" />
                    {(purposes.data ?? []).map((p) => <option key={p} value={p}>{p}</option>)}
                  </Select>
                </Field>
                <Field label={t('pay.d.reference')} hint={t('pay.d.referenceHint', { max: REFERENCE_MAX })} optionalText={t('pay.f.optional')}>
                  <Input value={note} onChange={(e) => setNote(e.target.value.slice(0, REFERENCE_MAX))} maxLength={REFERENCE_MAX} autoComplete="off" />
                </Field>
              </div>
            </section>

            <ScheduleBlock schedule={schedule} setSchedule={setSchedule} today={today} offset={offset} error={submitted ? scheduleError : null} />

            <div className={s.actions}>
              <Button type="button" variant="quiet" onClick={() => setStep('payee')}>{t('pay.rv.editPayee')}</Button>
              <Button type="submit" variant="primary" size="lg" loading={busy} iconAfter={<ArrowRight size={18} aria-hidden />}>{t('pay.continueReview')}</Button>
            </div>
          </div>

          <aside className={s.sideCol} aria-label={t('pay.sum.title')}>
            <h2 className={s.sideTitle}>{t('pay.sum.title')}</h2>
            <dl className={s.sumList}>
              <Row label={t('pay.sum.to')}>{recipient ? <><b>{payee?.nickname ?? recipient.name}</b><br /><span className={s.sub}>{recipient.bankName}{recipient.branch ? `, ${recipient.branch}` : ''}</span></> : t('pay.sum.none')}</Row>
              <Row label={t('pay.sum.from')}>{from.name}</Row>
              <Row label={t('pay.sum.amount')}>{amount ? <Money minor={amount} size="lead" alwaysShow /> : '–'}</Row>
              <Row label={t('pay.sum.rail')}>{rail?.name ?? '–'}{rail && <><br /><span className={s.sub}>{arrivalText(t, arrivalFor(rail, time))}</span></>}</Row>
            </dl>
          </aside>
        </form>
      )}
    </div>
  );
}

function ScheduleBlock({ schedule, setSchedule, today, offset, error }: { schedule: ScheduleChoice; setSchedule: (c: ScheduleChoice) => void; today: string; offset: number; error: string | null }) {
  const t = useT();
  const min = earliestScheduleDate(today);
  const setMode = (mode: ScheduleMode) => setSchedule({ mode, date: mode === 'now' ? null : schedule.date ?? min });
  const runs = schedule.mode === 'monthly' && schedule.date && !validateSchedule(schedule, today) ? upcomingRuns(schedule.date, 3) : [];
  return (
    <section className={s.block} aria-labelledby="h-when">
      <h2 id="h-when" className={s.blockTitle}>{t('pay.sch.heading')}</h2>
      <Segmented label={t('pay.sch.label')} value={schedule.mode} onChange={setMode} options={[{ value: 'now', label: t('pay.sch.now') }, { value: 'later', label: t('pay.sch.later') }, { value: 'monthly', label: t('pay.sch.monthly') }]} />
      {schedule.mode !== 'now' && (
        <div className={s.schedBody}>
          <Field label={schedule.mode === 'later' ? t('pay.sch.date') : t('pay.sch.firstDate')} required error={error ?? undefined} hint={schedule.mode === 'later' ? t('pay.sch.hintLater') : schedule.date ? t('pay.sch.hintMonthly', { day: dayOfMonthOf(schedule.date) }) : undefined}>
            <Input type="date" min={min} value={schedule.date ?? ''} onChange={(e) => setSchedule({ ...schedule, date: e.target.value || null })} />
          </Field>
          {schedule.date && !validateSchedule(schedule, today) && <p className={s.hijriLine}><i aria-hidden />{formatDateLong(schedule.date)} · {hijriLabel(schedule.date, offset)}</p>}
          {runs.length > 0 && <p className={s.fine}>{t('pay.sch.next')}: {runs.map((d) => formatDate(d)).join(', ')}</p>}
        </div>
      )}
    </section>
  );
}

interface PayeeStepProps {
  payees: Payee[]; recentIds: string[]; q: string; setQ: (v: string) => void; choice: string | null; setChoice: (c: string) => void;
  form: PayeeFormValue; setForm: (v: PayeeFormValue) => void; formErrors: PayeeFormErrors; banks: string[]; error: string; onNext: () => void;
}
function PayeeStep({ payees, recentIds, q, setQ, choice, setChoice, form, setForm, formErrors, banks, error, onNext }: PayeeStepProps) {
  const t = useT();
  const needle = q.trim().toLowerCase();
  const match = (p: Payee) => !needle || [p.name, p.nickname, p.bankName, p.accountNumber, p.branch].join(' ').toLowerCase().includes(needle.replace(/\s/g, '')) || [p.name, p.nickname, p.bankName].join(' ').toLowerCase().includes(needle);
  const list = payees.filter(match);
  const recent = recentIds.map((id) => list.find((p) => p.id === id)).filter((p): p is Payee => !!p).slice(0, 3);
  const rest = list.filter((p) => !recent.includes(p));
  const row = (p: Payee) => (
    <li key={p.id}>
      <label className={cx(s.choice, choice === p.id && s.choiceOn)}>
        <input type="radio" name="payee" value={p.id} checked={choice === p.id} onChange={() => setChoice(p.id)} />
        <span className={s.avatar} aria-hidden>{initialsOf(p.name)}</span>
        <span className={s.choiceText}>
          <span className={s.choiceTitle}>{p.nickname}{p.favourite && <Star size={14} aria-label={t('pay.payee.favourite')} className={s.star} />}</span>
          <span className={s.sub}>{p.name !== p.nickname ? `${p.name} · ` : ''}{p.bankName} · ••••{p.accountNumber.slice(-4)}</span>
        </span>
      </label>
    </li>
  );
  return (
    <div className={s.payeeStep}>
      <section className={s.block} aria-labelledby="h-payee">
        <h2 id="h-payee" className={s.blockTitle}>{t('pay.payee.heading')}</h2>
        <Field label={t('pay.payee.search')} hint={t('pay.payee.searchHint')}>
          <Input type="search" value={q} onChange={(e) => setQ(e.target.value)} autoComplete="off" />
        </Field>
        <fieldset className={s.choices} aria-describedby={error ? 'payee-err' : undefined}>
          <legend className="sr-only">{t('pay.payee.group')}</legend>
          {recent.length > 0 && <><h3 className={s.groupLabel}>{t('pay.payee.recent')}</h3><ul>{recent.map(row)}</ul></>}
          {rest.length > 0 && <><h3 className={s.groupLabel}>{t('pay.payee.all')}</h3><ul>{rest.map(row)}</ul></>}
          {list.length === 0 && needle && <p className={s.noMatch} role="status"><b>{t('pay.payee.noMatch', { q })}</b> {t('pay.payee.noMatchBody')}</p>}
          <h3 className={s.groupLabel}>{t('pay.payee.new')}</h3>
          <ul>
            <li>
              <label className={cx(s.choice, choice === 'new' && s.choiceOn)}>
                <input type="radio" name="payee" value="new" checked={choice === 'new'} onChange={() => setChoice('new')} />
                <span className={cx(s.avatar, s.avatarNew)} aria-hidden><UserPlus size={18} /></span>
                <span className={s.choiceText}><span className={s.choiceTitle}>{t('pay.payee.new')}</span><span className={s.sub}>{t('pay.payee.newNote')}</span></span>
              </label>
            </li>
          </ul>
        </fieldset>
        {choice === 'new' && <div className={s.newForm}><PayeeForm value={form} onChange={setForm} errors={formErrors} banks={banks} payees={payees} /></div>}
        {error && <p id="payee-err" role="alert" className={s.errLine}>{error}</p>}
        <div className={s.actions}><Button variant="primary" size="lg" onClick={onNext} iconAfter={<ArrowRight size={18} aria-hidden />}>{t('pay.payee.continue')}</Button></div>
      </section>
      {payees.length === 0 && choice !== 'new' && <EmptyState compact title={t('pay.hub.noPayees')}>{t('pay.hub.noPayeesBody')}</EmptyState>}
    </div>
  );
}
