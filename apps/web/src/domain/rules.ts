// Fee, limit and rail rules (demo values from mock-data.json `rails` and `limits`).
import { formatMoney } from './money';
import type { Limits, Minor, QuoteIssue, Rail, RailId } from './models';

export type LimitKind = 'ownAccount' | 'amana' | 'otherBank' | 'bills' | 'lankaQr';
export const limitKindForRail = (rail: RailId): LimitKind => {
  switch (rail) {
    case 'AMANA_INTERNAL': return 'amana';
    case 'LANKAQR': return 'lankaQr';
    case 'BILL': return 'bills';
    default: return 'otherBank';
  }
};

/** Cheapest suitable rail for a transfer to a payee. Other-bank: CEFTS up to its max, then SLIPS, then RTGS above that. */
export function chooseRail(rails: Rail[], opts: { toAmana: boolean; ownAccount?: boolean; amountMinor: Minor }): RailId {
  if (opts.toAmana || opts.ownAccount) return 'AMANA_INTERNAL';
  const byId = new Map(rails.map((r) => [r.id, r]));
  const fits = (id: RailId) => { const r = byId.get(id); return !!r && opts.amountMinor >= r.minMinor && opts.amountMinor <= r.maxMinor; };
  return (['CEFTS', 'SLIPS', 'RTGS'] as RailId[]).find(fits) ?? 'RTGS';
}
export const feeFor = (rail: Rail): Minor => rail.feeMinor;

/** Is `time` ("HH:mm", Colombo) after the rail's cut-off? Used to say "arrives next business day". */
export const afterCutoff = (rail: Rail, time: string): boolean => !!rail.cutoff && time > rail.cutoff;

export function limitHeadroom(limits: Limits, kind: LimitKind) {
  const l = limits[kind];
  const cap = Math.min(l.dailyUserMinor, l.dailyMaxMinor);
  return { perTxnMaxMinor: l.perTxnMaxMinor, dailyCapMinor: cap, usedTodayMinor: l.usedTodayMinor, remainingMinor: Math.max(0, cap - l.usedTodayMinor) };
}

export interface ValidateInput { amountMinor: Minor; rail: Rail; limits: Limits; availableMinor: Minor; minimumBalanceMinor: Minor; balanceMinor: Minor; sameAccount?: boolean }
/** Blocking problems for a payment, each with a plain sentence that says what, why and what to do. */
export function validatePayment(i: ValidateInput): QuoteIssue[] {
  const issues: QuoteIssue[] = [];
  const total = i.amountMinor + i.rail.feeMinor;
  if (!Number.isSafeInteger(i.amountMinor) || i.amountMinor <= 0) return [{ code: 'INVALID_AMOUNT', field: 'amount', key: 'issue.invalidAmount', message: 'Enter an amount greater than LKR 0.00.' }];
  if (i.sameAccount) issues.push({ code: 'SAME_ACCOUNT', field: 'to', key: 'issue.sameAccount', message: 'Choose a different account to pay into.' });
  if (i.amountMinor < i.rail.minMinor) issues.push({ code: 'BELOW_MINIMUM', field: 'amount', key: 'issue.belowMin', params: { rail: i.rail.name, min: formatMoney(i.rail.minMinor) }, message: `The smallest ${i.rail.name} payment is ${formatMoney(i.rail.minMinor)}.` });
  if (i.amountMinor > i.rail.maxMinor) issues.push({ code: 'ABOVE_RAIL_MAX', field: 'amount', key: 'issue.aboveRailMax', params: { rail: i.rail.name, max: formatMoney(i.rail.maxMinor) }, message: `${i.rail.name} takes up to ${formatMoney(i.rail.maxMinor)} per payment. Try a smaller amount or another rail.` });
  const kind = limitKindForRail(i.rail.id);
  const h = limitHeadroom(i.limits, kind);
  if (i.amountMinor > h.perTxnMaxMinor) issues.push({ code: 'LIMIT_EXCEEDED', field: 'amount', key: 'issue.limitTxn', params: { limit: formatMoney(h.perTxnMaxMinor) }, message: `This is above your per-payment limit of ${formatMoney(h.perTxnMaxMinor)}. You can change limits under Me, Limits.` });
  else if (i.amountMinor > h.remainingMinor) issues.push({ code: 'LIMIT_EXCEEDED', field: 'amount', key: 'issue.limitDaily', params: { left: formatMoney(h.remainingMinor) }, message: `This is above what is left of today's limit (${formatMoney(h.remainingMinor)}). You can change limits under Me, Limits.` });
  if (total > i.availableMinor) issues.push({ code: 'INSUFFICIENT_FUNDS', field: 'amount', key: 'issue.insufficient', params: { available: formatMoney(i.availableMinor), total: formatMoney(total) }, message: `Available balance is ${formatMoney(i.availableMinor)}, which does not cover ${formatMoney(total)} including the fee. Lower the amount or pay from another account.` });
  else if (i.balanceMinor - total < i.minimumBalanceMinor && i.minimumBalanceMinor > 0) issues.push({ code: 'MINIMUM_BALANCE', field: 'amount', key: 'issue.minBalance', params: { min: formatMoney(i.minimumBalanceMinor) }, message: `This would take the account below its ${formatMoney(i.minimumBalanceMinor)} minimum balance.` });
  return issues;
}

export const maskAccount = (n: string): string => (n.length <= 4 ? n : `${'\u2022'.repeat(Math.max(0, n.length - 4))}${n.slice(-4)}`);
export const last4 = (n: string): string => n.slice(-4);
