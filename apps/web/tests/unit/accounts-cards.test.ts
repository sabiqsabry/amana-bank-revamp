import { describe, expect, it } from 'vitest';
import { MockBankingRepository, SEED } from '../../src/data/MockBankingRepository';
import { validateCardLimit, validatePin, spentMeter } from '../../src/domain/cards';
import { DEFAULT_FILTERS, csvCell, filterTransactions, paginate, sortTransactions, toCsv } from '../../src/domain/ledger';
import { annualProfit, verifyProfit } from '../../src/domain/profit';
import { buildBalanceLetter, buildStatement } from '../../src/domain/documents';

const repo = () => new MockBankingRepository({ latencyMs: [0, 0] });

describe('profit working equals the stored numbers', () => {
  it('reproduces every stored statement exactly', async () => {
    const r = repo();
    const list = await r.listProfitStatements();
    expect(list.length).toBe(5);
    for (const st of list) {
      const v = verifyProfit(await r.getProfitWorking(st.id));
      expect(v.checks.filter((c) => !c.ok)).toEqual([]);
      expect(v.steps.profitMinor).toBe(st.profitMinor);
    }
  });
  it('annual roll-up sums the credited profit', async () => {
    const list = await repo().listProfitStatements();
    const a = annualProfit(list, '2026')!;
    expect(a.profitMinor).toBe(list.reduce((s, x) => s + x.profitMinor, 0));
    expect(a.months).toBe(5);
  });
});

describe('ledger helpers', () => {
  const rows = SEED.transactions.filter((t) => t.accountId === 'acc-sav');
  it('filters by direction, status and text', () => {
    expect(filterTransactions(rows, { ...DEFAULT_FILTERS, direction: 'in' }, '2026-12-24').every((t) => t.amount > 0)).toBe(true);
    expect(filterTransactions(rows, { ...DEFAULT_FILTERS, status: 'failed' }, '2026-12-24').every((t) => t.status === 'failed')).toBe(true);
    expect(filterTransactions(rows, { ...DEFAULT_FILTERS, search: 'shopglobal' }, '2026-12-24')).toHaveLength(1);
    expect(filterTransactions(rows, { ...DEFAULT_FILTERS, preset: '7d' }, '2026-12-24').every((t) => t.valueDate >= '2026-12-18')).toBe(true);
  });
  it('sorts and pages 100+ rows', () => {
    const s = sortTransactions(rows, { key: 'amount', dir: 'asc' });
    expect(s[0]!.amount).toBeLessThanOrEqual(s[1]!.amount);
    const p = paginate(rows, 99, 25);
    expect(p.page).toBe(p.pages);
    expect(p.items.length).toBeGreaterThan(0);
  });
  it('CSV quotes and neutralises formulas', () => {
    expect(csvCell('a,"b"')).toBe('"a,""b"""');
    expect(csvCell('=SUM(A1)')).toBe("'=SUM(A1)");
    const csv = toCsv(rows.slice(0, 2));
    expect(csv.split('\r\n')).toHaveLength(4);
  });
  it('statement closing balance equals the ledger', () => {
    const acc = SEED.accounts.find((a) => a.id === 'acc-sav')!;
    const d = buildStatement(acc, rows, '2026-11-01', '2026-11-30');
    expect(d.openingMinor + d.creditsMinor - d.debitsMinor).toBe(d.closingMinor);
    expect(buildBalanceLetter(acc, rows, '2026-12-24', '2026-12-24').ledgerMinor).toBe(acc.balanceMinor);
  });
});

describe('card rules', () => {
  const limits = SEED.cards[0]!.limits;
  it('validates limits', () => {
    expect(validateCardLimit('atm', 30000000, limits)?.code).toBe('ABOVE_BANK');
    expect(validateCardLimit('atm', 12345600, limits)?.code).toBe('STEP');
    expect(validateCardLimit('atm', null, limits)?.code).toBe('EMPTY');
    expect(validateCardLimit('pos', 10000, limits)?.code).toBe('TOO_LOW');
    expect(validateCardLimit('atm', 5000000, limits)).toBeNull();
    expect(validateCardLimit('atm', 5000000, { ...limits, atmSpentTodayMinor: 6000000 })?.code).toBe('BELOW_SPENT');
  });
  it('validates PINs', () => {
    expect(validatePin('1234', '1234')?.code).toBe('SEQUENCE');
    expect(validatePin('1111', '1111')?.code).toBe('REPEATED');
    expect(validatePin('4829', '4820')?.code).toBe('MISMATCH');
    expect(validatePin('4829', '4829')).toBeNull();
  });
  it('meter states', () => { expect(spentMeter(90, 100).state).toBe('near'); expect(spentMeter(100, 100).state).toBe('full'); });
});

describe('repository servicing', () => {
  it('persists document requests and marks them ready', async () => {
    const r = repo();
    const a = await r.requestDocument({ kind: 'balance_letter', accountId: 'acc-sav', format: 'pdf', asOf: '2026-12-24', idempotencyKey: 'k1' });
    const b = await r.requestDocument({ kind: 'balance_letter', accountId: 'acc-sav', format: 'pdf', asOf: '2026-12-24', idempotencyKey: 'k1' });
    expect(b.id).toBe(a.id);
    expect(a.status).toBe('processing');
    await new Promise((res) => setTimeout(res, 1300));
    expect((await r.listDocumentRequests('acc-sav'))[0]!.status).toBe('ready');
    await expect(r.requestDocument({ kind: 'statement', accountId: 'acc-sav', format: 'pdf', periodStart: '2026-12-01', periodEnd: '2027-01-01' })).rejects.toThrow(/after today/);
  });
  it('blocks a lost card once, freezes it, and guards reveal and PIN with the code', async () => {
    const r = repo();
    await expect(r.revealCardDetails('card-visa-1', '000000')).rejects.toThrow(/did not match/);
    expect((await r.revealCardDetails('card-visa-1', '123456')).validForSeconds).toBe(30);
    await expect(r.changeCardPin('card-visa-1', { otp: '123456', newPin: '1234', confirmPin: '1234' })).rejects.toThrow();
    expect((await r.changeCardPin('card-visa-1', { otp: '123456', newPin: '4829', confirmPin: '4829' })).pinChangedAt).toBeTruthy();
    const one = await r.reportCardLost('card-visa-1', 'lost');
    const two = await r.reportCardLost('card-visa-1', 'stolen');
    expect(two.block!.reference).toBe(one.block!.reference);
    expect((await r.getCard('card-visa-1')).frozen).toBe(true);
    await expect(r.revealCardDetails('card-visa-1', '123456')).rejects.toThrow(/blocked/);
  });
});
