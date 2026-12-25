// The "Me" hub is an index on the left and a small "this sign-in" column on the
// right (who, how long the session stays open, quick sign-in, devices) instead of a lone list floating in empty space.
import { Bell, CircleHelp, Gauge, Info, MapPin, Settings, ShieldCheck, Smartphone } from 'lucide-react';
import { ListRow, ListRows, PageHeader, SectionHeader, Workspace } from '../../design';
import { paths } from '../../app/routes';
import { useSession } from '../../app/session';
import { useQuery } from '../../data/query';
import { useT } from '../../i18n';
import { useMePrefs } from './logic/store';
import s from './Me.module.css';

export default function MeHubPage() {
  const t = useT();
  const { session } = useSession();
  const [me] = useMePrefs();
  const devices = useQuery(['devices'], (r) => r.listDevices());
  const active = devices.data?.filter((d) => !d.revokedOn).length;
  const rows = [
    { to: paths.me.notifications(), icon: Bell, title: t('nt.title'), sub: t('me.n.notifications') },
    { to: paths.me.security(), icon: ShieldCheck, title: t('sec.title'), sub: t('me.n.security') },
    { to: paths.me.devices(), icon: Smartphone, title: t('dev.title'), sub: t('me.n.devices') },
    { to: paths.me.limits(), icon: Gauge, title: t('lim.title'), sub: t('me.n.limits') },
    { to: paths.me.settings(), icon: Settings, title: t('set.title'), sub: t('me.n.settings') },
    { to: paths.me.help(), icon: CircleHelp, title: t('help.title'), sub: t('me.n.help') },
    { to: paths.me.branches(), icon: MapPin, title: t('br.title'), sub: t('me.n.branches') },
    { to: paths.me.about(), icon: Info, title: t('about.title'), sub: t('me.n.about') },
  ];
  return (
    <div>
      <PageHeader title={t('me.title')} lead={session ? `${session.fullName}. ${t('me.lead')}` : t('me.lead')} />
      <Workspace
        detailLabel={t('me.title')} contextLabel={t('me.ctx.title')} narrowContext="stack"
        detail={<div className={s.menuCard}><ListRows label={t('me.title')}>{rows.map((r) => <ListRow key={r.to} to={r.to} leading={<r.icon size={22} aria-hidden />} title={r.title} subtitle={r.sub} />)}</ListRows></div>}
        context={(
          <div className={s.stackWide}>
            <SectionHeader title={t('me.ctx.title')} level={2} />
            <dl className={s.dl}>
              <dt>{t('me.ctx.who')}</dt><dd>{session?.fullName ?? '–'}</dd>
              <dt>{t('me.ctx.session')}</dt><dd>{t('me.ctx.minutes', { n: me.sessionMinutes })}</dd>
              <dt>{t('me.ctx.quick')}</dt><dd>{me.biometric ? t('me.ctx.on') : t('me.ctx.off')}</dd>
              <dt>{t('me.ctx.devices')}</dt><dd>{active == null ? '–' : t('me.ctx.devicesN', { n: active })}</dd>
            </dl>
            <p className={s.fine}>{t('me.ctx.note')}</p>
          </div>
        )}
      />
    </div>
  );
}
