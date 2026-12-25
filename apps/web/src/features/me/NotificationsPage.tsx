import { useMemo, useState } from 'react';
import { useSearchParams } from 'react-router';
import { Bell, CalendarClock, HandCoins, Landmark, ShieldAlert, Wallet, type LucideIcon } from 'lucide-react';
import { Button, LinkButton, PageHeader, Segmented, TabPanel, Tabs, EmptyState, SectionHeader, Workspace, useToast } from '../../design';
import { useQuery } from '../../data/query';
import { useRepo } from '../../data/context';
import { paths } from '../../app/routes';
import { formatDateTime } from '../../domain/dates';
import type { AppNotification } from '../../domain/models';
import { useI18n, type StringKey } from '../../i18n';
import { Async } from './parts';
import { ChannelsPanel } from './ChannelsPanel';
import { QuietWindowPanel } from './QuietWindowPanel';
import { NotifContext } from './NotifContext';
import s from './Me.module.css';

const ICON: Record<AppNotification['kind'], LucideIcon> = { payment: Wallet, reminder: CalendarClock, security: ShieldAlert, financing: Landmark, profit: HandCoins };
const KIND_KEY: Record<AppNotification['kind'], StringKey> = { payment: 'nt.kind.payment', reminder: 'nt.kind.reminder', security: 'nt.kind.security', financing: 'nt.kind.financing', profit: 'nt.kind.profit' };
type Filter = 'all' | 'unread' | 'security' | 'payment' | 'plans';

/** Where a notification leads. Mirrors the data layer's link.screen values. */
export function linkFor(n: AppNotification): { to: string; labelKey: StringKey } | null {
  const l = n.link; if (!l) return null;
  switch (l.screen) {
    case 'transaction': return l.id ? { to: paths.accounts.receipt(l.id), labelKey: 'nt.open.receipt' } : null;
    case 'card': return { to: paths.cards(), labelKey: 'nt.open.card' };
    case 'pot': return { to: l.id ? paths.plan.pot(l.id) : paths.plan.pots(), labelKey: 'nt.open.pot' };
    case 'financing': return { to: paths.plan.financing(), labelKey: 'nt.open.financing' };
    case 'devices': return { to: paths.me.devices(), labelKey: 'nt.open.devices' };
    case 'profit': return { to: paths.accounts.profitStatement(), labelKey: 'nt.open.profit' };
    default: return null;
  }
}
const matches = (n: AppNotification, f: Filter) => f === 'all' || (f === 'unread' && !n.read) || (f === 'security' && n.kind === 'security') || (f === 'payment' && n.kind === 'payment') || (f === 'plans' && (n.kind === 'reminder' || n.kind === 'financing' || n.kind === 'profit'));

