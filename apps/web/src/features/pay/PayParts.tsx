// Small pieces shared by the Pay pages: stepper, payee form, name check, rows, hooks.
import { useId, useMemo, type ReactNode } from 'react';
import { Check, CircleAlert, CircleHelp } from 'lucide-react';
import { Field, Input, Select, Stepper, Switch, cx } from '../../design';
import { issueText, useT, type TFn } from '../../i18n';
import { useQuery } from '../../data/query';
import { checkAccountNumber, branchesFor, checkRecipientName, type NameCheck } from '../../domain/pay';
import type { Account, Payee } from '../../domain/models';
import s from './pay.module.css';

export const useAccounts = () => useQuery(['accounts'], (r) => r.listAccounts());
export const usePayees = () => useQuery(['payees'], (r) => r.listPayees());
/** Accounts money can be paid from (term investments are locked until maturity). */
export const payableAccounts = (a: Account[] | undefined): Account[] => (a ?? []).filter((x) => x.type !== 'term_investment');

const STEP_IDS = ['payee', 'amount', 'review', 'authorise', 'result'] as const;
export type PayStep = (typeof STEP_IDS)[number];
/** Five-segment progress: payee, amount, review, authorise, result. `skip` hides steps that do not apply (own-account has no payee step). */
export function PayStepper({ current, first = 'payee' }: { current: PayStep; first?: PayStep }) {
  const t = useT();
  const steps = STEP_IDS.filter((id) => STEP_IDS.indexOf(id) >= STEP_IDS.indexOf(first)).map((id) => ({ id, label: t(`pay.step.${id}` as const) }));
  return <Stepper steps={steps} current={Math.max(0, steps.findIndex((x) => x.id === current))} className={s.stepper} />;
}

export const nameCheckText = (t: TFn, c: NameCheck): string => c.status === 'match' ? t('pay.nc.match', { name: c.holderName ?? '' }) : c.status === 'mismatch' ? t('pay.nc.mismatch', { name: c.holderName ?? '' }) : t('pay.nc.unverified');
export function NameCheckLine({ check }: { check: NameCheck }) {
  const t = useT();
  const Icon = check.status === 'match' ? Check : check.status === 'mismatch' ? CircleAlert : CircleHelp;
  return <p className={cx(s.nameCheck, s[`nc_${check.status}`])}><Icon size={16} aria-hidden /><span>{nameCheckText(t, check)}</span></p>;
}

/** A label/value row of a definition list. */
export function Row({ label, children, action, strong }: { label: ReactNode; children: ReactNode; action?: ReactNode; strong?: boolean }) {
  return (
    <div className={cx(s.row, strong && s.rowStrong)}>
      <dt>{label}</dt>
      <dd>{children}{action && <span className={s.rowAction}>{action}</span>}</dd>
    </div>
  );
}

export interface PayeeFormValue { name: string; nickname: string; bankName: string; branch: string; accountNumber: string; favourite: boolean }
export const emptyPayeeForm: PayeeFormValue = { name: '', nickname: '', bankName: '', branch: '', accountNumber: '', favourite: false };
export type PayeeFormErrors = Partial<Record<keyof PayeeFormValue, string>>;

/** Validation shared by "new recipient" and "add payee". Nickname is only required when saving. */
export function validatePayeeForm(v: PayeeFormValue, o: { needNickname: boolean }, t: TFn): PayeeFormErrors {
  const e: PayeeFormErrors = {};
  if (!v.name.trim()) e.name = t('pay.f.nameReq');
  if (o.needNickname && !v.nickname.trim()) e.nickname = t('pay.f.nicknameReq');
  if (!v.bankName) e.bankName = t('pay.f.bankReq');
  const c = checkAccountNumber(v.accountNumber);
  if (!c.ok) e.accountNumber = issueText(t, { message: c.issue ?? '', key: c.issueKey, params: c.issueParams });
  return e;
}

