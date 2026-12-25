// Pay an instalment through the shared pay pipeline: quote, review, authorise, result.
import { useState } from 'react';
import { paths } from '../../app/routes';
import { formatDate } from '../../domain/dates';
import { formatMoney } from '../../domain/money';
import type { Account } from '../../domain/models';
import { useRepo } from '../../data/context';
import { arrivalText, issueText, useT } from '../../i18n';
import { Field, LinkButton, Money, Select } from '../../design';
import { MoneyFlow, transferResultToFlow, useQuery, useIdemKey, type FlowResult } from './kit';
import s from './plan.module.css';

export function PayInstalment({ financingId, no, amountMinor, dueDate, accounts, open, onClose, name }: { financingId: string; no: number; amountMinor: number; dueDate: string; accounts: Account[]; open: boolean; onClose: () => void; name: string }) {
  const repo = useRepo(); const t = useT();
  const payFrom = accounts.filter((a) => a.type !== 'term_investment');
  const [from, setFrom] = useState(payFrom.find((a) => a.type === 'current')?.id ?? payFrom[0]?.id ?? 'acc-cur');
  const key = useIdemKey(open, `inst-${financingId}-${no}`);
  const acc = payFrom.find((a) => a.id === from);
  const req = { fromAccountId: from, to: { type: 'financing' as const, id: financingId, instalmentNo: no }, amountMinor };
  const quote = useQuery(['inst-quote', financingId, no, from, open], (r) => r.quoteTransfer(req), { enabled: open, live: false });
  const run = async (): Promise<FlowResult> => {
    const res = await repo.authoriseTransfer({ quoteId: quote.data!.quoteId, idempotencyKey: key });
    const f = transferResultToFlow(t, res, { what: t('pl.pi.what', { no }), fromBefore: acc?.balanceMinor ?? 0 });
    return { ...f, next: res.transactionId ? <LinkButton to={paths.accounts.receipt(res.transactionId)} variant="secondary">{t('pl.viewReceipt')}</LinkButton> : undefined };
  };
  return (
    <MoneyFlow open={open} onClose={onClose} title={t('pl.pi.title', { no })} intro={t('pl.pi.intro', { name })}
      loading={quote.isLoading} loadError={quote.error} onRetry={() => void quote.refetch()}
      rows={quote.data ? [
        { label: t('pl.pi.inst'), value: t('pl.pi.noDue', { no, date: formatDate(dueDate) }) }, { label: t('pl.amount'), value: <Money minor={quote.data.request.amountMinor} size="body" alwaysShow /> }, { label: t('pl.fee'), value: <Money minor={quote.data.feeMinor} size="body" alwaysShow /> },
        { label: t('pl.rail'), value: quote.data.railName }, { label: t('pl.arrives'), value: arrivalText(t, quote.data.arrival) }, { label: t('pl.to'), value: quote.data.recipient.name }, { label: t('pl.from'), value: acc?.name ?? '' }, { label: t('pl.balanceAfter'), value: <Money minor={quote.data.balanceAfterMinor} size="body" alwaysShow /> },
      ] : []}
      footnote={<Field label={t('pl.payFrom')}><Select value={from} onChange={(e) => setFrom(e.target.value)}>{payFrom.map((a) => <option key={a.id} value={a.id}>{t('pl.zk.availOpt', { name: a.name, amt: formatMoney(a.availableMinor, { decimals: false }) })}</option>)}</Select></Field>}
      issues={quote.data?.issues.map((i) => issueText(t, i))} notices={[...(quote.data?.notices ?? []), t('pl.illustrative')]} authoriseLabel={t('pl.zk.authorise')} onAuthorise={run} />
  );
}
void s;