function Inbox() {
  const { t, lang } = useI18n();
  const repo = useRepo();
  const toast = useToast();
  const q = useQuery(['notifications'], (r) => r.listNotifications());
  const [filter, setFilter] = useState<Filter>('all');
  const unread = q.data?.filter((n) => !n.read).length ?? 0;
  const shown = useMemo(() => (q.data ?? []).filter((n) => matches(n, filter)), [q.data, filter]);
  const mark = async (id: string, read: boolean) => { try { await repo.markNotificationRead(id, read); } catch { toast.push({ title: t('nt.failed'), tone: 'error' }); } };
  return (
    <div className={s.stack}>
      <div className={s.rowBetween}>
        <Segmented<Filter> label={t('nt.filter')} value={filter} onChange={setFilter} options={[
          { value: 'all', label: t('nt.f.all') }, { value: 'unread', label: `${t('nt.f.unread')}${unread ? ` (${unread})` : ''}` },
          { value: 'security', label: t('nt.f.security') }, { value: 'payment', label: t('nt.f.payment') }, { value: 'plans', label: t('nt.f.plans') },
        ]} />
        <Button variant="secondary" disabled={unread === 0} onClick={() => void repo.markAllNotificationsRead().then(() => toast.push({ title: t('nt.allRead'), tone: 'success' }))}>{t('nt.markAll')}</Button>
      </div>
      <Async q={q}>{() => shown.length === 0 ? (
        <EmptyState title={t('nt.emptyTitle')} action={filter !== 'all' ? <Button variant="secondary" onClick={() => setFilter('all')}>{t('nt.showAll')}</Button> : undefined}>{t('nt.emptyBody')}</EmptyState>
      ) : (
        <ul className={s.plain} aria-label={t('nt.listLabel')}>
          {shown.map((n) => {
            const Icon = ICON[n.kind] ?? Bell; const go = linkFor(n);
            const held = n.quiet.delayed;
            return (
              <li key={n.id} className={`${s.item} ${n.read ? '' : s.unread}`} data-testid="notification">
                <div className={s.itemHead}>
                  <span className={s.itemIcon}><Icon size={22} aria-hidden /></span>
                  <div className={s.itemBody}>
                    <p className={s.itemTitle}>{n.title}</p>
                    <p>{n.body}</p>
                    <p className={s.itemMeta}>
                      <span className={`${s.tag} ${!n.read ? s.tagNew : ''}`}>{n.read ? t('nt.read') : t('nt.new')}</span>
                      <span className={s.tag}>{t(KIND_KEY[n.kind])}</span>
                      <time dateTime={n.deliveredAt}>{formatDateTime(n.deliveredAt, lang)}</time>
                      {held && <span className={`${s.tag} ${s.tagWarn}`}>{t('nt.heldTag', { from: n.createdAt.slice(11, 16), to: n.deliveredAt.slice(11, 16) })}</span>}
                      {n.alwaysDeliver && n.quiet.inWindow && <span className={`${s.tag} ${s.tagGood}`}>{t('nt.passedTag')}</span>}
                    </p>
                  </div>
                </div>
                <div className={s.itemActions}>
                  {go && <LinkButton to={go.to} size="sm" variant={n.severity === 'high' ? 'primary' : 'secondary'} onClick={() => { if (!n.read) void mark(n.id, true); }}>{t(go.labelKey)}</LinkButton>}
                  <button type="button" className={s.linkBtn} onClick={() => void mark(n.id, !n.read)}>{n.read ? t('nt.markUnread') : t('nt.markRead')}<span className="sr-only">: {n.title}</span></button>
                </div>
              </li>
            );
          })}
        </ul>
      )}</Async>
    </div>
  );
}

export default function NotificationsPage() {
  const { t } = useI18n();
  const [sp, setSp] = useSearchParams();
  const tab = sp.get('tab') === 'quiet' || sp.get('tab') === 'channels' ? sp.get('tab')! : 'inbox';
  const go = (id: string) => setSp(id === 'inbox' ? {} : { tab: id }, { replace: true });
  return (
    <div>
      <PageHeader title={t('nt.title')} lead={t('nt.lead')} />
      <Tabs label={t('nt.title')} idPrefix="nt" value={tab} onChange={go} items={[{ id: 'inbox', label: t('nt.tab.inbox') }, { id: 'quiet', label: t('nt.tab.quiet') }, { id: 'channels', label: t('nt.tab.channels') }]} />
      <div style={{ paddingBlock: 'var(--s-xl)' }}>
        <Workspace className={s.wsCompact} detailLabel={t('nt.title')} contextLabel={t('ctx.nt.title')} narrowContext="stack"
          detail={<>
            <TabPanel id="inbox" value={tab} idPrefix="nt"><Inbox /></TabPanel>
            <TabPanel id="quiet" value={tab} idPrefix="nt"><div className={s.section}><SectionHeader title={t('qw.title')} note={t('qw.lead')} /><QuietWindowPanel /></div></TabPanel>
            <TabPanel id="channels" value={tab} idPrefix="nt"><ChannelsPanel /></TabPanel>
          </>}
          context={<NotifContext tab={tab} onGo={go} />} />
      </div>
    </div>
  );
}
