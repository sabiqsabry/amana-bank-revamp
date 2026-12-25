// Pure rules for the Pay feature: rail options, account-number checks, LANKAQR payloads, schedule maths. No UI, no I/O.
import { addDays, addMonths, daysBetween, daysInMonth, nextOccurrence, parseYmd, toYmd } from './dates';
import { formatMoney } from './money';
import type { Minor, Payee, Rail, RailId, YmdString } from './models';
import { chooseRail } from './rules';

// ── Rails ────────────────────────────────────────────────────────────────────────────────────────
export interface RailOption {
  rail: Rail; available: boolean; /** Why it cannot be used for this amount (or a plain note on its limits). */ reason: string; reasonKey?: string; reasonParams?: Record<string, string>; limitsKey: string; limitsParams: Record<string, string>;
  /** The cheapest suitable rail for the amount. */ recommended: boolean; limitsText: string; arrival: string;
}
/** "Next business day" after the cut-off, otherwise the rail's own arrival text. `time` is "HH:mm" Colombo. */
export function arrivalFor(rail: Rail, time: string): string {
  if (rail.cutoff && time > rail.cutoff && rail.id !== 'SLIPS') return 'Next business day (after the cut-off)';
  if (rail.cutoff && time > rail.cutoff) return 'Second business day (after the cut-off)';
  return rail.arrival;
}
export const railLimitsText = (r: Rail): string => (r.minMinor > 100 ? `${formatMoney(r.minMinor)} to ${formatMoney(r.maxMinor)}` : `Up to ${formatMoney(r.maxMinor)}`) + ' per payment';
export const railLimitsParts = (r: Rail): { key: string; params: Record<string, string> } => r.minMinor > 100 ? { key: 'issue.railRange', params: { min: formatMoney(r.minMinor), max: formatMoney(r.maxMinor) } } : { key: 'issue.railUpTo', params: { max: formatMoney(r.maxMinor) } };

/** The three rails for another bank, with availability for the typed amount (null = nothing typed yet). */
export function railOptions(rails: Rail[], o: { amountMinor: Minor | null; time: string }): RailOption[] {
  const ids: RailId[] = ['CEFTS', 'SLIPS', 'RTGS'];
  const rec = o.amountMinor != null && o.amountMinor > 0 ? chooseRail(rails, { toAmana: false, amountMinor: o.amountMinor }) : 'CEFTS';
  return ids.flatMap((id) => {
    const rail = rails.find((r) => r.id === id); if (!rail) return [];
    let reason = ''; let available = true; let reasonKey: string | undefined; let reasonParams: Record<string, string> | undefined;
    if (o.amountMinor != null && o.amountMinor > 0) {
      if (o.amountMinor < rail.minMinor) { available = false; reason = `${rail.name} starts at ${formatMoney(rail.minMinor)}.`; reasonKey = 'issue.railStarts'; reasonParams = { rail: rail.name, min: formatMoney(rail.minMinor) }; }
      else if (o.amountMinor > rail.maxMinor) { available = false; reason = `${rail.name} takes up to ${formatMoney(rail.maxMinor)} per payment.`; reasonKey = 'issue.railMax'; reasonParams = { rail: rail.name, max: formatMoney(rail.maxMinor) }; }
    }
    const lp = railLimitsParts(rail);
    return [{ rail, available, reason, reasonKey, reasonParams, limitsKey: lp.key, limitsParams: lp.params, recommended: id === rec, limitsText: railLimitsText(rail), arrival: arrivalFor(rail, o.time) }];
  });
}

// ── Account numbers ──────────────────────────────────────────────────────────────────────────────
export interface AccountCheck { ok: boolean; normalized: string; grouped: string; issue: string | null; issueKey?: string; issueParams?: Record<string, string | number> }
/** Pasting is always allowed: spaces, dashes and dots are stripped, then the shape is checked (8 to 18 digits). */
export function checkAccountNumber(input: string): AccountCheck {
  const normalized = input.replace(/[\s\-._]/g, '');
  const grouped = normalized.replace(/(\d{4})(?=\d)/g, '$1 ');
  if (!normalized) return { ok: false, normalized, grouped, issue: 'Enter or paste the account number.', issueKey: 'issue.acct.enter' };
  if (/\D/.test(normalized)) return { ok: false, normalized, grouped, issue: 'Account numbers have digits only. Remove any letters or symbols.', issueKey: 'issue.acct.digits' };
  if (normalized.length < 8) return { ok: false, normalized, grouped, issue: `That is ${normalized.length} digits. Account numbers have 8 to 18.`, issueKey: 'issue.acct.length', issueParams: { n: normalized.length } };
  if (normalized.length > 18) return { ok: false, normalized, grouped, issue: `That is ${normalized.length} digits. Account numbers have 8 to 18.`, issueKey: 'issue.acct.length', issueParams: { n: normalized.length } };
  return { ok: true, normalized, grouped, issue: null };
}

