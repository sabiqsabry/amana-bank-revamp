import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import type { Lang } from '../domain/models';
import { en, type StringKey } from './en';
import { arrivalKey } from './issues';

export type { StringKey };
type Dict = Partial<Record<StringKey, string>>;
// English is bundled. Sinhala and Tamil are separate chunks (about 40 KB gzip together), fetched only for people who use them.
const dict: Record<Lang, Dict> = { en, si: {}, ta: {} };
const loaded = new Set<Lang>(['en']);
const loaders: Record<Exclude<Lang, 'en'>, () => Promise<Dict>> = { si: () => import('./si').then((m) => m.si), ta: () => import('./ta').then((m) => m.ta) };
/** Fetch a language's strings. Resolves immediately for English and for a language already loaded. Call before first render. */
export async function loadLanguage(lang: Lang): Promise<void> {
  if (loaded.has(lang)) return;
  dict[lang] = await loaders[lang as Exclude<Lang, 'en'>]();
  loaded.add(lang);
}
export const LANGUAGES: { id: Lang; label: string; native: string }[] = [
  { id: 'en', label: 'English', native: 'English' },
  { id: 'si', label: 'Sinhala', native: 'සිංහල' },
  { id: 'ta', label: 'Tamil', native: 'தமிழ்' },
];
export type TFn = (key: StringKey, vars?: Record<string, string | number>) => string;

/** Pure translate: language, then English, per key. */
export function translate(lang: Lang, key: StringKey, vars?: Record<string, string | number>): string {
  const s = dict[lang][key] ?? en[key];
  return vars ? s.replace(/\{(\w+)\}/g, (_, k: string) => String(vars[k] ?? `{${k}}`)) : s;
}

const LangContext = createContext<Lang>('en');
/** Shows the new language only once its strings have arrived, so a switch never flashes English. */
export function I18nProvider({ lang, children }: { lang: Lang; children: ReactNode }) {
  const [active, setActive] = useState<Lang>(loaded.has(lang) ? lang : 'en');
  useEffect(() => {
    let live = true;
    void loadLanguage(lang).then(() => { if (live) setActive(lang); }).catch(() => { /* offline: stay on the current language */ });
    return () => { live = false; };
  }, [lang]);
  return <LangContext.Provider value={loaded.has(lang) ? lang : active}>{children}</LangContext.Provider>;
}
export const useLang = (): Lang => useContext(LangContext);
export function useT(): TFn {
  const lang = useLang();
  return useCallback<TFn>((k, v) => translate(lang, k, v), [lang]);
}
export function useI18n() { const lang = useLang(); const t = useT(); return useMemo(() => ({ lang, t }), [lang, t]); }

type Described = { message: string; key?: string; params?: Record<string, string | number> };
/** A rule's sentence in the chosen language. Falls back to the English `message` when the rule gave no key. */
export function issueText(t: TFn, i: Described): string {
  if (!i.key || !(i.key in en)) return i.message;
  const p: Record<string, string | number> = { ...i.params };
  if (p.kind != null) p.name = t(p.kind === 'atm' ? 'issue.card.nameAtm' : 'issue.card.namePos');
  return t(i.key as StringKey, p);
}
/** Same for texts that come as `{ key, params }` without an English fallback of their own. */
export const keyText = (t: TFn, key: string | undefined, params: Record<string, string | number> | undefined, fallback: string): string => issueText(t, { message: fallback, key, params });
/** "Within minutes, any day" and the other arrival lines from the rail table. */
export function arrivalText(t: TFn, english: string): string { const k = arrivalKey(english); return k ? t(k) : english; }
