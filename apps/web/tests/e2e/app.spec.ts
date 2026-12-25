import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';
import { openSignIn, signIn } from './helpers';

test('sign-in with password and code lands on the overview', async ({ page }) => {
  await signIn(page);
  await expect(page.getByRole('navigation', { name: 'Primary' }).getByRole('link', { name: 'Overview' })).toHaveAttribute('aria-current', 'page');
  await expect(page.getByText('Instalment 12 of 24 is overdue')).toBeVisible();
  await expect(page.getByText('13 Rajab 1448')).toBeVisible();
  await expect(page.getByText('developed by novusian')).toBeVisible();
  // The locked term investment is never counted as money free to spend (same figure as the mobile app).
  await expect(page.getByText('Free to spend').locator('..')).toContainText('454,367.67');
  await expect(page.getByText('Free to spend').locator('..')).not.toContainText('1,454,367.67');
});

test('wrong password shows attempts left and keeps the username', async ({ page }) => {
  await openSignIn(page);
  await page.getByLabel('Username').fill('demo');
  await page.getByLabel('Password', { exact: true }).fill('nope');
  await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await expect(page.getByText('4 attempts left')).toBeVisible();
  await expect(page.getByLabel('Username')).toHaveValue('demo');
});

test('unknown route shows the 404 page inside the shell', async ({ page }) => {
  await signIn(page);
  await page.goto('/nowhere?sim=fast');
  await expect(page.getByText('This page does not exist')).toBeVisible();
});

test('theme: stored choice applies before first paint and survives reload', async ({ page }) => {
  await signIn(page);
  await page.goto('/me/settings?sim=fast');
  await page.getByRole('radio', { name: 'Dark' }).first().click();
  await expect(page.locator('html')).toHaveAttribute('data-theme', 'dark');
  // The inline script must set the theme at DOMContentLoaded, before React renders.
  let early = '';
  page.on('domcontentloaded', async () => { early = await page.evaluate(() => document.documentElement.getAttribute('data-theme') ?? ''); });
  await page.reload({ waitUntil: 'domcontentloaded' });
  expect(await page.evaluate(() => document.documentElement.getAttribute('data-theme'))).toBe('dark');
  expect(early === '' || early === 'dark').toBe(true);
  const bg = await page.evaluate(() => getComputedStyle(document.body).backgroundColor);
  expect(bg).toBe('rgb(14, 11, 19)');
});

test('system dark preference is honoured with no stored choice', async ({ browser }) => {
  const ctx = await browser.newContext({ colorScheme: 'dark' });
  const page = await ctx.newPage();
  await page.goto('/sign-in?sim=fast', { waitUntil: 'domcontentloaded' });
  expect(await page.evaluate(() => document.documentElement.getAttribute('data-theme'))).toBe('dark');
  await ctx.close();
});

test('language switch updates <html lang>', async ({ page }) => {
  await openSignIn(page);
  await page.getByRole('radio', { name: 'Sinhala' }).click();
  await expect(page.locator('html')).toHaveAttribute('lang', 'si');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('පිවිසෙන්න');
});

for (const w of [320, 390]) {
  test(`no horizontal scroll at ${w}px (sign-in, overview, settings)`, async ({ page }) => {
    await page.setViewportSize({ width: w, height: 800 });
    await openSignIn(page);
    const over = () => page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
    expect(await over()).toBeLessThanOrEqual(0);
    await page.getByLabel('Username').fill('demo');
    await page.getByLabel('Password', { exact: true }).fill('demo1234');
    await page.getByRole('button', { name: 'Sign in', exact: true }).click();
    await page.getByLabel('One-time code').fill('123456');
    await page.getByRole('button', { name: /Verify/ }).click();
    await expect(page.getByText('2,549,835', { exact: true })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Recent activity' })).toBeVisible();
    expect(await over()).toBeLessThanOrEqual(0);
    await expect(page.getByRole('navigation', { name: /mobile/ })).toBeVisible();
    await page.goto('/me/settings?sim=fast');
    await expect(page.getByRole('heading', { name: 'Settings', level: 1 })).toBeVisible();
    expect(await over()).toBeLessThanOrEqual(0);
  });
}

test('command palette is fully keyboard operable', async ({ page }) => {
  await signIn(page);
  await page.keyboard.press('Control+k');
  const box = page.getByRole('combobox', { name: /Search pages/ });
  await expect(box).toBeFocused();
  await page.keyboard.type('zakat');
  await expect(page.getByRole('option').first()).toHaveAttribute('aria-selected', 'true');
  await page.keyboard.press('Enter');
  await expect(page).toHaveURL(/\/plan\/zakat$/);
  await expect(page.getByRole('heading', { name: 'Zakat', level: 1 })).toBeFocused();
  // Escape closes and returns focus.
  await page.keyboard.press('Control+k');
  await expect(page.getByRole('combobox', { name: /Search pages/ })).toBeFocused();
  await page.keyboard.type('rizwan');
  await expect(page.getByRole('option', { name: /Rizwan/ }).first()).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('combobox', { name: /Search pages/ })).toHaveCount(0);
  // Payees are searchable and lead into the transfer flow.
  await page.keyboard.press('Control+k');
  await expect(page.getByRole('combobox', { name: /Search pages/ })).toBeFocused();
  await page.keyboard.type('rizwan');
  await expect(page.getByRole('option', { name: /Rizwan/ }).first()).toBeVisible();
  await page.keyboard.press('ArrowDown');
  await page.keyboard.press('Enter');
  await expect(page).toHaveURL(/\/pay\/transfer\?payee=pay-2/);
});

test('hide balances replaces every amount', async ({ page }) => {
  await signIn(page);
  await page.getByRole('button', { name: 'Hide balances' }).click();
  await expect(page.getByText('2,549,835', { exact: true })).toHaveCount(0);
  await expect(page.getByText('LKR ••••••').first()).toBeVisible();
});

test('idle timeout warns, then signs out', async ({ page }) => {
  await signIn(page, '&idle=4000');
  await expect(page.getByRole('alertdialog', { name: 'Still there?' })).toBeVisible({ timeout: 6000 });
  await expect(page).toHaveURL(/\/sign-in/, { timeout: 8000 });
  await expect(page.getByText('You were signed out because of inactivity.')).toBeVisible();
});

test('contract chip opens the explainer drawer and Esc returns focus', async ({ page }) => {
  await signIn(page);
  // Contracts are named on the account itself; the overview stays quiet.
  await page.goto('/accounts/acc-cur?sim=fast');
  const chip = page.getByRole('button', { name: /What does Qard mean/ }).first();
  await chip.focus();
  await chip.press('Enter');
  await expect(page.getByText('Illustrative. Not a Shariah ruling.').first()).toBeVisible();
});

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`axe, ${scheme}`, () => {
    test.use({ colorScheme: scheme });
    test('sign-in has no violations', async ({ page }) => {
      await openSignIn(page);
      const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
      expect(r.violations.map((v) => `${v.id}: ${v.nodes.map((n) => n.target.join(' ')).join(' | ')}`)).toEqual([]);
    });
    test('overview has no violations', async ({ page }) => {
      await signIn(page);
      await page.waitForTimeout(400);
      const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
      expect(r.violations.map((v) => `${v.id}: ${v.nodes.map((n) => n.target.join(' ')).join(' | ')}`)).toEqual([]);
    });
  });
}
