// ACCOUNT DETAIL: the figures, why money is on hold, recent activity, and what the account is held as.
import { Link, useParams } from 'react-router';
import { Clock3, History, Lock } from 'lucide-react';
import { paths } from '../../app/routes';
import { useMeta, useQuery } from '../../data/query';
import { formatDateTime } from '../../domain/dates';
import { maskAccount } from '../../domain/rules';
import { statusNote } from '../../domain/ledger';
import { ContractChip, ErrorState, LinkButton, LoadingRegion, Money, PageHeader, SectionHeader, Skeleton, Workspace } from '../../design';
import { useI18n } from '../../i18n';
import { AccountContext, AccountFigures, RecentActivity, accountTypeLabel } from './AccountParts';
import s from './accounts.module.css';

export default function AccountDetailPage() {
  const { id = '' } = useParams();
  const { t, lang } = useI18n();
  const meta = useMeta();
  const acc = useQuery(['account', id], (r) => r.getAccount(id));
  const recent = useQuery(['txns', 'account', id, 'recent'], (r) => r.queryTransactions({ accountId: id, limit: 10 }), { enabled: !!acc.data });
  const open = useQuery(['txns', 'account', id, 'open'], (r) => r.queryTransactions({ accountId: id, status: ['pending', 'held'], limit: 20 }), { enabled: !!acc.data });
  const a = acc.data;
  const crumbs = [{ label: t('nav.accounts'), to: paths.accounts.list() }, { label: a?.name ?? '…' }];

  if (acc.error) return <div><PageHeader title={t('ac.title')} breadcrumb={crumbs} /><ErrorState error={acc.error} onRetry={() => void acc.refetch()} /></div>;
  return (
    <div>
      <PageHeader
        title={a?.name ?? <Skeleton h="1.2em" w="14rem" />} breadcrumb={crumbs}
        lead={a ? `${accountTypeLabel(a)} · ${maskAccount(a.number)} · ${a.branch}` : undefined}
        meta={a && <span className={s.chips}>{a.contractIds.map((c) => <ContractChip key={c} id={c} />)}</span>}
        actions={a && <><LinkButton to={paths.accounts.history(a.id)} icon={<History size={16} aria-hidden />}>{t('ac.history')}</LinkButton><LinkButton to={paths.accounts.statements(a.id)}>{t('ac.statementsLetters')}</LinkButton></>}
        shariah
      />
      <Workspace
        narrowContext="stack" detailLabel={t('ac.title')} contextLabel={t('ac.context')} contextTitle={t('ac.context')} contextButtonLabel={t('ac.contextBtn')}
        detail={!a ? <LoadingRegion label={t('common.loading')}><Skeleton h="7rem" /><Skeleton h="12rem" /></LoadingRegion> : (
          <div className={s.stack}>
            <AccountFigures account={a} />
            {open.data && open.data.items.length > 0 && (
              <section aria-labelledby="holds-h" className={s.block}>
                <SectionHeader title={t('ac.whyHolds')} id="holds-h" note={t('ac.whyHoldsNote')} />
                <ul className={s.holdList}>
                  {open.data.items.map((x) => { const n = statusNote(x)!; return (
                    <li key={x.id} className={s.holdItem}>
                      <div>
                        <p className={s.descTitle}>{x.description}</p>
                        <p className={s.statusLine}>{x.status === 'held' ? <Lock size={13} aria-hidden /> : <Clock3 size={13} aria-hidden />}<b>{n.title}</b> <span>{formatDateTime(x.postedAt, lang)}</span></p>
                        <p className={s.descSub}>{n.body}</p>
                      </div>
                      <Money minor={x.amount} sign="always" word />
                    </li>
                  ); })}
                </ul>
              </section>
            )}
            <section aria-labelledby="recent-h" className={s.block}>
              <SectionHeader title={t('ac.recent')} id="recent-h" action={<Link to={paths.accounts.history(a.id)}>{t('ac.history')}</Link>} />
              <RecentActivity rows={recent.data?.items} loading={recent.isLoading} error={recent.error} onRetry={() => void recent.refetch()} lang={lang} accountId={a.id} />
            </section>
            {a.profitSharing && (
              <p className={s.fine}>{t('ac.profitStatementHint')} <Link to={paths.accounts.profitStatement()}>{t('ac.profitStatement')}</Link></p>
            )}
          </div>
        )}
        context={a ? <AccountContext account={a} today={meta.data?.today} lang={lang} /> : <Skeleton h="12rem" />}
      />
    </div>
  );
}
