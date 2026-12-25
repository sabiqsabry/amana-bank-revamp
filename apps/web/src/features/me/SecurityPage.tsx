import { useState, type FormEvent } from 'react';
import { Eye, EyeOff, Fingerprint, KeyRound, ShieldCheck, Timer } from 'lucide-react';
import { Button, Field, Input, LinkButton, PageHeader, Segmented, SectionHeader, Switch, useToast } from '../../design';
import { paths } from '../../app/routes';
import { formatDateTime } from '../../domain/dates';
import { useI18n, type StringKey } from '../../i18n';
import { Note } from './parts';
import { SIGN_IN_HISTORY } from './logic/history';
import { checkNewPassword } from './logic/password';
import { useMePrefs } from './logic/store';
import s from './Me.module.css';

const DEMO_PASSWORD = 'demo1234';
const METHOD: Record<string, StringKey> = { fingerprint: 'sec.m.fingerprint', passwordCode: 'sec.m.passwordCode', password: 'sec.m.password' };

function PasswordForm() {
  const { t } = useI18n();
  const toast = useToast();
  const [cur, setCur] = useState(''); const [next, setNext] = useState(''); const [again, setAgain] = useState('');
  const [show, setShow] = useState(false); const [errs, setErrs] = useState<string[]>([]); const [busy, setBusy] = useState(false);
  const submit = (e: FormEvent) => {
    e.preventDefault();
    const c = checkNewPassword(cur, next, again);
    const problems = [...c.problems];
    if (cur && cur !== DEMO_PASSWORD) problems.unshift('current');
    if (problems.length) { setErrs(problems); return; }
    setErrs([]); setBusy(true);
    window.setTimeout(() => { setBusy(false); setCur(''); setNext(''); setAgain(''); toast.push({ title: t('sec.pwDone'), body: t('sec.pwDoneBody'), tone: 'success' }); }, 400);
  };
  const type = show ? 'text' : 'password';
  const msg = (p: string) => (p === 'current' ? t('sec.pwWrongCurrent') : p);
  const toggle = <button type="button" className={s.linkBtn} aria-pressed={show} onClick={() => setShow((v) => !v)} style={{ minHeight: 'auto', display: 'inline-flex', gap: 4, alignItems: 'center', paddingInline: 8 }}>{show ? <EyeOff size={16} aria-hidden /> : <Eye size={16} aria-hidden />}{show ? t('auth.hide') : t('auth.show')}</button>;
  return (
    <form onSubmit={submit} className={s.pwWrap} noValidate>
      <Field label={t('sec.pwCurrent')}><Input type={type} autoComplete="current-password" value={cur} onChange={(e) => setCur(e.target.value)} trailing={toggle} /></Field>
      <Field label={t('sec.pwNew')} hint={t('sec.pwNewHint')}><Input type={type} autoComplete="new-password" value={next} onChange={(e) => setNext(e.target.value)} /></Field>
      <Field label={t('sec.pwAgain')}><Input type={type} autoComplete="new-password" value={again} onChange={(e) => setAgain(e.target.value)} /></Field>
      {errs.length > 0 && <div role="alert" className={`${s.note} ${s.noteErr}`}><p className={s.noteTitle}>{t('sec.pwFix')}</p><ul>{errs.map((p) => <li key={p}>{msg(p)}</li>)}</ul></div>}
      <p className={s.fine}>{t('sec.pwPaste')}</p>
      <div><Button type="submit" variant="primary" loading={busy}>{t('sec.pwSave')}</Button></div>
    </form>
  );
}

export default function SecurityPage() {
  const { t, lang } = useI18n();
  const toast = useToast();
  const [p, set] = useMePrefs();
  const [pending, setPending] = useState<string | null>(null);
  const simulate = (key: 'passkey' | 'biometric', v: boolean) => {
    setPending(key);
    window.setTimeout(() => { set({ [key]: v }); setPending(null); toast.push({ title: v ? t('sec.enabled') : t('sec.disabled'), body: t('sec.simulated'), tone: 'success' }); }, 500);
  };
  return (
    <div>
      <PageHeader title={t('sec.title')} lead={t('sec.lead')} actions={<LinkButton to={paths.me.devices()} variant="secondary" icon={<ShieldCheck size={16} aria-hidden />}>{t('sec.devicesLink')}</LinkButton>} />
      <div className={s.stack}>
        <div className={s.section}>
          <SectionHeader title={t('sec.password')} note={t('sec.passwordNote')} />
          <div className={s.narrow}><PasswordForm /></div>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('sec.quick')} note={t('sec.quickNote')} />
          <Switch label={<span className={s.row}><Fingerprint size={18} aria-hidden />{t('sec.biometric')}</span>} hint={t('sec.biometricHint')} checked={p.biometric} disabled={pending === 'biometric'} onChange={(v) => simulate('biometric', v)} />
          <Switch label={<span className={s.row}><KeyRound size={18} aria-hidden />{t('sec.passkey')}</span>} hint={t('sec.passkeyHint')} checked={p.passkey} disabled={pending === 'passkey'} onChange={(v) => simulate('passkey', v)} />
          <p className={s.fine}>{t('sec.simulated')}</p>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('sec.timeout')} note={t('sec.timeoutNote')} />
          <Field label={<span className={s.row}><Timer size={16} aria-hidden />{t('sec.timeoutLabel')}</span>}>
            <Segmented<string> label={t('sec.timeoutLabel')} value={String(p.sessionMinutes)} onChange={(v) => { set({ sessionMinutes: Number(v) }); toast.push({ title: t('sec.timeoutSaved', { n: v }), body: t('sec.timeoutWhen'), tone: 'success' }); }} options={[5, 10, 15, 30].map((n) => ({ value: String(n), label: t('sec.min', { n }) }))} />
          </Field>
        </div>
        <div className={s.section}>
          <SectionHeader title={t('sec.history')} note={t('sec.historyNote')} />
          <ul className={s.plain} aria-label={t('sec.history')}>
            {SIGN_IN_HISTORY.map((h) => (
              <li key={h.id} className={s.item}>
                <p className={s.itemTitle}>{h.device}</p>
                <p className={s.itemMeta}>
                  <span className={`${s.tag} ${h.result === 'ok' ? s.tagGood : s.tagErr}`}>{h.result === 'ok' ? t('sec.ok') : t('sec.blocked')}</span>
                  <time dateTime={h.at}>{formatDateTime(h.at, lang)}</time><span>{h.place}</span><span>{t(METHOD[h.method]!)}</span>
                </p>
              </li>
            ))}
          </ul>
          <Note title={t('sec.notYou')}>{t('sec.notYouBody')} <LinkButton to={paths.me.fraud()} variant="quiet" size="sm">{t('sec.fraudLink')}</LinkButton></Note>
        </div>
      </div>
    </div>
  );
}
