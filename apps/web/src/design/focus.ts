// After a route change, keyboard and screen-reader users should land on the new page's heading. Route chunks load lazily and many
// pages show a loading state first, so the shell cannot always find the final heading in the same render. It asks (markNavigation)
// and the next PageHeader that mounts answers (takeNavigationFocus). If that heading is replaced a moment later (loading state to
// loaded page) and focus fell to the document, the replacement takes it back. The request lapses so a late, unrelated heading never
// steals focus.
import { useEffect, type RefObject } from 'react';

let until = 0;
let taken = false;
export const markNavigation = (): void => { until = Date.now() + 4000; taken = false; };
export function takeNavigationFocus(): boolean {
  const now = Date.now();
  if (now > until) return false;
  if (!taken) { taken = true; until = Math.min(until, now + 1500); return true; }
  const a = document.activeElement;
  return a === document.body || a === null;
}
/** For a page title that is not a PageHeader. */
export function useFocusOnNavigation(ref: RefObject<HTMLElement | null>): void {
  useEffect(() => { if (takeNavigationFocus()) ref.current?.focus({ preventScroll: true }); }, [ref]);
}
