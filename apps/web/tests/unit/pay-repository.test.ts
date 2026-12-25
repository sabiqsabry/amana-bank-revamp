// The Pay pipeline end to end against the mock repository: success, insufficient funds, limits, unknown result, idempotency, one-off recipients.
import { beforeEach, describe, expect, it } from 'vitest';
import { FAILING_DEMO_AMOUNT_MINOR, MockBankingRepository, UNKNOWN_RESULT_DEMO_AMOUNT_MINOR } from '../../src/data/MockBankingRepository';
import { RepoError } from '../../src/data/errors';
import type { PaymentRequest } from '../../src/domain/models';

let repo: MockBankingRepository;
beforeEach(() => { repo = new MockBankingRepository({ latencyMs: [0, 0] }); });
const toRizwan = (amountMinor: number, extra: Partial<PaymentRequest> = {}): PaymentRequest => ({ fromAccountId: 'acc-sav', to: { type: 'payee', id: 'pay-2' }, amountMinor, purpose: 'Family support', ...extra });
const balance = async (id = 'acc-sav') => (await repo.getAccount(id)).balanceMinor;

describe('success', () => {
  it('debits amount plus fee exactly once, posts a fee row and returns the new balance', async () => {
    const before = await balance();
    const q = await repo.quoteTransfer(toRizwan(2_500_000));
    expect(q.rail).toBe('CEFTS'); expect(q.feeMinor).toBe(2500); expect(q.totalDebitMinor).toBe(2_502_500); expect(q.balanceAfterMinor).toBe(before - 2_502_500); expect(q.issues).toEqual([]);
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-success' });
    expect(r.outcome).toBe('completed'); expect(r.balanceAfterMinor).toBe(before - 2_502_500); expect(r.feeTransactionId).not.toBeNull();
    expect(await balance()).toBe(before - 2_502_500); expect(repo.verifyInvariants()).toEqual([]);
  });
  it('sends to a typed-in recipient that is not saved, on the rail that was picked', async () => {
    const q = await repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'oneOff', name: 'A B Silva', bankName: 'Seylan Bank', branch: 'Galle', accountNumber: '0102 0304 0506' }, amountMinor: 30_000_000, rail: 'SLIPS' });
    expect(q.rail).toBe('SLIPS'); expect(q.recipient).toMatchObject({ name: 'A B Silva', bank: 'Seylan Bank', account: '010203040506', isAmana: false }); expect(q.notices.join(' ')).toContain('not saved');
    expect((await repo.listPayees()).some((p) => p.accountNumber === '010203040506')).toBe(false);
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, otp: '123456', idempotencyKey: 'k-oneoff' });
    expect(r.outcome).toBe('pending');
  });
  it('rejects a one-off recipient with a bad account number', async () => {
    await expect(repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'oneOff', name: 'X', bankName: 'Seylan Bank', branch: '', accountNumber: '12' }, amountMinor: 1000 })).rejects.toMatchObject({ code: 'VALIDATION' });
  });
});

