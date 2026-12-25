import AxeBuilder from '@axe-core/playwright';
import { expect, test, type Page } from '@playwright/test';
import { signIn } from './helpers';

const go = async (page: Page, path: string) => { await page.goto(`${path}${path.includes('?') ? '&' : '?'}sim=fast`); };

test('devices: a lost browser can be removed without calling the bank; this device cannot', async ({ page }) => {
  await signIn(page);
  await go(page, '/me/devices');
  await expect(page.getByRole('heading', { name: 'Devices', level: 1 })).toBeVisible();
  const mac = page.getByTestId('device').filter({ hasText: 'Chrome on macOS' });
  await expect(mac).toBeVisible();
  // this phone offers no Remove button
  await expect(page.getByTestId('device').filter({ hasText: 'This device' }).getByRole('button', { name: /^Remove/ })).toHaveCount(0);
  await mac.getByRole('button', { name: /^Remove/ }).click();
  const dlg = page.getByRole('alertdialog', { name: 'Remove Chrome on macOS?' });
  await expect(dlg).toBeVisible();
  await dlg.getByRole('button', { name: 'Remove device' }).click();
  await expect(page.getByText('Chrome on macOS removed')).toBeVisible();
  await expect(page.getByTestId('device').filter({ hasText: 'Chrome on macOS' })).toHaveCount(0);
  await expect(page.getByRole('heading', { name: 'Removed devices' })).toBeVisible();
  // rename works too
  await page.getByTestId('device').filter({ hasText: 'This device' }).getByRole('button', { name: /^Rename/ }).click();
  await page.getByLabel('Device name').fill('Safiya’s Pixel');
  await page.getByRole('button', { name: 'Save' }).click();
  await expect(page.getByText('Safiya’s Pixel', { exact: true })).toBeVisible();
});

test('quiet window: a profit notice is held inside the Dhuhr window, a fraud alert is not', async ({ page }) => {
  await signIn(page);
  await go(page, '/me/notifications?tab=quiet');
  await expect(page.getByRole('heading', { name: 'Worked example' })).toBeVisible();
  await expect(page.getByText('demo times for late December', { exact: false })).toBeVisible();
  await page.getByRole('button', { name: 'At Dhuhr' }).click();
  await expect(page.getByText('Held until 12:24, when the Dhuhr window ends')).toBeVisible();
  const fraud = page.locator('h4', { hasText: 'Card payment declined overseas' }).locator('..');
  await expect(fraud.getByText('Delivered at 12:09')).toBeVisible();
  await expect(fraud.getByText('always pass')).toBeVisible();
  // outside any window both arrive at once
  await page.locator('#qw-time').fill('600');
  await expect(page.getByText('Delivered at 10:00')).toHaveCount(2);
  // the policy is opt-in and can be switched off: nothing is held then
  await page.getByRole('switch', { name: /Hold non-urgent notifications/ }).click();
  await page.getByRole('button', { name: 'At Dhuhr' }).click();
  await expect(page.getByText('The quiet window is off')).toBeVisible();
});

