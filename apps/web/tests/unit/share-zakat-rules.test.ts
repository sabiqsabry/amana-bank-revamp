import { describe, expect, it } from 'vitest';
import data from '../../src/shared/mock-data.json';
import type { MockData } from '../../src/domain/models';
import { effectiveCustomerRateBps, illustrativeTermProfit, murabahaProgress, planVsActual, profitForMonth, averageDailyBalance, sharesFromPct, sharesFromUnits, splitByRatio, simplePlan } from '../../src/domain/share';
import { allocateEvenly, calculateZakat, nisabFromWeight, zakatDue } from '../../src/domain/zakat';
import { chooseRail, limitHeadroom, validatePayment, maskAccount } from '../../src/domain/rules';
import { addDays, addMonths, daysBetween, formatDate, formatDateLong, nextOccurrence, relativeDays, formatMonth } from '../../src/domain/dates';

const d = data as unknown as MockData;

describe('share maths', () => {
  it('shares sum to the whole', () => {
    expect(sharesFromPct(60)).toEqual({ customerBps: 6000, bankBps: 4000 });
    for (const u of [0, 1, 3331, 9000, 18000]) { const s = sharesFromUnits(u, 18000); expect(s.customerBps + s.bankBps).toBe(10000); }
  });
  it('splitByRatio never loses a cent', () => {
    for (const a of [1, 3, 101, 999999]) { const s = splitByRatio(a, 65); expect(s.customerMinor + s.bankMinor).toBe(a); }
  });
  it('reproduces every announced profit statement exactly (SCHEMA.md formula)', () => {
    for (const p of d.profitHistory) {
      expect(averageDailyBalance(p.dailyBalanceSumMinor, p.days)).toBe(p.avgDailyBalanceMinor);
      expect(profitForMonth(p.avgDailyBalanceMinor, p.poolGrossRateBps, p.customerRatioPct, p.days)).toBe(p.profitMinor);
      expect(effectiveCustomerRateBps(p.poolGrossRateBps, p.customerRatioPct)).toBe(p.effectiveCustomerRateBps);
    }
  });
  it('murabaha progress matches data', () => {
    const m = d.financing.find((f) => f.type === 'murabaha')!;
    if (m.type !== 'murabaha') throw new Error('type');
    const p = murabahaProgress(m.schedule);
    expect(p.paidMinor).toBe(m.paidMinor); expect(p.remainingMinor).toBe(m.remainingMinor);
  });
  it('plan versus actual for the Hajj pot', () => {
    const hajj = d.pots.find((p) => p.id === 'pot-hajj')!;
    const r = planVsActual(hajj.planSeries, '2026-11', hajj.balanceMinor)!;
    expect(r.deltaMinor).toBe(r.actualMinor - r.planMinor);
    expect(simplePlan(1500000, '2026-08', '2026-12', 10500000)).toBe(7500000);
    expect(simplePlan(1500000, '2026-08', '2027-12', 10500000)).toBe(10500000);
  });
  it('term preview is pro-rata of the last announced rate', () => { expect(illustrativeTermProfit(100000000, 925, 12)).toBe(9250000); });
});

describe('zakat', () => {
  it('2.5% rounded half up; nisab from weight', () => {
    expect(zakatDue(1000)).toBe(25); expect(zakatDue(10020)).toBe(251); expect(zakatDue(-5)).toBe(0);
    expect(nisabFromWeight(d.zakat.nisab.gold.milligrams, d.zakat.nisab.gold.pricePerGramMinor)).toBe(d.zakat.nisab.gold.nisabMinor);
    expect(nisabFromWeight(d.zakat.nisab.silver.milligrams, d.zakat.nisab.silver.pricePerGramMinor)).toBe(d.zakat.nisab.silver.nisabMinor);
  });
  it('calculates with liabilities and nisab', () => {
    const items = d.zakat.assetSuggestions.map((s) => ({ ...s, included: true }));
    const c = calculateZakat(items, d.zakat.nisab.silver.nisabMinor);
    expect(c.netMinor).toBe(c.assetsMinor - c.liabilitiesMinor);
    expect(c.aboveNisab).toBe(true); expect(calculateZakat(items, d.zakat.nisab.gold.nisabMinor).aboveNisab).toBe(false); expect(c.dueMinor).toBe(zakatDue(c.netMinor));
    expect(calculateZakat([], 100).dueMinor).toBe(0);
  });
  it('allocates without losing cents', () => { const a = allocateEvenly(10001, ['a', 'b', 'c']); expect(a.reduce((s, x) => s + x.amountMinor, 0)).toBe(10001); });
});

describe('rules', () => {
  const sav = d.accounts[0]!;
  it('chooses rails', () => {
    expect(chooseRail(d.rails, { toAmana: true, amountMinor: 1e9 })).toBe('AMANA_INTERNAL');
    expect(chooseRail(d.rails, { toAmana: false, amountMinor: 100000 })).toBe('CEFTS');
    expect(chooseRail(d.rails, { toAmana: false, amountMinor: 60000000 })).toBe('SLIPS');
    expect(chooseRail(d.rails, { toAmana: false, amountMinor: 600000000 })).toBe('RTGS');
  });
  const base = { rail: d.rails.find((r) => r.id === 'CEFTS')!, limits: d.limits, availableMinor: sav.availableMinor, minimumBalanceMinor: sav.minimumBalanceMinor, balanceMinor: sav.balanceMinor };
  it('validates payments', () => {
    expect(validatePayment({ ...base, amountMinor: 100000 })).toEqual([]);
    expect(validatePayment({ ...base, amountMinor: 0 })[0]?.code).toBe('INVALID_AMOUNT');
    expect(validatePayment({ ...base, amountMinor: 50 }).map((i) => i.code)).toContain('BELOW_MINIMUM');
    expect(validatePayment({ ...base, amountMinor: 49000000 }).map((i) => i.code)).toContain('LIMIT_EXCEEDED');
    expect(validatePayment({ ...base, amountMinor: 100000, availableMinor: 1000 }).map((i) => i.code)).toContain('INSUFFICIENT_FUNDS');
    expect(limitHeadroom(d.limits, 'otherBank').remainingMinor).toBe(50000000 - 2500000);
  });
  it('masks accounts', () => { expect(maskAccount('110048273016')).toBe('\u2022\u2022\u2022\u2022\u2022\u2022\u2022\u20223016'); });
});

describe('dates', () => {
  it('formats and calculates', () => {
    expect(formatDate('2026-12-24')).toBe('24 Dec 2026');
    expect(formatDateLong('2026-12-24')).toBe('Thursday, 24 December 2026');
    expect(formatMonth('2026-11')).toBe('Nov 2026');
    expect(addDays('2026-12-24', 46)).toBe('2027-02-08');
    expect(daysBetween('2026-12-24', '2027-02-08')).toBe(46);
    expect(addMonths('2026-01-31', 1)).toBe('2026-02-28');
    expect(nextOccurrence(14, '2026-12-24')).toBe('2027-01-14');
    expect(nextOccurrence(31, '2026-02-01')).toBe('2026-02-28');
    expect(relativeDays('2026-12-26', '2026-12-24').text).toBe('in 2 days');
    expect(relativeDays('2027-01-20', '2026-12-24').text).toBe('20 Jan 2027');
  });
});