describe('insufficient funds and limits', () => {
  it('reports insufficient funds in the quote and refuses to authorise it', async () => {
    const q = await repo.quoteTransfer(toRizwan(14_000_000, { fromAccountId: 'acc-cur' }));
    expect(q.issues.map((i) => i.code)).toContain('INSUFFICIENT_FUNDS');
    await expect(repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-insuff' })).rejects.toBeInstanceOf(RepoError);
    expect(await balance('acc-cur')).toBe(6_290_000);
  });
  it('RTGS works across a real range (LKR 600,000 and LKR 1,200,000), not only at exactly LKR 500,000', async () => {
    for (const amount of [60_000_000, 120_000_000]) {
      const q = await repo.quoteTransfer(toRizwan(amount, { rail: 'RTGS' }));
      expect(q.rail).toBe('RTGS'); expect(q.issues.map((i) => i.code)).not.toContain('LIMIT_EXCEEDED'); expect(q.issues.map((i) => i.code)).not.toContain('BELOW_MINIMUM');
    }
    const below = await repo.quoteTransfer(toRizwan(40_000_000, { rail: 'RTGS' }));
    expect(below.issues.map((i) => i.code)).toContain('BELOW_MINIMUM');
  });
  it('reports limit exceeded above the per-payment limit', async () => {
    const q = await repo.quoteTransfer(toRizwan(600_000_000, { rail: 'SLIPS' }));
    expect(q.issues.map((i) => i.code)).toContain('LIMIT_EXCEEDED');
  });
  it('reports what is left of the daily limit after a payment', async () => {
    await repo.setUserLimit('otherBank', 50_000_000); // the customer lowers the daily limit to LKR 500,000
    const first = await repo.quoteTransfer(toRizwan(40_000_000, { rail: 'SLIPS' }));
    await repo.authoriseTransfer({ quoteId: first.quoteId, otp: '123456', idempotencyKey: 'k-big' });
    const next = await repo.quoteTransfer(toRizwan(20_000_000, { rail: 'SLIPS' }));
    expect(next.issues.some((i) => i.code === 'LIMIT_EXCEEDED' && i.message.includes("today's limit"))).toBe(true);
  });
  it('asks for a one-time code from LKR 100,000 and rejects a wrong one without moving money', async () => {
    const before = await balance();
    const q = await repo.quoteTransfer(toRizwan(10_000_000));
    expect(q.requiresOtp).toBe(true);
    await expect(repo.authoriseTransfer({ quoteId: q.quoteId, otp: '000000', idempotencyKey: 'k-otp' })).rejects.toMatchObject({ code: 'AUTH' });
    expect(await balance()).toBe(before);
  });
});

describe('unknown result and idempotency', () => {
  it('unknown result keeps the money out of reach, says not to retry, and resolves on the second status check', async () => {
    const before = await balance();
    const q = await repo.quoteTransfer(toRizwan(UNKNOWN_RESULT_DEMO_AMOUNT_MINOR));
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-unknown' });
    expect(r.outcome).toBe('unknown'); expect(r.message).toBe('Money has not been confirmed as moved. Do not retry yet.'); expect(r.canCheckStatus).toBe(true); expect(r.balanceAfterMinor).toBeNull();
    expect(await balance()).toBe(before); // posted as pending, not completed
    expect((await repo.getAccount('acc-sav')).holdsMinor).toBeGreaterThan(0);
    const c1 = await repo.checkTransferStatus(r.reference); expect(c1.outcome).toBe('unknown'); expect(c1.message).toContain('Do not retry yet');
    const c2 = await repo.checkTransferStatus(r.reference); expect(c2.outcome).toBe('completed');
    expect(await balance()).toBe(before - UNKNOWN_RESULT_DEMO_AMOUNT_MINOR - 2500); expect(repo.verifyInvariants()).toEqual([]);
  });
  it('retrying with the same key after an unknown result returns the same reference and never debits twice', async () => {
    const q = await repo.quoteTransfer(toRizwan(UNKNOWN_RESULT_DEMO_AMOUNT_MINOR));
    const a = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-retry' });
    const holds = (await repo.getAccount('acc-sav')).holdsMinor;
    const b = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-retry' });
    expect(b.reference).toBe(a.reference); expect(b.transactionId).toBe(a.transactionId); expect((await repo.getAccount('acc-sav')).holdsMinor).toBe(holds);
    const count = (await repo.queryTransactions({ search: 'Rizwan', limit: 100 })).items.filter((t) => t.reference === a.reference).length; expect(count).toBe(1);
  });
  it('a double submit of a successful payment is one debit', async () => {
    const before = await balance();
    const q = await repo.quoteTransfer(toRizwan(100_000));
    const [a, b] = await Promise.all([repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-double' }), repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-double' })]);
    expect(b.reference).toBe(a.reference); expect(await balance()).toBe(before - 100_000 - 2500);
  });
  it('a declined payment records a failed row, moves no money, and a fresh key can be used afterwards', async () => {
    const before = await balance();
    const q = await repo.quoteTransfer(toRizwan(FAILING_DEMO_AMOUNT_MINOR));
    const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-fail' });
    expect(r.outcome).toBe('failed'); expect(r.failureReason).toContain('did not move'); expect(await balance()).toBe(before);
    const q2 = await repo.quoteTransfer(toRizwan(100_000));
    expect((await repo.authoriseTransfer({ quoteId: q2.quoteId, idempotencyKey: 'k-fail-2' })).outcome).toBe('completed');
  });
  it('can force the next outcome for demos', async () => {
    repo.sim.nextTransferOutcome = 'unknown';
    const q = await repo.quoteTransfer(toRizwan(100_000));
    expect((await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-forced' })).outcome).toBe('unknown');
  });
});

describe('own accounts, bills, scheduled', () => {
  it('own-account transfer posts both sides and the pair nets to zero', async () => {
    const total = (await balance('acc-sav')) + (await balance('acc-cur'));
    const q = await repo.quoteTransfer({ fromAccountId: 'acc-sav', to: { type: 'ownAccount', id: 'acc-cur' }, amountMinor: 500_000 });
    expect(q.feeMinor).toBe(0); expect(q.rail).toBe('AMANA_INTERNAL');
    await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-own' });
    expect((await balance('acc-sav')) + (await balance('acc-cur'))).toBe(total); expect(await balance('acc-cur')).toBe(6_290_000 + 500_000);
  });
  it('pays a bill with a lookup amount through the same pipeline', async () => {
    const l = await repo.lookupBill('biller-ceb', '0123456789');
    expect(l.dueAmountMinor).toBe(1_050_000);
    const q = await repo.quoteTransfer({ fromAccountId: 'acc-cur', to: { type: 'billAccount', id: 'bill-ceb' }, amountMinor: l.dueAmountMinor! });
    expect(q.rail).toBe('BILL'); const r = await repo.authoriseTransfer({ quoteId: q.quoteId, idempotencyKey: 'k-bill' }); expect(r.outcome).toBe('completed');
  });
  it('moves money into and out of a pot without changing the account balance', async () => {
    const before = await balance(); const pot = (await repo.listPots())[0]!;
    const added = await repo.addToPot({ potId: pot.id, amountMinor: 100_000 });
    expect(added.balanceMinor).toBe(pot.balanceMinor + 100_000); expect(await balance()).toBe(before);
    const out = await repo.releaseFromPot({ potId: pot.id, amountMinor: 100_000 }); expect(out.balanceMinor).toBe(pot.balanceMinor); expect(repo.verifyInvariants()).toEqual([]);
  });
  it('schedules, pauses, edits and cancels a payment', async () => {
    const s = await repo.createScheduled({ name: 'Rent', kind: 'transfer', fromAccountId: 'acc-sav', to: { type: 'payee', id: 'pay-2' }, amountMinor: 5_000_000, amountIsVariable: false, frequency: 'monthly', dayOfMonth: 31, nextRunOn: '2027-01-31' });
    expect(s.status).toBe('active'); expect(s.nextRunOn).toBe('2027-01-31');
    expect((await repo.updateScheduled(s.id, { status: 'paused' })).status).toBe('paused');
    expect((await repo.updateScheduled(s.id, { amountMinor: 6_000_000 })).amountMinor).toBe(6_000_000);
    await repo.deleteScheduled(s.id); expect((await repo.listScheduled()).some((x) => x.id === s.id)).toBe(false);
  });
  it('a deleted payee can be put back (undo) and a payee used by an active schedule cannot be deleted', async () => {
    const p = await repo.getPayee('pay-3'); await repo.deletePayee('pay-3');
    const back = await repo.createPayee({ name: p.name, nickname: p.nickname, bankName: p.bankName, branch: p.branch, accountNumber: p.accountNumber, favourite: p.favourite });
    expect(back.accountNumber).toBe(p.accountNumber);
    await repo.createScheduled({ name: 'Fees', kind: 'transfer', fromAccountId: 'acc-sav', to: { type: 'payee', id: back.id }, amountMinor: 100_000, amountIsVariable: false, frequency: 'monthly', dayOfMonth: 5, nextRunOn: '2027-01-05' });
    await expect(repo.deletePayee(back.id)).rejects.toMatchObject({ code: 'CONFLICT' });
  });
});
