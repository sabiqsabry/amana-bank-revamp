import { expect, type Page } from '@playwright/test';

export async function openSignIn(page: Page, query = '') {
  await page.goto(`/sign-in?sim=fast${query}`);
  await page.getByRole('button', { name: 'Skip' }).click();
  await expect(page.getByRole('heading', { name: 'Sign in', level: 1 })).toBeVisible();
}
export async function signIn(page: Page, query = '') {
  await openSignIn(page, query);
  await page.getByLabel('Username').fill('demo');
  await page.getByLabel('Password', { exact: true }).fill('demo1234');
  await page.getByRole('button', { name: 'Sign in', exact: true }).click();
  await page.getByLabel('One-time code').fill('123456');
  await page.getByRole('button', { name: /Verify/ }).click();
  await expect(page.getByRole('heading', { name: 'Held in trust', level: 1 })).toBeVisible();
  await expect(page.getByText('2,549,835', { exact: true })).toBeVisible();
}
