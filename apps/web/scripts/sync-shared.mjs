// Web-only sync of ../../shared into src/shared (tokens, mock data, types, brand, woff2 fonts + licences).
// shared/sync.mjs also writes apps/mobile; this script deliberately does not.
import { copyFileSync, cpSync, mkdirSync } from 'node:fs';
const shared = new URL('../../../shared/', import.meta.url);
const out = new URL('../src/shared/', import.meta.url);
mkdirSync(out, { recursive: true });
for (const f of ['tokens.json', 'mock-data.json', 'types.d.ts']) copyFileSync(new URL(f, shared), new URL(f, out));
cpSync(new URL('brand/', shared), new URL('brand/', out), { recursive: true });
for (const sub of ['woff2', 'licenses']) cpSync(new URL(`fonts/${sub}/`, shared), new URL(`fonts/${sub}/`, out), { recursive: true });
console.log('synced shared -> apps/web/src/shared');
