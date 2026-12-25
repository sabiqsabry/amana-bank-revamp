import { expect, test } from '@playwright/test';
import { signIn } from './helpers';

test('zakat: calculate from consented balances, override a figure, pay a chosen recipient', async ({ page }) => {
  await signIn(page);
  await page.goto('/plan/zakat?sim=fast');
  const result = page.locator('#zakat-result');
  await expect(page.getByRole('heading', { name: 'Zakat', level: 1 })).toBeVisible();
  await expect(page.getByText('Illustrative. Not a Shariah ruling.').first()).toBeVisible();
  // Nothing is read until the person allows it.
  await expect(result).toContainText('23,875.00');
  await page.getByRole('switch', { name: 'Read my Amãna balances' }).click();
  await expect(result).toContainText('46,808.48');
  // Override: set the savings line to zero.
  const savings = page.locator('li').filter({ hasText: 'Amãna Savings balance' });
  await savings.getByRole('textbox').fill('0');
  await expect(result).toContainText('9,635.09');
  await expect(savings.getByText(/Edited by you/)).toBeVisible();
  await page.getByRole('button', { name: 'How this was worked out' }).click();
  await expect(page.getByRole('dialog').getByText('Zakat due on these figures')).toBeVisible();
  await page.getByRole('button', { name: 'Close' }).click();
  // Pay one recipient.
  await page.getByLabel(/Hope Orphan Home/).check();
  await page.getByRole('button', { name: 'Review and pay' }).click();
  await expect(page.getByRole('dialog').getByText('Zakat al-mal')).toBeVisible();
  await page.getByRole('button', { name: 'Authorise payment' }).click();
  await expect(page.getByRole('dialog').getByText('Zakat paid')).toBeVisible();
  await expect(page.getByRole('dialog').getByText(/ZK-1448-/)).toBeVisible();
});

test('diminishing musharaka: an extra payment moves ownership', async ({ page }) => {
  await signIn(page);
  await page.goto('/plan/financing/musharaka?sim=fast');
  await expect(page.getByText('37.46%').first()).toBeVisible();
  await page.getByRole('button', { name: '+ LKR 500,000' }).click();
  await expect(page.getByText(/you would own 40\.23%, up from 37\.46%/)).toBeVisible();
  await expect(page.getByText(/Total rent saved/)).toBeVisible();
  await page.getByRole('radio', { name: 'Lower the instalment' }).click();
  await expect(page.getByRole('cell', { name: '240' }).or(page.getByText('Months left'))).toBeVisible();
});

test('term investment: open a new term through review, authorise and result', async ({ page }) => {
  await signIn(page);
  await page.goto('/plan/investments?sim=fast');
  await page.getByLabel('Amount to place').fill('200000');
  await expect(page.getByText(/Profit is announced after each period and is not guaranteed/).first()).toBeVisible();
  await page.getByRole('button', { name: 'Review term investment' }).click();
  await expect(page.getByRole('dialog').getByText('Mudaraba (profit sharing)')).toBeVisible();
  await page.getByRole('button', { name: 'Authorise placement' }).click();
  await expect(page.getByRole('dialog').getByText('Term investment opened (simulated)')).toBeVisible();
  await page.getByRole('link', { name: 'View the term' }).click();
  await expect(page.getByText('Announced profit rates, past months')).toBeVisible();
});

test('musharaka: split decimals stay attached in the Share Bar legend and the split bar', async ({ page }) => {
  await signIn(page);
  await page.goto('/plan/financing/musharaka?sim=fast');
  await expect(page.getByRole('heading', { name: 'Diminishing Musharaka', level: 1 })).toBeVisible();
  const gaps = await page.evaluate(() => [...document.querySelectorAll('main [class*="frac"]')].map((f) => {
    const w = f.previousElementSibling; if (!w) return 0;
    return f.getBoundingClientRect().left - w.getBoundingClientRect().right;
  }));
  expect(gaps.length).toBeGreaterThan(5);
  for (const g of gaps) expect(g).toBeLessThan(2);
});
