// Regenerates the curated 1440 px web screenshots: npm run shots [-- <outDir>] (default docs/screenshots).
// Needs a preview on :4173 (npm run build && npm run preview -- --port 4173), or set BASE_URL.
import { chromium } from '@playwright/test';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const out = process.argv[2] ?? fileURLToPath(new URL('../../../docs/screenshots', import.meta.url)); mkdirSync(out, { recursive: true }); const base = process.env.BASE_URL ?? 'http://localhost:4173';
const b = await chromium.launch();
const mk = async (scheme) => { const ctx = await b.newContext({ viewport: { width: 1440, height: 900 }, colorScheme: scheme, reducedMotion: 'reduce' }); await ctx.addInitScript((s) => localStorage.setItem('amana.prefs.v1', JSON.stringify({ theme: s, language: 'en', textSize: 'default', reduceMotion: true, hideBalances: false })), scheme); return ctx.newPage(); };
const signin = async (page) => { await page.goto(`${base}/sign-in?sim=fast`); await page.getByRole('button', { name: 'Skip' }).click(); await page.waitForTimeout(500);
  if (page.__s === 'light') await page.screenshot({ path: `${out}/web-signin-light.png` });
  await page.getByLabel('Username').fill('demo'); await page.getByLabel('Password', { exact: true }).fill('demo1234'); await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await page.getByLabel('One-time code').fill('123456'); await page.getByRole('button', { name: /Verify/ }).click(); await page.getByRole('heading', { name: 'Held in trust', level: 1 }).waitFor(); await page.waitForTimeout(1000); };
const shot = async (page, path, name, wait = 1500) => { await page.goto(`${base}${path}?sim=fast`); await page.waitForTimeout(wait); await page.screenshot({ path: `${out}/${name}.png` }); };
const L = await mk('light'); L.__s = 'light'; await signin(L);
await shot(L, '/', 'web-home-light'); await shot(L, '/accounts', 'web-accounts-light'); await shot(L, '/plan/zakat', 'web-zakat-light');
await L.goto(`${base}/pay/transfer?sim=fast`); await L.waitForTimeout(1200); await L.getByRole('radio', { name: /Rizwan/ }).check(); await L.getByRole('button', { name: 'Continue to amount' }).click();
await L.getByLabel('Amount', { exact: true }).fill('25,000'); await L.getByLabel('Reference for the recipient').fill('Rent share').catch(() => {}); await L.getByRole('button', { name: 'Review payment' }).click();
await L.getByRole('heading', { name: 'Review payment', level: 1 }).waitFor(); await L.waitForTimeout(900); await L.screenshot({ path: `${out}/web-pay-review-light.png` });
await L.goto(`${base}/accounts?sim=fast`); await L.waitForTimeout(1200); await L.keyboard.press('Control+k'); await L.keyboard.type('zak'); await L.waitForTimeout(500); await L.screenshot({ path: `${out}/web-palette-light.png` });
const D = await mk('dark'); D.__s = 'dark'; await signin(D); await shot(D, '/', 'web-home-dark'); await shot(D, '/plan/financing/musharaka', 'web-musharaka-dark');
await b.close();
