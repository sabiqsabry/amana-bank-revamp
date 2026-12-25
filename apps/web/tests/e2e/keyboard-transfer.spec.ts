// One complete transfer with the keyboard only: no pointer events, no programmatic focus. Tab and Shift+Tab to move, Space and arrows
// on radios, typing in fields, Enter on buttons and links.
import { expect, test, type Locator, type Page } from '@playwright/test';
import { signIn } from './helpers';

async function tabTo(page: Page, target: Locator, max = 60) {
  for (let i = 0; i < max; i++) {
    if (await target.evaluate((el) => el === document.activeElement).catch(() => false)) return;
    await page.keyboard.press('Tab');
  }
  throw new Error(`Could not reach ${target} with Tab within ${max} presses`);
}

test('send money from Overview to receipt using only the keyboard', async ({ page }) => {
  await signIn(page);
  // Overview -> Pay (primary navigation), reached by Tab.
  await tabTo(page, page.getByRole('navigation', { name: 'Primary' }).getByRole('link', { name: 'Pay' }));
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { name: 'Pay', level: 1 })).toBeFocused();
  // Pay hub -> Send money.
  await tabTo(page, page.getByRole('link', { name: /^Send money/ }).first());
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { name: 'Send money', level: 1 })).toBeFocused();
  // Step 1: type to filter, pick Rizwan with the radio group, continue.
  await tabTo(page, page.getByLabel('Search payees'));
  await page.keyboard.type('rizwan');
  await tabTo(page, page.getByRole('radio', { name: /Rizwan/ }));
  await page.keyboard.press('Space');
  await expect(page.getByRole('radio', { name: /Rizwan/ })).toBeChecked();
  await tabTo(page, page.getByRole('button', { name: 'Continue to amount' }));
  await page.keyboard.press('Enter');
  // Step 2: amount, then submit with Enter from the field.
  await expect(page.getByRole('heading', { name: 'How much?' })).toBeVisible();
  await tabTo(page, page.getByLabel('Amount', { exact: true }));
  await page.keyboard.type('12,500');
  await page.keyboard.press('Enter');
  // Review: the two-step confirm.
  await expect(page.getByRole('heading', { name: 'Review payment', level: 1 })).toBeFocused();
  await tabTo(page, page.getByRole('button', { name: 'Continue to authorise' }));
  await page.keyboard.press('Enter');
  // Authorise (under LKR 100,000 so no code), then send.
  await expect(page.getByRole('heading', { name: 'Authorise', level: 1 })).toBeFocused();
  await tabTo(page, page.getByRole('button', { name: 'Send LKR 12,500.00' }));
  await page.keyboard.press('Enter');
  // Result: heading takes focus, receipt actions are reachable.
  await expect(page.getByRole('heading', { name: 'Payment sent', level: 1 })).toBeFocused();
  await tabTo(page, page.getByRole('button', { name: 'Done' }));
  await page.keyboard.press('Enter');
  await expect(page.getByRole('heading', { name: 'Pay', level: 1 })).toBeVisible();
});
