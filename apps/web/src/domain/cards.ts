// Card rules: limit validation, the spent-today meter, PIN rules. Demo values; the bank maximums come from the card record.
import { formatMoney } from './money';
import type { Card, Minor } from './models';

export type LimitKind = 'atm' | 'pos';
export const ATM_STEP_MINOR = 100000; // ATMs dispense in LKR 1,000 notes
export const POS_MIN_MINOR = 100000;
export interface LimitIssue { code: 'EMPTY' | 'ABOVE_BANK' | 'BELOW_SPENT' | 'STEP' | 'TOO_LOW'; message: string; key?: string; params?: Record<string, string | number> }

/** Null when the value is acceptable. Every message says what is wrong, why, and what would work. */
export function validateCardLimit(kind: LimitKind, valueMinor: Minor | null, limits: Card['limits']): LimitIssue | null {
  const max = kind === 'atm' ? limits.atmDailyBankMaxMinor : limits.posDailyBankMaxMinor;
  const spent = kind === 'atm' ? limits.atmSpentTodayMinor : limits.posSpentTodayMinor;
  const name = kind === 'atm' ? 'ATM' : 'shop and online';
  if (valueMinor == null) return { code: 'EMPTY', key: 'issue.card.empty', params: { kind, example: formatMoney(kind === 'atm' ? 5000000 : 10000000, { decimals: false }) }, message: `Enter a daily ${name} limit, for example ${formatMoney(kind === 'atm' ? 5000000 : 10000000, { decimals: false })}.` };
  if (valueMinor > max) return { code: 'ABOVE_BANK', key: 'issue.card.above', params: { kind, max: formatMoney(max) }, message: `The bank allows up to ${formatMoney(max)} a day for ${name}. Enter that or less.` };
  if (kind === 'atm' && valueMinor % ATM_STEP_MINOR !== 0) return { code: 'STEP', key: 'issue.card.step', params: { step: formatMoney(ATM_STEP_MINOR, { decimals: false }) }, message: `ATMs pay out in LKR 1,000 notes. Use a multiple of ${formatMoney(ATM_STEP_MINOR, { decimals: false })}.` };
  if (kind === 'pos' && valueMinor < POS_MIN_MINOR) return { code: 'TOO_LOW', key: 'issue.card.tooLow', params: { min: formatMoney(POS_MIN_MINOR, { decimals: false }) }, message: `A shop limit below ${formatMoney(POS_MIN_MINOR, { decimals: false })} would block most purchases. To stop spending, freeze the card instead.` };
  if (valueMinor < spent) return { code: 'BELOW_SPENT', key: 'issue.card.belowSpent', params: { spent: formatMoney(spent) }, message: `You have already spent ${formatMoney(spent)} today, so the limit cannot go below that. Choose ${formatMoney(spent)} or more, or try again tomorrow.` };
  return null;
}

/** Spent against today's card limits: debits dated today plus authorisations still held or pending (they count until they settle or lapse). Failed and reversed payments never count. */
export function cardSpentToday(txns: { rail: string; direction: string; amount: number; status: string; valueDate: string }[], today: string): { atmMinor: Minor; posMinor: Minor } {
  const out = { atmMinor: 0, posMinor: 0 };
  for (const x of txns) {
    if (x.direction !== 'debit' || (x.rail !== 'CARD_ATM' && x.rail !== 'CARD_POS')) continue;
    const open = x.status === 'held' || x.status === 'pending';
    if (!(open || (x.status === 'completed' && x.valueDate === today))) continue;
    if (x.rail === 'CARD_ATM') out.atmMinor += Math.abs(x.amount); else out.posMinor += Math.abs(x.amount);
  }
  return out;
}

export type MeterState = 'ok' | 'near' | 'full';
export function spentMeter(spentMinor: Minor, limitMinor: Minor): { pct: number; remainingMinor: Minor; state: MeterState } {
  if (limitMinor <= 0) return { pct: spentMinor > 0 ? 100 : 0, remainingMinor: 0, state: 'full' };
  const pct = Math.min(100, Math.floor((spentMinor * 100) / limitMinor));
  return { pct, remainingMinor: Math.max(0, limitMinor - spentMinor), state: spentMinor >= limitMinor ? 'full' : pct >= 80 ? 'near' : 'ok' };
}

export interface PinIssue { code: 'LENGTH' | 'DIGITS' | 'REPEATED' | 'SEQUENCE' | 'MISMATCH'; message: string; key?: string }
/** PIN rules for the simulated change. The PIN itself is never stored or logged. */
export function validatePin(pin: string, confirm: string): PinIssue | null {
  if (!/^\d*$/.test(pin)) return { code: 'DIGITS', key: 'issue.pin.digits', message: 'Use digits only.' };
  if (pin.length !== 4) return { code: 'LENGTH', key: 'issue.pin.length', message: 'A PIN has exactly 4 digits.' };
  if (/^(\d)\1{3}$/.test(pin)) return { code: 'REPEATED', key: 'issue.pin.repeated', message: 'Do not use the same digit four times, such as 1111. It is the first thing anyone tries.' };
  const d = [...pin].map(Number);
  const asc = d.every((x, i) => i === 0 || x === d[i - 1]! + 1), desc = d.every((x, i) => i === 0 || x === d[i - 1]! - 1);
  if (asc || desc) return { code: 'SEQUENCE', key: 'issue.pin.sequence', message: 'Do not use a run such as 1234 or 4321. Pick digits that mean something only to you.' };
  if (pin !== confirm) return { code: 'MISMATCH', key: 'issue.pin.mismatch', message: 'The two PINs do not match. Re-enter the confirmation.' };
  return null;
}
export const formatPan = (digits: string): string => digits.replace(/\D/g, '').replace(/(\d{4})(?=\d)/g, '$1 ');
export const maskedPan = (last4: string): string => `\u2022\u2022\u2022\u2022 \u2022\u2022\u2022\u2022 \u2022\u2022\u2022\u2022 ${last4}`;
