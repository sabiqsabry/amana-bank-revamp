// A small query layer: loading / error / refetch, cached per repository, refetches in the background after any mutation.
import { useCallback, useEffect, useRef, useState } from 'react';
import type { BankingRepository } from './BankingRepository';
import { reportNetworkFailure, reportNetworkOk } from './connectivity';
import { isRepoError } from './errors';
import { useRepo } from './context';

const caches = new WeakMap<BankingRepository, Map<string, unknown>>();
const cacheOf = (r: BankingRepository) => { let c = caches.get(r); if (!c) { c = new Map(); caches.set(r, c); } return c; };

export interface QueryState<T> {
  data: T | undefined; error: unknown; /** first load, nothing to show yet */ isLoading: boolean;
  /** a refresh is running while old data is shown */ isRefetching: boolean; refetch: () => Promise<void>;
}
export interface QueryOptions { enabled?: boolean; /** Refetch when the repository data changes (default true). */ live?: boolean }

/** `key` must identify the call and every argument it depends on, e.g. ['txns', accountId, search]. */
export function useQuery<T>(key: readonly unknown[], fetcher: (repo: BankingRepository) => Promise<T>, opts: QueryOptions = {}): QueryState<T> {
  const repo = useRepo();
  const { enabled = true, live = true } = opts;
  const k = JSON.stringify(key);
  const cache = cacheOf(repo);
  const [state, setState] = useState<{ data?: T; error?: unknown; loading: boolean; refetching: boolean }>(() => cache.has(k) ? { data: cache.get(k) as T, loading: false, refetching: false } : { loading: enabled, refetching: false });
  const fetchRef = useRef(fetcher); fetchRef.current = fetcher;
  const seq = useRef(0);
  const keyRef = useRef(k);

  const run = useCallback(async (background: boolean) => {
    const id = ++seq.current;
    setState((s) => ({ ...s, loading: !background && s.data === undefined, refetching: s.data !== undefined, error: background ? s.error : undefined }));
    try {
      const data = await fetchRef.current(repo);
      if (id !== seq.current) return;
      cache.set(k, data); reportNetworkOk();
      setState({ data, loading: false, refetching: false });
    } catch (e) {
      if (id !== seq.current) return;
      if (isRepoError(e) && (e.code === 'NETWORK')) reportNetworkFailure();
      setState((s) => ({ data: s.data, error: e, loading: false, refetching: false }));
    }
  }, [repo, cache, k]);

  useEffect(() => {
    if (!enabled) return;
    const changed = keyRef.current !== k; keyRef.current = k;
    if (changed) setState(cache.has(k) ? { data: cache.get(k) as T, loading: false, refetching: false } : { loading: true, refetching: false });
    void run(cache.has(k));
    const counter = seq;
    return () => { counter.current++; };
  }, [k, enabled, run, cache]);

  useEffect(() => {
    if (!enabled || !live) return;
    return repo.subscribe(() => { void run(true); });
  }, [repo, enabled, live, run]);

  const refetch = useCallback(() => run(false), [run]);
  return { data: state.data, error: state.error, isLoading: state.loading, isRefetching: state.refetching, refetch };
}

export interface MutationState<A, R> { mutate: (arg: A) => Promise<R | undefined>; isPending: boolean; error: unknown; data: R | undefined; reset: () => void }
/** Runs a write. Errors are captured in `error` (and returned as undefined) so forms can show them inline. */
export function useMutation<A, R>(fn: (repo: BankingRepository, arg: A) => Promise<R>): MutationState<A, R> {
  const repo = useRepo();
  const [s, setS] = useState<{ pending: boolean; error: unknown; data: R | undefined }>({ pending: false, error: undefined, data: undefined });
  const fnRef = useRef(fn); fnRef.current = fn;
  const mutate = useCallback(async (arg: A) => {
    setS({ pending: true, error: undefined, data: undefined });
    try { const data = await fnRef.current(repo, arg); setS({ pending: false, error: undefined, data }); return data; }
    catch (e) { setS({ pending: false, error: e, data: undefined }); return undefined; }
  }, [repo]);
  const reset = useCallback(() => setS({ pending: false, error: undefined, data: undefined }), []);
  return { mutate, isPending: s.pending, error: s.error, data: s.data, reset };
}

// Convenience hooks for the data every page needs.
export const useMeta = () => useQuery(['meta'], (r) => r.getMeta(), { live: false });
export const useContracts = () => useQuery(['contracts'], (r) => r.getContracts(), { live: false });