test('Sinhala at the largest text size: no horizontal scroll and no clipped text at 320 px', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 800 });
  await signIn(page);
  await go(page, '/me/settings');
  await page.getByRole('radio', { name: 'Sinhala' }).click();
  await page.getByRole('radio', { name: 'වඩා විශාල' }).click();
  await expect(page.locator('html')).toHaveAttribute('lang', 'si');
  await expect(page.locator('html')).toHaveAttribute('data-text-size', 'larger');
  await expect(page.getByRole('heading', { level: 1, name: 'සැකසුම්' })).toBeVisible();
  const lineHeight = await page.evaluate(() => parseFloat(getComputedStyle(document.body).lineHeight) / parseFloat(getComputedStyle(document.body).fontSize));
  expect(lineHeight).toBeGreaterThanOrEqual(1.6);
  for (const path of ['/', '/me', '/me/settings', '/me/notifications', '/me/notifications?tab=quiet', '/me/security', '/me/devices', '/me/limits', '/me/help', '/me/branches', '/me/about']) {
    await go(page, path);
    await page.getByRole('heading', { level: 1 }).first().waitFor();
    await page.waitForTimeout(700);
    const r = await page.evaluate(() => {
      const clipped: string[] = [];
      for (const el of Array.from(document.querySelectorAll<HTMLElement>('main *, header *, nav *'))) {
        const cs = getComputedStyle(el);
        if (!el.textContent?.trim() || el.classList.contains('sr-only') || el.clientWidth < 2) continue;
        if ((cs.overflowX === 'hidden' || cs.overflowX === 'clip') && el.scrollWidth > el.clientWidth + 1 && cs.textOverflow !== 'ellipsis') clipped.push(`${el.tagName}.${el.className} ${el.scrollWidth}>${el.clientWidth}`);
        if ((cs.overflowY === 'hidden' || cs.overflowY === 'clip') && el.scrollHeight > el.clientHeight + 1) clipped.push(`${el.tagName}.${el.className} h ${el.scrollHeight}>${el.clientHeight}`);
      }
      return { wide: document.documentElement.scrollWidth - document.documentElement.clientWidth, clipped };
    });
    expect(r.wide, `${path} scrolls sideways`).toBeLessThanOrEqual(0);
    expect(r.clipped, `${path} clips text`).toEqual([]);
  }
});

const MY_PAGES = ['/me', '/me/notifications', '/me/notifications?tab=quiet', '/me/notifications?tab=channels', '/me/security', '/me/devices', '/me/limits', '/me/settings', '/me/help', '/me/help/fraud', '/me/branches', '/me/about', '/me/about/licences', '/me/privacy', '/nowhere'];
for (const scheme of ['light', 'dark'] as const) {
  test(`axe: every Me page, ${scheme}`, async ({ page }) => {
    test.setTimeout(120_000);
    await page.emulateMedia({ colorScheme: scheme });
    await signIn(page);
    for (const path of MY_PAGES) {
      await go(page, path);
      await page.getByRole('heading', { level: 1 }).first().waitFor();
      await page.waitForTimeout(900);
      const res = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
      expect(res.violations.map((v) => `${path}: ${v.id} ${v.nodes.map((n) => n.target.join(' ')).slice(0, 3).join(' | ')}`), path).toEqual([]);
    }
  });
}

test('standalone pages: session expired and offline are reachable and accessible', async ({ page }) => {
  for (const path of ['/session-expired', '/offline']) {
    await page.goto(path);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    const res = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
    expect(res.violations.map((v) => v.id), path).toEqual([]);
  }
  await page.goto('/session-expired');
  await expect(page).toHaveTitle(/Session ended/);
});

test('page title follows the route and focus moves to the heading', async ({ page }) => {
  await signIn(page);
  await page.getByRole('link', { name: 'Notifications', exact: false }).first().click();
  await expect(page).toHaveTitle(/Notifications · Amãna/);
  await expect(page.getByRole('heading', { level: 1, name: 'Notifications' })).toBeFocused();
});

test('wide layouts: notifications explains the live quiet-window policy; settings previews the choices', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await signIn(page);
  await go(page, '/me/notifications');
  const ctx = page.getByRole('complementary', { name: 'How alerts reach you' });
  await expect(ctx).toBeVisible();
  await expect(ctx).toContainText('Colombo');
  await expect(ctx).toContainText('Security and fraud alerts are never held.');
  await go(page, '/me/settings');
  const prev = page.getByRole('complementary', { name: 'Live preview' });
  await expect(prev).toContainText('1,486,935');
  await page.getByRole('switch', { name: 'Hide balances' }).click();
  await expect(prev).not.toContainText('1,486,935');
  await expect(prev).toContainText('Balances are hidden');
});
