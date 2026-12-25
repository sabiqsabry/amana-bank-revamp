import { describe, expect, it } from 'vitest';
import { formatMoney, mulDivRound, parseMoney, roundHalfUp, spokenMoney, toInputValue, ratioBps, MINUS } from '../../src/domain/money';

describe('money', () => {
  it('formats integer minor units with currency', () => {
    expect(formatMoney(148693542)).toBe('LKR 1,486,935.42');
    expect(formatMoney(0)).toBe('LKR 0.00');
    expect(formatMoney(1)).toBe('LKR 0.01');
    expect(formatMoney(100)).toBe('LKR 1.00');
    expect(formatMoney(99999999999)).toBe('LKR 999,999,999.99');
  });
  it('uses a real minus sign and optional plus', () => {
    expect(formatMoney(-250000)).toBe(`${MINUS}LKR 2,500.00`);
    expect(formatMoney(250000, { sign: 'always' })).toBe('+LKR 2,500.00');
    expect(formatMoney(-250000, { sign: 'never' })).toBe('LKR 2,500.00');
    expect(formatMoney(-5, { currency: false })).toBe(`${MINUS}0.05`);
  });
  it('rejects floats', () => { expect(() => formatMoney(1.5)).toThrow(RangeError); });
  it('parses typed amounts', () => {
    expect(parseMoney('1,500.5')).toBe(150050);
    expect(parseMoney('LKR 12')).toBe(1200);
    expect(parseMoney('0.07')).toBe(7);
    expect(parseMoney('1.234')).toBeNull();
    expect(parseMoney('abc')).toBeNull();
    expect(parseMoney('-5')).toBeNull();
    expect(parseMoney('')).toBeNull();
  });
  it('round-trips input values', () => { for (const n of [0, 5, 150050, 148693542]) expect(parseMoney(toInputValue(n))).toBe(n); });
  it('rounds half up like the shared maths', () => {
    expect(roundHalfUp(5, 2)).toBe(3); expect(roundHalfUp(4, 3)).toBe(1); expect(roundHalfUp(7, 3)).toBe(2);
    expect(mulDivRound(1000, 3, 7)).toBe(429);
  });
  it('speaks money with direction', () => {
    expect(spokenMoney(-250050, { direction: true })).toBe('debit 2,500 rupees and 50 cents');
    expect(spokenMoney(100)).toBe('1 rupees');
  });
  it('ratio in bps', () => { expect(ratioBps(1, 3)).toBe(3333); expect(ratioBps(5, 0)).toBe(0); });
});
