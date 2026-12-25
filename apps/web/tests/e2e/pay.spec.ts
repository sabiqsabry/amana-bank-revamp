import AxeBuilder from '@axe-core/playwright';
import { expect, test, type Page } from '@playwright/test';
import { signIn } from './helpers';

/** Client-side navigation keeps the in-memory session (a full reload would sign out). */
const go = (page: Page, path: string) => page.evaluate((p) => { history.pushState({}, '', p); dispatchEvent(new PopStateEvent('popstate')); }, path);
const toAmount = async (page: Page, payee: string) => {
  await go(page, `/pay/transfer?payee=${payee}`);
  await expect(page.getByRole('heading', { name: 'How much?' })).toBeVisible();
};

test('full transfer: payee, amount, review, authorise, success with a receipt', async ({ page }) => {
  await signIn(page);
  await page.getByRole('navigation', { name: 'Primary' }).getByRole('link', { name: 'Pay' }).click();
  await expect(page.getByRole('heading', { name: 'Pay', level: 1 })).toBeVisible();
  await page.getByRole('link', { name: /^Rizwan/ }).click();
  await page.getByLabel('Amount', { exact: true }).fill('25,000');
  await expect(page.getByText('CEFTS').first()).toBeVisible();
  await page.getByRole('button', { name: 'Review payment' }).click();

  // Review: fee, rail, arrival, recipient name check, balance after, edit links. Nothing sent yet.
  await expect(page.getByRole('heading', { name: 'Review payment', level: 1 })).toBeVisible();
  await expect(page.getByText('Matches your saved payee Rizwan Nazeer.')).toBeVisible();
  await expect(page.getByText('Within minutes, any day')).toBeVisible();
  await expect(page.getByText('25,025.00').first()).toBeVisible();
  await expect(page.getByText('1,461,910.42')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Edit payee' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Edit amount and rail' })).toBeVisible();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();

  // Authorise is a second, separate step; the money only moves on Send.
  await expect(page.getByRole('heading', { name: 'Authorise', level: 1 })).toBeVisible();
  await page.getByRole('button', { name: 'Send LKR 25,000.00' }).click();
  await expect(page.getByRole('heading', { name: 'Payment sent', level: 1 })).toBeVisible();
  await expect(page.getByText(/^CF\d+$/).first()).toBeVisible();
  await expect(page.getByText('1,461,910.42').first()).toBeVisible();
  await expect(page.getByRole('button', { name: 'Share receipt' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Print receipt' })).toBeVisible();
  // The draft is gone once the person leaves: a new payment starts clean.
  await page.getByRole('button', { name: 'Done' }).click();
  await expect(page.getByRole('heading', { name: 'Pay', level: 1 })).toBeVisible();
});

test('insufficient funds says why and keeps everything that was entered', async ({ page }) => {
  await signIn(page);
  await toAmount(page, 'pay-2');
  await page.getByLabel('Pay from').selectOption('acc-cur');
  await page.getByLabel('Amount', { exact: true }).fill('140,000');
  await page.getByLabel('Reference for the recipient').fill('March rent');
  await page.getByRole('button', { name: 'Review payment' }).click();
  const alert = page.getByRole('alert').filter({ hasText: 'This payment cannot go ahead yet' });
  await expect(alert).toBeVisible();
  await expect(alert).toContainText('Available balance is LKR 62,900.00');
  await expect(alert).toContainText('Your payee and details are kept');
  // Nothing was lost and we did not leave the form.
  await expect(page).toHaveURL(/\/pay\/transfer/);
  await expect(page.getByLabel('Amount', { exact: true })).toHaveValue('140,000.00');
  await expect(page.getByLabel('Reference for the recipient')).toHaveValue('March rent');
  await expect(page.getByLabel('Pay from')).toHaveValue('acc-cur');
  await expect(page.getByRole('complementary', { name: 'Summary' }).getByText('Rizwan')).toBeVisible();
  // Lowering the amount clears the error and review opens.
  await page.getByLabel('Amount', { exact: true }).fill('20,000');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByRole('heading', { name: 'Review payment', level: 1 })).toBeVisible();
});

