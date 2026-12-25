// Copies shared sources into each app. No dependencies. Run from anywhere: node shared/sync.mjs
import { copyFileSync, mkdirSync, cpSync, existsSync } from 'node:fs';
const root = new URL('..', import.meta.url);
const shared = new URL('./', import.meta.url);
const targets = [
  { dir: 'apps/web/src/shared/', fonts: 'apps/web/src/shared/fonts/', fontDirs: ['woff2', 'licenses'], extras: ['types.d.ts'] },
  { dir: 'apps/mobile/assets/shared/', fonts: 'apps/mobile/assets/shared/fonts/', fontDirs: ['ttf', 'licenses'], extras: [] },
];
for (const t of targets) {
  mkdirSync(new URL(t.dir, root), { recursive: true });
  for (const f of ['tokens.json', 'mock-data.json', ...t.extras]) copyFileSync(new URL(f, shared), new URL(t.dir + f, root));
  if (existsSync(new URL('brand/', shared))) cpSync(new URL('brand/', shared), new URL(t.dir + 'brand/', root), { recursive: true });
  for (const sub of t.fontDirs) cpSync(new URL('fonts/' + sub + '/', shared), new URL(t.fonts + sub + '/', root), { recursive: true });
  console.log('synced ->', t.dir);
}
