// Sign-in: splash (brief, skippable) -> username and password -> one-time code. Paste and password managers are allowed.
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useLocation, useNavigate, useSearchParams } from 'react-router';
import { Eye, EyeOff, Fingerprint } from 'lucide-react';
import wordmark from '../../shared/brand/amana-wordmark-white.png';
import { useRepo } from '../../data/context';
import { describeError, isRepoError } from '../../data/errors';
import { useMutation } from '../../data/query';
import { Button, Field, Input, Rosette, Segmented, ShareBar } from '../../design';
import { usePrefs } from '../../app/prefs';
import { useSession } from '../../app/session';
import { LANGUAGES, useI18n } from '../../i18n';
import type { AuthStep, Lang } from '../../domain/models';
import s from './SignIn.module.css';

const SPLASH_KEY = 'amana.splash.v1';

function Splash({ onDone }: { onDone: () => void }) {
  const { t } = useI18n();
  const { reducedMotion } = usePrefs();
  const btn = useRef<HTMLButtonElement>(null);
  useEffect(() => { btn.current?.focus(); const h = window.setTimeout(onDone, reducedMotion ? 700 : 1700); return () => window.clearTimeout(h); }, [onDone, reducedMotion]);
  useEffect(() => { const k = (e: KeyboardEvent) => { if (e.key === 'Escape' || e.key === 'Enter') onDone(); }; window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k); }, [onDone]);
  return (
    <div className={s.splash} role="dialog" aria-modal="true" aria-label="Amãna Bank, unofficial concept">
      <Rosette place="auth" opacity={0.1} tile={120} style={{ color: 'var(--c-on-band)' }} />
      <div className={s.splashMid}>
        <img src={wordmark} alt="Amãna Bank" width={683} height={88} className={s.splashMark} />
        <p className={s.splashLine}>{t('auth.panelTitle')}</p>
      </div>
      <button ref={btn} type="button" className={s.splashSkip} onClick={onDone}>{t('auth.splashSkip')}</button>
    </div>
  );
}

