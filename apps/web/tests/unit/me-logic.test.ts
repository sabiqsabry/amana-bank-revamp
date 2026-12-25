import { describe, expect, it } from 'vitest';
import { DEMO_CITIES, cityById, decide, fromMinutes, quietWindows, toMinutes, windowAt } from '../../src/features/me/logic/prayer';
import { openNow, parseHours } from '../../src/features/me/logic/hours';
import { checkTemporaryIncrease, checkUserLimit } from '../../src/features/me/logic/limits';
import { checkNewPassword } from '../../src/features/me/logic/password';
import { makeProjector, spread } from '../../src/features/me/logic/map';
import { lakh } from '../../src/features/me/SettingsPage';
import { meEn } from '../../src/i18n/en.me';
import { siMe } from '../../src/i18n/si.me';
import { taMe } from '../../src/i18n/ta.me';
import mock from '../../src/shared/mock-data.json';

describe('quiet window policy', () => {
  const colombo = cityById('Colombo');
  const windows = quietWindows(colombo.times, 15);
  it('matches the mock calendar for Colombo', () => {
    expect(colombo.times).toMatchObject({ fajr: mock.calendar.prayerTimes.fajr, dhuhr: mock.calendar.prayerTimes.dhuhr, asr: mock.calendar.prayerTimes.asr, maghrib: mock.calendar.prayerTimes.maghrib, isha: mock.calendar.prayerTimes.isha });
  });
  it('builds ±15 minute windows', () => {
    const d = windows.find((w) => w.prayer === 'dhuhr')!;
    expect([fromMinutes(d.startMin), fromMinutes(d.endMin)]).toEqual(['11:54', '12:24']);
    expect(windowAt(toMinutes('12:10'), windows)?.prayer).toBe('dhuhr');
    expect(windowAt(toMinutes('13:00'), windows)).toBeNull();
  });
  it('holds non-urgent notices until the window ends', () => {
    const r = decide({ kind: 'profit' }, toMinutes('12:10'), { enabled: true, windows });
    expect(r.held).toBe(true);
    expect(fromMinutes(r.releaseAtMin!)).toBe('12:24');
  });
  it('lets fraud and security alerts ALWAYS pass, inside a window too', () => {
    for (const m of windows.flatMap((w) => [w.startMin, toMinutes(w.at), w.endMin])) {
      expect(decide({ kind: 'security' }, m, { enabled: true, windows }).held).toBe(false);
      expect(decide({ kind: 'payment', alwaysDeliver: true }, m, { enabled: true, windows }).held).toBe(false);
    }
  });
  it('does nothing when switched off or outside a window', () => {
    expect(decide({ kind: 'profit' }, toMinutes('12:10'), { enabled: false, windows }).held).toBe(false);
    expect(decide({ kind: 'profit' }, toMinutes('09:00'), { enabled: true, windows }).reason).toBe('outside');
  });
  it('agrees with the mock notifications', () => {
    const n6 = mock.notifications.find((n) => n.id === 'n-06')!;
    const r = decide({ kind: n6.kind as 'profit' }, toMinutes(n6.createdAt.slice(11, 16)), { enabled: true, windows });
    expect(r.held).toBe(n6.quiet.delayed);
    expect(fromMinutes(r.releaseAtMin!)).toBe(n6.deliveredAt.slice(11, 16));
    const n3 = mock.notifications.find((n) => n.id === 'n-03')!;
    expect(decide({ kind: 'security', alwaysDeliver: n3.alwaysDeliver }, toMinutes(n3.createdAt.slice(11, 16)), { enabled: true, windows }).held).toBe(false);
  });
  it('has a bundled table of cities and falls back to Colombo', () => {
    expect(DEMO_CITIES.length).toBeGreaterThan(4);
    expect(cityById('nowhere').id).toBe('Colombo');
  });
});

