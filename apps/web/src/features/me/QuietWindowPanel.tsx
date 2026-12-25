// Prayer-aware quiet window: opt-in, city picked from a bundled demo table (never geolocation), ±N minutes around chosen prayers.
// Non-urgent notices created inside a window are held until it ends; security and fraud alerts ALWAYS pass. A worked example shows both.
import { useMemo, useState } from 'react';
import { Field, Segmented, Select, SectionHeader, Switch, Button, useToast } from '../../design';
import { useQuery } from '../../data/query';
import { useRepo } from '../../data/context';
import { useT, type StringKey } from '../../i18n';
import type { PrayerName } from '../../domain/models';
import { Async, Note } from './parts';
import { DEMO_CITIES, DEMO_TIMES_LABEL, PRAYERS, cityById, decide, fromMinutes, quietWindows, toMinutes } from './logic/prayer';
import s from './Me.module.css';

const PRAYER_KEY: Record<PrayerName, StringKey> = { fajr: 'pray.fajr', dhuhr: 'pray.dhuhr', asr: 'pray.asr', maghrib: 'pray.maghrib', isha: 'pray.isha' };

function DayBar({ windows, minute, label }: { windows: ReturnType<typeof quietWindows>; minute: number; label: string }) {
  return (
    <svg className={s.timeline} viewBox="0 0 1440 40" preserveAspectRatio="none" role="img" aria-label={label}>
      <defs><pattern id="qw-hatch" width="10" height="10" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="10" height="10" fill="var(--c-primary-soft)" /><line x1="0" y1="0" x2="0" y2="10" stroke="var(--c-primary)" strokeWidth="3" /></pattern></defs>
      {[240, 480, 720, 960, 1200].map((x) => <line key={x} x1={x} x2={x} y1="0" y2="40" stroke="var(--c-border)" strokeWidth="2" />)}
      {windows.map((w) => <rect key={w.prayer} x={w.startMin} y="4" width={w.endMin - w.startMin} height="32" fill="url(#qw-hatch)" stroke="var(--c-primary)" strokeWidth="2" />)}
      <line x1={minute} x2={minute} y1="0" y2="40" stroke="var(--c-text)" strokeWidth="6" />
    </svg>
  );
}

export function QuietWindowPanel() {
  const t = useT();
  const repo = useRepo();
  const toast = useToast();
  const prefs = useQuery(['notif-prefs'], (r) => r.getNotificationPrefs());
  const [at, setAt] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);

  const save = async (patch: { quietWindow: Partial<Prefs['quietWindow']> }) => {
    setBusy(true);
    try { await repo.updateNotificationPrefs(patch as Partial<Prefs>); await prefs.refetch(); toast.push({ title: t('qw.saved'), tone: 'success' }); }
    catch { toast.push({ title: t('qw.saveFailed'), tone: 'error' }); }
    finally { setBusy(false); }
  };

  return (
    <Async q={prefs}>{(p) => <Inner key={p.quietWindow.city} p={p} t={t} busy={busy} save={save} at={at} setAt={setAt} />}</Async>
  );
}

