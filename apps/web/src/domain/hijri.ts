// Tabular (Kuwaiti / civil) Islamic calendar. Pure integer arithmetic, no network, no library.
// The tabular rule can differ from a sighted moon by a day or two, so dates shown are labelled approximate where they could move with the sighting.
import type { YmdString } from './models';

export interface HijriDate { year: number; month: number; day: number }
export const HIJRI_MONTHS = ['Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Awwal', 'Jumada al-Thani', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhul Qadah', 'Dhul Hijjah'] as const;

/** Julian Day Number of a proleptic Gregorian date. */
export function gregorianToJdn(y: number, m: number, d: number): number {
  const a = Math.floor((14 - m) / 12);
  const yy = y + 4800 - a;
  const mm = m + 12 * a - 3;
  return d + Math.floor((153 * mm + 2) / 5) + 365 * yy + Math.floor(yy / 4) - Math.floor(yy / 100) + Math.floor(yy / 400) - 32045;
}
export function jdnToGregorian(jdn: number): { y: number; m: number; d: number } {
  const a = jdn + 32044;
  const b = Math.floor((4 * a + 3) / 146097);
  const c = a - Math.floor((146097 * b) / 4);
  const d = Math.floor((4 * c + 3) / 1461);
  const e = c - Math.floor((1461 * d) / 4);
  const m = Math.floor((5 * e + 2) / 153);
  return { d: e - Math.floor((153 * m + 2) / 5) + 1, m: m + 3 - 12 * Math.floor(m / 10), y: 100 * b + d - 4800 + Math.floor(m / 10) };
}
const ISLAMIC_EPOCH_JDN = 1948440; // Friday 16 July 622 (civil epoch)

export function hijriToJdn(h: HijriDate): number {
  return h.day + Math.ceil(29.5 * (h.month - 1)) + (h.year - 1) * 354 + Math.floor((3 + 11 * h.year) / 30) + ISLAMIC_EPOCH_JDN - 1;
}
export function jdnToHijri(jdn: number): HijriDate {
  const year = Math.floor((30 * (jdn - ISLAMIC_EPOCH_JDN) + 10646) / 10631);
  const month = Math.min(12, Math.ceil((jdn - 29 - hijriToJdn({ year, month: 1, day: 1 })) / 29.5) + 1);
  return { year, month, day: jdn - hijriToJdn({ year, month, day: 1 }) + 1 };
}

const parseYmd = (s: YmdString): [number, number, number] => {
  const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(s);
  if (!m) throw new RangeError(`Bad date ${s}`);
  return [Number(m[1]), Number(m[2]), Number(m[3])];
};
/**
 * Moon-sighting convention used by this demo. Sri Lanka's sighted months run about a day behind the tabular calendar, and the
 * mock data anchors 24 Dec 2026 at 13 Rajab 1448 (tabular says 14). `offsetDays` (-1) is therefore applied up to the end of
 * Rajab 1448, which is taken to be a 29-day month; from 1 Shaban 1448 sighted and tabular dates agree again, so
 * 1 Ramadan 1448 is 8 Feb 2027 as the data also says. After that window `offsetDays` has no effect. Dates are
 * conventional, never a religious ruling: confirm with the local moon-sighting committee.
 */
export const SIGHTING_WINDOW_END: HijriDate = { year: 1448, month: 8, day: 1 };
const windowEndJdn = (): number => hijriToJdn(SIGHTING_WINDOW_END);
const shiftedJdn = (jdn: number, offsetDays: number): number => (offsetDays !== 0 && jdn < windowEndJdn() ? jdn + offsetDays : jdn);

export function gregorianToHijri(ymd: YmdString, offsetDays = 0): HijriDate {
  const [y, m, d] = parseYmd(ymd);
  return jdnToHijri(shiftedJdn(gregorianToJdn(y, m, d), offsetDays));
}
export function hijriToGregorian(h: HijriDate, offsetDays = 0): YmdString {
  const j = hijriToJdn(h);
  const { y, m, d } = jdnToGregorian(offsetDays !== 0 && j < windowEndJdn() + Math.min(0, offsetDays) ? j - offsetDays : j);
  return `${String(y).padStart(4, '0')}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
}
export const formatHijri = (h: HijriDate): string => `${h.day} ${HIJRI_MONTHS[h.month - 1]} ${h.year}`;
export const hijriLabel = (ymd: YmdString, offsetDays = 0): string => formatHijri(gregorianToHijri(ymd, offsetDays));

/** Offset that makes `ymd` land on a known anchor (e.g. mock-data's "13 Rajab 1448" for 2026-12-24). */
export function offsetFromAnchor(ymd: YmdString, anchorLabel: string): number {
  const m = /^(\d+)\s+(.+?)\s+(\d{4})$/.exec(anchorLabel.trim());
  const idx = m ? HIJRI_MONTHS.findIndex((n) => n.toLowerCase() === m[2]!.toLowerCase()) : -1;
  if (!m || idx < 0) return 0;
  const [y, mo, d] = parseYmd(ymd);
  return hijriToJdn({ year: Number(m[3]), month: idx + 1, day: Number(m[1]) }) - gregorianToJdn(y, mo, d);
}
