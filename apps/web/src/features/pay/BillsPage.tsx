// Pay a bill: saved bills with reminders, the biller directory, a simulated amount lookup, then the shared review / authorise / result pipeline.
import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router';
import { ArrowRight, BellRing, Building2, Search, Trash2 } from 'lucide-react';
import { AmountInput, Button, EmptyState, ErrorState, Field, Input, ListRow, ListRows, LoadingRegion, Money, PageHeader, Segmented, Select, SectionHeader, SkeletonRows, useToast, cx } from '../../design';
import { useRepo } from '../../data/context';
import { describeError } from '../../data/errors';
import { useMeta, useQuery } from '../../data/query';
import { issueText, useT } from '../../i18n';
import { paths } from '../../app/routes';
import { addDays, formatDate, nextOccurrence } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { BillAccount, BillLookup, Biller } from '../../domain/models';
import { flow, resumableDraft, useFlow } from './flow';
import { Row, payableAccounts, useAccounts } from './PayParts';
import { useGoToReview } from './usePay';
import s from './pay.module.css';

const REM_KEY = 'amana.pay.reminders.v1';
type Reminders = Record<string, number>;
function useReminders(): [Reminders, (id: string, days: number) => void] {
  const [r, setR] = useState<Reminders>(() => { try { return JSON.parse(localStorage.getItem(REM_KEY) ?? '{}') as Reminders; } catch { return {}; } });
  const set = (id: string, days: number) => setR((cur) => { const n = { ...cur, [id]: days }; try { localStorage.setItem(REM_KEY, JSON.stringify(n)); } catch { /* ignore */ } return n; });
  return [r, set];
}