test('unknown result: do not retry, check status, retry is protected, then it resolves', async ({ page }) => {
  await signIn(page);
  await toAmount(page, 'pay-2');
  await page.getByLabel('Amount', { exact: true }).fill('4,444.44');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByRole('button', { name: /^Send LKR 4,444.44/ }).click();

  await expect(page.getByRole('heading', { name: 'Result not confirmed', level: 1 })).toBeVisible();
  await expect(page.getByText('Money has not been confirmed as moved. Do not retry yet.', { exact: true })).toBeVisible();
  const reference = (await page.getByText(/^CF\d+$/).first().textContent())!;
  await expect(page.getByRole('button', { name: 'Send another' })).toHaveCount(0);

  // A protected retry sends the same request with the same key: same reference back, no second payment.
  await page.getByRole('button', { name: 'Retry with protection' }).click();
  await expect(page.getByText(`No second payment was made. The reference is unchanged: ${reference}.`).last()).toBeVisible();

  await page.getByRole('button', { name: 'Check status' }).click();
  await expect(page.getByText('Still not confirmed.', { exact: false }).first()).toBeVisible();
  await page.getByRole('button', { name: 'Check status' }).click();
  await expect(page.getByRole('heading', { name: 'Payment sent', level: 1 })).toBeVisible();
  await expect(page.getByText(reference).first()).toBeVisible();
});

test('a declined payment explains what to do and keeps the draft', async ({ page }) => {
  await signIn(page);
  await toAmount(page, 'pay-2');
  await page.getByLabel('Amount', { exact: true }).fill('6,666.66');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByRole('button', { name: /^Send LKR/ }).click();
  await expect(page.getByRole('heading', { name: 'Payment did not go through', level: 1 })).toBeVisible();
  await expect(page.getByText('Your money did not move.').first()).toBeVisible();
  await page.getByRole('button', { name: 'Change details' }).click();
  await expect(page.getByLabel('Amount', { exact: true })).toHaveValue('6,666.66');
});

test('large payments ask for a one-time code and count wrong attempts', async ({ page }) => {
  await signIn(page);
  await toAmount(page, 'pay-2');
  await page.getByLabel('Amount', { exact: true }).fill('150,000');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByLabel('One-time code').fill('111111');
  await page.getByRole('button', { name: /^Send LKR/ }).click();
  await expect(page.getByText('That code is not right.')).toBeVisible();
  await expect(page.getByText('2 attempts left')).toBeVisible();
  await page.getByLabel('One-time code').fill('123456');
  await page.getByRole('button', { name: /^Send LKR/ }).click();
  await expect(page.getByRole('heading', { name: /Payment sent|Sent, waiting/, level: 1 })).toBeVisible();
});

test('scan to pay reads a pasted LANKAQR and goes through review', async ({ page }) => {
  await signIn(page);
  await go(page, '/pay/scan');
  await page.getByRole('button', { name: /Hill Street Grocers/ }).click();
  await expect(page.getByText('QR read')).toBeVisible();
  await expect(page.getByText('LQR-77024106')).toBeVisible();
  await page.getByLabel('Amount', { exact: true }).fill('1,800');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByText('Hill Street Grocers').first()).toBeVisible();
  await expect(page.getByRole('heading', { name: 'Review payment', level: 1 })).toBeVisible();
});

test('payees: add, delete with undo', async ({ page }) => {
  await signIn(page);
  await go(page, '/pay/payees');
  await page.getByRole('button', { name: 'Add payee' }).first().click();
  await page.getByLabel('Account holder name').fill('Test Person');
  await page.getByLabel('Nickname').fill('Tester');
  await page.getByLabel('Bank', { exact: true }).selectOption('Seylan Bank');
  await page.getByRole('textbox', { name: 'Account number' }).first().fill('0102 0304 0506');
  await expect(page.getByText('Looks like a valid account number: 0102 0304 0506')).toBeVisible();
  await page.getByRole('button', { name: 'Save payee' }).click();
  await expect(page.getByRole('heading', { name: 'Tester', level: 2 })).toBeVisible();
  await page.getByRole('button', { name: 'Delete' }).click();
  await page.getByRole('alertdialog').getByRole('button', { name: 'Delete' }).click();
  await expect(page.getByText('Tester deleted')).toBeVisible();
  await page.getByRole('button', { name: 'Undo' }).click();
  await expect(page.getByText('Tester restored')).toBeVisible();
});