export type NameCheckStatus = 'match' | 'mismatch' | 'unverified';
export interface NameCheck { status: NameCheckStatus; holderName: string | null; message: string }
const squash = (s: string) => s.toLowerCase().replace(/\(demo\)/g, '').replace(/[^a-z0-9]/g, '');
/**
 * Simulated recipient name check. Most Sri Lankan banks do not return the account holder's name over CEFTS or SLIPS,
 * so we say so instead of pretending: a known payee is compared with the name you entered; anything else is "not verified".
 */
export function checkRecipientName(entered: string, account: string, bankName: string, payees: Payee[]): NameCheck {
  const known = payees.find((p) => p.accountNumber === account.replace(/\s/g, '') && p.bankName === bankName);
  if (!known) return { status: 'unverified', holderName: null, message: 'The receiving bank does not confirm names for this account. Check the name and number with the person before you send.' };
  if (!entered.trim() || squash(entered) === squash(known.name) || squash(known.name).includes(squash(entered))) return { status: 'match', holderName: known.name, message: `Matches your saved payee ${known.name}.` };
  return { status: 'mismatch', holderName: known.name, message: `This account is saved as ${known.name}, which is different from the name you entered.` };
}

/** Demo branch names per bank (the shared data lists banks only). Free text is still accepted. */
const COMMON = ['Colombo Fort', 'Colombo 3 (Kollupitiya)', 'Colombo 4 (Bambalapitiya)', 'Colombo 7', 'Wellawatte', 'Dehiwala', 'Nugegoda', 'Maharagama', 'Rajagiriya', 'Kandy', 'Galle', 'Negombo', 'Jaffna', 'Kurunegala', 'Matara'];
export function branchesFor(bank: string): string[] {
  if (!bank) return [];
  if (bank === 'Amãna Bank') return ['Head Office, Colombo 3', 'Bambalapitiya', 'Wellawatte', 'Maradana', 'Kandy', 'Galle'];
  return COMMON;
}

// ── LANKAQR (EMV merchant-presented payload, simplified) ─────────────────────────────────────────
export interface QrPayload { merchantName: string; city: string; qrId: string; mcc: string; amountMinor: Minor | null; billRef: string | null; currencyOk: boolean }
export type QrParse = { ok: true; payload: QrPayload } | { ok: false; error: string };

function tlv(s: string): Record<string, string> | null {
  const out: Record<string, string> = {}; let i = 0;
  while (i < s.length) {
    if (i + 4 > s.length) return null;
    const tag = s.slice(i, i + 2); const len = Number(s.slice(i + 2, i + 4));
    if (!/^\d{2}$/.test(tag) || !Number.isInteger(len) || i + 4 + len > s.length) return null;
    out[tag] = s.slice(i + 4, i + 4 + len); i += 4 + len;
  }
  return out;
}
/** CRC-16/CCITT-FALSE, as EMV QR uses, as 4 upper-case hex digits. */
export function crc16(s: string): string {
  let crc = 0xffff;
  for (let i = 0; i < s.length; i++) { crc ^= s.charCodeAt(i) << 8; for (let b = 0; b < 8; b++) crc = crc & 0x8000 ? ((crc << 1) ^ 0x1021) & 0xffff : (crc << 1) & 0xffff; }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}
