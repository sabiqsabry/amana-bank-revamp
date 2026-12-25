import { useEffect } from 'react';
import Lenis from 'lenis';
import 'lenis/dist/lenis.css';
import { usePrefs } from './prefs';

/** Lenis smooth wheel scrolling on the page itself. Off when motion is reduced; dialogs, menus and lists scroll natively. */
export function useSmoothScroll() {
  const { reducedMotion } = usePrefs();
  useEffect(() => {
    if (reducedMotion) return;
    const lenis = new Lenis({
      autoRaf: true, autoToggle: true, anchors: true,
      prevent: (node) => node.matches?.('dialog, [role="dialog"], [role="alertdialog"], [role="listbox"], [data-lenis-prevent]') ?? false,
    });
    return () => lenis.destroy();
  }, [reducedMotion]);
}
