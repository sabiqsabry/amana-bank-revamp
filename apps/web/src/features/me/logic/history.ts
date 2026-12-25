// Demo sign-in history (fictional). Derived from the same devices as the Devices page; one blocked attempt shows what a failure looks like.
export interface SignInEvent { id: string; at: string; device: string; place: string; method: 'fingerprint' | 'passwordCode' | 'password'; result: 'ok' | 'blocked' }
export const SIGN_IN_HISTORY: SignInEvent[] = [
  { id: 'h1', at: '2026-12-24T09:28:00+05:30', device: 'Pixel 8 (this phone)', place: 'Colombo, Sri Lanka', method: 'fingerprint', result: 'ok' },
  { id: 'h2', at: '2026-12-23T21:05:00+05:30', device: 'Pixel 8 (this phone)', place: 'Colombo, Sri Lanka', method: 'passwordCode', result: 'ok' },
  { id: 'h3', at: '2026-12-10T20:42:00+05:30', device: 'Chrome on macOS', place: 'Colombo, Sri Lanka', method: 'passwordCode', result: 'ok' },
  { id: 'h4', at: '2026-12-02T03:17:00+05:30', device: 'Unknown browser', place: 'Outside Sri Lanka (demo)', method: 'password', result: 'blocked' },
  { id: 'h5', at: '2026-11-28T08:40:00+05:30', device: 'Pixel 8 (this phone)', place: 'Colombo, Sri Lanka', method: 'fingerprint', result: 'ok' },
];
