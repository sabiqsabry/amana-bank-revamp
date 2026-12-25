import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';
import { MockBankingRepository } from '../../src/data/MockBankingRepository';
import { RepoProvider } from '../../src/data/context';
import { CommandPalette, ContractChip, ContractProvider, Money, ShareBar, Table, Workspace, type CommandItem } from '../../src/design';
import { PrefsProvider } from '../../src/app/prefs';

const repo = () => new MockBankingRepository({ latencyMs: [0, 0] });

describe('ShareBar', () => {
  it('is an image with a full text alternative and the two shares sum to 100%', () => {
    render(<ShareBar customerBps={6000} description="Savings profit share" />);
    const img = screen.getByRole('img');
    expect(img).toHaveAccessibleName('Savings profit share. You 60%, Amãna 40%.');
  });
  it('clamps and keeps fractions exact', () => {
    render(<ShareBar customerBps={3333} labels={{ customer: 'Paid', bank: 'Remaining' }} />);
    expect(screen.getByRole('img')).toHaveAccessibleName('Paid 33.33%, Remaining 66.67%.');
  });
});

describe('Money', () => {
  it('shows currency, grouping and decimals, with a spoken alternative', () => {
    render(<Money minor={148693542} />);
    expect(screen.getByText('1,486,935')).toBeInTheDocument();
    expect(screen.getByText('1,486,935 rupees and 42 cents')).toBeInTheDocument();
  });
  it('shows sign and the word for debits', () => {
    render(<Money minor={-250000} word sign="always" />);
    expect(screen.getByText('\u2212')).toBeInTheDocument();
    expect(screen.getByText('debit 2,500 rupees')).toBeInTheDocument();
    expect(screen.getByText('debit')).toBeInTheDocument();
  });
  it('hides balances when the preference is on', () => {
    localStorage.setItem('amana.prefs.v1', JSON.stringify({ hideBalances: true }));
    render(<PrefsProvider><Money minor={148693542} /></PrefsProvider>);
    expect(screen.queryByText('1,486,935')).not.toBeInTheDocument();
    expect(screen.getByText('Balance hidden')).toBeInTheDocument();
    localStorage.clear();
  });
});

describe('ContractChip', () => {
  it('names the contract in the current language and opens the explainer', async () => {
    const user = userEvent.setup();
    render(<PrefsProvider><RepoProvider repo={repo()}><ContractProvider><ContractChip id="mudaraba" /></ContractProvider></RepoProvider></PrefsProvider>);
    const chip = screen.getByRole('button', { name: /What does Mudaraba mean/ });
    await user.click(chip);
    const dlg = await screen.findByRole('dialog');
    await waitFor(() => expect(within(dlg).getByText(/partnership in profit/i)).toBeInTheDocument());
    expect(within(dlg).getByText('Illustrative. Not a Shariah ruling.')).toBeInTheDocument();
  });
  it('calls onActivate instead when given', async () => {
    const user = userEvent.setup(); const fn = vi.fn();
    render(<RepoProvider repo={repo()}><ContractChip id="ijara" onActivate={fn} /></RepoProvider>);
    await user.click(screen.getByRole('button'));
    expect(fn).toHaveBeenCalledWith('ijara');
  });
});

describe('Table', () => {
  const rows = [{ id: 'a', n: 'Alpha' }, { id: 'b', n: 'Beta' }, { id: 'c', n: 'Gamma' }];
  const cols = [{ id: 'n', header: 'Name', primary: true, cell: (r: (typeof rows)[number]) => r.n }];
  it('has caption, column headers and keyboard-navigable rows', async () => {
    const user = userEvent.setup(); const act = vi.fn();
    render(<Table caption="Letters" columns={cols} rows={rows} getRowId={(r) => r.id} onRowActivate={act} />);
    expect(screen.getByRole('table', { name: 'Letters' })).toBeInTheDocument();
    expect(screen.getByRole('columnheader', { name: 'Name' })).toBeInTheDocument();
    const [r1, r2] = screen.getAllByRole('row').slice(1);
    r1!.focus();
    await user.keyboard('{ArrowDown}');
    expect(r2).toHaveFocus();
    await user.keyboard('{Enter}');
    expect(act).toHaveBeenCalledWith(rows[1]);
    await user.keyboard('{End}');
    expect(screen.getAllByRole('row')[3]).toHaveFocus();
  });
  it('marks the selected row and shows an empty slot', () => {
    const { rerender } = render(<Table caption="L" columns={cols} rows={rows} getRowId={(r) => r.id} selectedId="b" onRowActivate={() => {}} />);
    expect(screen.getAllByRole('row')[2]).toHaveAttribute('aria-current', 'true');
    rerender(<Table caption="L" columns={cols} rows={[]} getRowId={(r) => r.id} empty={<p>Nothing here</p>} />);
    expect(screen.getByText('Nothing here')).toBeInTheDocument();
  });
});

describe('CommandPalette', () => {
  const run = vi.fn();
  const items: CommandItem[] = [
    { id: '1', group: 'pages', label: 'Zakat', hint: '/plan/zakat', run },
    { id: '2', group: 'pages', label: 'Accounts', run: vi.fn() },
    { id: '3', group: 'payees', label: 'Rizwan Nazeer', run: vi.fn() },
  ];
  it('is a combobox over a listbox, filters, moves with arrows and runs with Enter', async () => {
    const user = userEvent.setup(); const onClose = vi.fn();
    render(<CommandPalette open onClose={onClose} items={items} />);
    const input = screen.getByRole('combobox');
    expect(screen.getAllByRole('option')).toHaveLength(3);
    await user.type(input, 'ri');
    expect(screen.getAllByRole('option')).toHaveLength(1);
    expect(input).toHaveAttribute('aria-activedescendant', screen.getByRole('option').id);
    await user.clear(input); await user.type(input, 'a');
    await user.keyboard('{ArrowDown}');
    expect(screen.getAllByRole('option')[1]).toHaveAttribute('aria-selected', 'true');
    await user.clear(input); await user.type(input, 'zak{Enter}');
    expect(onClose).toHaveBeenCalled();
    await waitFor(() => expect(run).toHaveBeenCalled());
  });
  it('says when nothing matches', async () => {
    const user = userEvent.setup();
    render(<CommandPalette open onClose={() => {}} items={items} />);
    await user.type(screen.getByRole('combobox'), 'qqqq');
    expect(screen.getByText(/Nothing matches/)).toBeInTheDocument();
  });
});

describe('Workspace', () => {
  it('renders list, detail and context as labelled regions on wide screens', () => {
    render(<MemoryRouter><Workspace list={<p>L</p>} detail={<p>D</p>} context={<p>C</p>} listLabel="List" detailLabel="Detail" contextLabel="Context" /></MemoryRouter>);
    expect(screen.getByRole('region', { name: 'List' })).toBeInTheDocument();
    expect(screen.getByRole('region', { name: 'Detail' })).toBeInTheDocument();
    expect(screen.getByRole('complementary', { name: 'Context' })).toBeInTheDocument();
  });
});
