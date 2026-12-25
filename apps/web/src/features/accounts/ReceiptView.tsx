// The receipt: one component for the full page, the drawer in the history, and the printed copy.
import { useEffect, useState, type ReactNode } from 'react';
import { Link } from 'react-router';
import { Check, Copy, Download, ExternalLink, Printer, Share2 } from 'lucide-react';
import { paths } from '../../app/routes';
import { formatDateLong, formatTime } from '../../domain/dates';
import { receiptText, statusNote } from '../../domain/ledger';
import { maskAccount } from '../../domain/rules';
import type { Lang, Receipt } from '../../domain/models';
import { Button, ContractChip, Money, Rosette, cx, useToast } from '../../design';
import { useI18n } from '../../i18n';
import { CATEGORY_LABEL, RAIL_LABEL, copyText, downloadText, useHijri } from './common';
import './print.css';
import s from './accounts.module.css';

export interface ReceiptViewProps { receipt: Receipt; lang: Lang; /** 'page' shows Print; 'drawer' links to the page instead. */ variant?: 'page' | 'drawer'; headingId?: string }
export function ReceiptView({ receipt: r, lang, variant = 'page', headingId }: ReceiptViewProps) {
  const { t } = useI18n();
  const toast = useToast();
  const hijri = useHijri();
  const tx = r.transaction;
  const note = statusNote(tx);
  const [copied, setCopied] = useState<'ref' | 'text' | null>(null);
  useEffect(() => { if (!copied) return; const id = setTimeout(() => setCopied(null), 2000); return () => clearTimeout(id); }, [copied]);
  const hj = hijri(tx.valueDate);
  const text = receiptText(r, hj);
  const canShare = typeof navigator !== 'undefined' && typeof navigator.share === 'function';
  const doCopy = async (what: 'ref' | 'text') => {
    const ok = await copyText(what === 'ref' ? tx.reference : text);
    if (ok) setCopied(what); else toast.push({ title: t('ac.copyFailed'), body: tx.reference, tone: 'error' });
  };
  const who = tx.counterparty?.name ?? (r.counterTransaction ? 'Your own account' : null);
  const Row = ({ k, children }: { k: string; children: ReactNode }) => <><dt>{k}</dt><dd>{children}</dd></>;
  return (
    <article className={cx(s.receipt, variant === 'drawer' && s.receiptDrawer)} data-print-area aria-labelledby={headingId}>
      <div className={s.receiptMark} aria-hidden><Rosette place="receipt" variant="single" draw opacity={0.1} /></div>
      <header className={s.receiptHead} data-print-keep>
        <p className={s.eyebrow}>{t('ac.receipt')} · {tx.status === 'completed' ? t('common.completed') : tx.status === 'failed' ? t('common.failed') : tx.status === 'held' ? t('common.held') : t('common.pending')}</p>
        <h2 id={headingId} className={s.receiptTitle}>{tx.description}</h2>
        <Money minor={tx.amount} sign="always" word size="lead" tone={tx.status === 'failed' ? 'muted' : 'default'} className={tx.status === 'failed' ? s.amtMuted : undefined} />
        <p className={s.receiptWhen}>{formatDateLong(tx.valueDate, lang)}, {formatTime(tx.postedAt)}{hj && <span className={s.hijriTag}><i aria-hidden /> {hj}</span>}</p>
      </header>
      {note && <p className={cx(s.noteBox, s[`st-${tx.status}`])} role="note"><b>{note.title}.</b> {note.body}</p>}
      <dl className={s.facts}>
        <Row k={t('ac.account')}>{r.account.name} · {maskAccount(r.account.number).slice(-8)}</Row>
        {who && <Row k={tx.direction === 'debit' ? t('ac.to') : t('ac.from')}>{who}{tx.counterparty?.bank ? <span className="muted"> · {tx.counterparty.bank}</span> : null}</Row>}
        {tx.counterparty?.merchant && <Row k={t('ac.merchant')}>{tx.counterparty.merchant.name}, {tx.counterparty.merchant.city}</Row>}
        <Row k={t('ac.rail')}>{RAIL_LABEL[tx.rail] ?? tx.rail}</Row>
        <Row k={t('ac.category')}>{CATEGORY_LABEL[tx.category]}</Row>
        <Row k={t('ac.reference')}><span className="mono">{tx.reference}</span></Row>
        {r.fee && <Row k={t('ac.fee')}><Money minor={Math.abs(r.fee.amount)} size="small" /></Row>}
        {r.potName && <Row k={t('ac.pot')}>{r.potName}</Row>}
        {tx.meta.note && <Row k={t('ac.note')}>{tx.meta.note}</Row>}
        {tx.meta.purpose && <Row k={t('ac.purpose')}>{tx.meta.purpose}</Row>}
        {tx.balanceAfter != null && <Row k={t('ac.col.balanceAfter')}><Money minor={tx.balanceAfter} size="small" /></Row>}
        <Row k={t('ac.heldAs')}>{r.account.contractIds.map((c) => <ContractChip key={c} id={c} size="sm" />)}</Row>
      </dl>
      <p className={s.fine}>{t('ac.receiptFine')}</p>
      <div className={cx(s.actions, 'no-print')}>
        <Button size="sm" icon={copied === 'ref' ? <Check size={16} aria-hidden /> : <Copy size={16} aria-hidden />} onClick={() => void doCopy('ref')}>{copied === 'ref' ? t('ac.copied') : t('ac.copyReference')}</Button>
        <Button size="sm" icon={copied === 'text' ? <Check size={16} aria-hidden /> : <Copy size={16} aria-hidden />} onClick={() => void doCopy('text')}>{copied === 'text' ? t('ac.copied') : t('ac.copyText')}</Button>
        <Button size="sm" icon={<Download size={16} aria-hidden />} onClick={() => downloadText(`receipt-${tx.reference}.txt`, text)}>{t('ac.downloadText')}</Button>
        {canShare && <Button size="sm" icon={<Share2 size={16} aria-hidden />} onClick={() => void navigator.share({ title: tx.description, text }).catch(() => undefined)}>{t('ac.share')}</Button>}
        {variant === 'page'
          ? <Button size="sm" variant="primary" icon={<Printer size={16} aria-hidden />} onClick={() => window.print()}>{t('ac.print')}</Button>
          : <Link className={s.pageLink} to={paths.accounts.receipt(tx.id)}><ExternalLink size={16} aria-hidden />{t('ac.openReceipt')}</Link>}
      </div>
      <span className="sr-only" role="status" aria-live="polite">{copied ? t('ac.copied') : ''}</span>
    </article>
  );
}
