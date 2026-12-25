// Tiny store: is the app (or the simulated network) down? The query layer reports; OfflineBanner reads.
import { useSyncExternalStore } from 'react';
let browserOnline = typeof navigator === 'undefined' ? true : navigator.onLine;
let networkFailing = false;
const listeners = new Set<() => void>();
const emit = () => listeners.forEach((l) => l());
if (typeof window !== 'undefined') {
  window.addEventListener('online', () => { browserOnline = true; emit(); });
  window.addEventListener('offline', () => { browserOnline = false; emit(); });
}
export const reportNetworkFailure = () => { if (!networkFailing) { networkFailing = true; emit(); } };
export const reportNetworkOk = () => { if (networkFailing) { networkFailing = false; emit(); } };
const subscribe = (l: () => void) => { listeners.add(l); return () => { listeners.delete(l); }; };
export const useOnline = (): boolean => useSyncExternalStore(subscribe, () => browserOnline && !networkFailing, () => true);
