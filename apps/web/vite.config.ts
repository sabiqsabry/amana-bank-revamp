import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import react from '@vitejs/plugin-react-swc';
import { defineConfig, type Plugin } from 'vite';

/** Turns shared/tokens.json into CSS custom properties (virtual:tokens.css), so no component hard-codes a colour. */
function tokens(): Plugin {
  const file = fileURLToPath(new URL('./src/shared/tokens.json', import.meta.url));
  const kebab = (s: string) => s.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`);
  const vars = (prefix: string, o: Record<string, number | string>, unit = '') =>
    Object.entries(o).map(([k, v]) => `--${prefix}-${kebab(k)}:${v}${unit};`).join('');
  return {
    name: 'design-tokens',
    resolveId: (id) => (id === 'virtual:tokens.css' ? '\0virtual:tokens.css' : undefined),
    load(id) {
      if (id !== '\0virtual:tokens.css') return undefined;
      this.addWatchFile(file);
      const t = JSON.parse(readFileSync(file, 'utf8'));
      const shared = `${vars('r', t.radius, 'px')}${vars('s', t.space, 'px')}${Object.entries(t.type).map(([k, v]) => `--fs-${kebab(k)}:${(v as number) / 16}rem;`).join('')}${vars('d', { press: t.motion.press, fast: t.motion.fast, base: t.motion.base, slow: t.motion.slow, settle: t.motion.settle, draw: t.motion.draw }, 'ms')}--ease:cubic-bezier(${t.motion.ease.join(',')});--stagger:${t.motion.stagger}ms;`;
      const fonts = Object.entries(t.font).map(([k, v]) => `--font-name-${k}:'${v}';`).join('');
      return [
        `:root{color-scheme:light;${vars('c', t.color.light)}${shared}${fonts}}`,
        `:root[data-theme='dark']{color-scheme:dark;${vars('c', t.color.dark)}}`,
        `@media (prefers-color-scheme:dark){:root:not([data-theme]){color-scheme:dark;${vars('c', t.color.dark)}}}`,
      ].join('\n');
    },
  };
}

/** Production only (dev needs inline HMR scripts): same-origin everything; the one inline script is allowed by hash. */
const csp: Plugin = {
  name: 'csp',
  apply: 'build',
  transformIndexHtml(html) {
    const m = html.match(/<script data-theme-init>([\s\S]*?)<\/script>/);
    const hash = m ? `'sha256-${createHash('sha256').update(m[1] ?? '').digest('base64')}'` : '';
    return [
      {
        tag: 'meta',
        attrs: {
          'http-equiv': 'Content-Security-Policy',
          content: `default-src 'self'; script-src 'self' ${hash}; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self'; connect-src 'self'; base-uri 'self'; form-action 'self'; object-src 'none'`,
        },
        injectTo: 'head-prepend',
      },
    ];
  },
};

export default defineConfig({
  plugins: [react(), tokens(), csp],
  server: { host: 'localhost', port: 5173, strictPort: true },
  preview: { host: 'localhost', port: 4173, strictPort: true },
  build: {
    assetsInlineLimit: 0,
    rollupOptions: {
      output: {
        manualChunks: (id) => (/node_modules\/(react|react-dom|react-router|scheduler)\//.test(id) ? 'vendor' : undefined),
      },
    },
  },
});
