// Scheduled and recurring payments: next run in Gregorian and Hijri, pause / resume / cancel, edit.
import { useState, type FormEvent } from 'react';
import { CalendarClock, Pause, Pencil, Play, Plus, X } from 'lucide-react';
import { AmountInput, Button, Dialog, EmptyState, ErrorState, Field, Input, LinkButton, LoadingRegion, Money, PageHeader, SkeletonRows, Table, useToast, type Column } from '../../design';
import { useRepo } from '../../data/context';
import { describeError } from '../../data/errors';
import { useMeta, useQuery } from '../../data/query';
import { useT } from '../../i18n';
import { paths } from '../../app/routes';
import { addDays, formatDate, formatDateLong, formatMonth } from '../../domain/dates';
import { hijriLabel } from '../../domain/hijri';
import { formatMoney } from '../../domain/money';
import type { Scheduled } from '../../domain/models';
import { isOneOff } from '../../domain/pay';
import { useAccounts } from './PayParts';
import s from './pay.module.css';

export default function ScheduledPage() {
  const t = useT(); const repo = useRepo(); const toast = useToast();
  const meta = useMeta(); const accounts = useAccounts();
  const sched = useQuery(['scheduled'], (r) => r.listScheduled());
  const payees = useQuery(['payees'], (r) => r.listPayees());
  const bills = useQuery(['billAccounts'], (r) => r.listBillAccounts());
  const pots = useQuery(['pots'], (r) => r.listPots());
  const [editing, setEditing] = useState<Scheduled | null>(null);
  const [cancelling, setCancelling] = useState<Scheduled | null>(null);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [formName, setFormName] = useState(''); const [formAmount, setFormAmount] = useState<number | null>(null); const [formDay, setFormDay] = useState('');
  const [formErr, setFormErr] = useState<Record<string, string>>({}); const [saving, setSaving] = useState(false); const [dialogErr, setDialogErr] = useState('');

  const loadErr = sched.error ?? meta.error;
  if (loadErr) return <ErrorState error={loadErr} onRetry={() => void sched.refetch()} />;
  if (sched.isLoading || meta.isLoading || !meta.data) return <><PageHeader title={t('pay.sc.title')} /><LoadingRegion><SkeletonRows rows={6} cols={4} /></LoadingRegion></>;

  const today = meta.data.today; const offset = meta.data.hijriOffsetDays;
  const items = [...(sched.data ?? [])].sort((a, b) => Number(a.status === 'paused') - Number(b.status === 'paused') || a.nextRunOn.localeCompare(b.nextRunOn));
  const accName = (id: string) => accounts.data?.find((a) => a.id === id)?.name ?? id;
  const target = (x: Scheduled): string => {
    switch (x.to.type) {
      case 'payee': return payees.data?.find((p) => p.id === x.to.id)?.nickname ?? '';
      case 'account': return accounts.data?.find((a) => a.id === x.to.id)?.name ?? '';
      case 'pot': return pots.data?.find((p) => p.id === x.to.id)?.name ?? '';
      case 'billAccount': return bills.data?.find((b) => b.id === x.to.id)?.nickname ?? '';
      default: return '';
    }
  };
  const horizon = addDays(today, 30);
  const soon = items.filter((x) => x.status === 'active' && x.nextRunOn <= horizon);
  const soonFixed = soon.filter((x) => !x.amountIsVariable).reduce((n, x) => n + x.amountMinor, 0);

  const setStatus = async (x: Scheduled, status: 'active' | 'paused') => {
    setBusyId(x.id);
    try { await repo.updateScheduled(x.id, { status }); toast.push({ title: t(status === 'paused' ? 'pay.sc.pausedToast' : 'pay.sc.resumedToast', { name: x.name }), tone: 'success' }); }
    catch (e) { toast.push({ title: describeError(e).title, body: describeError(e).detail, tone: 'error' }); }
    finally { setBusyId(null); }
  };
  const doCancel = async () => {
    if (!cancelling) return; const x = cancelling; setDialogErr('');
    try { await repo.deleteScheduled(x.id); setCancelling(null); toast.push({ title: t('pay.sc.cancelledToast', { name: x.name }), tone: 'info' }); }
    catch (e) { setDialogErr(describeError(e).detail); }
  };
  const openEdit = (x: Scheduled) => { setEditing(x); setFormName(x.name); setFormAmount(x.amountMinor); setFormDay(String(x.dayOfMonth)); setFormErr({}); setDialogErr(''); };
  const locked = (x: Scheduled) => x.kind === 'financing' || x.amountIsVariable;
  const save = async (e: FormEvent) => {
    e.preventDefault(); if (!editing) return;
    const errs: Record<string, string> = {}; const day = Number(formDay);
    if (!formName.trim()) errs.name = t('pay.sc.nameReq');
    if (!formAmount || formAmount <= 0) errs.amount = t('pay.am.enter');
    if (!Number.isInteger(day) || day < 1 || day > 31) errs.day = t('pay.sc.dayReq');
    setFormErr(errs); if (Object.keys(errs).length) return;
    setSaving(true); setDialogErr('');
    try {
      await repo.updateScheduled(editing.id, { name: formName.trim(), amountMinor: locked(editing) ? editing.amountMinor : formAmount!, ...(day !== editing.dayOfMonth ? { dayOfMonth: day } : {}) });
      setEditing(null); toast.push({ title: t('pay.sc.saved'), tone: 'success' });
    } catch (err) { setDialogErr(describeError(err).detail); } finally { setSaving(false); }
  };

  const columns: Column<Scheduled>[] = [
    { id: 'name', header: t('pay.sc.name'), primary: true, cell: (x) => (
      <span className={s.schName}><b>{x.name}</b>
        <span className={s.sub}>{[x.fromAccountId && `${t('pay.sc.from')} ${accName(x.fromAccountId)}`, target(x) && `→ ${target(x)}`].filter(Boolean).join(' ')}</span>
        <span className={s.sub}>{isOneOff(x) ? t('pay.sc.oneOff') : t('pay.sc.monthlyOn', { day: x.dayOfMonth })}{x.amountIsVariable ? ` · ${t('pay.sc.variable')}` : ''}</span>
      </span>
    ) },
    { id: 'next', header: t('pay.sc.nextRun'), label: t('pay.sc.nextRun'), cell: (x) => x.status === 'paused' ? <span className={s.pausedText}>{t('pay.sc.paused')}</span> : (
      <span className={s.nextRun}><span>{formatDateLong(x.nextRunOn)}</span><span className={s.hijri}><i aria-hidden />{hijriLabel(x.nextRunOn, offset)}</span></span>
    ) },
    { id: 'amount', header: t('pay.sc.amount'), label: t('pay.sc.amount'), align: 'end', cell: (x) => <Money minor={x.amountMinor} sign="never" /> },
    { id: 'status', header: t('pay.sc.status'), label: t('pay.sc.status'), hideBelow: 'md', cell: (x) => (
      <span className={s.schStatus}><b className={x.status === 'paused' ? s.pausedText : s.activeText}>{x.status === 'paused' ? t('pay.sc.paused') : t('pay.sc.active')}</b>
        {x.lastRun && <span className={s.sub}>{t('pay.sc.lastRun', { date: formatDate(x.lastRun.date), status: x.lastRun.status })}</span>}
        {x.note && !isOneOff(x) && <span className={s.sub}>{x.note}</span>}</span>
    ) },
    { id: 'actions', header: <span className="sr-only">{t('pay.sc.actions')}</span>, label: t('pay.sc.actions'), align: 'end', cell: (x) => (
      <span className={s.rowBtns}>
        <Button size="sm" variant="quiet" loading={busyId === x.id} icon={x.status === 'paused' ? <Play size={14} aria-hidden /> : <Pause size={14} aria-hidden />} onClick={() => void setStatus(x, x.status === 'paused' ? 'active' : 'paused')} aria-label={`${x.status === 'paused' ? t('pay.sc.resume') : t('pay.sc.pause')}: ${x.name}`}>{x.status === 'paused' ? t('pay.sc.resume') : t('pay.sc.pause')}</Button>
        <Button size="sm" variant="quiet" icon={<Pencil size={14} aria-hidden />} onClick={() => openEdit(x)} aria-label={`${t('pay.sc.edit')}: ${x.name}`}>{t('pay.sc.edit')}</Button>
        <Button size="sm" variant="quiet" icon={<X size={14} aria-hidden />} onClick={() => { setDialogErr(''); setCancelling(x); }} aria-label={`${t('pay.sc.cancel')}: ${x.name}`}>{t('pay.sc.cancel')}</Button>
      </span>
    ) },
  ];

  return (
    <div className={s.schedPage}>
      <PageHeader title={t('pay.sc.title')} lead={t('pay.sc.lead')} breadcrumb={[{ label: t('pay.title'), to: paths.pay.hub() }, { label: t('pay.sc.title') }]} actions={<LinkButton to={paths.pay.transfer()} variant="secondary" icon={<Plus size={16} aria-hidden />}>{t('pay.sc.new')}</LinkButton>} />
      {items.length > 0 && (
        <p className={s.schedSummary}><CalendarClock size={18} aria-hidden /><span><b>{t('pay.sc.summary', { n: soon.length })}</b>. {t('pay.sc.summaryAmount', { amount: formatMoney(soonFixed) })} <span className={s.sub}>{formatMonth(today.slice(0, 7))}</span></span></p>
      )}
      {items.length === 0
        ? <EmptyState title={t('pay.sc.emptyTitle')} action={<LinkButton to={paths.pay.transfer()} variant="primary">{t('pay.tr.title')}</LinkButton>}>{t('pay.sc.emptyBody')}</EmptyState>
        : <Table caption={t('pay.sc.caption')} columns={columns} rows={items} getRowId={(x) => x.id} rowClassName={(x) => (x.status === 'paused' ? s.pausedRow : undefined)} />}

      <Dialog open={!!editing} onClose={() => setEditing(null)} title={t('pay.sc.editTitle', { name: editing?.name ?? '' })}>
        {editing && (
          <form className={s.editForm} onSubmit={(e) => void save(e)} noValidate>
            <Field label={t('pay.sc.fName')} required error={formErr.name}><Input value={formName} onChange={(e) => setFormName(e.target.value)} maxLength={60} autoComplete="off" /></Field>
            <Field label={t('pay.sc.fAmount')} required error={formErr.amount} hint={locked(editing) ? (editing.amountIsVariable ? t('pay.sc.variable') : t('pay.sc.fixedByContract')) : undefined}>
              <AmountInput valueMinor={formAmount} onChange={(m) => setFormAmount(m)} disabled={locked(editing)} />
            </Field>
            <Field label={t('pay.sc.fDay')} required error={formErr.day} hint={t('pay.sc.fDayHint')}><Input value={formDay} onChange={(e) => setFormDay(e.target.value.replace(/\D/g, '').slice(0, 2))} inputMode="numeric" className={s.dayInput} /></Field>
            {dialogErr && <p role="alert" className={s.errLine}>{dialogErr}</p>}
            <div className={s.actions}><Button variant="quiet" onClick={() => setEditing(null)}>{t('common.cancel')}</Button><Button type="submit" variant="primary" loading={saving}>{t('common.save')}</Button></div>
          </form>
        )}
      </Dialog>
      <Dialog open={!!cancelling} onClose={() => setCancelling(null)} alert title={t('pay.sc.cancelTitle', { name: cancelling?.name ?? '' })} description={t('pay.sc.cancelBody')}
        actions={<><Button variant="quiet" onClick={() => setCancelling(null)}>{t('pay.sc.keep')}</Button><Button variant="destructive" onClick={() => void doCancel()}>{t('pay.sc.cancel')}</Button></>}>
        {dialogErr && <p role="alert" className={s.errLine}>{dialogErr}</p>}
      </Dialog>
    </div>
  );
}