test('scheduled: pause and resume show next run in both calendars', async ({ page }) => {
  await signIn(page);
  await go(page, '/pay/scheduled');
  await expect(page.getByText('Saturday, 26 December 2026').first()).toBeVisible();
  await expect(page.getByText('15 Rajab 1448').first()).toBeVisible();
  await page.getByRole('button', { name: 'Pause: SLT fibre' }).click();
  await expect(page.getByText('SLT fibre paused')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Resume: SLT fibre' })).toBeVisible();
});

for (const scheme of ['light', 'dark'] as const) {
  test.describe(`pay axe, ${scheme}`, () => {
    test.use({ colorScheme: scheme });
    for (const [name, path] of [['hub', '/pay'], ['amount step', '/pay/transfer?payee=pay-2'], ['payees', '/pay/payees'], ['bills', '/pay/bills'], ['scheduled', '/pay/scheduled']] as const) {
      test(name, async ({ page }) => {
        await signIn(page);
        await go(page, path);
        await page.waitForLoadState('networkidle');
        await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
        await page.waitForTimeout(700);
        const r = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
        expect(r.violations.map((v) => `${v.id}: ${v.nodes.map((n) => n.target.join(' ')).join(' | ')}`)).toEqual([]);
      });
    }
  });
}

test('pay pages do not scroll sideways at 320 px', async ({ page }) => {
  await signIn(page);
  await page.setViewportSize({ width: 320, height: 800 });
  for (const path of ['/pay', '/pay/transfer', '/pay/transfer?payee=pay-2', '/pay/bills', '/pay/scan', '/pay/payees', '/pay/scheduled', '/pay/transfer?to=own']) {
    await go(page, path);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForTimeout(500);
    expect(await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth), path).toBeLessThanOrEqual(0);
  }
});

test('own accounts: move money between accounts through the same pipeline', async ({ page }) => {
  await signIn(page);
  await go(page, '/pay/transfer?to=own');
  await page.getByLabel('Amount', { exact: true }).fill('5,000');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByText('Your own account at Amãna.')).toBeVisible();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByRole('button', { name: 'Send LKR 5,000.00' }).click();
  await expect(page.getByRole('heading', { name: 'Payment sent', level: 1 })).toBeVisible();
});

test('bills: look up a saved bill and pay it through review, authorise and result', async ({ page }) => {
  await signIn(page);
  await go(page, '/pay/bills');
  await page.getByRole('button', { name: 'Pay Apartment electricity' }).click();
  await expect(page.getByText('Amount due')).toBeVisible();
  await page.getByRole('button', { name: 'Review bill payment' }).click();
  await expect(page.getByRole('heading', { name: 'Review payment', level: 1 })).toBeVisible();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByRole('button', { name: /^Send LKR/ }).click();
  await expect(page.getByRole('heading', { name: 'Payment sent', level: 1 })).toBeVisible();
});

test('a monthly payment is scheduled, not sent, and shows the first run in both calendars', async ({ page }) => {
  await signIn(page);
  await toAmount(page, 'pay-2');
  await page.getByLabel('Amount', { exact: true }).fill('30,000');
  await page.getByRole('radio', { name: 'Every month' }).click();
  await page.getByLabel('First payment on').fill('2027-01-31');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByText('Monthly from', { exact: false })).toBeVisible();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByRole('button', { name: 'Schedule payment' }).click();
  await expect(page.getByRole('heading', { name: 'Payment scheduled', level: 1 })).toBeVisible();
  await expect(page.getByText('Nothing has been taken from your account yet.')).toBeVisible();
  await expect(page.getByText('Rajab 1448').or(page.getByText('Shaban 1448')).first()).toBeVisible();
  await page.getByRole('link', { name: 'View scheduled payments' }).click();
  await expect(page.getByText('Monthly on day 31').first()).toBeVisible();
});
