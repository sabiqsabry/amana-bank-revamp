// Documents generated in the browser from mock data: statement, profit certificate, balance confirmation letter.
// Each builder returns structured data (for the printable sheet) and there is a plain-text rendering (download / copy).
import { formatDate, formatTime } from './dates';
import { hijriLabel } from './hijri';
import { csvCell, toCsv } from './ledger';
import { formatMoney } from './money';
import type { Account, Minor, ProfitStatement, Transaction, YmdString } from './models';
import type { DocumentKind } from './servicing';

export const DOCUMENT_TITLES: Record<DocumentKind, string> = { statement: 'Account statement', profit_certificate: 'Profit certificate', balance_letter: 'Balance confirmation letter' };
export const DEMO_FOOTER = 'Unofficial redesign concept. Demo data. This is not a bank document and has no legal effect.';
export const ANNOUNCED_NOT_GUARANTEED = 'Profit is announced after each period and shared at the stated ratio. Announced profit is not a guarantee of future profit.';

export interface StatementData {
  account: Account; periodStart: YmdString; periodEnd: YmdString; openingMinor: Minor; closingMinor: Minor; creditsMinor: Minor; debitsMinor: Minor;
  rows: Transaction[]; notPosted: Transaction[];
}
/** `txns` may be in any order; only the account's own are used. Posted rows only fill the table; pending/held/failed are listed apart. */
export function buildStatement(account: Account, txns: Transaction[], periodStart: YmdString, periodEnd: YmdString): StatementData {
  const mine = txns.filter((t) => t.accountId === account.id);
  const posted = mine.filter((t) => t.status === 'completed').sort((a, b) => a.postedAt.localeCompare(b.postedAt) || a.id.localeCompare(b.id));
  const before = posted.filter((t) => t.valueDate < periodStart);
  const openingMinor = before.length ? before.at(-1)!.balanceAfter! : account.openingBalanceMinor;
  const rows = posted.filter((t) => t.valueDate >= periodStart && t.valueDate <= periodEnd);
  const creditsMinor = rows.filter((t) => t.amount > 0).reduce((s, t) => s + t.amount, 0);
  const debitsMinor = rows.filter((t) => t.amount < 0).reduce((s, t) => s - t.amount, 0);
  const notPosted = mine.filter((t) => t.status !== 'completed' && t.valueDate >= periodStart && t.valueDate <= periodEnd);
  return { account, periodStart, periodEnd, openingMinor, closingMinor: openingMinor + creditsMinor - debitsMinor, creditsMinor, debitsMinor, rows, notPosted };
}

export interface BalanceLetterData { account: Account; asOf: YmdString; ledgerMinor: Minor; /** Only known for today. */ availableMinor: Minor | null; holdsMinor: Minor | null; isToday: boolean }
export function buildBalanceLetter(account: Account, txns: Transaction[], asOf: YmdString, today: YmdString): BalanceLetterData {
  const last = txns.filter((t) => t.accountId === account.id && t.status === 'completed' && t.valueDate <= asOf).sort((a, b) => b.postedAt.localeCompare(a.postedAt) || b.id.localeCompare(a.id))[0];
  const ledgerMinor = last?.balanceAfter ?? account.openingBalanceMinor;
  const isToday = asOf >= today;
  return { account, asOf, ledgerMinor, availableMinor: isToday ? account.availableMinor : null, holdsMinor: isToday ? account.holdsMinor : null, isToday };
}

export interface CertificateData { account: Account; periodStart: YmdString; periodEnd: YmdString; rows: ProfitStatement[]; totalMinor: Minor }
/** Announced profit credited inside the period (by credit date). */
export function buildProfitCertificate(account: Account, statements: ProfitStatement[], periodStart: YmdString, periodEnd: YmdString): CertificateData {
  const rows = statements.filter((s) => s.accountId === account.id && s.creditedOn >= periodStart && s.creditedOn <= periodEnd).sort((a, b) => a.creditedOn.localeCompare(b.creditedOn));
  return { account, periodStart, periodEnd, rows, totalMinor: rows.reduce((s, r) => s + r.profitMinor, 0) };
}

