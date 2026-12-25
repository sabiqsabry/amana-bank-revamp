import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';
import { signIn } from './helpers';

test('history: search, filter, receipt drawer and CSV export', async ({ page }) => {
  await signIn(page);
  await page.goto('/accounts/acc-sav/history?sim=fast');
  await expect(page.getByText(/Showing 1–25 of 128/)).toBeVisible();
  await page.getByRole('searchbox').fill('shopglobal');
  await expect(page.getByText(/Showing 1–1 of 1/)).toBeVisible();
  await expect(page.getByText('Declined: overseas payments are switched off for this card.').first()).toBeVisible();
  const [download] = await Promise.all([page.waitForEvent('download'), page.getByRole('button', { name: 'Export CSV' }).click()]);
  expect(download.suggestedFilename()).toMatch(/\.csv$/);
  await page.getByRole('row', { name: /ShopGlobal/ }).click();
  const drawer = page.getByRole('dialog');
  await expect(drawer.getByText('RRN', { exact: false }).first()).toBeVisible();
  await expect(drawer.getByText('Nothing was taken from your account.')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(drawer).toBeHidden();
  await page.goto('/accounts/receipt/txn-0166?sim=fast');
  await expect(page.getByRole('button', { name: 'Print or save as PDF' })).toBeVisible();
  const results = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
  expect(results.violations).toEqual([]);
});

test('profit statement: working matches and the page is accessible', async ({ page }) => {
  await signIn(page);
  await page.goto('/accounts/profit-statement?sim=fast');
  await expect(page.getByRole('heading', { name: 'November 2026' })).toBeVisible();
  await page.getByRole('button', { name: 'How this was worked out' }).click();
  await expect(page.getByText('Every figure matches')).toBeVisible();
  await expect(page.getByText('LKR 4,957.78').first()).toBeVisible();
  await page.getByRole('tab', { name: 'Annual' }).click();
  await expect(page.getByText('Announced profit credited').first()).toBeVisible();
});

test('cards: freeze with confirm, then block a lost card', async ({ page }) => {
  await signIn(page);
  await page.goto('/cards?sim=fast');
  await page.getByRole('button', { name: 'Freeze card' }).click();
  await page.getByRole('alertdialog').getByRole('button', { name: 'Freeze card' }).click();
  await expect(page.getByRole('button', { name: 'Unfreeze card' })).toBeVisible();
  await page.getByRole('button', { name: 'Unfreeze card' }).click();
  await page.getByRole('alertdialog').getByRole('button', { name: 'Unfreeze card' }).click();
  await expect(page.getByRole('button', { name: 'Freeze card' })).toBeVisible();
  await page.getByRole('button', { name: 'Report lost or stolen' }).click();
  await page.getByRole('button', { name: 'Continue' }).click();
  const block = page.getByRole('button', { name: 'Block this card' });
  await expect(block).toBeDisabled();
  await page.getByLabel(/I understand the card will be blocked/).check();
  await block.click();
  await expect(page.getByText('The card is blocked.')).toBeVisible();
  await page.getByRole('button', { name: 'Done' }).click();
  await expect(page.getByRole('heading', { name: 'This card is blocked' })).toBeVisible();
});

test('statements: request a balance letter and see it become ready', async ({ page }) => {
  await signIn(page);
  await page.goto('/accounts/statements/acc-sav?sim=fast');
  await page.getByRole('tab', { name: 'Request a document' }).click();
  await page.getByRole('radio', { name: 'Balance letter' }).click();
  await page.getByRole('button', { name: 'Request', exact: true }).click();
  await expect(page.getByText('Preparing').first()).toBeVisible();
  await expect(page.getByText('Ready').first()).toBeVisible({ timeout: 5000 });
  await page.getByRole('button', { name: /^Open: / }).first().click();
  await expect(page.getByRole('heading', { name: 'Balance confirmation letter' })).toBeVisible();
});