export default function SignInPage() {
  const { t, lang } = useI18n();
  const { set } = usePrefs();
  const repo = useRepo();
  const { signIn } = useSession();
  const navigate = useNavigate();
  const loc = useLocation();
  const [params] = useSearchParams();
  const [stored] = useState(() => sessionStorage.getItem('amana.signout.reason'));
  const reason = params.get('reason') ?? stored;
  useEffect(() => { sessionStorage.removeItem('amana.signout.reason'); }, []);
  const from = (loc.state as { from?: string } | null)?.from ?? '/';

  const [splash, setSplash] = useState(() => !sessionStorage.getItem(SPLASH_KEY));
  const endSplash = () => { sessionStorage.setItem(SPLASH_KEY, '1'); setSplash(false); };

  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [reveal, setReveal] = useState(false);
  const [step, setStep] = useState<Extract<AuthStep, { status: 'otp' }> | null>(null);
  const [code, setCode] = useState('');
  const [fieldError, setFieldError] = useState<{ password?: string; code?: string }>({});
  const [bio, setBio] = useState(false);
  const pw = useRef<HTMLInputElement>(null);
  const otp = useRef<HTMLInputElement>(null);

  const start = useMutation((r, c: { username: string; password: string }) => r.startSignIn(c));
  const verify = useMutation((r, a: { id: string; code: string }) => r.verifyOtp(a.id, a.code));

  useEffect(() => { document.title = `${t('auth.title')} · Amãna (unofficial concept)`; }, [t]);
  useEffect(() => { if (step) otp.current?.focus(); }, [step]);

  async function submitCreds(e: FormEvent) {
    e.preventDefault(); setFieldError({});
    const res = await start.mutate({ username, password });
    if (!res) return;
    if (res.status === 'otp') { setStep(res); setCode(''); } else { setFieldError({ password: res.message }); pw.current?.focus(); }
  }
  async function submitOtp(e: FormEvent) {
    e.preventDefault(); if (!step) return; setFieldError({});
    const res = await verify.mutate({ id: step.challengeId, code });
    if (!res) return;
    if (res.ok) { signIn(res.session); navigate(from, { replace: true }); } else { setFieldError({ code: res.message }); if (res.locked) { setStep(null); } else otp.current?.focus(); }
  }
  async function biometric() {
    setBio(true);
    await new Promise((r) => setTimeout(r, 1100));
    try { const sess = await repo.signInWithBiometric(); signIn(sess); navigate(from, { replace: true }); } catch { setBio(false); }
  }
  const topError = (!step ? start.error : verify.error);

  return (
    <div className={s.page}>
      {splash && <Splash onDone={endSplash} />}
      <div className={s.shell} inert={splash || undefined}>
        <aside className={s.brand} aria-label="Amãna Bank">
          <Rosette place="auth" opacity={0.09} tile={140} style={{ color: 'var(--c-on-band)' }} />
          <img src={wordmark} alt="Amãna Bank" width={683} height={88} className={s.wordmark} />
          <div className={s.pitch}>
            <p className={s.pitchTitle}>{t('auth.panelTitle')}</p>
            <p className={s.pitchBody}>{t('auth.panelBody')}</p>
            <div className={s.pitchShare}>
              <ShareBar customerBps={6000} labels={{ customer: t('ov.you'), bank: t('ov.bank') }} size="md" legend="below" description={`${t('common.demo')}`} />
              <p className={s.pitchNote}>Profit sharing, drawn. Demo ratio 60:40.</p>
            </div>
          </div>
        </aside>

        <main className={s.main} id="main">
          <div className={s.lang}>
            <Segmented<Lang> size="sm" label={t('auth.language')} value={lang} onChange={(language) => set({ language })} options={LANGUAGES.map((l) => ({ value: l.id, label: l.native, ariaLabel: l.label }))} />
          </div>
          <div className={s.card}>
            <h1 className={s.title}>{step ? t('auth.otpTitle') : t('auth.title')}</h1>
            <p className={s.lead}>{step ? t('auth.otpBody', { mobile: step.maskedMobile }) : t('auth.lead')}</p>

            {reason === 'timeout' && !step && <p role="status" className={s.notice}>{t('auth.timedOut')}</p>}
            {reason === 'signed-out' && !step && <p role="status" className={s.notice}>{t('auth.signedOut')}</p>}
            {topError != null && <div role="alert" className={s.alert}><b>{describeError(topError).title}.</b> {isRepoError(topError) ? topError.message : describeError(topError).detail}</div>}

            {!step ? (
              <form onSubmit={submitCreds} className={s.form} noValidate aria-describedby="demo-hint">
                <Field label={t('auth.username')}>
                  <Input name="username" value={username} onChange={(e) => setUsername(e.target.value)} autoComplete="username" autoCapitalize="none" autoCorrect="off" spellCheck={false} required />
                </Field>
                <Field label={t('auth.password')} error={fieldError.password}>
                  <Input
                    ref={pw} name="password" type={reveal ? 'text' : 'password'} value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="current-password" required
                    trailing={<button type="button" className={s.reveal} onClick={() => setReveal((r) => !r)} aria-pressed={reveal} aria-label={reveal ? t('auth.hidePassword') : t('auth.showPassword')}>{reveal ? <EyeOff size={18} aria-hidden /> : <Eye size={18} aria-hidden />}<span>{reveal ? t('auth.hide') : t('auth.show')}</span></button>}
                  />
                </Field>
                <Button type="submit" variant="primary" size="lg" block loading={start.isPending}>{start.isPending ? t('auth.signingIn') : t('auth.signIn')}</Button>
              </form>
            ) : (
              <form onSubmit={submitOtp} className={s.form} noValidate>
                <Field label={t('auth.otpLabel')} hint={fieldError.code ? undefined : t('auth.demoCreds')} error={fieldError.code}>
                  <Input ref={otp} name="otp" value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, '').slice(0, 6))} onPaste={(e) => { const x = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 6); if (x) { e.preventDefault(); setCode(x); } }} autoComplete="one-time-code" inputMode="numeric" pattern="[0-9]*" maxLength={12} className={s.otp} required />
                </Field>
                <Button type="submit" variant="primary" size="lg" block loading={verify.isPending} disabled={code.length < 6}>{verify.isPending ? t('auth.verifying') : t('auth.verify')}</Button>
                <Button variant="quiet" onClick={() => { setStep(null); setFieldError({}); verify.reset(); }}>{t('auth.back')}</Button>
              </form>
            )}

            {!step && (
              <>
                <div className={s.or} aria-hidden><span /></div>
                <Button variant="secondary" size="lg" block icon={<Fingerprint size={20} aria-hidden />} loading={bio} onClick={() => void biometric()}>{bio ? t('auth.biometricBusy') : t('auth.biometric')}</Button>
                <p className={s.fine}>{t('auth.biometricNote')}</p>
                <div id="demo-hint" className={s.demo}>
                  <p><b>{t('auth.demoHint')}.</b> {t('auth.demoCreds')}</p>
                  <Button variant="quiet" size="sm" onClick={() => { setUsername('demo'); setPassword('demo1234'); }}>{t('auth.fillDemo')}</Button>
                </div>
              </>
            )}
          </div>
          <p className={s.unofficial}><b>{t('common.unofficial')}</b><br />{t('common.notAffiliated')}{lang !== 'en' && <> {t('common.translationNote')}</>}</p>
        </main>
      </div>
    </div>
  );
}
