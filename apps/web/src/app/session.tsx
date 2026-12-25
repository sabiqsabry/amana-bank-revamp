// Session state (sessionStorage) and the idle timeout: warn, then sign out. Activity resets the timer; the warning needs an explicit answer.
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { useNavigate } from 'react-router';
import { useRepo } from '../data/context';
import type { Session } from '../domain/models';
import { storedSessionMinutes } from '../features/me/logic/store';

const KEY = 'amana.session.v1';
/** Demo idle window. Override with ?idle=<ms> (used by the e2e test). */
function idleMs(): number {
  const q = typeof window !== 'undefined' ? Number(new URLSearchParams(window.location.search).get('idle')) : 0;
  return q > 0 ? q : storedSessionMinutes() * 60 * 1000;
}
const loadSession = (): Session | null => { try { return JSON.parse(sessionStorage.getItem(KEY) ?? 'null') as Session | null; } catch { return null; } };

interface SessionApi {
  session: Session | null; signIn: (s: Session) => void; signOut: (reason?: 'user' | 'timeout') => Promise<void>;
  idle: { warning: boolean; secondsLeft: number; stay: () => void };
}
const Ctx = createContext<SessionApi | null>(null);

export function SessionProvider({ children }: { children: ReactNode }) {
  const repo = useRepo();
  const navigate = useNavigate();
  const [session, setSession] = useState<Session | null>(loadSession);
  const [secondsLeft, setSecondsLeft] = useState<number | null>(null);
  const total = useMemo(idleMs, []);
  const warnMs = Math.min(60_000, Math.floor(total / 2));
  const deadline = useRef(Date.now() + total);
  const warning = secondsLeft !== null;

  const signIn = useCallback((s: Session) => { sessionStorage.setItem(KEY, JSON.stringify(s)); deadline.current = Date.now() + total; setSecondsLeft(null); setSession(s); }, [total]);
  const signOut = useCallback(async (reason: 'user' | 'timeout' = 'user') => {
    try { await repo.signOut(); } catch { /* signing out must always work locally */ }
    const q = reason === 'timeout' ? 'timeout' : 'signed-out';
    sessionStorage.removeItem(KEY); sessionStorage.setItem('amana.signout.reason', q); setSecondsLeft(null); setSession(null);
    navigate(`/sign-in?reason=${q}`, { replace: true });
  }, [repo, navigate]);
  const stay = useCallback(() => { deadline.current = Date.now() + total; setSecondsLeft(null); }, [total]);

  useEffect(() => {
    if (!session) return;
    const bump = () => { if (Date.now() < deadline.current - warnMs) deadline.current = Date.now() + total; };
    const evs = ['pointerdown', 'keydown', 'wheel', 'touchstart', 'scroll'] as const;
    evs.forEach((e) => window.addEventListener(e, bump, { passive: true, capture: true }));
    const tick = window.setInterval(() => {
      const left = deadline.current - Date.now();
      if (left <= 0) { void signOut('timeout'); } else if (left <= warnMs) setSecondsLeft(Math.ceil(left / 1000)); else setSecondsLeft(null);
    }, 500);
    return () => { evs.forEach((e) => window.removeEventListener(e, bump, { capture: true })); window.clearInterval(tick); };
  }, [session, total, warnMs, signOut]);

  const value = useMemo<SessionApi>(() => ({ session, signIn, signOut, idle: { warning, secondsLeft: secondsLeft ?? 0, stay } }), [session, signIn, signOut, warning, secondsLeft, stay]);
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}
export function useSession(): SessionApi { const c = useContext(Ctx); if (!c) throw new Error('SessionProvider missing'); return c; }