const maskNo = (n: string) => `${'*'.repeat(Math.max(0, n.length - 4))}${n.slice(-4)}`;
const both = (d: YmdString, offset: number) => `${formatDate(d)} (${hijriLabel(d, offset)})`;

export function statementText(d: StatementData, offset: number, reference: string): string {
  const L = [
    'AMANA BANK (unofficial concept, demo data)', 'ACCOUNT STATEMENT', `Reference ${reference}`, '',
    `${d.account.name}  ${maskNo(d.account.number)}`, `Period: ${both(d.periodStart, offset)} to ${both(d.periodEnd, offset)}`, '',
    `Opening balance  ${formatMoney(d.openingMinor)}`, `Credits          ${formatMoney(d.creditsMinor)}`, `Debits           ${formatMoney(d.debitsMinor)}`, `Closing balance  ${formatMoney(d.closingMinor)}`, '',
    'Date        Description                               Amount (debit/credit)        Balance',
  ];
  for (const t of d.rows) L.push(`${t.valueDate}  ${t.description.slice(0, 38).padEnd(38)}  ${(`${formatMoney(t.amount, { sign: 'always' })} ${t.amount < 0 ? 'debit' : 'credit'}`).padStart(28)}  ${formatMoney(t.balanceAfter ?? 0)}`);
  if (d.notPosted.length) { L.push('', 'Not posted (no effect on the closing balance above):'); for (const t of d.notPosted) L.push(`  ${t.valueDate}  ${t.description}  ${formatMoney(t.amount)}  ${t.status}${t.meta.failureReason ? `: ${t.meta.failureReason}` : ''}`); }
  L.push('', DEMO_FOOTER);
  return L.join('\n');
}
export function statementCsv(d: StatementData): string {
  const head = [`# Statement ${d.account.name} ${maskNo(d.account.number)}`, `# ${d.periodStart} to ${d.periodEnd}`, `# opening ${formatMoney(d.openingMinor)}, closing ${formatMoney(d.closingMinor)}`].map((l) => csvCell(l)).join('\r\n');
  return `${head}\r\n${toCsv(d.rows)}`;
}
export function certificateText(d: CertificateData, offset: number, reference: string): string {
  const L = ['AMANA BANK (unofficial concept, demo data)', 'PROFIT CERTIFICATE', `Reference ${reference}`, '', `${d.account.name}  ${maskNo(d.account.number)}`, `Period: ${both(d.periodStart, offset)} to ${both(d.periodEnd, offset)}`, ''];
  if (!d.rows.length) L.push('No announced profit was credited in this period.');
  for (const r of d.rows) L.push(`${r.month}  avg daily ${formatMoney(r.avgDailyBalanceMinor)}  ratio ${r.customerRatioPct}:${r.bankRatioPct}  credited ${r.creditedOn}  ${formatMoney(r.profitMinor)}`);
  L.push('', `Total announced profit credited: ${formatMoney(d.totalMinor)}`, '', ANNOUNCED_NOT_GUARANTEED, 'Illustrative. Not a Shariah ruling.', DEMO_FOOTER);
  return L.join('\n');
}
export function letterText(d: BalanceLetterData, offset: number, reference: string, holder: string): string {
  const L = ['AMANA BANK (unofficial concept, demo data)', 'BALANCE CONFIRMATION LETTER', `Reference ${reference}`, '', 'To whom it may concern,', '',
    `This confirms that ${holder} holds ${d.account.name} (${maskNo(d.account.number)}), held as ${d.account.contractIds.join(' and ')}, with ledger balance of ${formatMoney(d.ledgerMinor)} at close of business on ${both(d.asOf, offset)}.`];
  if (d.availableMinor != null) L.push(`Available balance now: ${formatMoney(d.availableMinor)} (holds ${formatMoney(d.holdsMinor ?? 0)}).`);
  L.push('', 'The balance can change after this date. It is not a commitment to lend or a guarantee of funds.', '', DEMO_FOOTER);
  return L.join('\n');
}
export const stampOf = (iso: string) => `${formatDate(iso.slice(0, 10))}, ${formatTime(iso)}`;
