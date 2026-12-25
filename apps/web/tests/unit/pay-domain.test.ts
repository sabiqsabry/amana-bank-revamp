import { describe, expect, it } from 'vitest';
import { SEED } from '../../src/data/MockBankingRepository';
import { arrivalFor, buildLankaQr, checkAccountNumber, checkRecipientName, crc16, dayOfMonthOf, earliestScheduleDate, isOneOff, newIdempotencyKey, parseLankaQr, railOptions, upcomingRuns, validateSchedule, ONE_OFF_MARK } from '../../src/domain/pay';
import { chooseRail, feeFor, limitHeadroom, limitKindForRail, validatePayment } from '../../src/domain/rules';

const rails = SEED.rails; const rail = (id: string) => rails.find((r) => r.id === id)!;
const limits = SEED.limits;
const base = { limits, availableMinor: 145_269_542, minimumBalanceMinor: 0, balanceMinor: 148_693_542 };

describe('fees and rail choice', () => {
  it('uses the demo fee of each rail', () => {
    expect(feeFor(rail('CEFTS'))).toBe(2500); expect(feeFor(rail('SLIPS'))).toBe(1500); expect(feeFor(rail('RTGS'))).toBe(30000); expect(feeFor(rail('AMANA_INTERNAL'))).toBe(0);
  });
  it('picks the cheapest rail that fits: CEFTS up to its max, SLIPS above it, RTGS from LKR 500,000', () => {
    expect(chooseRail(rails, { toAmana: false, amountMinor: 2_500_000 })).toBe('CEFTS');
    expect(chooseRail(rails, { toAmana: false, amountMinor: 50_000_000 })).toBe('CEFTS');
    expect(chooseRail(rails, { toAmana: false, amountMinor: 50_000_001 })).toBe('SLIPS');
    expect(chooseRail(rails, { toAmana: true, amountMinor: 50_000_001 })).toBe('AMANA_INTERNAL');
    expect(chooseRail(rails, { toAmana: false, ownAccount: true, amountMinor: 100 })).toBe('AMANA_INTERNAL');
  });
  it('maps rails to limit kinds', () => {
    expect(limitKindForRail('CEFTS')).toBe('otherBank'); expect(limitKindForRail('AMANA_INTERNAL')).toBe('amana'); expect(limitKindForRail('BILL')).toBe('bills'); expect(limitKindForRail('LANKAQR')).toBe('lankaQr');
  });
});

describe('rail options for an amount', () => {
  it('marks the suggested rail and explains why one is unavailable', () => {
    const o = railOptions(rails, { amountMinor: 2_500_000, time: '09:30' });
    expect(o.map((x) => x.rail.id)).toEqual(['CEFTS', 'SLIPS', 'RTGS']);
    expect(o.find((x) => x.recommended)?.rail.id).toBe('CEFTS');
    const rtgs = o.find((x) => x.rail.id === 'RTGS')!;
    expect(rtgs.available).toBe(false); expect(rtgs.reason).toContain('starts at LKR 500,000.00');
  });
  it('RTGS only from LKR 500,000 and CEFTS stops at its maximum', () => {
    const big = railOptions(rails, { amountMinor: 60_000_000, time: '09:30' });
    expect(big.find((x) => x.rail.id === 'CEFTS')!.available).toBe(false);
    expect(big.find((x) => x.rail.id === 'CEFTS')!.reason).toContain('up to LKR 500,000.00');
    expect(big.find((x) => x.recommended)?.rail.id).toBe('SLIPS');
    expect(railOptions(rails, { amountMinor: null, time: '09:30' }).every((x) => x.available)).toBe(true);
  });
  it('says next business day after a cut-off', () => {
    expect(arrivalFor(rail('RTGS'), '09:30')).toBe('Same business day');
    expect(arrivalFor(rail('RTGS'), '16:00')).toContain('Next business day');
    expect(arrivalFor(rail('CEFTS'), '23:00')).toBe('Within minutes, any day');
  });
});

describe('limits and balance checks', () => {
  it('passes a normal payment', () => { expect(validatePayment({ ...base, amountMinor: 2_500_000, rail: rail('CEFTS') })).toEqual([]); });
  it('blocks insufficient funds including the fee', () => {
    const i = validatePayment({ ...base, availableMinor: 2_500_000, amountMinor: 2_500_000, rail: rail('CEFTS') });
    expect(i.map((x) => x.code)).toContain('INSUFFICIENT_FUNDS'); expect(i[0]!.message).toContain('including the fee');
  });
  it('blocks above the per-payment limit and above what is left today', () => {
    expect(validatePayment({ ...base, amountMinor: 50_000_001, rail: rail('SLIPS') }).some((x) => x.code === 'LIMIT_EXCEEDED')).toBe(true);
    const used = { ...limits, otherBank: { ...limits.otherBank, usedTodayMinor: limits.otherBank.dailyUserMinor - 100_000 } };
    const i = validatePayment({ ...base, limits: used, amountMinor: 200_000, rail: rail('CEFTS') });
    expect(i[0]!.code).toBe('LIMIT_EXCEEDED'); expect(i[0]!.message).toContain("today's limit");
  });
  it('blocks below the rail minimum, zero amounts and the same account', () => {
    expect(validatePayment({ ...base, amountMinor: 0, rail: rail('CEFTS') })[0]!.code).toBe('INVALID_AMOUNT');
    expect(validatePayment({ ...base, amountMinor: 20_000_000, rail: rail('RTGS') }).map((x) => x.code)).toContain('BELOW_MINIMUM');
    expect(validatePayment({ ...base, amountMinor: 1000, rail: rail('AMANA_INTERNAL'), sameAccount: true })[0]!.code).toBe('SAME_ACCOUNT');
  });
  it('enforces a minimum balance', () => {
    const i = validatePayment({ ...base, balanceMinor: 1_000_000, availableMinor: 1_000_000, minimumBalanceMinor: 500_000, amountMinor: 600_000, rail: rail('AMANA_INTERNAL') });
    expect(i.map((x) => x.code)).toEqual(['MINIMUM_BALANCE']);
  });
  it('headroom is the smaller of the user and bank daily caps minus what is used', () => {
    const h = limitHeadroom(limits, 'otherBank'); expect(h.remainingMinor).toBe(limits.otherBank.dailyUserMinor - limits.otherBank.usedTodayMinor);
  });
});