describe('opening hours', () => {
  it('parses the demo strings', () => {
    expect(parseHours('24 hours')).toBe('always');
    expect(parseHours('Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)')).toHaveLength(2);
  });
  it('knows open and closed at the demo clock (Thursday 09:30)', () => {
    expect(openNow('Mon to Fri 9:00 to 17:00 (demo)', 4, 9 * 60 + 30)).toMatchObject({ open: true, label: 'Open until 17:00' });
    expect(openNow('Mon to Fri 9:00 to 17:00 (demo)', 6, 10 * 60).open).toBe(false);
    expect(openNow('Mon to Fri 9:00 to 17:00 (demo)', 6, 10 * 60).label).toBe('Closed, opens Mon 9:00');
    expect(openNow('Mon to Fri 9:00 to 17:00 (demo)', 0, 10 * 60).label).toBe('Closed, opens tomorrow 9:00');
    expect(openNow('Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)', 6, 12 * 60).open).toBe(true);
    expect(openNow('24 hours', 0, 3).open).toBe(true);
  });
  it('every mock branch has parseable hours', () => { for (const b of mock.branches) expect(parseHours(b.hours)).not.toBeNull(); });
});

describe('limit and password rules', () => {
  const set = { perTxnMaxMinor: 5_000_000, dailyMaxMinor: 10_000_000, dailyUserMinor: 5_000_000, usedTodayMinor: 2_500_000 };
  it('limits stay under the bank maximum', () => {
    expect(checkUserLimit(10_000_000, set).ok).toBe(true);
    expect(checkUserLimit(10_000_001, set).ok).toBe(false);
    expect(checkUserLimit(-1, set).ok).toBe(false);
    expect(checkUserLimit(null, set).ok).toBe(false);
    expect(checkUserLimit(0, set)).toMatchObject({ ok: true });
    expect(checkUserLimit(1_000_000, set).warn).toMatch(/already used/);
  });
  it('a temporary increase must be above the current limit', () => {
    expect(checkTemporaryIncrease(5_000_000, set).ok).toBe(false);
    expect(checkTemporaryIncrease(7_000_000, set).ok).toBe(true);
    expect(checkTemporaryIncrease(11_000_000, set).ok).toBe(false);
  });
  it('passwords: length, not composition; no expiry rule', () => {
    expect(checkNewPassword('demo1234', 'correct horse battery staple', 'correct horse battery staple').ok).toBe(true);
    expect(checkNewPassword('demo1234', 'short', 'short').ok).toBe(false);
    expect(checkNewPassword('demo1234', 'demo1234demo1234', 'demo1234demo1234').problems.join()).toMatch(/username/);
    expect(checkNewPassword('a', 'b'.repeat(12), 'c'.repeat(12)).problems).toContain('The two new passwords do not match.');
  });
});

describe('map, formats and translations', () => {
  it('projects into the box with padding', () => {
    const p = makeProjector(mock.branches);
    for (const b of mock.branches) { const { x, y } = p(b); expect(x).toBeGreaterThan(5); expect(x).toBeLessThan(95); expect(y).toBeGreaterThan(5); expect(y).toBeLessThan(95); }
    expect(p(mock.branches.find((b) => b.id === 'br-fort')!).y).toBeLessThan(p(mock.branches.find((b) => b.id === 'atm-dehi')!).y); // further north is higher
  });
  it('de-clutters pins so each stays tappable', () => {
    const pts = spread(mock.branches.map(makeProjector(mock.branches)));
    for (let i = 0; i < pts.length; i++) for (let j = i + 1; j < pts.length; j++) expect(Math.hypot(pts[i]!.x - pts[j]!.x, pts[i]!.y - pts[j]!.y)).toBeGreaterThanOrEqual(14.9);
  });
  it('lakh grouping', () => { expect(lakh(148693542)).toBe('14,86,935.42'); expect(lakh(99999)).toBe('999.99'); });
  const holes = (d: Record<string, string>) => Object.keys(meEn).filter((k) => !(k in d));
  it('Sinhala and Tamil cover every Me key', () => { expect(holes(siMe as Record<string, string>)).toEqual([]); expect(holes(taMe as Record<string, string>)).toEqual([]); });
  it('placeholders match English', () => {
    const vars = (s: string) => (s.match(/\{\w+\}/g) ?? []).sort().join();
    for (const [k, en] of Object.entries(meEn)) {
      expect(vars((siMe as Record<string, string>)[k] ?? en), `si ${k}`).toBe(vars(en));
      expect(vars((taMe as Record<string, string>)[k] ?? en), `ta ${k}`).toBe(vars(en));
    }
  });
});
