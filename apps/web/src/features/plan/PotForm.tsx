// Create or edit a pot's goal. Keeps what the person typed when the repository refuses.
import { useState } from 'react';
import type { Pot, PotInput } from '../../domain/models';
import { describeError, isRepoError } from '../../data/errors';
import { AmountInput, Button, Dialog, ErrorState, Field, Input, Select } from '../../design';
import { useT, type StringKey } from '../../i18n';
import s from './plan.module.css';

const KINDS: { value: Pot['kind']; label: StringKey; hint: StringKey }[] = [
  { value: 'goal', label: 'pl.pf.goal', hint: 'pl.pf.goalHint' }, { value: 'dated', label: 'pl.pf.dated', hint: 'pl.pf.datedHint' },
  { value: 'buffer', label: 'pl.pf.buffer', hint: 'pl.pf.bufferHint' }, { value: 'giving', label: 'pl.pf.giving', hint: 'pl.pf.givingHint' },
];

export function PotForm({ open, onClose, initial, onSave, title, saveLabel }: { open: boolean; onClose: () => void; initial?: Pot; onSave: (i: PotInput) => Promise<unknown>; title: string; saveLabel: string }) {
  const t = useT();
  const [name, setName] = useState(initial?.name ?? '');
  const [kind, setKind] = useState<Pot['kind']>(initial?.kind ?? 'goal');
  const [target, setTarget] = useState<number | null>(initial?.targetMinor ?? null);
  const [date, setDate] = useState(initial?.targetDate ?? '');
  const [monthly, setMonthly] = useState<number | null>(initial?.monthlyPlanMinor ?? null);
  const [day, setDay] = useState(String(initial?.contributionDay ?? 26));
  const [err, setErr] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);
  const field = isRepoError(err) ? err.field : undefined;
  const fe = (f: string) => (field === f && isRepoError(err) ? err.message : undefined);
  const save = async () => {
    setBusy(true); setErr(null);
    try { await onSave({ name, kind, targetMinor: target, targetDate: date || null, monthlyPlanMinor: monthly ?? 0, contributionDay: Number(day) }); onClose(); }
    catch (e) { setErr(e); } finally { setBusy(false); }
  };
  return (
    <Dialog open={open} onClose={onClose} title={title} description={t('pl.pf.desc')}
      actions={<><Button variant="quiet" onClick={onClose}>{t('common.cancel')}</Button><Button variant="primary" loading={busy} disabled={!name.trim()} onClick={() => void save()}>{saveLabel}</Button></>}>
      <form className={s.flowBody} onSubmit={(e) => { e.preventDefault(); void save(); }}>
        <Field label={t('pl.pf.name')} error={fe('name')} required><Input value={name} onChange={(e) => setName(e.target.value)} maxLength={40} autoComplete="off" /></Field>
        <Field label={t('pl.pf.for')} hint={t(KINDS.find((k) => k.value === kind)!.hint)}>
          <Select value={kind} onChange={(e) => setKind(e.target.value as Pot['kind'])}>{KINDS.map((k) => <option key={k.value} value={k.value}>{t(k.label)}</option>)}</Select>
        </Field>
        <div className={s.formGrid}>
          <Field label={t('pl.pf.target')} optionalText={t('pl.optional')}><AmountInput valueMinor={target} onChange={setTarget} /></Field>
          <Field label={t('pl.pf.targetDate')} optionalText={t('pl.optional')}><Input type="date" value={date} onChange={(e) => setDate(e.target.value)} /></Field>
          <Field label={t('pl.pf.monthly')} hint={t('pl.pf.monthlyHint')}><AmountInput valueMinor={monthly} onChange={setMonthly} /></Field>
          <Field label={t('pl.pf.day')} hint={t('pl.pf.dayHint')}><Select value={day} onChange={(e) => setDay(e.target.value)}>{Array.from({ length: 28 }, (_, i) => <option key={i + 1} value={i + 1}>{i + 1}</option>)}</Select></Field>
        </div>
        {err != null && !field && <ErrorState error={err} compact>{describeError(err).detail}</ErrorState>}
      </form>
    </Dialog>
  );
}
