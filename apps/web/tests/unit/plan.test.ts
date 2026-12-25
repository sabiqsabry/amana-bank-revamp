import { describe, expect, it } from 'vitest';
import data from '../../src/shared/mock-data.json';
// The reference implementation lives outside the app, in plain JS.
// @ts-expect-error no type declarations for shared/finance.mjs
import * as ref from '../../../../shared/finance.mjs';
import type { DiminishingMusharaka, MockData, Murabaha } from '../../src/domain/models';
import { calculateZakat } from '../../src/domain/zakat';
import { currentMonthlyRate, metalValueMinor, murabahaSettlement, neededMonthly, planWording, projectFinish, roundUpAmount, simulateRoundUps, yearTotal, zakatWorking } from '../../src/domain/planMath';
import { buildDmSchedule, buildMurabahaSchedule, chooseDmInstalment, scheduleCsv, simulateExtraPayment } from '../../src/domain/schedules';
import { changeBps, periodRange, previousRange, summarise } from '../../src/domain/insights';

const d = data as unknown as MockData;
const dm = d.financing.find((f) => f.type === 'diminishing_musharaka') as DiminishingMusharaka;
const mur = d.financing.find((f) => f.type === 'murabaha') as Murabaha;
const dmParams = { unitMinor: dm.property.unitMinor, bankUnits0: dm.initial.bankUnits, totalUnits: dm.property.totalUnits, rentRateBps: dm.rentRateBps, months: dm.termMonths, firstDueDate: dm.schedule[0]!.dueDate, targetInstalment: dm.targetInstalmentMinor };

describe('zakat and nisab', () => {
  it('values gold and silver in integer milligrams against the dated demo price', () => {
    expect(metalValueMinor(25, d.zakat.nisab.gold.pricePerGramMinor)).toBe(95500000);
    expect(metalValueMinor(87.48, d.zakat.nisab.gold.pricePerGramMinor)).toBe(d.zakat.nisab.gold.nisabMinor);
    expect(metalValueMinor(612.36, d.zakat.nisab.silver.pricePerGramMinor)).toBe(d.zakat.nisab.silver.nisabMinor);
    expect(metalValueMinor(-3, 100)).toBe(0);
  });
  it('matches the reference nisab and 2.5 % arithmetic', () => {
    expect(ref.nisabMinor(d.zakat.nisab.silver.milligrams, d.zakat.nisab.silver.pricePerGramMinor)).toBe(d.zakat.nisab.silver.nisabMinor);
    const calc = calculateZakat([{ kind: 'asset', valueMinor: 370000000, included: true }], d.zakat.nisab.silver.nisabMinor);
    expect(calc.dueMinor).toBe(ref.zakatDue(370000000));
    expect(calc.dueMinor).toBe(d.zakat.lastPayment.totalMinor);
  });
  it('the working view reconciles with the result, and nothing is due below nisab', () => {
    const above = calculateZakat([{ kind: 'asset', valueMinor: 400000000, included: true }, { kind: 'liability', valueMinor: 30000000, included: true }], 29393280);
    const lines = zakatWorking(above, { assets: [{ label: 'Cash', valueMinor: 400000000 }], liabilities: [{ label: 'Debt', valueMinor: 30000000 }], basis: 'silver', nisabGrams: 612.36, pricePerGramMinor: 48000, priceDate: '2026-12-22' });
    expect(lines.find((l) => l.id === 'net')!.valueMinor).toBe(370000000);
    expect(lines.find((l) => l.id === 'due')!.valueMinor).toBe(9250000);
    const below = calculateZakat([{ kind: 'asset', valueMinor: 1000000, included: true }], 29393280);
    expect(below.dueMinor).toBe(0);
    expect(zakatWorking(below, { assets: [], liabilities: [], basis: 'gold', nisabGrams: 87.48, pricePerGramMinor: 1, priceDate: 'x' }).find((l) => l.id === 'rate')!.label).toMatch(/below nisab/);
  });
  it('gold nisab is higher than silver nisab (the selector explains why)', () => {
    expect(d.zakat.nisab.gold.nisabMinor).toBeGreaterThan(d.zakat.nisab.silver.nisabMinor);
  });
});