export default function BillsPage() {
  const t = useT(); const repo = useRepo(); const toast = useToast();
  const [params] = useSearchParams();
  const f = useFlow();
  const meta = useMeta(); const accounts = useAccounts();
  const billers = useQuery(['billers'], (r) => r.listBillers(), { live: false });
  const saved = useQuery(['billAccounts'], (r) => r.listBillAccounts());
  const goReview = useGoToReview();
  const [reminders, setReminder] = useReminders();

  const resumed = resumableDraft(f, 'bill');
  const [billerId, setBillerId] = useState<string | null>(() => (resumed?.request.to.type === 'biller' ? resumed.request.to.id : null));
  const [savedId, setSavedId] = useState<string | null>(() => (resumed?.request.to.type === 'billAccount' ? resumed.request.to.id : params.get('bill')));
  const [reference, setReference] = useState(() => (resumed?.request.to.type === 'biller' ? resumed.request.to.reference : ''));
  const [lookup, setLookup] = useState<BillLookup | null>(null);
  const [lookingUp, setLookingUp] = useState(false);
  const [lookupError, setLookupError] = useState('');
  const [amount, setAmount] = useState<number | null>(resumed?.request.amountMinor ?? null);
  const [fromId, setFromId] = useState(resumed?.request.fromAccountId ?? 'acc-cur');
  const [q, setQ] = useState('');
  const [cat, setCat] = useState('all');
  const [busy, setBusy] = useState(false);
  const [submitted, setSubmitted] = useState(false);
  const [issues, setIssues] = useState<string[]>([]);
  const [serverError, setServerError] = useState<unknown>(null);

  const list = useMemo(() => billers.data ?? [], [billers.data]); const savedList = saved.data ?? [];
  const savedBill = savedId ? savedList.find((b) => b.id === savedId) ?? null : null;
  const biller = list.find((b) => b.id === (savedBill?.billerId ?? billerId)) ?? null;
  const today = meta.data?.today ?? '2026-12-24';
  const accs = payableAccounts(accounts.data);
  const from = accs.find((a) => a.id === fromId) ?? accs[0];
  const cats = useMemo(() => ['all', ...new Set(list.map((b) => b.category))], [list]);

  const runLookup = async (b: Biller, ref: string, preset?: number | null) => {
    setLookingUp(true); setLookupError(''); setLookup(null);
    try { const l = await repo.lookupBill(b.id, ref); setLookup(l); if (preset == null && l.dueAmountMinor != null) setAmount(l.dueAmountMinor); }
    catch (e) { setLookupError(describeError(e).detail); }
    finally { setLookingUp(false); }
  };
  // Opening with ?bill=<id> or choosing a saved bill looks the amount up straight away.
  useEffect(() => {
    if (savedBill && biller && !lookup && !lookingUp && !lookupError) void runLookup(biller, savedBill.reference, resumed?.request.amountMinor ?? null);
  }, [savedBill?.id, biller?.id]); // eslint-disable-line react-hooks/exhaustive-deps

  if (billers.error || saved.error) return <ErrorState error={billers.error ?? saved.error} onRetry={() => { void billers.refetch(); void saved.refetch(); }} />;
  if (billers.isLoading || saved.isLoading || accounts.isLoading || meta.isLoading) return <><PageHeader title={t('pay.bill.title')} /><LoadingRegion><SkeletonRows rows={5} cols={2} /></LoadingRegion></>;

  const needle = q.trim().toLowerCase();
  const shown = list.filter((b) => (cat === 'all' || b.category === cat) && (!needle || `${b.name} ${b.short} ${b.category}`.toLowerCase().includes(needle)));
  const choose = (b: Biller) => { setBillerId(b.id); setSavedId(null); setReference(''); setLookup(null); setLookupError(''); setAmount(null); setIssues([]); setSubmitted(false); };
  const chooseSaved = (b: BillAccount) => { setSavedId(b.id); setBillerId(b.billerId); setReference(b.reference); setLookup(null); setLookupError(''); setAmount(null); setIssues([]); setSubmitted(false); };
  const clear = () => { setBillerId(null); setSavedId(null); setReference(''); setLookup(null); setAmount(null); setLookupError(''); };

  const submit = async (e: FormEvent) => {
    e.preventDefault(); setSubmitted(true); setIssues([]); setServerError(null);
    if (!biller || !from || !amount || amount <= 0 || (!savedBill && reference.replace(/\s/g, '').length < 6)) return;
    const ref = savedBill?.reference ?? reference.replace(/\s/g, '');
    setBusy(true);
    const to = savedBill ? ({ type: 'billAccount', id: savedBill.id } as const) : ({ type: 'biller', id: biller.id, reference: ref } as const);
    const dueDay = lookup?.dueOn ? Number(lookup.dueOn.slice(8, 10)) : 1;
    const r = await goReview({ kind: 'bill', request: { fromAccountId: from.id, to, amountMinor: amount }, schedule: { mode: 'now', date: null }, recipientName: savedBill ? savedBill.nickname : biller.name, recipientNote: biller.name, unsavedBill: savedBill ? undefined : { billerId: biller.id, reference: ref, typicalAmountMinor: amount, billerName: biller.short, dueDay }, editPath: paths.pay.bills(), railPicked: false, label: `${biller.short} ${savedBill?.nickname ?? ''}`.trim() });
    setBusy(false);
    if (r.issues.length) setIssues(r.issues.map((i) => issueText(t, i)));
    if (r.error) setServerError(r.error);
  };
  const remove = async (b: BillAccount) => {
    try {
      await repo.deleteBillAccount(b.id); if (savedId === b.id) clear();
      toast.push({ title: t('pay.bill.removed', { name: b.nickname }), tone: 'info', action: { label: t('pay.pe.undo'), onClick: () => void repo.createBillAccount({ billerId: b.billerId, nickname: b.nickname, reference: b.reference, typicalAmountMinor: b.typicalAmountMinor, dueDay: b.dueDay }) } });
    } catch (e) { toast.push({ title: describeError(e).title, body: describeError(e).detail, tone: 'error' }); }
  };

  void flow;
  return (
    <div className={s.billsPage}>
      <PageHeader title={t('pay.bill.title')} lead={t('pay.bill.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.bill.title') }]} />
      <div className={s.billsGrid}>
        <section aria-labelledby="bills-saved" className={s.billsSaved}>
          <SectionHeader id="bills-saved" title={t('pay.bill.saved')} note={t('pay.bill.savedNote')} />
          {savedList.length === 0 ? <EmptyState compact title={t('pay.bill.noSavedTitle')}>{t('pay.bill.noSavedBody')}</EmptyState> : (
            <ul className={s.savedList}>
              {savedList.map((b) => {
                const bl = list.find((x) => x.id === b.billerId); const due = nextOccurrence(b.dueDay, today); const days = reminders[b.id] ?? 0;
                return (
                  <li key={b.id} className={cx(s.savedBill, savedId === b.id && s.savedOn)}>
                    <div className={s.savedTop}>
                      <div><p className={s.savedName}>{b.nickname}</p><p className={s.sub}>{bl?.short} · {t('pay.bill.due', { date: formatDate(due) })} · {t('pay.bill.typical', { amount: formatMoney(b.typicalAmountMinor) })}</p></div>
                      <Button size="sm" variant={savedId === b.id ? 'primary' : 'secondary'} onClick={() => chooseSaved(b)} aria-label={`${t('pay.bill.pay')} ${b.nickname}`}>{t('pay.bill.pay')}</Button>
                    </div>
                    <div className={s.savedFoot}>
                      <label className={s.remLabel}><BellRing size={14} aria-hidden /><span className="sr-only">{t('pay.bill.reminder')}: {b.nickname}</span>
                        <Select value={String(days)} onChange={(e) => setReminder(b.id, Number(e.target.value))} aria-label={`${t('pay.bill.reminder')}: ${b.nickname}`} className={s.remSelect}>
                          <option value="0">{t('pay.bill.reminderOff')}</option>
                          {[1, 3, 7].map((n) => <option key={n} value={n}>{t('pay.bill.reminderDays', { n })}</option>)}
                        </Select>
                      </label>
                      <Button size="sm" variant="quiet" icon={<Trash2 size={14} aria-hidden />} onClick={() => void remove(b)} aria-label={`${t('pay.bill.remove')} ${b.nickname}`}>{t('pay.bill.remove')}</Button>
                    </div>
                    {days > 0 && <p className={s.fine}>{t('pay.bill.reminderOn', { n: days, date: formatDate(addDays(due, -days)) })}</p>}
                  </li>
                );
              })}
            </ul>
          )}
        </section>

        <div className={s.billsMain}>
          {!biller ? (
            <section aria-labelledby="bills-dir">
              <SectionHeader id="bills-dir" title={t('pay.bill.directory')} note={t('pay.bill.pickBiller')} />
              <div className={s.dirTools}>
                <Field label={t('pay.bill.search')}><Input type="search" value={q} onChange={(e) => setQ(e.target.value)} leading={<Search size={16} aria-hidden />} autoComplete="off" /></Field>
                <Segmented label={t('pay.bill.category')} value={cat} onChange={setCat} size="sm" options={cats.map((c) => ({ value: c, label: c === 'all' ? t('pay.bill.all') : c }))} />
              </div>
              {shown.length === 0 ? <p className={s.noMatch} role="status">{t('pay.bill.noMatch', { q })}</p> : (
                <ListRows label={t('pay.bill.directory')}>
                  {shown.map((b) => <ListRow key={b.id} onClick={() => choose(b)} leading={<span className={s.billerMark} aria-hidden><Building2 size={18} /></span>} title={b.name} subtitle={`${b.short} · ${b.category}`} />)}
                </ListRows>
              )}
            </section>
          ) : (
            <form onSubmit={(e) => void submit(e)} noValidate className={s.block} aria-labelledby="bills-pay">
              <div className={s.blockHead}><h2 id="bills-pay" className={s.blockTitle}>{t('pay.bill.paying')}: {biller.name}{savedBill ? ` · ${savedBill.nickname}` : ''}</h2><Button size="sm" variant="quiet" onClick={clear}>{t('pay.bill.change')}</Button></div>
              {!savedBill && (
                <div className={s.lookupRow}>
                  <Field label={biller.referenceLabel} hint={biller.referenceHint} required error={submitted && reference.replace(/\s/g, '').length < 6 ? t('pay.bill.ref.err') : lookupError || undefined}>
                    <Input value={reference} onChange={(e) => { setReference(e.target.value); setLookup(null); setLookupError(''); }} inputMode="numeric" autoComplete="off" className="mono" />
                  </Field>
                  <Button variant="secondary" loading={lookingUp} onClick={() => void runLookup(biller, reference, null)} disabled={reference.replace(/\s/g, '').length < 6}>{lookingUp ? t('pay.bill.looking') : t('pay.bill.lookup')}</Button>
                </div>
              )}
              {savedBill && lookingUp && <p role="status" className={s.sub}>{t('pay.bill.looking')}…</p>}
              {savedBill && lookupError && <p role="alert" className={s.errLine}>{lookupError}</p>}
              {lookup && (
                <dl className={s.lookupBox} aria-live="polite">
                  <Row label={t('pay.bill.holder')}>{lookup.accountHolder}</Row>
                  {lookup.dueAmountMinor != null && <Row label={t('pay.bill.amountDue')} strong><Money minor={lookup.dueAmountMinor} size="lead" alwaysShow /></Row>}
                  {lookup.dueOn && <Row label={t('pay.bill.dueOn')}>{formatDate(lookup.dueOn)}</Row>}
                  <p className={s.fine}>{t('pay.bill.payDifferent')}</p>
                </dl>
              )}
              <div className={s.formGrid}>
                <Field label={t('pay.bill.amount')} required error={submitted && !amount ? t('pay.bill.lookFirst') : undefined}>
                  <AmountInput valueMinor={amount} onChange={(m) => { setAmount(m); setIssues([]); }} name="amount" />
                </Field>
                <Field label={t('pay.bill.from')}>
                  <Select value={from?.id ?? ''} onChange={(e) => setFromId(e.target.value)}>{accs.map((a) => <option key={a.id} value={a.id}>{a.name} · ••••{a.number.slice(-4)}</option>)}</Select>
                </Field>
              </div>
              {issues.length > 0 && <div role="alert" className={s.issueBox}><p className={s.issueTitle}>{t('pay.am.errorSummary')}</p><ul>{issues.map((i) => <li key={i}>{i}</li>)}</ul><p className={s.issueKeep}>{t('pay.am.errorKeep')}</p></div>}
              {serverError != null && <ErrorState error={serverError} compact />}
              <div className={s.actions}><Button type="submit" variant="primary" size="lg" loading={busy} iconAfter={<ArrowRight size={18} aria-hidden />}>{t('pay.bill.review')}</Button></div>
            </form>
          )}
        </div>
      </div>
    </div>
  );
}
