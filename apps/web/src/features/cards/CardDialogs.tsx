// Card dialogs: freeze / unfreeze confirm, reveal details (re-authentication), change PIN, report lost or stolen.
import { useEffect, useRef, useState } from 'react';
import { AlertTriangle, Check, Eye, EyeOff, Phone, Snowflake } from 'lucide-react';
import { isRepoError } from '../../data/errors';
import { useMutation } from '../../data/query';
import { validatePin } from '../../domain/cards';
import { formatDate } from '../../domain/dates';
import type { Card } from '../../domain/models';
import type { CardLostReason, CardReveal, CardService } from '../../domain/servicing';
import { Button, Dialog, Field, Input, Stepper } from '../../design';
import { issueText, useI18n } from '../../i18n';
import s from './cards.module.css';

const msg = (e: unknown) => (isRepoError(e) ? e.message : e ? 'Something went wrong. Nothing was changed. Try again.' : null);

export function FreezeDialog({ card, open, onClose, onConfirm, busy }: { card: Card; open: boolean; onClose: () => void; onConfirm: () => void; busy: boolean }) {
  const { t } = useI18n();
  const unfreeze = card.frozen;
  return (
    <Dialog
      open={open} onClose={onClose} alert title={unfreeze ? t('cd.unfreezeTitle', { last4: card.last4 }) : t('cd.freezeTitle', { last4: card.last4 })}
      description={unfreeze ? t('cd.unfreezeBody') : t('cd.freezeBody')}
      actions={<><Button variant="quiet" onClick={onClose}>{t('common.cancel')}</Button><Button variant={unfreeze ? 'primary' : 'destructive'} loading={busy} icon={<Snowflake size={16} aria-hidden />} onClick={onConfirm}>{unfreeze ? t('cd.unfreeze') : t('cd.freeze')}</Button></>}
    >
      {!unfreeze && <ul className={s.plain}><li>{t('cd.freezeA')}</li><li>{t('cd.freezeB')}</li><li>{t('cd.freezeC')}</li></ul>}
    </Dialog>
  );
}

