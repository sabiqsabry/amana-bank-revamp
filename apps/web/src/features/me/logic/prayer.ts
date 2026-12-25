// Prayer-aware quiet window: pure policy, no I/O. Times are DEMO values for late December, bundled so nothing needs location or network.
import type { PrayerName } from '../../../domain/models';

export const PRAYERS: PrayerName[] = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
export type PrayerTimes = Record<PrayerName, string>;
export interface DemoCity { id: string; name: string; times: PrayerTimes }
export const DEMO_TIMES_LABEL = 'demo times for late December';

/** Small bundled demo table. Colombo matches calendar.prayerTimes in the mock data. Not astronomical data. */
export const DEMO_CITIES: DemoCity[] = [
  { id: 'Colombo', name: 'Colombo', times: { fajr: '04:58', dhuhr: '12:09', asr: '15:32', maghrib: '18:06', isha: '19:17' } },
  { id: 'Kandy', name: 'Kandy', times: { fajr: '04:56', dhuhr: '12:08', asr: '15:31', maghrib: '18:04', isha: '19:15' } },
  { id: 'Galle', name: 'Galle', times: { fajr: '04:59', dhuhr: '12:10', asr: '15:33', maghrib: '18:07', isha: '19:18' } },
  { id: 'Jaffna', name: 'Jaffna', times: { fajr: '04:57', dhuhr: '12:07', asr: '15:28', maghrib: '18:00', isha: '19:11' } },
  { id: 'Batticaloa', name: 'Batticaloa', times: { fajr: '04:49', dhuhr: '12:01', asr: '15:24', maghrib: '17:57', isha: '19:08' } },
  { id: 'Kalmunai', name: 'Kalmunai', times: { fajr: '04:49', dhuhr: '12:01', asr: '15:25', maghrib: '17:58', isha: '19:09' } },
  { id: 'Beruwala', name: 'Beruwala', times: { fajr: '04:59', dhuhr: '12:10', asr: '15:33', maghrib: '18:07', isha: '19:18' } },
  { id: 'Negombo', name: 'Negombo', times: { fajr: '04:58', dhuhr: '12:09', asr: '15:32', maghrib: '18:06', isha: '19:17' } },
];
export const cityById = (id: string): DemoCity => DEMO_CITIES.find((c) => c.id === id) ?? DEMO_CITIES[0]!;

export const toMinutes = (hhmm: string): number => { const [h, m] = hhmm.split(':').map(Number) as [number, number]; return h * 60 + m; };
export const fromMinutes = (min: number): string => { const m = ((min % 1440) + 1440) % 1440; return `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`; };

export interface QuietWindow { prayer: PrayerName; startMin: number; endMin: number; at: string }
/** One window per chosen prayer: [time - around, time + around]. */
export function quietWindows(times: PrayerTimes, minutesAround: number, prayers: PrayerName[] = PRAYERS): QuietWindow[] {
  return PRAYERS.filter((p) => prayers.includes(p)).map((p) => { const t = toMinutes(times[p]); return { prayer: p, startMin: t - minutesAround, endMin: t + minutesAround, at: times[p] }; });
}
export const windowAt = (min: number, windows: QuietWindow[]): QuietWindow | null => windows.find((w) => min >= w.startMin && min <= w.endMin) ?? null;

export interface Notice { kind: 'payment' | 'reminder' | 'security' | 'financing' | 'profit'; alwaysDeliver?: boolean; severity?: 'info' | 'warning' | 'high' }
export interface Decision { held: boolean; window: QuietWindow | null; releaseAtMin: number | null; reason: 'off' | 'outside' | 'fraud-passes' | 'held' }
/** Security and fraud notices ALWAYS pass. Everything else created inside a window is held until the window ends. */
export function decide(n: Notice, min: number, opts: { enabled: boolean; windows: QuietWindow[] }): Decision {
  if (!opts.enabled) return { held: false, window: null, releaseAtMin: null, reason: 'off' };
  const w = windowAt(min, opts.windows);
  if (!w) return { held: false, window: null, releaseAtMin: null, reason: 'outside' };
  if (n.kind === 'security' || n.alwaysDeliver) return { held: false, window: w, releaseAtMin: null, reason: 'fraud-passes' };
  return { held: true, window: w, releaseAtMin: w.endMin, reason: 'held' };
}