describe('account numbers and name checks', () => {
  it('accepts pasted numbers with spaces and dashes', () => {
    const c = checkAccountNumber('0580-1004 2278'); expect(c.ok).toBe(true); expect(c.normalized).toBe('058010042278'); expect(c.grouped).toBe('0580 1004 2278');
  });
  it('explains what is wrong', () => {
    expect(checkAccountNumber('').issue).toContain('Enter or paste'); expect(checkAccountNumber('12AB5678').issue).toContain('digits only');
    expect(checkAccountNumber('1234567').issue).toContain('7 digits'); expect(checkAccountNumber('1'.repeat(19)).issue).toContain('19 digits');
  });
  it('compares a known payee but does not pretend to verify others', () => {
    const p = SEED.payees[1]!;
    expect(checkRecipientName(p.name, p.accountNumber, p.bankName, SEED.payees).status).toBe('match');
    expect(checkRecipientName('Someone Else', p.accountNumber, p.bankName, SEED.payees).status).toBe('mismatch');
    expect(checkRecipientName('Anyone', '999999999999', 'Seylan Bank', SEED.payees).status).toBe('unverified');
  });
});

describe('LANKAQR payload', () => {
  const p = { merchantName: 'Hill Street Grocers', city: 'Colombo 4', qrId: 'LQR-77024106', mcc: '5411' };
  it('round-trips a static QR', () => {
    const r = parseLankaQr(buildLankaQr(p)); expect(r.ok).toBe(true);
    if (r.ok) expect(r.payload).toMatchObject({ ...p, amountMinor: null, billRef: null, currencyOk: true });
  });
  it('reads a fixed amount and bill reference', () => {
    const r = parseLankaQr(buildLankaQr({ ...p, amountMinor: 125_000, billRef: 'INV-2291' }));
    expect(r.ok && r.payload.amountMinor).toBe(125_000); expect(r.ok && r.payload.billRef).toBe('INV-2291');
  });
  it('rejects tampered, cut, empty and foreign text', () => {
    const good = buildLankaQr(p);
    expect(parseLankaQr(good.replace('Hill', 'Hall'))).toMatchObject({ ok: false });
    expect(parseLankaQr(good.slice(0, -6))).toMatchObject({ ok: false });
    expect(parseLankaQr('')).toMatchObject({ ok: false }); expect(parseLankaQr('https://example.com/pay')).toMatchObject({ ok: false });
  });
  it('tolerates whitespace from copy and paste', () => { expect(parseLankaQr(`  ${buildLankaQr(p).replace(/(.{20})/g, '$1\n')}  `).ok).toBe(true); });
  it('crc16 matches the CCITT-FALSE check value', () => { expect(crc16('123456789')).toBe('29B1'); });
});

describe('schedules', () => {
  it('validates timing against today', () => {
    expect(validateSchedule({ mode: 'now', date: null }, '2026-12-24')).toBeNull();
    expect(validateSchedule({ mode: 'later', date: null }, '2026-12-24')).toContain('Choose');
    expect(validateSchedule({ mode: 'later', date: '2026-12-24' }, '2026-12-24')).toContain('after today');
    expect(validateSchedule({ mode: 'later', date: '2026-12-25' }, '2026-12-24')).toBeNull();
    expect(validateSchedule({ mode: 'monthly', date: '2028-01-01' }, '2026-12-24')).toContain('one year');
    expect(earliestScheduleDate('2026-12-31')).toBe('2027-01-01');
  });
  it('monthly runs keep the day and use the last day of short months', () => {
    expect(upcomingRuns('2027-01-31', 4)).toEqual(['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30']);
    expect(upcomingRuns('2028-01-30', 2)).toEqual(['2028-01-30', '2028-02-29']);
    expect(dayOfMonthOf('2027-01-31')).toBe(31);
  });
  it('marks one-off schedules', () => { expect(isOneOff({ note: `${ONE_OFF_MARK} sends once` })).toBe(true); expect(isOneOff({})).toBe(false); });
});

describe('idempotency keys', () => { it('are unique', () => { expect(newIdempotencyKey()).not.toBe(newIdempotencyKey()); }); });
