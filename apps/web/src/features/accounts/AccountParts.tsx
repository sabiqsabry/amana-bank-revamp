// Pieces shared by the accounts list and account detail: the figures, the context column, the recent-activity block.
import { Link, useNavigate } from 'react-router';
import { paths } from '../../app/routes';
import { daysBetween, formatDate, formatMonth } from '../../domain/dates';
import { formatBps } from '../../domain/money';
import type { Account, Lang, Transaction } from '../../domain/models';
import { ContractChip, ContractPanel, EmptyState, ErrorState, LoadingRegion, Money, ShareBar, SkeletonRows } from '../../design';
import { useI18n } from '../../i18n';
import { TxnTable } from './TxnTable';
import s from './accounts.module.css';

export const accountTypeLabel = (a: Account) => (a.type === 'savings' ? 'Savings' : a.type === 'current' ? 'Current' : 'Term investment');

export function AccountFigures({ account: a }: { account: Account }) {
  const { t } = useI18n();
  const rows: { k: string; v: number; note?: string; strong?: boolean }[] = [
    { k: t('ac.available'), v: a.availableMinor, note: t('ac.availableNote'), strong: true },
    { k: t('ac.holds'), v: a.holdsMinor, note: a.holdsMinor ? t('ac.holdsNote') : t('ac.noHolds') },
    ...(a.potsTotalMinor ? [{ k: t('ac.inPots'), v: a.potsTotalMinor, note: t('ac.inPotsNote') }] : []),
    ...(a.type !== 'term_investment' ? [{ k: t('ac.free'), v: a.freeToSpendMinor, note: t('ac.freeNote') }] : []),
    ...(a.minimumBalanceMinor ? [{ k: t('ac.minimum'), v: a.minimumBalanceMinor }] : []),
  ];
  return (
    <div className={s.figures}>
      <div className={s.ledgerBal}>
        <span className={s.figLabel}>{t('ac.ledgerBalance')}</span>
        <Money minor={a.balanceMinor} size="balance" settle />
        <span className={s.figNote}>{t('ac.ledgerNote')}</span>
      </div>
      <dl className={s.figList}>
        {rows.map((r) => (
          <div key={r.k} className={s.figRow}>
            <dt>{r.k}{r.note && <span className={s.figNote}>{r.note}</span>}</dt>
            <dd><Money minor={r.v} size={r.strong ? 'lead' : 'body'} /></dd>
          </div>
        ))}
      </dl>
    </div>
  );
}

/** Context column for one account: what it is held as (contract explainer), the Share Bar, the facts, and where to go next. */
export function AccountContext({ account: a, today, lang }: { account: Account; today?: string; lang: Lang }) {
  const { t } = useI18n();
  const term = a.term; const lastRate = term?.announcedRatesPast.at(-1);
  return (
    <div className={s.ctx}>
      {a.contractIds.map((c, i) => (
        <div key={c} className={s.ctxPanel}>
          <ContractPanel id={c}>
            {i === 0 && a.profitSharing && (
              <div className={s.ctxBlock}>
                <ShareBar customerBps={a.profitSharing.customerPct * 100} labels={{ customer: t('ac.you'), bank: 'Amãna' }} size="lg" description={`${a.name}. Profit-sharing ratio ${a.profitSharing.label}`} />
                <p className={s.ctxNote}>{t('ac.ratioNote', { label: a.profitSharing.label })}</p>
              </div>
            )}
          </ContractPanel>
        </div>
      ))}
      {term && (
        <dl className={s.ctxFacts}>
          <dt>{t('ac.principal')}</dt><dd><Money minor={term.principalMinor} size="small" /></dd>
          <dt>{t('ac.term')}</dt><dd>{term.tenorMonths} {t('ac.months')}</dd>
          <dt>{t('ac.matures')}</dt><dd>{formatDate(term.maturityDate, lang)}{today ? ` (${daysBetween(today, term.maturityDate)} ${t('ac.days')})` : ''}</dd>
          {lastRate && <><dt>{t('ac.announced')} {formatMonth(lastRate.month, lang)}</dt><dd>{formatBps(lastRate.annualisedRateBps)}</dd></>}
        </dl>
      )}
      {!a.profitSharing && !term && <p className={s.ctxNote}>{t('ac.noShare')}</p>}
      <nav className={s.ctxLinks} aria-label={t('ac.related')}>
        <Link to={paths.accounts.history(a.id)}>{t('ac.history')}</Link>
        {a.profitSharing && <Link to={paths.accounts.profitStatement()}>{t('ac.profitStatement')}</Link>}
        <Link to={paths.accounts.statements(a.id)}>{t('ac.statementsLetters')}</Link>
        {term && <Link to={paths.plan.investment(a.id)}>{t('ac.termInvestment')}</Link>}
      </nav>
    </div>
  );
}

export function RecentActivity({ rows, loading, error, onRetry, lang, accountId, limit = 10 }: { rows: Transaction[] | undefined; loading: boolean; error: unknown; onRetry: () => void; lang: Lang; accountId: string; limit?: number }) {
  const { t } = useI18n();
  const navigate = useNavigate();
  if (loading) return <LoadingRegion label={t('common.loading')}><SkeletonRows rows={6} cols={3} /></LoadingRegion>;
  if (error) return <ErrorState error={error} onRetry={onRetry} />;
  if (!rows?.length) return <EmptyState title={t('ac.emptyTitle')} compact action={<Link to={paths.pay.transfer({ from: accountId })}>{t('ac.emptyAction')}</Link>}>{t('ac.emptyBody')}</EmptyState>;
  return <TxnTable rows={rows.slice(0, limit)} lang={lang} caption={t('ac.recent')} onActivate={(x) => navigate(paths.accounts.history(accountId, { txn: x.id }))} />;
}
export { ContractChip };
