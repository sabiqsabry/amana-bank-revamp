import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter, Route, Routes } from 'react-router';
import { describe, expect, it } from 'vitest';
import { MockBankingRepository } from '../../src/data/MockBankingRepository';
import { RepoProvider } from '../../src/data/context';
import { ToastProvider, ContractProvider } from '../../src/design';
import { PrefsProvider } from '../../src/app/prefs';
import CardsPage from '../../src/features/cards/CardsPage';
import AccountHistoryPage from '../../src/features/accounts/AccountHistoryPage';

const wrap = (ui: React.ReactNode, path: string, pattern: string) => (
  <RepoProvider repo={new MockBankingRepository({ latencyMs: [0, 0] })}>
    <PrefsProvider><ToastProvider><ContractProvider>
      <MemoryRouter initialEntries={[path]}><Routes><Route path={pattern} element={ui} /></Routes></MemoryRouter>
    </ContractProvider></ToastProvider></PrefsProvider>
  </RepoProvider>
);

describe('Cards page', () => {
  it('freezes with a confirm step and validates limits', async () => {
    const u = userEvent.setup();
    render(wrap(<CardsPage />, '/cards', '/cards'));
    await screen.findByRole('button', { name: 'Freeze card' });
    await u.click(screen.getByRole('button', { name: 'Freeze card' }));
    expect(await screen.findByRole('alertdialog')).toBeInTheDocument();
    await u.click(screen.getAllByRole('button', { name: 'Freeze card' }).at(-1)!);
    await screen.findByRole('button', { name: 'Unfreeze card' });
    expect(screen.getByRole('switch', { name: /Online purchases/ })).toBeDisabled();
  });
  it('shows an actionable error for a limit above the bank maximum', async () => {
    const u = userEvent.setup();
    render(wrap(<CardsPage />, '/cards', '/cards'));
    const atm = await screen.findByLabelText('Daily ATM limit');
    await u.clear(atm); await u.type(atm, '300000'); await u.tab();
    expect(await screen.findByText(/bank allows up to LKR 200,000.00/)).toBeInTheDocument();
  });
});

describe('History page', () => {
  it('searches the ledger and says when nothing matches', async () => {
    const u = userEvent.setup();
    render(wrap(<AccountHistoryPage />, '/accounts/acc-sav/history', '/accounts/:id/history'));
    await waitFor(() => expect(screen.getByText(/Showing 1–25 of 128/)).toBeInTheDocument());
    await u.type(screen.getByRole('searchbox'), 'shopglobal');
    await waitFor(() => expect(screen.getByText(/Showing 1–1 of 1/)).toBeInTheDocument());
    await u.clear(screen.getByRole('searchbox')); await u.type(screen.getByRole('searchbox'), 'zzzzqq');
    expect(await screen.findByText('Nothing matches')).toBeInTheDocument();
  });
});
