// Preferences that belong to the Me pages. Device-local only (localStorage). Nothing else is stored by this prototype.
import { useSyncExternalStore } from 'react';

export type ChannelCategory = 'payment' | 'security' | 'reminder' | 'financing' | 'profit';
export interface Channels { push: boolean; sms: boolean; email: boolean }
export interface MePrefs {
  channels: Record<ChannelCategory, Channels>; passkey: boolean; biometric: boolean; sessionMinutes: number;
  hijri: boolean; dateFormat: 'dmy' | 'iso' | 'slash'; numberFormat: 'intl' | 'lakh'; signInAlerts: boolean;
}
export const DEFAULT_ME: MePrefs = {
  channels: {
    payment: { push: true, sms: false, email: false }, security: { push: true, sms: true, email: true }, reminder: { push: true, sms: false, email: false },
    financing: { push: true, sms: true, email: false }, profit: { push: true, sms: false, email: true },
  },
  passkey: false, biometric: true, sessionMinutes: 5, hijri: true, dateFormat: 'dmy', numberFormat: 'intl', signInAlerts: true,
};
export const ME_KEY = 'amana.me.v1';
let cache: MePrefs | null = null;
const listeners = new Set<() => void>();

function read(): MePrefs {
  try {
    const raw = JSON.parse(localStorage.getItem(ME_KEY) ?? '{}') as Partial<MePrefs>;
    const channels = { ...DEFAULT_ME.channels, ...(raw.channels ?? {}) };
    channels.security = { push: true, sms: true, email: channels.security.email }; // security alerts cannot be switched off on push or SMS
    return { ...DEFAULT_ME, ...raw, channels };
  } catch { return DEFAULT_ME; }
}
export const getMePrefs = (): MePrefs => (cache ??= read());
export function setMePrefs(patch: Partial<MePrefs>): void {
  cache = { ...getMePrefs(), ...patch };
  try { localStorage.setItem(ME_KEY, JSON.stringify(cache)); } catch { /* private mode */ }
  listeners.forEach((l) => l());
}
export function resetMePrefs(): void { cache = null; try { localStorage.removeItem(ME_KEY); } catch { /* ignore */ } listeners.forEach((l) => l()); }
export function useMePrefs(): [MePrefs, (p: Partial<MePrefs>) => void] {
  const v = useSyncExternalStore((l) => { listeners.add(l); return () => { listeners.delete(l); }; }, getMePrefs, () => DEFAULT_ME);
  return [v, setMePrefs];
}
/** Read once, without React (session.tsx idle window). */
export const storedSessionMinutes = (): number => { try { const n = (JSON.parse(localStorage.getItem(ME_KEY) ?? '{}') as Partial<MePrefs>).sessionMinutes; return typeof n === 'number' && n >= 1 ? n : 5; } catch { return 5; } };
