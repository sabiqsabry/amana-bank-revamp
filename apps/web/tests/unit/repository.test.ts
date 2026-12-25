import { beforeEach, describe, expect, it } from 'vitest';
import { FAILING_DEMO_AMOUNT_MINOR, MockBankingRepository, SEED, UNKNOWN_RESULT_DEMO_AMOUNT_MINOR } from '../../src/data/MockBankingRepository';
import { RepoError } from '../../src/data/errors';
import type { PaymentRequest } from '../../src/domain/models';

let repo: MockBankingRepository;
beforeEach(() => { repo = new MockBankingRepository({ latencyMs: [0, 0] }); });
const toPayee = (id: string, amountMinor: number, from = 'acc-sav'): PaymentRequest => ({ fromAccountId: from, to: { type: 'payee', id }, amountMinor, purpose: 'Family support' });

describe('seed integrity', () => {
  it('holds every balance invariant before any change', () => { expect(repo.verifyInvariants()).toEqual([]); });
  it('recomputing the balanceAfter chain does not change seeded data', async () => {
    const before = SEED.transactions.map((t) => t.balanceAfter);
    await repo.createPot({ name: 'x', kind: 'goal', targetMinor: null, targetDate: null, monthlyPlanMinor: 0, contributionDay: 1 }); // forces recompute
    const after = repo.snapshotForTests().transactions.map((t) => t.balanceAfter);
    expect(after).toEqual(before);
  });
});

describe('reads', () => {
  it('queries, filters, searches and paginates transactions', async () => {
    const p1 = await repo.queryTransactions({ limit: 10 });
    expect(p1.items).toHaveLength(10); expect(p1.total).toBe(170); expect(p1.nextCursor).toBe('10');
    const p2 = await repo.queryTransactions({ limit: 10, cursor: p1.nextCursor });
    expect(p2.items[0]!.id).not.toBe(p1.items[0]!.id);
    const credits = await repo.queryTransactions({ direction: 'credit', limit: 500 });
    expect(credits.items.every((t) => t.amount > 0)).toBe(true);
    const s = await repo.queryTransactions({ search: 'rizwan', limit: 50 });
    expect(s.items.length).toBeGreaterThan(0);
    const failed = await repo.queryTransactions({ status: ['failed'], limit: 50 });
    expect(failed.items.every((t) => t.status === 'failed')).toBe(true);
  });
  it('profit working reproduces the statement sum', async () => {
    for (const p of SEED.profitHistory) {
      const w = await repo.getProfitWorking(p.id);
      expect(w.daily.reduce((s, d) => s + d.closingMinor, 0)).toBe(p.dailyBalanceSumMinor);
    }
  });
  it('attention puts the overdue instalment first and includes zakat and ramadan', async () => {
    const a = await repo.getAttention();
    expect(a[0]!.kind).toBe('overdue'); expect(a.map((x) => x.kind)).toEqual(expect.arrayContaining(['instalment', 'zakat', 'bill', 'ramadan']));
    expect(a.find((x) => x.kind === 'ramadan')!.daysAway).toBe(46);
  });
  it('meta uses the mock clock and anchors Hijri to 13 Rajab 1448', async () => {
    const m = await repo.getMeta(); expect(m.today).toBe('2026-12-24'); expect(m.hijriLabel).toBe('13 Rajab 1448');
  });
  it('statements add up', async () => {
    const docs = await repo.listStatements('acc-sav');
    for (const d of docs) expect(d.openingMinor + d.creditsMinor - d.debitsMinor).toBe(d.closingMinor);
    expect(docs[0]!.closingMinor).toBe(SEED.accounts[0]!.balanceMinor);
  });
});

describe('auth', () => {
  it('walks password then OTP, with attempts left', async () => {
    const bad = await repo.startSignIn({ username: 'demo', password: 'nope' });
    expect(bad).toMatchObject({ status: 'failed', attemptsLeft: 4 });
    const step = await repo.startSignIn({ username: 'demo', password: 'demo1234' });
    if (step.status !== 'otp') throw new Error('expected otp');
    const wrong = await repo.verifyOtp(step.challengeId, '000000');
    expect(wrong).toMatchObject({ ok: false, attemptsLeft: 2 });
    const ok = await repo.verifyOtp(step.challengeId, '123456');
    expect(ok.ok).toBe(true);
  });
  it('locks after repeated failures', async () => {
    for (let i = 0; i < 5; i++) await repo.startSignIn({ username: 'demo', password: 'x' });
    await expect(repo.startSignIn({ username: 'demo', password: 'demo1234' })).rejects.toMatchObject({ code: 'LOCKED' });
  });
});

