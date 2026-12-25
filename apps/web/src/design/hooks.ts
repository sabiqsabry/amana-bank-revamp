import { useEffect, useRef, useState } from 'react';

/** matchMedia as state. SSR/jsdom safe (false when unavailable). */
export function useMediaQuery(query: string): boolean {
  const get = () => (typeof window !== 'undefined' && window.matchMedia ? window.matchMedia(query).matches : false);
  const [m, setM] = useState(get);
  useEffect(() => {
    if (!window.matchMedia) return;
    const mq = window.matchMedia(query);
    const f = () => setM(mq.matches);
    f(); mq.addEventListener('change', f);
    return () => mq.removeEventListener('change', f);
  }, [query]);
  return m;
}
export const BP = { phone: '(max-width: 39.99rem)', tablet: '(max-width: 47.99rem)', narrow: '(max-width: 63.99rem)' } as const;

/** Previous value of something, for "did it change" effects. */
export function usePrevious<T>(v: T): T | undefined { const r = useRef<T>(undefined); useEffect(() => { r.current = v; }); return r.current; }

/** Counts open modal layers so body scroll is locked once, and restored when the last closes. */
let locks = 0;
export function useScrollLock(active: boolean) {
  useEffect(() => {
    if (!active) return;
    locks++; document.documentElement.style.overflow = 'hidden';
    return () => { locks--; if (locks <= 0) { locks = 0; document.documentElement.style.overflow = ''; } };
  }, [active]);
}
