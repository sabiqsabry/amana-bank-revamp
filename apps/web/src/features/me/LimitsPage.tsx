import { useEffect, useState } from 'react';
import { Gauge } from 'lucide-react';
import { AmountInput, Button, Dialog, Field, Input, LinkButton, Money, PageHeader, Segmented, SectionHeader, Table, useToast, type Column } from '../../design';
import { useQuery } from '../../data/query';
import { useRepo } from '../../data/context';
import { describeError } from '../../data/errors';
import { paths } from '../../app/routes';
import { addDays } from '../../domain/dates';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { LimitSet } from '../../domain/models';
import type { LimitKind } from '../../domain/rules';
import { useI18n, type StringKey } from '../../i18n';
import { Async, Note } from './parts';
import { DEMO_OTP, checkTemporaryIncrease, checkUserLimit } from './logic/limits';
import s from './Me.module.css';

const KINDS: { kind: LimitKind; label: StringKey }[] = [
  { kind: 'ownAccount', label: 'lim.k.own' }, { kind: 'amana', label: 'lim.k.amana' }, { kind: 'otherBank', label: 'lim.k.other' }, { kind: 'bills', label: 'lim.k.bills' }, { kind: 'lankaQr', label: 'lim.k.qr' },
];
interface Row { kind: LimitKind; label: StringKey; set: LimitSet }
/** Temporary increases live for this visit only (module state), like the mock data they change. */
const temps = new Map<LimitKind, { from: number; until: string }>();