const f = (tag: string, v: string) => `${tag}${String(v.length).padStart(2, '0')}${v}`;
/** Builds a demo payload (used by the sample buttons and tests). */
export function buildLankaQr(p: { merchantName: string; city: string; qrId: string; mcc?: string; amountMinor?: Minor | null; billRef?: string }): string {
  const acct = f('00', 'LK.LANKAQR') + f('01', p.qrId);
  let body = f('00', '01') + f('01', p.amountMinor ? '12' : '11') + f('26', acct) + f('52', p.mcc ?? '5499') + f('53', '144');
  if (p.amountMinor) body += f('54', (p.amountMinor / 100).toFixed(2));
  body += f('58', 'LK') + f('59', p.merchantName) + f('60', p.city);
  if (p.billRef) body += f('62', f('01', p.billRef));
  body += '6304';
  return body + crc16(body);
}
export function parseLankaQr(raw: string): QrParse {
  const s = raw.trim().replace(/[\r\n\t]+/g, ''); // line breaks from copy and paste; spaces inside names are real
  if (!s) return { ok: false, error: 'Paste the text from the QR code first.' };
  const top = tlv(s);
  if (!top || !top['00'] || !top['63']) return { ok: false, error: 'That does not look like a LANKAQR payload. It should start with 000201 and end with a 4-character check code.' };
  const body = s.slice(0, s.length - 4);
  if (crc16(body) !== s.slice(-4).toUpperCase()) return { ok: false, error: 'The check code does not match, so the QR text was changed or cut short. Copy it again.' };
  const acct = tlv(top['26'] ?? top['27'] ?? '');
  if (!acct || !acct['01']) return { ok: false, error: 'This QR has no merchant account. It may be for another scheme.' };
  if (!top['59']) return { ok: false, error: 'This QR has no merchant name, so we cannot show who you are paying.' };
  let amountMinor: Minor | null = null;
  if (top['54'] !== undefined) {
    const a = /^\d+(\.\d{1,2})?$/.test(top['54']) ? Math.round(Number(top['54']) * 100) : NaN;
    if (!Number.isSafeInteger(a) || a <= 0) return { ok: false, error: 'The amount inside this QR is not valid.' };
    amountMinor = a;
  }
  const extra = top['62'] ? tlv(top['62']) : null;
  return { ok: true, payload: { merchantName: top['59'], city: top['60'] ?? '', qrId: acct['01'], mcc: top['52'] ?? '', amountMinor, billRef: extra?.['01'] ?? null, currencyOk: (top['53'] ?? '144') === '144' } };
}

// ── Schedules ────────────────────────────────────────────────────────────────────────────────────
export type ScheduleMode = 'now' | 'later' | 'monthly';
export interface ScheduleChoice { mode: ScheduleMode; /** First (or only) run date. */ date: YmdString | null }
export const dayOfMonthOf = (ymd: YmdString): number => parseYmd(ymd).d;
/** Earliest date a later or recurring payment can start: tomorrow. */
export const earliestScheduleDate = (today: YmdString): YmdString => addDays(today, 1);
export function validateSchedule(c: ScheduleChoice, today: YmdString): string | null { return scheduleIssue(c, today)?.message ?? null; }
export function scheduleIssue(c: ScheduleChoice, today: YmdString): { key: string; message: string } | null {
  if (c.mode === 'now') return null;
  if (!c.date) return c.mode === 'later' ? { key: 'issue.sch.later', message: 'Choose the date to send on.' } : { key: 'issue.sch.monthly', message: 'Choose the date of the first payment.' };
  if (!/^\d{4}-\d{2}-\d{2}$/.test(c.date)) return { key: 'issue.sch.valid', message: 'Use a valid date.' };
  if (c.date <= today) return { key: 'issue.sch.after', message: 'Choose a date after today. To send today, choose Now.' };
  if (daysBetween(today, c.date) > 366) return { key: 'issue.sch.year', message: 'Scheduling is limited to one year ahead.' };
  return null;
}
/** The next `n` run dates of a monthly schedule. Months with fewer days run on their last day (31st becomes 30th, 28th...). */
export function upcomingRuns(first: YmdString, n: number): YmdString[] {
  const day = dayOfMonthOf(first); const out: YmdString[] = [];
  for (let i = 0; i < n; i++) {
    const base = addMonths(`${first.slice(0, 7)}-01`, i); const p = parseYmd(base);
    out.push(toYmd(p.y, p.m, Math.min(day, daysInMonth(p.y, p.m))));
  }
  return out;
}
export { nextOccurrence };

/** One-off future payments are stored as scheduled items whose note starts with this marker (the shared schema only has `monthly`). */
export const ONE_OFF_MARK = 'One-off:';
export const isOneOff = (s: { note?: string }): boolean => !!s.note?.startsWith(ONE_OFF_MARK);

// ── Idempotency and small helpers ────────────────────────────────────────────────────────────────
export function newIdempotencyKey(): string {
  const c = globalThis.crypto as Crypto | undefined;
  return c?.randomUUID ? c.randomUUID() : `idem-${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;
}
/** Free-text reference limits: CEFTS carries 35 characters. */
export const REFERENCE_MAX = 35;
export const initialsOf = (name: string): string => name.replace(/\(demo\)/i, '').trim().split(/\s+/).slice(0, 2).map((w) => w[0]?.toUpperCase() ?? '').join('');