export interface PayeeFormProps {
  value: PayeeFormValue; onChange: (v: PayeeFormValue) => void; errors?: PayeeFormErrors; banks: string[]; payees: Payee[];
  /** Ask for a nickname (saving a payee). */ withNickname?: boolean; withFavourite?: boolean; /** Do not warn about the number matching `ignoreId` (editing that payee). */ ignoreId?: string;
}
/** Bank, branch and account-number fields with paste always allowed, a live shape check and a name check. */
export function PayeeForm({ value, onChange, errors = {}, banks, payees, withNickname, withFavourite, ignoreId }: PayeeFormProps) {
  const t = useT();
  const listId = useId();
  const set = <K extends keyof PayeeFormValue>(k: K, v: PayeeFormValue[K]) => onChange({ ...value, [k]: v });
  const acct = useMemo(() => checkAccountNumber(value.accountNumber), [value.accountNumber]);
  const known = useMemo(() => payees.find((p) => p.accountNumber === acct.normalized && p.bankName === value.bankName && p.id !== ignoreId), [payees, acct.normalized, value.bankName, ignoreId]);
  const nc = useMemo(() => (acct.ok && value.bankName ? checkRecipientName(value.name, acct.normalized, value.bankName, payees.filter((p) => p.id !== ignoreId)) : null), [acct, value.bankName, value.name, payees, ignoreId]);
  return (
    <div className={s.formGrid}>
      <Field label={t('pay.f.name')} required error={errors.name}>
        <Input value={value.name} onChange={(e) => set('name', e.target.value)} autoComplete="off" maxLength={80} />
      </Field>
      {withNickname && (
        <Field label={t('pay.f.nickname')} required hint={t('pay.f.nicknameHint')} error={errors.nickname}>
          <Input value={value.nickname} onChange={(e) => set('nickname', e.target.value)} autoComplete="off" maxLength={30} />
        </Field>
      )}
      <Field label={t('pay.f.bank')} required error={errors.bankName}>
        <Select value={value.bankName} onChange={(e) => onChange({ ...value, bankName: e.target.value, branch: '' })}>
          <option value="">{t('pay.f.bankPick')}</option>
          {banks.map((b) => <option key={b} value={b}>{b}</option>)}
        </Select>
      </Field>
      <Field label={t('pay.f.branch')} optionalText={t('pay.f.optional')} hint={t('pay.f.branchHint')}>
        <Input value={value.branch} onChange={(e) => set('branch', e.target.value)} list={listId} autoComplete="off" disabled={!value.bankName} maxLength={60} />
      </Field>
      <datalist id={listId}>{branchesFor(value.bankName).map((b) => <option key={b} value={b} />)}</datalist>
      <Field label={t('pay.f.account')} required hint={t('pay.f.accountHint')} error={errors.accountNumber} className={s.span2}>
        <Input value={value.accountNumber} onChange={(e) => set('accountNumber', e.target.value)} inputMode="numeric" autoComplete="off" spellCheck={false} className="mono" />
      </Field>
      {(acct.ok || known) && (
        <div className={cx(s.span2, s.checks)} aria-live="polite">
          {acct.ok && <p className={s.okLine}><Check size={16} aria-hidden /><span>{t('pay.f.checked', { grouped: acct.grouped })}</span></p>}
          {known && <p className={s.warnLine}><CircleAlert size={16} aria-hidden /><span>{t('pay.pe.verifyKnown', { name: known.name, nickname: known.nickname })}</span></p>}
          {nc && !known && <NameCheckLine check={nc} />}
        </div>
      )}
      {withFavourite && (
        <div className={s.span2}><Switch label={t('pay.f.favourite')} checked={value.favourite} onChange={(v) => set('favourite', v)} /></div>
      )}
    </div>
  );
}

/** Most recent payment per saved payee, newest first (the Recent group and "last sent"). */
export function useRecentPayees() {
  return useQuery(['pay-recent'], async (r) => {
    const page = await r.queryTransactions({ categories: ['transfer'], direction: 'debit', status: ['completed', 'pending'], limit: 80 });
    const seen = new Map<string, { postedAt: string; amountMinor: number }>();
    for (const t of page.items) { const id = t.meta.payeeId; if (id && !seen.has(id)) seen.set(id, { postedAt: t.postedAt, amountMinor: -t.amount }); }
    return [...seen.entries()].map(([payeeId, v]) => ({ payeeId, ...v }));
  });
}