describe('transfers', () => {
  it('quotes fee, rail, arrival and balance after', async () => {
    const q = await repo.quoteTransfer(toPayee('pay-2', 10000000));
    expect(q.rail).toBe('CEFTS'); expect(q.feeMinor).toBe(2500); expect(q.totalDebitMinor).toBe(10002500);
    expect(q.balanceAfterMinor).toBe(SEED.accounts[0]!.balanceMinor - 10002500); expect(q.issues).toEqual([]);
  });
  it('completes an Amãna transfer, debits once, keeps invariants', async () => {
    const before = (await repo.getAccount('acc-sav')).balanceMinor;
    const q = await repo.quoteTransfer(toPayee('pay-4', 500000));
    expect(q.rail).toBe('AMANA_INTERNAL'); expect(q.feeMinor).toBe(0);
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k1' });
    expect(r.outcome).toBe('completed'); expect(r.balanceAfterMinor).toBe(before - 500000);
    expect((await repo.getAccount('acc-sav')).balanceMinor).toBe(before - 500000);
    expect(repo.verifyInvariants()).toEqual([]);
    const rc = await repo.getReceipt(r.transactionId!); expect(rc.transaction.reference).toBe(r.reference);
  });
  it('is idempotent on the key', async () => {
    const before = (await repo.getAccount('acc-sav')).balanceMinor;
    const q = await repo.quoteTransfer(toPayee('pay-4', 500000));
    const a = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'same' });
    const b = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'same' });
    expect(b.reference).toBe(a.reference);
    expect((await repo.getAccount('acc-sav')).balanceMinor).toBe(before - 500000);
  });
  it('CEFTS posts a fee row and the pair stays consistent', async () => {
    const q = await repo.quoteTransfer(toPayee('pay-2', 100000));
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k2' });
    expect(r.feeTransactionId).not.toBeNull();
    const fee = await repo.getTransaction(r.feeTransactionId!); expect(fee.meta.parentTxnId).toBe(r.transactionId); expect(fee.amount).toBe(-2500);
    expect(repo.verifyInvariants()).toEqual([]);
  });
  it('blocks insufficient funds with an actionable sentence', async () => {
    const q = await repo.quoteTransfer(toPayee('pay-4', 6300000, 'acc-cur'));
    expect(q.issues.map((i) => i.code)).toContain('INSUFFICIENT_FUNDS');
    await expect(repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k3' })).rejects.toBeInstanceOf(RepoError);
  });
  it('blocks limit exceeded', async () => {
    await repo.setUserLimit('otherBank', 50_000_000); // the customer lowers the daily limit to LKR 500,000
    const q = await repo.quoteTransfer(toPayee('pay-2', 49000000));
    expect(q.issues.map((i) => i.code)).toContain('LIMIT_EXCEEDED');
  });
  it('requires the OTP for large payments', async () => {
    const q = await repo.quoteTransfer(toPayee('pay-2', 20000000));
    expect(q.requiresOtp).toBe(true);
    await expect(repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k4' })).rejects.toMatchObject({ code: 'AUTH' });
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, otp: '123456', idempotencyKey: 'k4' });
    expect(r.outcome).toBe('completed');
  });
  it('simulates the unknown result and resolves on the second check', async () => {
    const q = await repo.quoteTransfer(toPayee('pay-2', UNKNOWN_RESULT_DEMO_AMOUNT_MINOR));
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k5' });
    expect(r.outcome).toBe('unknown'); expect(r.message).toBe('Money has not been confirmed as moved. Do not retry yet.'); expect(r.canCheckStatus).toBe(true);
    const held = await repo.getAccount('acc-sav'); expect(held.holdsMinor).toBeGreaterThanOrEqual(UNKNOWN_RESULT_DEMO_AMOUNT_MINOR);
    const c1 = await repo.checkTransferStatus(r.reference); expect(c1.outcome).toBe('unknown');
    const c2 = await repo.checkTransferStatus(r.reference); expect(c2.outcome).toBe('completed');
    expect(repo.verifyInvariants()).toEqual([]);
  });
  it('can force an outcome and records a failed row without debiting', async () => {
    const before = (await repo.getAccount('acc-sav')).balanceMinor;
    const q = await repo.quoteTransfer(toPayee('pay-2', FAILING_DEMO_AMOUNT_MINOR));
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k6' });
    expect(r.outcome).toBe('failed'); expect((await repo.getAccount('acc-sav')).balanceMinor).toBe(before);
    repo.sim.nextTransferOutcome = 'unknown';
    const q2 = await repo.quoteTransfer(toPayee('pay-2', 100000));
    expect((await repo.authoriseTransfer({ quoteId: q2.quoteId, idempotencyKey: 'k7' })).outcome).toBe('unknown');
  });
  it('own-account transfer posts both sides', async () => {
    const q = await repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'ownAccount', id: 'acc-cur' }, amountMinor: 100000 });
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k8' });
    const tx = await repo.getTransaction(r.transactionId!); const pair = await repo.getTransaction(tx.meta.counterTxnId!);
    expect(pair.amount).toBe(-tx.amount); expect(pair.accountId).toBe('acc-cur'); expect(repo.verifyInvariants()).toEqual([]);
    const same = await repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'ownAccount', id: 'acc-sav' }, amountMinor: 100 });
    expect(same.issues.map((i) => i.code)).toContain('SAME_ACCOUNT');
  });
  it('paying the overdue Murabaha instalment clears the overdue state', async () => {
    const q = await repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'financing', id: 'fin-mur-solar' }, amountMinor: 1400000 });
    expect(q.issues).toEqual([]);
    await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k9' });
    const f = await repo.getFinancing('fin-mur-solar');
    if (f.type !== 'murabaha') throw new Error('type'); expect(f.overdueCount).toBe(0); expect(f.paidCount).toBe(12); expect(f.paidMinor + f.remainingMinor).toBe(f.sellingPriceMinor);
    expect((await repo.getAttention()).some((a) => a.kind === 'overdue')).toBe(false);
  });
});

