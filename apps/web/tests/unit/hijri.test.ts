import { describe, expect, it } from 'vitest';
import { jdnToHijri, formatHijri, gregorianToHijri, hijriLabel, hijriToGregorian, offsetFromAnchor } from '../../src/domain/hijri';
import { addDays } from '../../src/domain/dates';

describe('tabular Hijri', () => {
  it('matches known tabular dates', () => {
    expect(jdnToHijri(1948440)).toEqual({ year: 1, month: 1, day: 1 }); // civil epoch, Friday 16 July 622 (Julian)
    expect(gregorianToHijri('2000-01-01')).toEqual({ year: 1420, month: 9, day: 24 });
    expect(gregorianToHijri('2025-03-01')).toEqual({ year: 1446, month: 9, day: 1 }); // 1 Ramadan 1446
    expect(gregorianToHijri('2026-02-18')).toEqual({ year: 1447, month: 9, day: 1 });
    expect(gregorianToHijri('2027-02-08')).toEqual({ year: 1448, month: 9, day: 1 });
  });
  it('is the pure tabular value 14 Rajab 1448 for 24 Dec 2026; Sri Lanka anchor shifts it to 13', () => {
    expect(hijriLabel('2026-12-24')).toBe('14 Rajab 1448');
    const off = offsetFromAnchor('2026-12-24', '13 Rajab 1448');
    expect(off).toBe(-1);
    expect(hijriLabel('2026-12-24', off)).toBe('13 Rajab 1448');
  });
  it('sighting offset: 24 Dec 2026 is 13 Rajab and 1 Ramadan 1448 is still 8 Feb 2027 (Rajab 1448 has 29 days)', () => {
    const off = offsetFromAnchor('2026-12-24', '13 Rajab 1448');
    expect(hijriLabel('2026-12-24', off)).toBe('13 Rajab 1448');
    expect(hijriLabel('2027-01-08', off)).toBe('28 Rajab 1448');
    expect(hijriLabel('2027-01-09', off)).toBe('29 Rajab 1448');
    expect(hijriLabel('2027-01-10', off)).toBe('1 Shaban 1448');
    expect(hijriLabel('2027-02-08', off)).toBe('1 Ramadan 1448');
    expect(hijriToGregorian({ year: 1448, month: 9, day: 1 }, off)).toBe('2027-02-08');
    expect(hijriToGregorian({ year: 1448, month: 7, day: 13 }, off)).toBe('2026-12-24');
  });
  it('round-trips over 200 years', () => {
    for (let d = '1900-01-01', i = 0; i < 400; i++, d = addDays(d, 183)) {
      expect(hijriToGregorian(gregorianToHijri(d))).toBe(d);
      expect(hijriToGregorian(gregorianToHijri(d, -1), -1)).toBe(d);
    }
  });
  it('formats', () => { expect(formatHijri({ year: 1448, month: 9, day: 1 })).toBe('1 Ramadan 1448'); });
  it('agrees exactly with Intl islamic-civil (tabular) 2020-2032', () => {
    const f = new Intl.DateTimeFormat('en-u-ca-islamic-civil-nu-latn', { day: 'numeric', month: 'numeric', year: 'numeric', timeZone: 'UTC' });
    let d = '2020-01-01';
    for (let i = 0; i < 4400; i += 7, d = addDays(d, 7)) {
      const h = gregorianToHijri(d);
      expect(f.format(new Date(`${d}T12:00:00Z`)), d).toBe(`${h.month}/${h.day}/${h.year} AH`);
    }
  });
  it('stays within 2 days of Intl islamic-umalqura (observation-based)', () => {
    const f = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn', { day: 'numeric', month: 'numeric', year: 'numeric', timeZone: 'UTC' });
    let d = '2022-01-01';
    for (let i = 0; i < 1800; i += 5, d = addDays(d, 5)) {
      const m = /(\d+)\/(\d+)\/(\d+)/.exec(f.format(new Date(`${d}T12:00:00Z`)))!;
      const uq = hijriToGregorian({ year: Number(m[3]), month: Number(m[1]), day: Number(m[2]) });
      const diff = Math.abs((Date.parse(uq) - Date.parse(hijriToGregorian(gregorianToHijri(d)))) / 864e5);
      expect(diff, d).toBeLessThanOrEqual(2);
    }
  });
});
