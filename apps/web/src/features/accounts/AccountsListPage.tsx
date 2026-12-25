// ACCOUNTS: a three-pane workspace. Accounts list | the selected account's ledger | what it is held as (contract explainer, Share Bar).
import { Link, useSearchParams } from 'react-router';
import { paths } from '../../app/routes';
import { useMeta, useQuery } from '../../data/query';
import { maskAccount } from '../../domain/rules';
import type { Account } from '../../domain/models';
import { ContractChip, ErrorState, LoadingRegion, LinkButton, Money, PageHeader, SectionHeader, Skeleton, Workspace, cx } from '../../design';
import { useI18n } from '../../i18n';
import { AccountContext, AccountFigures, RecentActivity, accountTypeLabel } from './AccountParts';
import s from './accounts.module.css';

export default function AccountsListPage() {
  const { t, lang } = useI18n();
  const [params, setParams] = useSearchParams();
  const meta = useMeta();
  const accounts = useQuery(['accounts'], (r) => r.listAccounts());
  const list = accounts.data;
  const selId = params.get('a') ?? list?.[0]?.id ?? 'acc-sav';
  const sel = list?.find((a) => a.id === selId) ?? list?.[0];
  const txns = useQuery(['txns', 'account', selId, 'recent'], (r) => r.queryTransactions({ accountId: selId, limit: 10 }), { enabled: !!sel });
  const choose = (a: Account) => setParams({ a: a.id }, { replace: true, preventScrollReset: true });
  const total = list?.reduce((x, a) => x + a.balanceMinor, 0);

  const picker = (
    <div className={s.picker}>
      <SectionHeader title={t('ac.list')} id="acc-list-h" />
      {accounts.isLoading ? <LoadingRegion label={t('common.loading')}><Skeleton h="4.5rem" /><Skeleton h="4.5rem" /><Skeleton h="4.5rem" /></LoadingRegion>
        : accounts.error ? <ErrorState error={accounts.error} onRetry={() => void accounts.refetch()} compact />
        : (
          <ul className={s.pickList} aria-labelledby="acc-list-h">
            {list?.map((a) => (
              <li key={a.id}>
                <button type="button" className={cx(s.pick, a.id === sel?.id && s.pickOn)} aria-current={a.id === sel?.id ? 'true' : undefined} onClick={() => choose(a)}>
                  <span className={s.pickName}>{a.name}</span>
                  <span className={s.pickSub}>{accountTypeLabel(a)} · {maskAccount(a.number).slice(-8)}</span>
                  <Money minor={a.balanceMinor} size="body" className={s.pickBal} />
                  {a.holdsMinor > 0 && <span className={s.pickHold}>{t('ac.holdsShort')}</span>}
                </button>
                <div className={s.pickChips}>{a.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</div>
              </li>
            ))}
          </ul>
        )}
      {total != null && <p className={s.pickTotal}><span>{t('ac.allAccounts')}</span><Money minor={total} size="small" /></p>}
    </div>
  );

  const detail = (
    <div className={s.stack}>
      {!sel ? <LoadingRegion label={t('common.loading')}><Skeleton h="6rem" /><Skeleton h="14rem" /></LoadingRegion> : (
        <>
          <div className={s.ledgerHead}>
            <h2 className={s.ledgerName}>{sel.name}</h2>
            <p className={s.ctxSub}>{accountTypeLabel(sel)} · {maskAccount(sel.number)} · {sel.branch}</p>
          </div>
          <AccountFigures account={sel} />
          <section aria-labelledby="acc-recent-h" className={s.block}>
            <SectionHeader title={t('ac.recent')} id="acc-recent-h" action={<Link to={paths.accounts.history(sel.id)}>{t('ac.history')}</Link>} />
            <RecentActivity rows={txns.data?.items} loading={txns.isLoading} error={txns.error} onRetry={() => void txns.refetch()} lang={lang} accountId={sel.id} />
          </section>
          <div className={s.actionRow}>
            <LinkButton to={paths.accounts.detail(sel.id)} variant="secondary" size="sm">{t('ac.openAccount')}</LinkButton>
            <LinkButton to={paths.accounts.statements(sel.id)} variant="secondary" size="sm">{t('ac.statementsLetters')}</LinkButton>
          </div>
        </>
      )}
    </div>
  );

  return (
    <div>
      <PageHeader title={t('ac.title')} lead={t('ac.lead')} />
      <Workspace
        stackAll narrowContext="stack" listLabel={t('ac.list')} detailLabel={t('ac.ledger')} contextLabel={t('ac.context')} contextTitle={t('ac.context')} contextButtonLabel={t('ac.contextBtn')}
        list={picker} detail={detail}
        context={sel ? <AccountContext account={sel} today={meta.data?.today} lang={lang} /> : <Skeleton h="12rem" />}
      />
    </div>
  );
}