type Prefs = Awaited<ReturnType<ReturnType<typeof useRepo>['getNotificationPrefs']>>;
function Inner({ p, t, busy, save, at, setAt }: { p: Prefs; t: ReturnType<typeof useT>; busy: boolean; save: (patch: { quietWindow: Partial<Prefs['quietWindow']> }) => Promise<void>; at: number | null; setAt: (n: number) => void }) {
  const qw = p.quietWindow;
  const city = cityById(qw.city);
  const windows = useMemo(() => quietWindows(city.times, qw.minutesAround, qw.prayers), [city, qw.minutesAround, qw.prayers]);
  const dhuhr = windows.find((w) => w.prayer === 'dhuhr') ?? windows[0];
  const minute = at ?? (dhuhr ? dhuhr.startMin + 11 : 12 * 60);
  const opts = { enabled: qw.enabled, windows };
  const profit = decide({ kind: 'profit' }, minute, opts);
  const fraud = decide({ kind: 'security', alwaysDeliver: true }, minute, opts);
  const around = qw.minutesAround;
  const timeLabel = fromMinutes(minute);
  const alt = windows.map((w) => `${t(PRAYER_KEY[w.prayer])} ${fromMinutes(w.startMin)}–${fromMinutes(w.endMin)}`).join(', ');

  const togglePrayer = (pr: PrayerName, on: boolean) => {
    const next = PRAYERS.filter((x) => (x === pr ? on : qw.prayers.includes(x)));
    if (next.length === 0) return;
    void save({ quietWindow: { prayers: next } });
  };

  return (
    <div className={s.stack}>
      <div className={s.section}>
        <Switch label={t('qw.enable')} hint={t('qw.enableHint', { n: around })} checked={qw.enabled} disabled={busy} onChange={(enabled) => void save({ quietWindow: { enabled } })} />
        <Note title={t('qw.alwaysTitle')}>{t('qw.alwaysBody')}</Note>
      </div>

      <div className={s.section}>
        <SectionHeader title={t('qw.setup')} />
        <div className={s.cols}>
          <Field label={t('qw.city')} hint={t('qw.cityHint')}>
            <Select value={city.id} disabled={busy} onChange={(e) => void save({ quietWindow: { city: e.target.value } })}>
              {DEMO_CITIES.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
            </Select>
          </Field>
          <Field label={t('qw.around')}>
            <Segmented<string> label={t('qw.around')} value={String(around)} onChange={(v) => void save({ quietWindow: { minutesAround: Number(v) } })} options={[10, 15, 20].map((n) => ({ value: String(n), label: t('qw.pm', { n }) }))} />
          </Field>
        </div>
        <fieldset style={{ border: 0, padding: 0, margin: 0 }}>
          <legend className={s.label}>{t('qw.prayers')}</legend>
          <div className={s.checks}>
            {PRAYERS.map((pr) => (
              <label key={pr} className={s.checkItem}>
                <input type="checkbox" className={s.check} checked={qw.prayers.includes(pr)} disabled={busy} onChange={(e) => togglePrayer(pr, e.target.checked)} />
                <span>{t(PRAYER_KEY[pr])} <span className="muted">{city.times[pr]}</span></span>
              </label>
            ))}
          </div>
        </fieldset>
        <p className={s.fine}>{t('qw.demoTimes', { label: DEMO_TIMES_LABEL, city: city.name })}</p>
      </div>

      <div className={s.section}>
        <SectionHeader title={t('qw.example')} note={t('qw.exampleNote')} />
        <div>
          <label htmlFor="qw-time" className={s.label}>{t('qw.pretend')}</label>
          <div className={s.row}><output htmlFor="qw-time" className={s.bigTime}>{timeLabel}</output></div>
          <input id="qw-time" type="range" min={0} max={1439} step={1} value={minute} className={s.range} aria-valuetext={timeLabel} onChange={(e) => setAt(Number(e.target.value))} />
          <DayBar windows={windows} minute={minute} label={t('qw.dayBar', { list: alt, time: timeLabel })} />
          <div className={s.axis} aria-hidden><span>00:00</span><span>06:00</span><span>12:00</span><span>18:00</span><span>24:00</span></div>
        </div>
        <div className={s.row}>
          {windows.map((w) => <Button key={w.prayer} size="sm" variant="secondary" onClick={() => setAt(toMinutes(w.at))}>{t('qw.atPrayer', { prayer: t(PRAYER_KEY[w.prayer]) })}</Button>)}
        </div>
        <div className={s.example} aria-live="polite">
          <div className={s.exCard}>
            <h4>{t('qw.exProfit')}</h4>
            <p className="muted">{t('qw.exProfitBody')}</p>
            {profit.held && profit.window && profit.releaseAtMin != null
              ? <p className={s.verdict}>{t('qw.held', { time: fromMinutes(profit.releaseAtMin), prayer: t(PRAYER_KEY[profit.window.prayer]) })}</p>
              : <p className={s.verdict}>{t('qw.now', { time: timeLabel })}</p>}
            <p className={s.fine}>{profit.reason === 'off' ? t('qw.whyOff') : profit.reason === 'outside' ? t('qw.whyOutside') : t('qw.whyHeld', { n: around, prayer: profit.window ? t(PRAYER_KEY[profit.window.prayer]) : '' })}</p>
          </div>
          <div className={s.exCard}>
            <h4>{t('qw.exFraud')}</h4>
            <p className="muted">{t('qw.exFraudBody')}</p>
            <p className={s.verdict}>{t('qw.now', { time: timeLabel })}</p>
            <p className={s.fine}>{fraud.reason === 'fraud-passes' ? t('qw.whyFraud') : t('qw.whyFraudAlways')}</p>
          </div>
        </div>
      </div>
    </div>
  );
}
