import { createContext, useContext, useMemo, type ReactNode } from 'react';
import type { BankingRepository } from './BankingRepository';
import { createLazyMockRepository } from './lazyRepository';

const RepoContext = createContext<BankingRepository | null>(null);

/** Dev/test hooks: `?sim=slow|fail|offline` in the URL, and `window.__repo` for the console and Playwright. */
function createDefaultRepo(): BankingRepository {
  const repo = createLazyMockRepository();
  if (typeof window !== 'undefined') {
    const q = new URLSearchParams(window.location.search).get('sim');
    if (q === 'slow') repo.sim.latencyMs = [1500, 2500];
    if (q === 'fast') repo.sim.latencyMs = [0, 0];
    if (q === 'fail') repo.sim.failureRate = 0.4;
    if (q === 'offline') repo.sim.offline = true;
    (window as unknown as { __repo?: BankingRepository }).__repo = repo;
  }
  return repo;
}

export function RepoProvider({ repo, children }: { repo?: BankingRepository; children: ReactNode }) {
  const value = useMemo(() => repo ?? createDefaultRepo(), [repo]);
  return <RepoContext.Provider value={value}>{children}</RepoContext.Provider>;
}
export function useRepo(): BankingRepository {
  const r = useContext(RepoContext);
  if (!r) throw new Error('RepoProvider missing');
  return r;
}
