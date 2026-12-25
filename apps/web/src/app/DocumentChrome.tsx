// Document-level polish: theme-color follows the resolved theme, and public pages get a title (shell pages set their own).
import { useEffect } from 'react';
import { useLocation } from 'react-router';
import { usePrefs } from './prefs';

const PUBLIC_TITLES: Record<string, string> = { '/sign-in': 'Sign in', '/session-expired': 'Session ended', '/offline': 'Offline' };

export function DocumentChrome() {
  const { resolvedTheme } = usePrefs();
  const { pathname } = useLocation();
  useEffect(() => {
    let m = document.querySelector<HTMLMetaElement>('meta[name="theme-color"][data-dyn]');
    if (!m) { m = document.createElement('meta'); m.name = 'theme-color'; m.setAttribute('data-dyn', ''); document.head.prepend(m); }
    const band = getComputedStyle(document.documentElement).getPropertyValue('--c-band').trim();
    m.content = band || (resolvedTheme === 'dark' ? '#2A1245' : '#662D91');
  }, [resolvedTheme]);
  useEffect(() => {
    const t = PUBLIC_TITLES[pathname];
    if (t) document.title = `${t} · Amãna (unofficial concept)`;
  }, [pathname]);
  return null;
}
