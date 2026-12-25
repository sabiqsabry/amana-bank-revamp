// Calendar-date helpers. A `YmdString` is an Asia/Colombo calendar date; an ISO timestamp carries +05:30.
// "Today" is `now` from mock-data.json, never the system clock.
import { gregorianToJdn, jdnToGregorian } from './hijri';
import type { Lang, YmdString } from './models';

const EN_MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const EN_MONTHS_LONG = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const EN_DAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const LOCALE: Record<Lang, string> = { en: 'en', si: 'si-LK-u-nu-latn', ta: 'ta-LK-u-nu-latn' };

const pad = (n: number, w = 2) => String(n).padStart(w, '0');
export const toYmd = (y: number, m: number, d: number): YmdString => `${pad(y, 4)}-${pad(m)}-${pad(d)}`;
export function parseYmd(s: string): { y: number; m: number; d: number } {
  const x = /^(\d{4})-(\d{2})-(\d{2})/.exec(s);
  if (!x) throw new RangeError(`Bad date ${s}`);
  return { y: Number(x[1]), m: Number(x[2]), d: Number(x[3]) };
}
/** The Colombo calendar date of an ISO timestamp that carries +05:30 (the first 10 characters). */
export const ymdOf = (iso: string): YmdString => iso.slice(0, 10);
export const jdnOf = (s: YmdString): number => { const p = parseYmd(s); return gregorianToJdn(p.y, p.m, p.d); };
export const fromJdn = (jdn: number): YmdString => { const g = jdnToGregorian(jdn); return toYmd(g.y, g.m, g.d); };
export const addDays = (s: YmdString, n: number): YmdString => fromJdn(jdnOf(s) + n);
export const daysBetween = (from: YmdString, to: YmdString): number => jdnOf(to) - jdnOf(from);
export const daysInMonth = (y: number, m: number): number => new Date(Date.UTC(y, m, 0)).getUTCDate();
export function addMonths(s: YmdString, n: number): YmdString {
  const { y, m, d } = parseYmd(s);
  const t = y * 12 + (m - 1) + n;
  const ny = Math.floor(t / 12), nm = (t % 12) + 1;
  return toYmd(ny, nm, Math.min(d, daysInMonth(ny, nm)));
}
export const monthOf = (s: string): string => s.slice(0, 7);
/** Weekday 0 = Sunday. */
export const weekdayOf = (s: YmdString): number => (jdnOf(s) + 1) % 7;

/** Next calendar date on or after `from` whose day-of-month is `day` (clamped to short months). */
export function nextOccurrence(day: number, from: YmdString): YmdString {
  const { y, m } = parseYmd(from);
  const here = toYmd(y, m, Math.min(day, daysInMonth(y, m)));
  if (here >= from) return here;
  const nx = addMonths(toYmd(y, m, 1), 1);
  const p = parseYmd(nx);
  return toYmd(p.y, p.m, Math.min(day, daysInMonth(p.y, p.m)));
}

function intl(lang: Lang, opts: Intl.DateTimeFormatOptions, s: YmdString): string {
  const { y, m, d } = parseYmd(s);
  return new Intl.DateTimeFormat(LOCALE[lang], { ...opts, timeZone: 'UTC' }).format(new Date(Date.UTC(y, m - 1, d)));
}
/** `24 Dec 2026` */
export function formatDate(s: YmdString, lang: Lang = 'en'): string {
  const { y, m, d } = parseYmd(s);
  return lang === 'en' ? `${d} ${EN_MONTHS[m - 1]} ${y}` : intl(lang, { day: 'numeric', month: 'short', year: 'numeric' }, s);
}
/** `24 Dec` (no year), used inside tables where the year is obvious. */
export function formatDayMonth(s: YmdString, lang: Lang = 'en'): string {
  const { m, d } = parseYmd(s);
  return lang === 'en' ? `${d} ${EN_MONTHS[m - 1]}` : intl(lang, { day: 'numeric', month: 'short' }, s);
}
/** `Thursday, 24 December 2026` */
export function formatDateLong(s: YmdString, lang: Lang = 'en'): string {
  const { y, m, d } = parseYmd(s);
  return lang === 'en' ? `${EN_DAYS[weekdayOf(s)]}, ${d} ${EN_MONTHS_LONG[m - 1]} ${y}` : intl(lang, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }, s);
}
/** `Nov 2026` from `2026-11`. */
export function formatMonth(ym: string, lang: Lang = 'en'): string {
  const [y, m] = ym.split('-').map(Number) as [number, number];
  return lang === 'en' ? `${EN_MONTHS[m - 1]} ${y}` : intl(lang, { month: 'short', year: 'numeric' }, toYmd(y, m, 1));
}
export const formatMonthLong = (ym: string): string => { const [y, m] = ym.split('-').map(Number) as [number, number]; return `${EN_MONTHS_LONG[m - 1]} ${y}`; };
/** `09:30` from an ISO timestamp carrying +05:30. */
export const formatTime = (iso: string): string => iso.slice(11, 16);
/** `24 Dec 2026, 09:30` */
export const formatDateTime = (iso: string, lang: Lang = 'en'): string => `${formatDate(ymdOf(iso), lang)}, ${formatTime(iso)}`;

/** Relative wording only within a week; absolute beyond that (rule 47). */
export function relativeDays(target: YmdString, today: YmdString): { days: number; text: string } {
  const days = daysBetween(today, target);
  if (days === 0) return { days, text: 'today' };
  if (days === 1) return { days, text: 'tomorrow' };
  if (days === -1) return { days, text: 'yesterday' };
  if (days > 1 && days <= 7) return { days, text: `in ${days} days` };
  if (days < -1 && days >= -7) return { days, text: `${-days} days ago` };
  return { days, text: formatDate(target) };
}
