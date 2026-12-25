// Runs axe over every route, in both themes. Parameterised routes use ids from the demo data.
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';
import { signIn } from './helpers';

const ROUTES = [
  '/', '/accounts', '/accounts/acc-sav', '/accounts/acc-sav/history', '/accounts/receipt/txn-0169', '/accounts/profit-statement', '/accounts/statements/acc-sav',
  '/pay', '/pay/transfer', '/pay/bills', '/pay/scan', '/pay/payees', '/pay/scheduled', '/cards', '/insights',
  '/plan', '/plan/zakat', '/plan/give', '/plan/pots', '/plan/pots/pot-hajj', '/plan/investments', '/plan/investments/acc-ti', '/plan/financing', '/plan/financing/murabaha', '/plan/financing/musharaka', '/plan/financing/ijara',
  '/me', '/me/notifications', '/me/notifications?tab=quiet', '/me/notifications?tab=channels', '/me/security', '/me/devices', '/me/limits', '/me/settings', '/me/help', '/me/help/fraud', '/me/branches', '/me/about', '/me/about/licences', '/me/privacy',
];
for (const scheme of ['light', 'dark'] as const) {
  test(`axe: all routes, ${scheme}`, async ({ page }) => {
    test.setTimeout(300_000);
    await page.emulateMedia({ colorScheme: scheme });
    await signIn(page);
    const bad: string[] = [];
    for (const path of ROUTES) {
      await page.goto(`${path}${path.includes('?') ? '&' : '?'}sim=fast`);
      await page.getByRole('heading', { level: 1 }).first().waitFor({ timeout: 8000 }).catch(() => undefined);
      await page.waitForTimeout(900);
      const res = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
      for (const v of res.violations) bad.push(`${path} [${scheme}] ${v.id}: ${v.nodes.slice(0, 2).map((n) => n.target.join(' ')).join(' | ')}`);
    }
    expect(bad).toEqual([]);
  });
}
