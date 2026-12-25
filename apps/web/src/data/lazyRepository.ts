// The 320 KB mock dataset must not sit in the initial JS. This wrapper is available immediately and loads the
// real MockBankingRepository (and the JSON) on the first call. `sim` and `subscribe` work before it has loaded.
import type { BankingRepository, SimulationControls } from './BankingRepository';

export function createLazyMockRepository(): BankingRepository {
  const sim: SimulationControls = { latencyMs: [250, 700], failureRate: 0, offline: false, failNext: 0, nextTransferOutcome: null };
  const listeners = new Set<() => void>();
  let version = 0;
  let inner: Promise<BankingRepository> | null = null;
  const load = () => (inner ??= import('./MockBankingRepository').then(({ MockBankingRepository }) => {
    const r = new MockBankingRepository({ sim });
    r.subscribe(() => { version = r.getVersion(); listeners.forEach((l) => l()); });
    return r;
  }));
  return new Proxy({} as BankingRepository, {
    get(_t, prop) {
      if (prop === 'sim') return sim;
      if (prop === 'then' || typeof prop === 'symbol') return undefined;
      if (prop === 'subscribe') return (l: () => void) => { listeners.add(l); return () => { listeners.delete(l); }; };
      if (prop === 'getVersion') return () => version;
      return (...args: unknown[]) => load().then((r) => (r as unknown as Record<string, (...a: unknown[]) => unknown>)[prop]!(...args));
    },
  });
}
