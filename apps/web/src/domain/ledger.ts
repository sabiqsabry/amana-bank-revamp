// Ledger view maths: search, filters, sort, paging, summaries, CSV and plain-text receipts. Pure functions, no UI.
import { addDays, formatDate, formatTime } from './dates';
import { formatMoney } from './money';
import type { Account, Minor, RailId, Receipt, Transaction, TxnCategory, TxnStatus, YmdString } from './models';

export type DatePreset = '7d' | '30d' | '90d' | 'all' | 'custom';
export interface LedgerFilters {
  search: string; preset: DatePreset; from: YmdString | ''; to: YmdString | '';
  direction: 'all' | 'in' | 'out'; category: TxnCategory | 'all'; status: TxnStatus | 'all'; rail: RailId | 'all';
}
export const DEFAULT_FILTERS: LedgerFilters = { search: '', preset: 'all', from: '', to: '', direction: 'all', category: 'all', status: 'all', rail: 'all' };
export type SortKey = 'date' | 'description' | 'amount' | 'status';
export interface SortState { key: SortKey; dir: 'asc' | 'desc' }

export function presetRange(preset: DatePreset, today: YmdString): { from: YmdString | null; to: YmdString | null } {
  if (preset === '7d') return { from: addDays(today, -6), to: today };
  if (preset === '30d') return { from: addDays(today, -29), to: today };
  if (preset === '90d') return { from: addDays(today, -89), to: today };
  return { from: null, to: null };
}

/** One lower-case haystack per row: what a person could reasonably type to find it. */
export function searchHaystack(t: Transaction): string {
  const m = t.counterparty?.merchant ?? t.meta.merchant;
  return [
    t.description, t.counterparty?.name, t.counterparty?.bank, m?.name, m?.city, t.reference, t.category, t.rail.replace('_', ' '), t.status, t.meta.note, t.meta.purpose, t.tags.join(' '),
    formatMoney(Math.abs(t.amount), { currency: false }), formatMoney(Math.abs(t.amount), { currency: false, decimals: false }), t.valueDate,
  ].filter(Boolean).join(' ').toLowerCase();
}

export function filterTransactions(rows: Transaction[], f: LedgerFilters, today: YmdString): Transaction[] {
  const range = f.preset === 'custom' ? { from: f.from || null, to: f.to || null } : presetRange(f.preset, today);
  const words = f.search.toLowerCase().split(/\s+/).filter(Boolean);
  return rows.filter((t) => {
    if (range.from && t.valueDate < range.from) return false;
    if (range.to && t.valueDate > range.to) return false;
    if (f.direction === 'in' && t.amount <= 0) return false;
    if (f.direction === 'out' && t.amount >= 0) return false;
    if (f.category !== 'all' && t.category !== f.category) return false;
    if (f.status !== 'all' && t.status !== f.status) return false;
    if (f.rail !== 'all' && t.rail !== f.rail) return false;
    if (words.length) { const h = searchHaystack(t); if (!words.every((w) => h.includes(w))) return false; }
    return true;
  });
}

const STATUS_ORDER: Record<TxnStatus, number> = { held: 0, pending: 1, completed: 2, failed: 3 };
export function sortTransactions(rows: Transaction[], s: SortState): Transaction[] {
  const sign = s.dir === 'asc' ? 1 : -1;
  const cmp = (a: Transaction, b: Transaction): number => {
    switch (s.key) {
      case 'amount': return a.amount - b.amount;
      case 'description': return a.description.localeCompare(b.description);
      case 'status': return STATUS_ORDER[a.status] - STATUS_ORDER[b.status];
      default: return a.postedAt.localeCompare(b.postedAt);
    }
  };
  // Ties fall back to id so the order is stable and "newest first" really is the ledger order.
  return [...rows].sort((a, b) => sign * cmp(a, b) || sign * a.id.localeCompare(b.id));
}

export function paginate<T>(rows: T[], page: number, size: number): { items: T[]; page: number; pages: number; from: number; to: number } {
  const pages = Math.max(1, Math.ceil(rows.length / size));
  const p = Math.min(Math.max(1, page), pages);
  const start = (p - 1) * size;
  return { items: rows.slice(start, start + size), page: p, pages, from: rows.length ? start + 1 : 0, to: Math.min(rows.length, start + size) };
}

