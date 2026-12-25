// RECEIPT: the printable page. Rosette draws once behind it (direction.md section 6, place 4).
import { useParams } from 'react-router';
import { paths } from '../../app/routes';
import { useQuery } from '../../data/query';
import { ErrorState, LinkButton, LoadingRegion, PageHeader, SkeletonRows } from '../../design';
import { useI18n } from '../../i18n';
import { ReceiptView } from './ReceiptView';
import s from './accounts.module.css';

export default function ReceiptPage() {
  const { txnId = '' } = useParams();
  const { t, lang } = useI18n();
  const q = useQuery(['receipt', txnId], (r) => r.getReceipt(txnId));
  const r = q.data;
  return (
    <div className={s.narrowPage}>
      <PageHeader
        title={t('ac.receipt')} lead={t('ac.receiptLead')}
        breadcrumb={[{ label: t('nav.accounts'), to: paths.accounts.list() }, { label: r?.account.name ?? '…', to: r ? paths.accounts.history(r.account.id) : undefined }, { label: t('ac.receipt') }]}
        actions={r && <LinkButton to={paths.accounts.history(r.account.id, { txn: r.transaction.id })} variant="quiet" size="sm">{t('ac.backToHistory')}</LinkButton>}
      />
      {q.isLoading ? <LoadingRegion label={t('common.loading')}><SkeletonRows rows={8} cols={2} /></LoadingRegion>
        : q.error ? <ErrorState error={q.error} onRetry={() => void q.refetch()} />
        : r ? <ReceiptView receipt={r} lang={lang} headingId="receipt-h" /> : null}
    </div>
  );
}