export default function LimitsPage() {
  const { t, lang } = useI18n();
  const repo = useRepo();
  const toast = useToast();
  const q = useQuery(['limits'], (r) => r.getLimits());
  const meta = useQuery(['meta'], (r) => r.getMeta());
  const today = meta.data?.today ?? '2026-12-24';
  const [edit, setEdit] = useState<Row | null>(null);
  const [val, setVal] = useState<number | null>(null);
  const [temp, setTemp] = useState<Row | null>(null);
  const [tVal, setTVal] = useState<number | null>(null);
  const [days, setDays] = useState('1');
  const [step, setStep] = useState<'details' | 'otp'>('details');
  const [otp, setOtp] = useState('');
  const [otpErr, setOtpErr] = useState<string | null>(null);
  const [tries, setTries] = useState(3);
  const [busy, setBusy] = useState(false);

  // Return expired temporary increases to the earlier limit.
  useEffect(() => {
    if (!q.data) return;
    for (const [kind, v] of temps) if (v.until < today) { temps.delete(kind); void repo.setUserLimit(kind, v.from); }
  }, [q.data, today, repo]);

  const saveLimit = async () => {
    if (!edit) return; const c = checkUserLimit(val, edit.set);
    if (!c.ok) return;
    setBusy(true);
    try { await repo.setUserLimit(edit.kind, val!); toast.push({ title: t('lim.saved'), body: `${t(edit.label)}: ${formatMoney(val!)}`, tone: 'success' }); setEdit(null); }
    catch (e) { toast.push({ title: describeError(e).title, body: describeError(e).detail, tone: 'error' }); } finally { setBusy(false); }
  };
  const openTemp = (r: Row) => { setTemp(r); setTVal(null); setDays('1'); setStep('details'); setOtp(''); setOtpErr(null); setTries(3); };
  const confirmTemp = async () => {
    if (!temp) return;
    if (otp !== DEMO_OTP) { const left = tries - 1; setTries(left); setOtpErr(left > 0 ? t('lim.otpWrong', { n: left }) : t('lim.otpLocked')); if (left <= 0) setStep('details'); return; }
    setBusy(true);
    try {
      const until = addDays(today, Number(days) - 1);
      const from = temps.get(temp.kind)?.from ?? temp.set.dailyUserMinor;
      await repo.setUserLimit(temp.kind, tVal!); temps.set(temp.kind, { from, until });
      toast.push({ title: t('lim.tempDone'), body: t('lim.tempDoneBody', { kind: t(temp.label), until: formatDate(until, lang) }), tone: 'success' }); setTemp(null);
    } catch (e) { toast.push({ title: describeError(e).title, body: describeError(e).detail, tone: 'error' }); } finally { setBusy(false); }
  };

  const editCheck = edit ? checkUserLimit(val, edit.set) : null;
  const tempCheck = temp ? checkTemporaryIncrease(tVal, temp.set) : null;

  return (
    <div>
      <PageHeader title={t('lim.title')} lead={t('lim.lead')} />
      <Async q={q}>{(l) => {
        const rows: Row[] = KINDS.map((k) => ({ ...k, set: l[k.kind] }));
        const cols: Column<Row>[] = [
          { id: 'k', header: t('lim.col.kind'), label: t('lim.col.kind'), primary: true, cell: (r) => <span style={{ fontWeight: 500 }}>{t(r.label)}</span> },
          { id: 'mine', header: t('lim.col.mine'), label: t('lim.col.mine'), align: 'end', cell: (r) => <><Money minor={r.set.dailyUserMinor} size="body" />{temps.get(r.kind) && <><br /><span className={`${s.tag} ${s.tagWarn}`}>{t('lim.tempTag', { until: formatDate(temps.get(r.kind)!.until, lang) })}</span></>}</> },
          { id: 'max', header: t('lim.col.max'), label: t('lim.col.max'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.set.dailyMaxMinor} size="body" tone="muted" /> },
          { id: 'txn', header: t('lim.col.txn'), label: t('lim.col.txn'), align: 'end', hideBelow: 'md', cell: (r) => <Money minor={r.set.perTxnMaxMinor} size="body" tone="muted" /> },
          { id: 'used', header: t('lim.col.used'), label: t('lim.col.used'), align: 'end', cell: (r) => <Money minor={r.set.usedTodayMinor} size="body" /> },
          { id: 'left', header: t('lim.col.left'), label: t('lim.col.left'), align: 'end', cell: (r) => <Money minor={Math.max(0, Math.min(r.set.dailyUserMinor, r.set.dailyMaxMinor) - r.set.usedTodayMinor)} size="body" /> },
          { id: 'act', header: <span className="sr-only">{t('lim.col.actions')}</span>, label: '', align: 'end', cell: (r) => (
            <span className={s.row} style={{ justifyContent: 'flex-end' }}>
              <Button size="sm" onClick={() => { setEdit(r); setVal(r.set.dailyUserMinor); }}>{t('lim.change')}<span className="sr-only">: {t(r.label)}</span></Button>
              <Button size="sm" variant="quiet" onClick={() => openTemp(r)}>{t('lim.temp')}<span className="sr-only">: {t(r.label)}</span></Button>
            </span>
          ) },
        ];
        return (
          <div className={s.stackWide}>
            <Note title={t('lim.howTitle')}>{t('lim.howBody')}</Note>
            <div className={s.section}>
              <SectionHeader title={t('lim.daily')} note={t('lim.dailyNote')} />
              <Table columns={cols} rows={rows} getRowId={(r) => r.kind} caption={t('lim.daily')} />
            </div>
            <div className={s.section}>
              <SectionHeader title={t('lim.card')} note={t('lim.cardNote')} />
              <dl className={s.dl}>
                <dt>{t('lim.atm')}</dt><dd><Money minor={l.card.atmDailyMaxMinor} size="body" /></dd>
                <dt>{t('lim.pos')}</dt><dd><Money minor={l.card.posDailyMaxMinor} size="body" /></dd>
              </dl>
              <div><LinkButton to={paths.cards()} variant="secondary" icon={<Gauge size={16} aria-hidden />}>{t('lim.cardLink')}</LinkButton></div>
            </div>
            <p className={s.fine}>{l.otherBank.note}</p>
          </div>
        );
      }}</Async>

      <Dialog open={!!edit} onClose={() => setEdit(null)} title={edit ? t('lim.changeTitle', { kind: t(edit.label) }) : ''}
        actions={<><Button variant="secondary" onClick={() => setEdit(null)}>{t('common.cancel')}</Button><Button variant="primary" loading={busy} disabled={!editCheck?.ok} onClick={() => void saveLimit()}>{t('common.save')}</Button></>}>
        {edit && (
          <div className={s.pwWrap}>
            <Field label={t('lim.newDaily')} hint={t('lim.bankMax', { max: formatMoney(edit.set.dailyMaxMinor) })} error={editCheck && !editCheck.ok ? editCheck.message : undefined}><AmountInput valueMinor={val} onChange={(m) => setVal(m)} /></Field>
            {editCheck?.warn && <Note tone="warn">{editCheck.warn}</Note>}
            <p className={s.fine}>{t('lim.usedToday', { used: formatMoney(edit.set.usedTodayMinor) })}</p>
          </div>
        )}
      </Dialog>

      <Dialog open={!!temp} onClose={() => setTemp(null)} title={temp ? t('lim.tempTitle', { kind: t(temp.label) }) : ''} description={step === 'details' ? t('lim.tempLead') : t('lim.otpLead')}
        actions={step === 'details'
          ? <><Button variant="secondary" onClick={() => setTemp(null)}>{t('common.cancel')}</Button><Button variant="primary" disabled={!tempCheck?.ok} onClick={() => { setStep('otp'); setOtp(''); setOtpErr(null); }}>{t('common.continue')}</Button></>
          : <><Button variant="secondary" onClick={() => setStep('details')}>{t('common.back')}</Button><Button variant="primary" loading={busy} disabled={otp.length !== 6} onClick={() => void confirmTemp()}>{t('lim.tempConfirm')}</Button></>}>
        {temp && step === 'details' && (
          <div className={s.pwWrap}>
            <Field label={t('lim.tempAmount')} hint={t('lim.tempHint', { cur: formatMoney(temp.set.dailyUserMinor), max: formatMoney(temp.set.dailyMaxMinor) })} error={tVal != null && tempCheck && !tempCheck.ok ? tempCheck.message : undefined}><AmountInput valueMinor={tVal} onChange={(m) => setTVal(m)} /></Field>
            <Field label={t('lim.tempFor')}><Segmented<string> label={t('lim.tempFor')} value={days} onChange={setDays} options={[{ value: '1', label: t('lim.today') }, { value: '3', label: t('lim.days', { n: 3 }) }, { value: '7', label: t('lim.days', { n: 7 }) }]} /></Field>
            <p className={s.fine}>{t('lim.tempFine')}</p>
          </div>
        )}
        {temp && step === 'otp' && (
          <div className={s.pwWrap}>
            <p>{t('lim.tempSummary', { kind: t(temp.label), amount: formatMoney(tVal ?? 0), until: formatDate(addDays(today, Number(days) - 1), lang) })}</p>
            <Field label={t('auth.otpLabel')} hint={t('lim.otpHint')} error={otpErr}><Input inputMode="numeric" autoComplete="one-time-code" maxLength={6} value={otp} onChange={(e) => { setOtp(e.target.value.replace(/\D/g, '')); setOtpErr(null); }} /></Field>
          </div>
        )}
      </Dialog>
    </div>
  );
}
