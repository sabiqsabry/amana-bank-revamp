// A printable document built in the browser from mock data: statement, profit certificate, balance confirmation letter.
// Rosette is allowed on printed statements and receipts (direction.md section 6, place 4).
import { Check, Copy, Download, Printer } from 'lucide-react';
import { useState } from 'react';
import { DEMO_FOOTER, ANNOUNCED_NOT_GUARANTEED, DOCUMENT_TITLES, certificateText, letterText, statementCsv, statementText, stampOf, type BalanceLetterData, type CertificateData, type StatementData } from '../../domain/documents';
import { formatDayMonth } from '../../domain/dates';
import { formatBps, formatMoney } from '../../domain/money';
import { maskAccount } from '../../domain/rules';
import type { Lang, Transaction } from '../../domain/models';
import type { DocumentRequest } from '../../domain/servicing';
import { Button, Money, Rosette, Table, type Column } from '../../design';
import { useI18n } from '../../i18n';
import { copyText, downloadText, useDualDate, useHijri } from './common';
import './print.css';
import s from './accounts.module.css';

export type SheetData = { kind: 'statement'; data: StatementData } | { kind: 'profit_certificate'; data: CertificateData } | { kind: 'balance_letter'; data: BalanceLetterData };

export function DocumentSheet({ sheet, request, offset, holder, lang, issuedAt }: { sheet: SheetData; request: Pick<DocumentRequest, 'reference' | 'format'> | { reference: string; format: 'pdf' }; offset: number; holder: string; lang: Lang; issuedAt: string }) {
  const { t } = useI18n();
  const dual = useDualDate(lang);
  const hijri = useHijri();
  const [copied, setCopied] = useState(false);
  const ref = request.reference;
  const text = sheet.kind === 'statement' ? statementText(sheet.data, offset, ref) : sheet.kind === 'profit_certificate' ? certificateText(sheet.data, offset, ref) : letterText(sheet.data, offset, ref, holder);
  const acct = sheet.data.account;
  const file = `${sheet.kind.replace('_', '-')}-${ref}`;
  const cols: Column<Transaction>[] = [
    { id: 'd', header: t('ac.col.date'), label: t('ac.col.date'), cell: (x) => formatDayMonth(x.valueDate, lang) },
    { id: 'x', header: t('ac.col.description'), label: '', primary: true, cell: (x) => x.description },
    { id: 'a', header: t('ac.col.amount'), label: t('ac.col.amount'), align: 'end', cell: (x) => <Money minor={x.amount} sign="always" word size="small" alwaysShow /> },
    { id: 'b', header: t('ac.col.balanceAfter'), label: t('ac.col.balanceAfter'), align: 'end', hideBelow: 'md', cell: (x) => <Money minor={x.balanceAfter ?? 0} size="small" alwaysShow /> },
  ];
  return (
    <section aria-labelledby="doc-h">
      <div className={`${s.docActions} no-print`}>
        <Button variant="primary" size="sm" icon={<Printer size={16} aria-hidden />} onClick={() => window.print()}>{t('ac.print')}</Button>
        <Button size="sm" icon={<Download size={16} aria-hidden />} onClick={() => downloadText(`${file}.txt`, text)}>{t('ac.downloadText')}</Button>
        {sheet.kind === 'statement' && <Button size="sm" icon={<Download size={16} aria-hidden />} onClick={() => downloadText(`${file}.csv`, statementCsv(sheet.data), 'text/csv')}>{t('ac.downloadCsv')}</Button>}
        <Button size="sm" icon={copied ? <Check size={16} aria-hidden /> : <Copy size={16} aria-hidden />} onClick={() => void copyText(ref).then((ok) => { if (ok) { setCopied(true); setTimeout(() => setCopied(false), 2000); } })}>{copied ? t('ac.copied') : t('ac.copyReference')}</Button>
      </div>
      <article className={s.paper} data-print-area>
        <div className={s.paperMark} aria-hidden><Rosette place="receipt" opacity={0.07} tile={64} /></div>
        <div className={s.letterhead}>
          <div><p className={s.brandWord}>Amãna Bank</p><p className={s.fine}>{t('common.unofficial')}</p></div>
          <p className={s.refBlock}><span>{t('ac.reference')}</span><span className="mono">{ref}</span><span>{t('ac.issued')} {dual(issuedAt.slice(0, 10))}</span></p>
        </div>
        <h2 id="doc-h" className={s.paperTitle}>{DOCUMENT_TITLES[sheet.kind]}</h2>
        <p className={s.paperSub}>{acct.name} · {maskAccount(acct.number)} · {acct.branch}</p>

        {sheet.kind === 'statement' && (
          <>
            <p className={s.stPeriod}>{dual(sheet.data.periodStart)} → {dual(sheet.data.periodEnd)}</p>
            <dl className={s.sumGrid}>
              <div><dt>{t('ac.opening')}</dt><dd><Money minor={sheet.data.openingMinor} size="small" alwaysShow /></dd></div>
              <div><dt>{t('ac.credits')}</dt><dd><Money minor={sheet.data.creditsMinor} size="small" alwaysShow /></dd></div>
              <div><dt>{t('ac.debits')}</dt><dd><Money minor={-sheet.data.debitsMinor} size="small" alwaysShow /></dd></div>
              <div><dt>{t('ac.closingBalance')}</dt><dd><Money minor={sheet.data.closingMinor} size="small" alwaysShow /></dd></div>
            </dl>
            <Table caption={t('ac.stmtRows')} columns={cols} rows={sheet.data.rows} getRowId={(x) => x.id} density="compact" empty={<p className={s.fine}>{t('ac.noRowsPeriod')}</p>} />
            {sheet.data.notPosted.length > 0 && (
              <div className={s.notPosted}>
                <h3>{t('ac.notPostedHead')}</h3>
                <ul>{sheet.data.notPosted.map((x) => <li key={x.id}>{formatDayMonth(x.valueDate, lang)} · {x.description} · {formatMoney(x.amount)} · <b>{x.status}</b>{x.meta.failureReason ? `: ${x.meta.failureReason}` : ''}</li>)}</ul>
              </div>
            )}
          </>
        )}

        {sheet.kind === 'profit_certificate' && (
          <>
            <p className={s.stPeriod}>{dual(sheet.data.periodStart)} → {dual(sheet.data.periodEnd)}</p>
            {sheet.data.rows.length === 0 ? <p>{t('ac.noProfitInPeriod')}</p> : (
              <table className={s.plainTable}>
                <caption className="sr-only">{DOCUMENT_TITLES.profit_certificate}</caption>
                <thead><tr><th scope="col">{t('ac.month')}</th><th scope="col">{t('ac.avgBalance')}</th><th scope="col">{t('ac.ratio')}</th><th scope="col">{t('ac.poolRate')}</th><th scope="col">{t('ac.credited')}</th></tr></thead>
                <tbody>{sheet.data.rows.map((r) => (
                  <tr key={r.id}><td>{r.month}<br /><span className={s.fine}>{t('ac.creditedOn', { date: `${r.creditedOn}${hijri(r.creditedOn) ? ` · ${hijri(r.creditedOn)}` : ''}` })}</span></td><td>{formatMoney(r.avgDailyBalanceMinor)}</td><td>{r.customerRatioPct} : {r.bankRatioPct}</td><td>{formatBps(r.poolGrossRateBps)}</td><td>{formatMoney(r.profitMinor)}</td></tr>
                ))}</tbody>
              </table>
            )}
            <p className={s.sum}>{t('ac.totalCredited')}: <b>{formatMoney(sheet.data.totalMinor)}</b></p>
            <p className={s.honest}>{ANNOUNCED_NOT_GUARANTEED}</p>
            <p className={s.fine}>{t('common.disclaimer')} {t('ac.demoRates')}</p>
          </>
        )}

        {sheet.kind === 'balance_letter' && (
          <div className={s.letter}>
            <p>To whom it may concern,</p>
            <p>{t('ac.letterBody', { name: holder, account: `${acct.name} (${maskAccount(acct.number)})`, date: dual(sheet.data.asOf) })}</p>
            <dl className={s.sumGrid}>
              <div><dt>{t('ac.ledgerBalance')}</dt><dd><Money minor={sheet.data.ledgerMinor} size="lead" alwaysShow /></dd></div>
              {sheet.data.availableMinor != null && <div><dt>{t('ac.available')}</dt><dd><Money minor={sheet.data.availableMinor} size="small" alwaysShow /></dd></div>}
              {sheet.data.holdsMinor != null && <div><dt>{t('ac.holds')}</dt><dd><Money minor={sheet.data.holdsMinor} size="small" alwaysShow /></dd></div>}
            </dl>
            <p className={s.fine}>{t('ac.letterNote')}</p>
          </div>
        )}
        <p className={s.paperFoot}>{DEMO_FOOTER} {t('ac.issuedAt', { when: stampOf(issuedAt) })}</p>
      </article>
    </section>
  );
}
