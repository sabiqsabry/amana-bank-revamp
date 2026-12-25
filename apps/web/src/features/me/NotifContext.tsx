// Right-hand column on Notifications: the quiet-window policy as it stands now (read from the saved preference), not filler.
import { useMemo } from 'react';
import { Button, SectionHeader } from '../../design';
import { useQuery } from '../../data/query';
import { useT, type StringKey } from '../../i18n';
import type { PrayerName } from '../../domain/models';
import { cityById, fromMinutes, quietWindows } from './logic/prayer';
import s from './Me.module.css';

const PRAYER_KEY: Record<PrayerName, StringKey> = { fajr: 'pray.fajr', dhuhr: 'pray.dhuhr', asr: 'pray.asr', maghrib: 'pray.maghrib', isha: 'pray.isha' };

export function NotifContext({ tab, onGo }: { tab: string; onGo: (id: string) => void }) {
  const t = useT();
  const prefs = useQuery(['notif-prefs'], (r) => r.getNotificationPrefs());
  const list = useQuery(['notifications'], (r) => r.listNotifications());
  const qw = prefs.data?.quietWindow;
  const city = qw ? cityById(qw.city) : null;
  const windows = useMemo(() => (qw && city ? quietWindows(city.times, qw.minutesAround, qw.prayers) : []), [qw, city]);
  const held = list.data?.filter((n) => n.quiet.delayed && !n.read).length ?? 0;
  return (
    <div className={s.stackWide}>
      <div className={s.section}>
        <SectionHeader title={t('ctx.nt.title')} level={2} />
        <dl className={s.dl}>
          <dt>{t('ctx.nt.quiet')}</dt><dd>{qw ? (qw.enabled ? t('ctx.nt.on') : t('ctx.nt.off')) : '–'}</dd>
          {qw && city && <><dt>{t('ctx.nt.city')}</dt><dd>{city.name}</dd><dt>{t('ctx.nt.size')}</dt><dd>{t('qw.pm', { n: qw.minutesAround })}</dd></>}
        </dl>
        {qw && (
          <div>
            <p className={s.label}>{t('ctx.nt.today')}</p>
            {qw.enabled && windows.length > 0
              ? <ul className={s.plain}>{windows.map((w) => <li key={w.prayer} className={s.fine}>{t('ctx.nt.windowLine', { prayer: t(PRAYER_KEY[w.prayer]), from: fromMinutes(w.startMin), to: fromMinutes(w.endMin) })}</li>)}</ul>
              : <p className={s.fine}>{t('ctx.nt.none')}</p>}
          </div>
        )}
        {qw?.enabled && <p className={s.fine}>{t('ctx.nt.held', { n: held })}</p>}
      </div>
      <div className={s.section}>
        <SectionHeader title={t('ctx.nt.rules')} level={2} />
        <ul className={s.plain}>
          <li className={s.fine}>{t('ctx.nt.r1')}</li><li className={s.fine}>{t('ctx.nt.r2')}</li><li className={s.fine}>{t('ctx.nt.r3')}</li>
        </ul>
        <p className={s.fine}>{t('ctx.nt.demo')}</p>
        <div className={s.row}>
          {tab !== 'quiet' && <Button variant="secondary" size="sm" onClick={() => onGo('quiet')}>{t('ctx.nt.edit')}</Button>}
          {tab !== 'channels' && <Button variant="secondary" size="sm" onClick={() => onGo('channels')}>{t('ctx.nt.channels')}</Button>}
        </div>
      </div>
    </div>
  );
}