/** Totals of what actually posted. Pending, held and failed rows are counted separately because they have not moved the ledger. */
export function summarise(rows: Transaction[]) {
  let inMinor = 0, outMinor = 0, pendingOutMinor = 0, completed = 0, notPosted = 0;
  for (const t of rows) {
    if (t.status === 'completed') { completed++; if (t.amount > 0) inMinor += t.amount; else outMinor -= t.amount; }
    else { notPosted++; if ((t.status === 'pending' || t.status === 'held') && t.amount < 0) pendingOutMinor -= t.amount; }
  }
  return { inMinor, outMinor, pendingOutMinor, completed, notPosted, count: rows.length };
}

export interface StatusNote { title: string; body: string }
/** Plain words for rows that have not simply posted. Null for completed rows. */
export function statusNote(t: Transaction): StatusNote | null {
  switch (t.status) {
    case 'pending': return { title: 'Pending', body: `Authorised but not posted yet. It already reduces what you can spend, but your ledger balance does not change until it settles${t.rail === 'CARD_POS' ? ' (usually 1 to 3 days)' : ''}.` };
    case 'held': return { title: 'On hold', body: `A hold, such as a fuel pre-authorisation, is set aside${t.meta.holdExpiresAt ? ` until ${formatDate(t.meta.holdExpiresAt.slice(0, 10))}, ${formatTime(t.meta.holdExpiresAt)}` : ''}. Only the real amount is charged; the rest is released automatically.` };
    case 'failed': return { title: 'Failed', body: `${t.meta.failureReason ?? 'This did not go through.'} Nothing was taken from your account.` };
    default: return null;
  }
}

const dec = (minor: Minor): string => { const neg = minor < 0; const a = Math.abs(minor); return `${neg ? '-' : ''}${Math.floor(a / 100)}.${String(a % 100).padStart(2, '0')}`; };
/** CSV cell per RFC 4180, plus a guard so a spreadsheet never runs text that starts with = + - @ as a formula. */
export function csvCell(v: string | number | null | undefined): string {
  let s = v == null ? '' : String(v);
  if (typeof v === 'string' && /^[=+\-@\t\r]/.test(s)) s = `'${s}`;
  return /[",\r\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
}
export const CSV_HEADER = ['Date', 'Time', 'Description', 'Counterparty', 'Category', 'Rail', 'Reference', 'Status', 'Direction', 'Amount (LKR)', 'Balance after (LKR)'];
export function toCsv(rows: Transaction[]): string {
  const lines = [CSV_HEADER.map(csvCell).join(',')];
  for (const t of rows) {
    lines.push([
      t.valueDate, formatTime(t.postedAt), t.description, t.counterparty?.name ?? '', t.category, t.rail, t.reference, t.status, t.direction === 'debit' ? 'debit' : 'credit',
      dec(t.amount), t.balanceAfter == null ? '' : dec(t.balanceAfter),
    ].map(csvCell).join(','));
  }
  return lines.join('\r\n') + '\r\n';
}

/** What gets copied, shared or downloaded as text. Unambiguous: sign and word, reference, status, "demo". */
export function receiptText(r: Receipt, hijri?: string): string {
  const t = r.transaction;
  const lines = [
    'Amana Bank (unofficial concept, demo data)', `Receipt: ${t.description}`,
    `${t.direction === 'debit' ? 'Debit' : 'Credit'}: ${formatMoney(Math.abs(t.amount))}`,
    `Date: ${formatDate(t.valueDate)}${hijri ? ` (${hijri})` : ''} ${formatTime(t.postedAt)}`,
    `Account: ${r.account.name} ${r.account.number.slice(-4).padStart(r.account.number.length, '*')}`,
    `Rail: ${t.rail.replace('_', ' ')}`, `Reference: ${t.reference}`, `Status: ${t.status}`,
  ];
  if (t.counterparty) lines.push(`${t.direction === 'debit' ? 'To' : 'From'}: ${t.counterparty.name}${t.counterparty.bank ? `, ${t.counterparty.bank}` : ''}`);
  if (r.fee) lines.push(`Fee: ${formatMoney(Math.abs(r.fee.amount))}`);
  if (t.balanceAfter != null) lines.push(`Balance after: ${formatMoney(t.balanceAfter)}`);
  if (t.status === 'failed' && t.meta.failureReason) lines.push(`Why it failed: ${t.meta.failureReason}`);
  lines.push('Illustrative demo record. Not a bank document.');
  return lines.join('\n');
}
export const accountLabel = (a: Pick<Account, 'name' | 'number'>): string => `${a.name} (${a.number.slice(-4)})`;