describe('sadaqah round-up', () => {
  it('rounds to the next 10, 50 or 100 and agrees with the reference', () => {
    for (const step of [1000, 5000, 10000]) for (const spend of [93750, 100000, 12345, 5, 250000]) expect(roundUpAmount(spend, step)).toBe(ref.roundUpMinor(spend, step));
    expect(roundUpAmount(93750, 5000)).toBe(1250);
    expect(roundUpAmount(100000, 10000)).toBe(0);
  });
  it('stops at the monthly cap and says so', () => {
    const r = simulateRoundUps([93750, 93750, 93750], 5000, 3000);
    expect(r.perSpend).toEqual([1250, 1250, 500]);
    expect(r.totalMinor).toBe(3000);
    expect(r.reachedCap).toBe(true);
    expect(simulateRoundUps([93750], 5000, 150000, 149000).totalMinor).toBe(1000);
    expect(simulateRoundUps([100000], 5000, 150000).reachedCap).toBe(false);
  });
  it('every recorded round-up in the data reaches a multiple of the configured step', () => {
    const step = d.user.preferences.giving.roundUp.incrementMinor;
    const withRu = d.transactions.filter((t) => t.meta.roundUpMinor);
    expect(withRu.length).toBeGreaterThan(10);
    for (const t of withRu) expect((-t.amount + t.meta.roundUpMinor!) % step).toBe(0);
  });
  it('year total sums round-up entries of the year only', () => {
    const pot = d.pots.find((p) => p.id === 'pot-giving')!;
    expect(yearTotal(pot.ledger, 'roundup', 2026)).toBe(pot.ledger.filter((e) => e.kind === 'roundup').reduce((s, e) => s + e.amount, 0));
    expect(yearTotal(pot.ledger, 'roundup', 2025)).toBe(0);
  });
});

describe('pot projection', () => {
  const hajj = d.pots.find((p) => p.id === 'pot-hajj')!;
  it('averages the last three full months (top-ups included) and projects at that pace', () => {
    const rate = currentMonthlyRate(hajj.ledger, '2026-12-24', 3);
    expect(rate).toBe(6958333);
    const p = projectFinish(hajj.balanceMinor, hajj.targetMinor, rate, '2026-12-24');
    expect(p.months).toBe(Math.ceil((360000000 - 63250000) / 6958333));
    expect(p.date).toBe('2030-07-24');
    expect(p.date! < hajj.targetDate!).toBe(true);
  });
  it('handles reached, no rate and no target', () => {
    expect(projectFinish(10, 10, 5, '2026-12-24').reached).toBe(true);
    expect(projectFinish(1, 10, 0, '2026-12-24').date).toBeNull();
    expect(projectFinish(1, null, 5, '2026-12-24').months).toBeNull();
  });
  it('words ahead, behind and on plan in months of contributions', () => {
    expect(planWording(63250000, 67500000, 5625000)).toEqual({ state: 'behind', deltaMinor: -4250000, months: 0.8 });
    expect(planWording(70000000, 67500000, 5625000).state).toBe('ahead');
    expect(planWording(1, 1, 1).state).toBe('on');
    expect(neededMonthly(0, 12000, '2027-12-24', '2026-12-24')).toBe(1000);
  });
});