describe('crud and simulation', () => {
  it('payees: create, validate, update, delete', async () => {
    await expect(repo.createPayee({ name: '', nickname: 'x', bankName: 'Sampath Bank', branch: '', accountNumber: '12345678' })).rejects.toMatchObject({ field: 'name' });
    const p = await repo.createPayee({ name: 'Test Person', nickname: 'Test', bankName: 'Amãna Bank', branch: '', accountNumber: '123456789' });
    expect(p.isAmana).toBe(true);
    await expect(repo.createPayee({ name: 'Dup', nickname: 'd', bankName: 'Amãna Bank', branch: '', accountNumber: '123456789' })).rejects.toMatchObject({ code: 'CONFLICT' });
    expect((await repo.updatePayee(p.id, { nickname: 'Renamed' })).nickname).toBe('Renamed');
    await repo.deletePayee(p.id);
    await expect(repo.getPayee(p.id)).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });
  it('pots carve out of free-to-spend and keep invariants', async () => {
    const free = (await repo.getAccount('acc-sav')).freeToSpendMinor;
    await repo.addToPot({ potId: 'pot-eid', amountMinor: 100000 });
    expect((await repo.getAccount('acc-sav')).freeToSpendMinor).toBe(free - 100000);
    await expect(repo.addToPot({ potId: 'pot-eid', amountMinor: free })).rejects.toMatchObject({ field: 'amount' });
    await repo.releaseFromPot({ potId: 'pot-eid', amountMinor: 100000 });
    expect(repo.verifyInvariants()).toEqual([]);
  });
  it('card controls, limits and zakat payment', async () => {
    expect((await repo.setCardControl('card-visa-1', 'overseas', true)).controls.overseas).toBe(true);
    await expect(repo.setCardLimits('card-visa-1', { atmDailyUserMinor: 99999999999 })).rejects.toMatchObject({ code: 'VALIDATION' });
    await expect(repo.setCardFrozen('card-visa-1', true).then(() => repo.setCardControl('card-visa-1', 'online', false))).rejects.toMatchObject({ code: 'CONFLICT' });
    const z = await repo.payZakat({ fromAccountId: 'acc-sav', basis: 'gold', netZakatableMinor: 1000000, allocations: [{ charityId: 'ch-hope', amountMinor: 20000 }, { charityId: 'ch-dialysis', amountMinor: 5000 }], idempotencyKey: 'z1' });
    expect(z.totalMinor).toBe(25000); expect((await repo.payZakat({ fromAccountId: 'acc-sav', basis: 'gold', netZakatableMinor: 1, allocations: [{ charityId: 'ch-hope', amountMinor: 1 }], idempotencyKey: 'z1' })).receiptNo).toBe(z.receiptNo);
    await expect(repo.payZakat({ fromAccountId: 'acc-sav', basis: 'gold', netZakatableMinor: 1, allocations: [{ charityId: 'ch-kitchen', amountMinor: 100 }], idempotencyKey: 'z2' })).rejects.toMatchObject({ code: 'VALIDATION' });
    expect(repo.verifyInvariants()).toEqual([]);
  });
  it('term investment quote is illustrative and labelled', async () => {
    const q = await repo.quoteTermInvestment({ principalMinor: 100000000, tenorMonths: 12 });
    expect(q.illustrative.label).toMatch(/not guaranteed/); expect(q.ratio.customerPct + q.ratio.bankPct).toBe(100);
    await expect(repo.quoteTermInvestment({ principalMinor: 100000000, tenorMonths: 7 })).rejects.toMatchObject({ code: 'VALIDATION' });
  });
  it('simulates latency-free failure, failNext and offline', async () => {
    repo.sim.failNext = 1;
    await expect(repo.listAccounts()).rejects.toMatchObject({ code: 'SERVER', retryable: true });
    await expect(repo.listAccounts()).resolves.toHaveLength(3);
    repo.sim.offline = true;
    await expect(repo.listAccounts()).rejects.toMatchObject({ code: 'NETWORK' });
  });
  it('notifies subscribers on writes only', async () => {
    let n = 0; repo.subscribe(() => n++);
    await repo.listAccounts(); expect(n).toBe(0);
    await repo.markAllNotificationsRead(); expect(n).toBe(1);
  });
  it('returns copies, not live state', async () => {
    const a = await repo.listAccounts(); a[0]!.balanceMinor = 1;
    expect((await repo.listAccounts())[0]!.balanceMinor).toBe(SEED.accounts[0]!.balanceMinor);
  });
});
