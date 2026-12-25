// Preferences that live in app state and localStorage only (theme, language, text size, reduce motion, hide balances).
import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import type { Lang, TextSize, Theme } from '../domain/models';
import { I18nProvider } from '../i18n';

export interface Prefs { theme: Theme; language: Lang; textSize: TextSize; reduceMotion: boolean; hideBalances: boolean }
export const DEFAULT_PREFS: Prefs = { theme: 'system', language: 'en', textSize: 'default', reduceMotion: false, hideBalances: false };
const KEY = 'amana.prefs.v1';

function load(): Prefs {
  try { return { ...DEFAULT_PREFS, ...(JSON.parse(localStorage.getItem(KEY) ?? '{}') as Partial<Prefs>) }; } catch { return DEFAULT_PREFS; }
}
interface PrefsApi { prefs: Prefs; resolvedTheme: 'light' | 'dark'; reducedMotion: boolean; set: (patch: Partial<Prefs>) => void; cycleTheme: () => void }
const Ctx = createContext<PrefsApi | null>(null);

const mq = (q: string) => (typeof window !== 'undefined' && window.matchMedia ? window.matchMedia(q) : null);

export function PrefsProvider({ children }: { children: ReactNode }) {
  const [prefs, setPrefs] = useState<Prefs>(load);
  const [systemDark, setSystemDark] = useState(() => !!mq('(prefers-color-scheme: dark)')?.matches);
  const [systemReduced, setSystemReduced] = useState(() => !!mq('(prefers-reduced-motion: reduce)')?.matches);

  useEffect(() => {
    const a = mq('(prefers-color-scheme: dark)'), b = mq('(prefers-reduced-motion: reduce)');
    const fa = () => setSystemDark(!!a?.matches), fb = () => setSystemReduced(!!b?.matches);
    a?.addEventListener('change', fa); b?.addEventListener('change', fb);
    return () => { a?.removeEventListener('change', fa); b?.removeEventListener('change', fb); };
  }, []);

  const resolvedTheme = prefs.theme === 'system' ? (systemDark ? 'dark' : 'light') : prefs.theme;
  const reducedMotion = prefs.reduceMotion || systemReduced;

  useEffect(() => {
    const r = document.documentElement;
    r.setAttribute('data-theme', resolvedTheme);
    r.setAttribute('data-text-size', prefs.textSize);
    r.setAttribute('lang', prefs.language);
    if (prefs.reduceMotion) r.setAttribute('data-reduce-motion', 'true'); else r.removeAttribute('data-reduce-motion');
  }, [resolvedTheme, prefs.textSize, prefs.language, prefs.reduceMotion]);

  const set = useCallback((patch: Partial<Prefs>) => setPrefs((p) => { const n = { ...p, ...patch }; try { localStorage.setItem(KEY, JSON.stringify(n)); } catch { /* private mode */ } return n; }), []);
  const cycleTheme = useCallback(() => set({ theme: resolvedTheme === 'dark' ? 'light' : 'dark' }), [set, resolvedTheme]);
  const value = useMemo(() => ({ prefs, resolvedTheme, reducedMotion, set, cycleTheme }), [prefs, resolvedTheme, reducedMotion, set, cycleTheme]);
  return <Ctx.Provider value={value}><I18nProvider lang={prefs.language}>{children}</I18nProvider></Ctx.Provider>;
}
export function usePrefs(): PrefsApi { const c = useContext(Ctx); if (!c) throw new Error('PrefsProvider missing'); return c; }
/** Safe outside a provider (design components used in tests): defaults. */
export function usePrefsOptional(): PrefsApi | null { return useContext(Ctx); }