describe('schedule maths against shared/finance.mjs', () => {
  it('Diminishing Musharaka: the port equals the reference, row for row, and equals the data', () => {
    const mine = buildDmSchedule(dmParams);
    const theirs = ref.buildDmSchedule(dmParams);
    expect(mine).toEqual(theirs);
    expect(mine).toHaveLength(240);
    mine.forEach((r, i) => { const row = dm.schedule[i]!; expect([r.rentMinor, r.unitsBought, r.instalmentMinor, r.bankShareBpsAfter]).toEqual([row.rentMinor, row.unitsBought, row.instalmentMinor, row.bankShareBpsAfter]); });
    expect(mine[239]!.bankUnitsAfter).toBe(0);
    expect(mine.every((r) => r.customerShareBpsAfter + r.bankShareBpsAfter === 10000)).toBe(true);
  });
  it('chooses the same target instalment as the generator', () => {
    expect(chooseDmInstalment(dmParams)).toBe(ref.chooseDmInstalment(dmParams));
    expect(chooseDmInstalment(dmParams)).toBe(dm.targetInstalmentMinor);
  });
  it('Murabaha: port equals the reference and the data; cost and margin reconcile', () => {
    const p = { costMinor: mur.costPriceMinor, marginMinor: mur.profitMarginMinor, count: mur.instalmentCount, firstDueDate: mur.schedule[0]!.dueDate };
    expect(buildMurabahaSchedule(p)).toEqual(ref.buildMurabahaSchedule(p));
    const rows = buildMurabahaSchedule(p);
    expect(rows.reduce((s, r) => s + r.costPortionMinor, 0)).toBe(mur.costPriceMinor);
    expect(rows.reduce((s, r) => s + r.profitPortionMinor, 0)).toBe(mur.profitMarginMinor);
    expect(rows.map((r) => r.amountMinor)).toEqual(mur.schedule.map((r) => r.amountMinor));
    expect(() => buildMurabahaSchedule({ ...p, count: 11 })).toThrow();
  });
  it('early settlement: outstanding = cost left + profit left; a typed rebate can never exceed the profit left', () => {
    const s = murabahaSettlement(mur.schedule);
    expect(s.outstandingMinor).toBe(mur.remainingMinor);
    expect(s.openCount).toBe(24 - mur.paidCount);
    expect(murabahaSettlement(mur.schedule, 10 ** 9).payableMinor).toBe(s.costLeftMinor);
    expect(murabahaSettlement(mur.schedule, 100000).payableMinor).toBe(s.outstandingMinor - 100000);
  });
  it('csv escapes commas and quotes', () => { expect(scheduleCsv(['a', 'b'], [['x,y', 'say "hi"']])).toBe('a,b\n"x,y","say ""hi"""'); });
});

describe('extra payment simulator', () => {
  const base = { unitMinor: dm.property.unitMinor, totalUnits: dm.property.totalUnits, rentRateBps: dm.rentRateBps, bankUnitsNow: dm.current.bankUnits, nextDueDate: dm.current.nextDueDate, remainingMonths: dm.termMonths - dm.current.instalmentsPaid, targetInstalment: dm.targetInstalmentMinor };
  it('with no extra payment nothing moves', () => {
    const s = simulateExtraPayment({ ...base, extraMinor: 0, mode: 'shorten' });
    expect(s.extraUnits).toBe(0);
    expect(s.after.customerBps).toBe(s.before.customerBps);
    expect(s.monthsSaved).toBe(0);
    expect(s.before.customerBps).toBe(dm.current.customerShareBps);
  });
  it('buys whole units only, moves ownership to the customer and cuts the rent', () => {
    const s = simulateExtraPayment({ ...base, extraMinor: 500000000 + 400, mode: 'shorten' });
    expect(s.extraUnits).toBe(5000);
    expect(s.leftoverMinor).toBe(400);
    expect(s.after.customerBps + s.after.bankBps).toBe(10000);
    expect(s.after.customerBps).toBeGreaterThan(s.before.customerBps);
    expect(s.after.nextRentMinor).toBeLessThan(dm.current.nextRentMinor);
    expect(s.rentSavedMinor).toBeGreaterThan(0);
    expect(s.monthsSaved).toBeGreaterThan(0);
    expect(s.rowsAfter[s.rowsAfter.length - 1]!.bankUnitsAfter).toBe(0);
  });
  it('"lower the instalment" keeps the end date and reduces the monthly amount', () => {
    const s = simulateExtraPayment({ ...base, extraMinor: 500000000, mode: 'lower' });
    expect(s.after.remainingMonths).toBe(s.before.remainingMonths);
    expect(s.after.instalmentMinor).toBeLessThan(s.before.instalmentMinor);
  });
  it('cannot buy more than the bank holds', () => {
    const s = simulateExtraPayment({ ...base, extraMinor: 10 ** 12, mode: 'shorten' });
    expect(s.extraUnits).toBe(dm.current.bankUnits);
    expect(s.after.customerBps).toBe(10000);
    expect(s.after.remainingMonths).toBe(0);
  });
});