/** Shows full number and CVV for 30 seconds after a one-time code. Hidden again automatically and when the dialog closes. */
export function RevealDialog({ card, open, onClose, onRevealed }: { card: Card; open: boolean; onClose: () => void; onRevealed: (r: CardReveal | null) => void }) {
  const { t } = useI18n();
  const [otp, setOtp] = useState('');
  const [left, setLeft] = useState(0);
  const [data, setData] = useState<CardReveal | null>(null);
  const m = useMutation((r, code: string) => r.revealCardDetails(card.id, code));
  const timer = useRef<ReturnType<typeof setInterval>>(undefined);
  const hide = () => { clearInterval(timer.current); setData(null); setLeft(0); onRevealed(null); };
  useEffect(() => {
    if (!open) { hide(); setOtp(''); m.reset(); }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);
  useEffect(() => () => clearInterval(timer.current), []);
  const verify = async () => {
    const r = await m.mutate(otp.trim());
    if (!r) return;
    setData(r); setLeft(r.validForSeconds); onRevealed(r); setOtp('');
    clearInterval(timer.current);
    timer.current = setInterval(() => setLeft((x) => { if (x <= 1) { clearInterval(timer.current); setData(null); onRevealed(null); return 0; } return x - 1; }), 1000);
  };
  const expired = open && !data && left === 0 && m.data != null;
  return (
    <Dialog
      open={open} onClose={onClose} title={t('cd.revealTitle')} description={data ? undefined : t('cd.revealBody')}
      actions={data ? <Button icon={<EyeOff size={16} aria-hidden />} onClick={hide}>{t('cd.hideNow')}</Button> : <><Button variant="quiet" onClick={onClose}>{t('common.cancel')}</Button><Button variant="primary" loading={m.isPending} disabled={otp.trim().length !== 6} icon={<Eye size={16} aria-hidden />} onClick={() => void verify()}>{t('cd.showDetails')}</Button></>}
    >
      {data ? (
        <div className={s.revealed} role="status">
          <p className={s.revealNum} translate="no">{data.number}</p>
          <p className={s.revealRow}><span>{t('cd.expires')} <b>{data.expiry}</b></span><span>CVV <b>{data.cvv}</b></span></p>
          <p className={s.countdown}>{t('cd.hidesIn', { s: left })}</p>
          <p className={s.fine}>{data.demoNote}</p>
        </div>
      ) : (
        <form onSubmit={(e) => { e.preventDefault(); if (otp.trim().length === 6) void verify(); }} noValidate>
          <Field label={t('cd.otp')} hint={t('cd.otpHint')} error={msg(m.error)}>
            <Input inputMode="numeric" autoComplete="one-time-code" maxLength={6} value={otp} onChange={(e) => setOtp(e.target.value.replace(/\D/g, ''))} />
          </Field>
          {expired && <p className={s.fine}>{t('cd.hidden')}</p>}
        </form>
      )}
    </Dialog>
  );
}

export function PinDialog({ card, open, onClose, onDone }: { card: Card; open: boolean; onClose: () => void; onDone: (s: CardService) => void }) {
  const { t } = useI18n();
  const [f, setF] = useState({ otp: '', pin: '', confirm: '' });
  const [touched, setTouched] = useState(false);
  const [done, setDone] = useState<CardService | null>(null);
  const m = useMutation((r, v: typeof f) => r.changeCardPin(card.id, { otp: v.otp, newPin: v.pin, confirmPin: v.confirm }));
  useEffect(() => {
    if (!open) { setF({ otp: '', pin: '', confirm: '' }); setTouched(false); setDone(null); m.reset(); }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);
  const issue = validatePin(f.pin, f.confirm);
  const pinIssue = issue && issue.code !== 'MISMATCH' ? issueText(t, issue) : null;
  const mismatch = issue?.code === 'MISMATCH' ? issueText(t, issue) : null;
  const submit = async () => {
    setTouched(true);
    if (issue || f.otp.length !== 6) return;
    const r = await m.mutate(f);
    if (r) { setDone(r); onDone(r); setF({ otp: '', pin: '', confirm: '' }); }
  };
  return (
    <Dialog
      open={open} onClose={onClose} title={t('cd.pinTitle')} description={done ? undefined : t('cd.pinBody')}
      actions={done ? <Button variant="primary" onClick={onClose}>{t('common.done')}</Button> : <><Button variant="quiet" onClick={onClose}>{t('common.cancel')}</Button><Button variant="primary" loading={m.isPending} onClick={() => void submit()}>{t('cd.pinSave')}</Button></>}
    >
      {done ? (
        <p className={s.success} role="status"><Check size={18} aria-hidden /> {t('cd.pinDone')}</p>
      ) : (
        <form className={s.formStack} onSubmit={(e) => { e.preventDefault(); void submit(); }} noValidate>
          <Field label={t('cd.otp')} hint={t('cd.otpHint')} error={touched && f.otp.length !== 6 ? t('cd.otpError') : msg(m.error && isRepoError(m.error) && m.error.field === 'otp' ? m.error : null)}>
            <Input inputMode="numeric" autoComplete="one-time-code" maxLength={6} value={f.otp} onChange={(e) => setF({ ...f, otp: e.target.value.replace(/\D/g, '') })} />
          </Field>
          <Field label={t('cd.newPin')} hint={t('cd.pinHint')} error={touched ? pinIssue : null}>
            <Input type="password" inputMode="numeric" autoComplete="new-password" maxLength={4} value={f.pin} onChange={(e) => setF({ ...f, pin: e.target.value.replace(/\D/g, '') })} />
          </Field>
          <Field label={t('cd.confirmPin')} error={touched ? mismatch : null}>
            <Input type="password" inputMode="numeric" autoComplete="new-password" maxLength={4} value={f.confirm} onChange={(e) => setF({ ...f, confirm: e.target.value.replace(/\D/g, '') })} />
          </Field>
          {!!m.error && !(isRepoError(m.error) && m.error.field === 'otp') && <p role="alert" className={s.bad}>{msg(m.error)}</p>}
          <p className={s.fine}>{t('cd.pinDemo')}</p>
        </form>
      )}
    </Dialog>
  );
}

const REASONS: { id: CardLostReason; key: 'cd.rLost' | 'cd.rStolen' | 'cd.rFraud' | 'cd.rDamaged'; hint: 'cd.rLostH' | 'cd.rStolenH' | 'cd.rFraudH' | 'cd.rDamagedH' }[] = [
  { id: 'lost', key: 'cd.rLost', hint: 'cd.rLostH' }, { id: 'stolen', key: 'cd.rStolen', hint: 'cd.rStolenH' }, { id: 'compromised', key: 'cd.rFraud', hint: 'cd.rFraudH' }, { id: 'damaged', key: 'cd.rDamaged', hint: 'cd.rDamagedH' },
];
/** Three steps: why, what will happen (consequences, plainly), result with reference and next steps. */
export function LostDialog({ card, open, onClose, onFreezeInstead }: { card: Card; open: boolean; onClose: () => void; onFreezeInstead: () => void }) {
  const { t, lang } = useI18n();
  const [step, setStep] = useState(0);
  const [reason, setReason] = useState<CardLostReason>('lost');
  const [sure, setSure] = useState(false);
  const m = useMutation((r, why: CardLostReason) => r.reportCardLost(card.id, why));
  useEffect(() => {
    if (!open) { setStep(0); setReason('lost'); setSure(false); m.reset(); }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);
  const steps = [{ id: 'why', label: t('cd.stepWhy') }, { id: 'what', label: t('cd.stepWhat') }, { id: 'done', label: t('cd.stepDone') }];
  const block = m.data?.block;
  const confirm = async () => { const r = await m.mutate(reason); if (r) setStep(2); };
  return (
    <Dialog
      open={open} onClose={onClose} title={t('cd.lostTitle')} alert={step === 1}
      actions={
        step === 0 ? <><Button variant="quiet" onClick={onClose}>{t('common.cancel')}</Button><Button variant="primary" onClick={() => setStep(1)}>{t('common.continue')}</Button></>
        : step === 1 ? <><Button variant="quiet" onClick={() => setStep(0)}>{t('common.back')}</Button><Button variant="destructive" loading={m.isPending} disabled={!sure} onClick={() => void confirm()}>{t('cd.blockCard')}</Button></>
        : <Button variant="primary" onClick={onClose}>{t('common.done')}</Button>
      }
    >
      <Stepper steps={steps} current={step} />
      {step === 0 && (
        <fieldset className={s.reasons}>
          <legend className={s.legend}>{t('cd.whyLegend')}</legend>
          {REASONS.map((r) => (
            <label key={r.id} className={s.reason}>
              <input type="radio" name="reason" value={r.id} checked={reason === r.id} onChange={() => setReason(r.id)} />
              <span><b>{t(r.key)}</b><span className={s.fine}>{t(r.hint)}</span></span>
            </label>
          ))}
          <p className={s.fine}><button type="button" className={s.linkBtn} onClick={() => { onClose(); onFreezeInstead(); }}>{t('cd.freezeInstead')}</button></p>
        </fieldset>
      )}
      {step === 1 && (
        <div className={s.consequences}>
          <p className={s.warnLine}><AlertTriangle size={18} aria-hidden /> {t('cd.permanent', { last4: card.last4 })}</p>
          <ul className={s.plain}>
            <li>{t('cd.c1')}</li><li>{t('cd.c2')}</li><li>{t('cd.c3')}</li><li>{t('cd.c4')}</li><li>{t('cd.c5')}</li>
          </ul>
          <label className={s.sure}><input type="checkbox" checked={sure} onChange={(e) => setSure(e.target.checked)} /> <span>{t('cd.sure')}</span></label>
          {!!m.error && <p role="alert" className={s.bad}>{msg(m.error)}</p>}
        </div>
      )}
      {step === 2 && block && (
        <div className={s.consequences} role="status">
          <p className={s.success}><Check size={18} aria-hidden /> {t('cd.blockedDone')}</p>
          <dl className={s.facts}><dt>{t('ac.reference')}</dt><dd className="mono">{block.reference}</dd><dt>{t('cd.replacement')}</dt><dd>{t('cd.replacementBy', { date: formatDate(block.replacementBy, lang) })}</dd></dl>
          <p>{t('cd.nextSteps')}</p>
          <p className={s.hotline}><Phone size={16} aria-hidden /> {t('cd.hotline')}: <a href={`tel:${card.hotline.replace(/\s/g, '')}`}>{card.hotline}</a></p>
        </div>
      )}
    </Dialog>
  );
}
