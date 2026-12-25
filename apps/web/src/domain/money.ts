// Money is integer minor units (LKR cents). Never a float. Always show the currency: "LKR 1,486,935.42".
export const CURRENCY = 'LKR';
export const MINUS = '\u2212';

export function assertMinor(n: number): void {
  if (!Number.isSafeInteger(n)) throw new RangeError(`Money must be a safe integer of minor units, got ${n}`);
}

/** floor((2n + d) / (2d)): the rounding used everywhere in the shared maths (non-negative integers). */
export function roundHalfUp(n: number, d: number): number {
  if (d <= 0) throw new RangeError('divisor must be positive');
  return Math.floor((2 * n + d) / (2 * d));
}

/** round(a * b / c) for non-negative integers without float error up to ~9e15 intermediate (uses BigInt). */
export function mulDivRound(a: number, b: number, c: number): number {
  return Number((2n * BigInt(a) * BigInt(b) + BigInt(c)) / (2n * BigInt(c)));
}

const group = (s: string) => s.replace(/\B(?=(\d{3})+(?!\d))/g, ',');

export interface MoneyParts { negative: boolean; currency: string; whole: string; fraction: string }
export function moneyParts(minor: number): MoneyParts {
  assertMinor(minor);
  const abs = Math.abs(minor);
  return { negative: minor < 0, currency: CURRENCY, whole: group(String(Math.floor(abs / 100))), fraction: String(abs % 100).padStart(2, '0') };
}

export interface FormatMoneyOptions {
  /** 'auto' = minus only when negative, 'always' = also "+" for positive (use for ledger rows), 'never' */
  sign?: 'auto' | 'always' | 'never'; currency?: boolean; decimals?: boolean;
}
/** `LKR 1,486,935.42`, negative as `\u2212LKR 2,500.00`. Never uses Intl, so output is identical everywhere. */
export function formatMoney(minor: number, o: FormatMoneyOptions = {}): string {
  const { sign = 'auto', currency = true, decimals = true } = o;
  const p = moneyParts(minor);
  const s = p.negative ? (sign === 'never' ? '' : MINUS) : sign === 'always' && minor > 0 ? '+' : '';
  return `${s}${currency ? `${p.currency} ` : ''}${p.whole}${decimals ? `.${p.fraction}` : ''}`;
}
export const HIDDEN_MONEY = `${CURRENCY} \u2022\u2022\u2022\u2022\u2022\u2022`;
export const formatMoneyHidden = (hidden: boolean, minor: number, o?: FormatMoneyOptions) => (hidden ? HIDDEN_MONEY : formatMoney(minor, o));

/** Spoken form for screen readers: "1,486,935 rupees and 42 cents", with debit/credit words. */
export function spokenMoney(minor: number, o: { direction?: boolean } = {}): string {
  const p = moneyParts(minor);
  const base = `${p.whole} rupees${p.fraction === '00' ? '' : ` and ${Number(p.fraction)} cents`}`;
  return o.direction ? `${p.negative ? 'debit' : 'credit'} ${base}` : `${p.negative ? 'minus ' : ''}${base}`;
}

/** Parse what a person types into an amount field: "1,500.5" -> 150050. Returns null when it is not a valid amount (max 2 decimals). */
export function parseMoney(input: string): number | null {
  const s = input.replace(/\s|,/g, '').replace(/^(LKR|Rs\.?)/i, '');
  if (!/^\d+(\.\d{0,2})?$/.test(s)) return null;
  const [w = '0', f = ''] = s.split('.');
  const minor = Number(w) * 100 + Number(f.padEnd(2, '0') || '0');
  return Number.isSafeInteger(minor) ? minor : null;
}
/** Editable text for an amount: 150050 -> "1,500.50". */
export const toInputValue = (minor: number): string => formatMoney(minor, { currency: false, sign: 'never' });

/** Percentage of two money values in basis points, rounded half up. */
export function ratioBps(part: number, whole: number): number {
  if (whole <= 0) return 0;
  return mulDivRound(Math.max(0, part), 10000, whole);
}
export const formatBps = (bps: number): string => `${(bps / 100).toFixed(2)}%`;
export const formatPct = (pct: number): string => `${pct}%`;