describe('insights', () => {
  const txns = d.transactions as unknown as import('../../src/domain/models').Transaction[];
  it('period ranges follow the mock "today", not the system clock', () => {
    expect(periodRange('this-month', '2026-12-24', '2026-06-24')).toMatchObject({ from: '2026-12-01', to: '2026-12-24' });
    expect(periodRange('last-month', '2026-12-24', '2026-06-24')).toMatchObject({ from: '2026-11-01', to: '2026-11-30' });
    expect(periodRange('3-months', '2026-12-24', '2026-06-24').from).toBe('2026-10-01');
  });
  it('category totals add up to the spend, shares to 100 %, and own-account moves are not spending', () => {
    const r = periodRange('window', '2026-12-24', d.calendar.ledgerWindowStart);
    const s = summarise(txns, r.from, r.to);
    expect(s.byCategory.reduce((a, c) => a + c.spentMinor, 0)).toBe(s.spentMinor);
    expect(Math.abs(s.byCategory.reduce((a, c) => a + c.shareBps, 0) - 10000)).toBeLessThanOrEqual(s.byCategory.length);
    expect(s.byMonth.reduce((a, m) => a + m.spentMinor, 0)).toBe(s.spentMinor);
    expect(s.byCategory.some((c) => (c.category as string) === 'transfer' || (c.category as string) === 'savings')).toBe(false);
    expect(s.merchants[0]!.spentMinor).toBeGreaterThanOrEqual(s.merchants[1]!.spentMinor);
  });
  it('giving totals split zakat, sadaqah, purification and round-up', () => {
    const s = summarise(txns, '2026-06-01', '2026-12-24');
    expect(s.giving.sadaqahMinor).toBe(550000);
    expect(s.giving.roundUpMinor).toBe(txns.filter((t) => t.status === 'completed' && t.meta.roundUpMinor).reduce((a, t) => a + t.meta.roundUpMinor!, 0));
  });
  it('compares like with like: the same days of last month, or the three months before', () => {
    const w = d.calendar.ledgerWindowStart;
    expect(previousRange(periodRange('this-month', '2026-12-24', w), w)).toEqual({ from: '2026-11-01', to: '2026-11-24' });
    expect(previousRange(periodRange('last-month', '2026-12-24', w), w)).toEqual({ from: '2026-10-01', to: '2026-10-31' });
    expect(previousRange(periodRange('3-months', '2026-12-24', w), w)).toEqual({ from: '2026-07-01', to: '2026-09-30' });
    expect(previousRange(periodRange('window', '2026-12-24', w), w)).toBeNull();
  });
  it('month over month says nothing when there is nothing to compare', () => {
    expect(changeBps(110, 100)).toBe(1000);
    expect(changeBps(50, 0)).toBeNull();
  });
});

import { buildPotSeries, planNow } from '../../src/domain/planMath';
describe('pot series and plan now', () => {
  const hajj = d.pots.find((p) => p.id === 'pot-hajj')!;
  const eid = d.pots.find((p) => p.id === 'pot-eid')!;
  it('uses the plan series for Hajj, stops actual at this month and ends the plan at the target', () => {
    const s = buildPotSeries(hajj, '2026-12-24');
    expect(s.months).toHaveLength(64);
    expect(s.months[s.nowIndex]).toBe('2026-12');
    expect(s.actual[s.nowIndex]).toBe(hajj.balanceMinor);
    expect(s.actual[s.nowIndex + 1]).toBeNull();
    expect(s.plan[s.plan.length - 1]).toBe(hajj.targetMinor);
  });
  it('builds a plan for a pot without a series from monthly plan and ledger', () => {
    const s = buildPotSeries(eid, '2026-12-24');
    expect(s.actual[s.nowIndex]).toBe(eid.balanceMinor);
    expect(s.plan[s.plan.length - 1]).toBeLessThanOrEqual(eid.targetMinor!);
    expect(s.months[0]).toBe(eid.startMonth);
  });
  it('plan now: Hajj is behind this month, giving pot has no plan', () => {
    const h = planNow(hajj, '2026-12-24');
    expect(h.planMinor).toBe(67500000);
    expect(h.actualMinor - h.planMinor!).toBe(-4250000);
    expect(planNow(d.pots.find((p) => p.id === 'pot-giving')!, '2026-12-24').planMinor).toBeNull();
  });
});
