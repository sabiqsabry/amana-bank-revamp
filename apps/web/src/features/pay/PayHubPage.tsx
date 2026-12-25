// Pay hub: a considered three-pane page, not a tile grid. Left: the ways to pay as an index. Centre: who you usually send to.
// Right: what is coming up and what is left of today's limits.
import { CalendarClock, CalendarDays, Landmark, QrCode, Receipt, Send, UserPlus, Users } from 'lucide-react';
import { EmptyState, ErrorState, LinkButton, ListRow, ListRows, LoadingRegion, Money, PageHeader, SectionHeader, SkeletonRows, Workspace } from '../../design';
import { useMeta, useQuery } from '../../data/query';
import { useT } from '../../i18n';
import { paths } from '../../app/routes';
import { addDays, formatDate, nextOccurrence } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import { initialsOf } from '../../domain/pay';
import { limitHeadroom, type LimitKind } from '../../domain/rules';
import { usePayees, useRecentPayees } from './PayParts';
import s from './pay.module.css';

export default function PayHubPage() {
  const t = useT();
  const meta = useMeta(); const payees = usePayees(); const recent = useRecentPayees();
  const sched = useQuery(['scheduled'], (r) => r.listScheduled());
  const bills = useQuery(['billAccounts'], (r) => r.listBillAccounts());
  const billers = useQuery(['billers'], (r) => r.listBillers(), { live: false });
  const limits = useQuery(['limits'], (r) => r.getLimits());

  const ways = [
    { to: paths.pay.transfer(), icon: Send, k: 'send' as const },
    { to: paths.pay.scan(), icon: QrCode, k: 'scan' as const },
    { to: paths.pay.bills(), icon: Receipt, k: 'bills' as const },
    { to: paths.pay.transfer({ to: 'own' }), icon: Landmark, k: 'own' as const },
    { to: paths.pay.scheduled(), icon: CalendarClock, k: 'scheduled' as const },
    { to: paths.pay.payees(), icon: Users, k: 'payees' as const },
  ];
  const index = (
    <nav aria-label={t('pay.hub.waysLabel')}>
      <SectionHeader title={t('pay.hub.ways')} />
      <ListRows>
        {ways.map((w) => <ListRow key={w.k} to={w.to} leading={<span className={s.wayIcon} aria-hidden><w.icon size={20} /></span>} title={t(`pay.hub.${w.k}` as const)} subtitle={t(`pay.hub.${w.k}.d` as const)} />)}
      </ListRows>
    </nav>
  );

  const err = payees.error ?? meta.error;
  const list = payees.data ?? [];
  const lastById = new Map((recent.data ?? []).map((r) => [r.payeeId, r]));
  const order = [...list].sort((a, b) => Number(b.favourite) - Number(a.favourite) || (lastById.get(b.id)?.postedAt ?? '').localeCompare(lastById.get(a.id)?.postedAt ?? '') || a.name.localeCompare(b.name)).slice(0, 7);
  const centre = (
    <section aria-labelledby="hub-send">
      <SectionHeader id="hub-send" title={t('pay.hub.sendTo')} note={t('pay.hub.sendToNote')} action={<LinkButton to={paths.pay.payees()} variant="quiet" size="sm">{t('pay.hub.payees')}</LinkButton>} />
      {err ? <ErrorState error={err} onRetry={() => void payees.refetch()} compact />
        : payees.isLoading ? <LoadingRegion><SkeletonRows rows={5} cols={2} /></LoadingRegion>
          : (
            <>
              {list.length === 0 && <EmptyState compact title={t('pay.hub.noPayees')} action={<LinkButton to={paths.pay.payees()} variant="secondary">{t('pay.pe.add')}</LinkButton>}>{t('pay.hub.noPayeesBody')}</EmptyState>}
              <ListRows label={t('pay.hub.sendTo')}>
                {order.map((p) => {
                  const last = lastById.get(p.id);
                  return <ListRow key={p.id} to={paths.pay.transfer({ payee: p.id })} leading={<span className={s.avatar} aria-hidden>{initialsOf(p.name)}</span>} title={p.nickname}
                    subtitle={`${p.bankName} · ••••${p.accountNumber.slice(-4)}`} trailing={<span className={s.lastSent}>{last ? t('pay.hub.lastSent', { date: formatDate(last.postedAt.slice(0, 10)) }) : t('pay.hub.neverSent')}</span>} />;
                })}
                <ListRow to={paths.pay.transfer()} leading={<span className={`${s.avatar} ${s.avatarNew}`} aria-hidden><UserPlus size={18} /></span>} title={t('pay.hub.newRecipient')} subtitle={t('pay.hub.newRecipient.d')} />
              </ListRows>
            </>
          )}
    </section>
  );

  const today = meta.data?.today;
  const horizon = today ? addDays(today, 30) : '';
  const comingSched = today ? (sched.data ?? []).filter((x) => x.status === 'active' && x.nextRunOn <= horizon).map((x) => ({ key: x.id, on: x.nextRunOn, title: x.name, note: t('pay.hub.schedDue', { date: formatDate(x.nextRunOn) }), amount: x.amountMinor, variable: x.amountIsVariable, to: paths.pay.scheduled() })) : [];
  const comingBills = today ? (bills.data ?? []).map((b) => { const on = nextOccurrence(b.dueDay, today); const bl = billers.data?.find((x) => x.id === b.billerId); return { key: b.id, on, title: `${bl?.short ?? ''} ${b.nickname}`.trim(), note: t('pay.hub.billDue', { date: formatDate(on) }), amount: b.typicalAmountMinor, variable: true, to: paths.pay.bills({ bill: b.id }) }; }).filter((x) => x.on <= horizon) : [];
  const coming = [...comingSched, ...comingBills].sort((a, b) => a.on.localeCompare(b.on)).slice(0, 6);
  const kinds: { k: LimitKind; label: string }[] = [{ k: 'otherBank', label: t('pay.hub.limit.otherBank') }, { k: 'amana', label: t('pay.hub.limit.amana') }, { k: 'bills', label: t('pay.hub.limit.bills') }, { k: 'lankaQr', label: t('pay.hub.limit.lankaQr') }];
  const context = (
    <div className={s.hubContext}>
      <section aria-labelledby="hub-coming">
        <SectionHeader id="hub-coming" title={t('pay.hub.comingUp')} note={t('pay.hub.comingUpNote')} />
        {sched.isLoading || bills.isLoading ? <LoadingRegion><SkeletonRows rows={3} cols={2} /></LoadingRegion> : coming.length === 0 ? <p className={s.sub}>{t('pay.hub.nothingComing')}</p> : (
          <ListRows>{coming.map((c) => <ListRow key={c.key} to={c.to} title={c.title} subtitle={c.note} trailing={<Money minor={c.amount} sign="never" size="small" />} />)}</ListRows>
        )}
        <p className={s.hubLink}><CalendarDays size={14} aria-hidden /> <LinkButton to={paths.pay.scheduled()} variant="quiet" size="sm">{t('pay.hub.scheduled')}</LinkButton></p>
      </section>
      <section aria-labelledby="hub-limits">
        <SectionHeader id="hub-limits" title={t('pay.hub.limits')} />
        {limits.data ? (
          <ul className={s.limitList}>
            {kinds.map(({ k, label }) => {
              const h = limitHeadroom(limits.data!, k); const pct = h.dailyCapMinor ? Math.min(100, Math.round((h.usedTodayMinor / h.dailyCapMinor) * 100)) : 0;
              return (
                <li key={k} className={s.limit}>
                  <div className={s.limitHead}><span>{label}</span><span className={s.sub}>{t('pay.hub.limitLeft', { left: formatMoney(h.remainingMinor, { decimals: false }), cap: formatMoney(h.dailyCapMinor, { decimals: false }) })}</span></div>
                  <div className={s.meter} role="img" aria-label={`${label}: ${pct}%`}><i style={{ width: `${pct}%` }} /></div>
                </li>
              );
            })}
          </ul>
        ) : <LoadingRegion><SkeletonRows rows={3} cols={1} /></LoadingRegion>}
        <p className={s.hubLink}><LinkButton to={paths.me.limits()} variant="quiet" size="sm">{t('pay.hub.limitsLink')}</LinkButton></p>
      </section>
    </div>
  );

  return (
    <div className={s.hubPage}>
      <PageHeader title={t('pay.title')} lead={t('pay.lead')} />
      <Workspace list={index} detail={centre} context={context} listLabel={t('pay.hub.ways')} detailLabel={t('pay.hub.sendTo')} contextLabel={t('pay.hub.comingUp')} contextTitle={t('pay.hub.contextBtn')} stackAll className={s.hubWs} />
    </div>
  );
}
