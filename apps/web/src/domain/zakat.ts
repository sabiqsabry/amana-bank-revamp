// Zakat helpers. A helper, never an automatic debit: every figure is editable by the person.
import { roundHalfUp } from './money';
import type { Minor, Zakat, ZakatItemSetting } from './models';

export const ZAKAT_RATE_PERMILLE = 25;
/** 2.5 % of the net zakatable wealth, rounded half up to the cent. */
export const zakatDue = (netMinor: Minor, ratePermille = ZAKAT_RATE_PERMILLE): Minor => (netMinor <= 0 ? 0 : roundHalfUp(netMinor * ratePermille, 1000));
export const nisabFor = (z: Zakat, basis: 'gold' | 'silver'): Minor => z.nisab[basis].nisabMinor;
/** Nisab from weight and price per gram: milligrams x price / 1000, rounded half up. */
export const nisabFromWeight = (milligrams: number, pricePerGramMinor: Minor): Minor => roundHalfUp(milligrams * pricePerGramMinor, 1000);

export interface ZakatCalc { assetsMinor: Minor; liabilitiesMinor: Minor; netMinor: Minor; nisabMinor: Minor; aboveNisab: boolean; dueMinor: Minor; shortfallToNisabMinor: Minor }
export function calculateZakat(items: Pick<ZakatItemSetting, 'kind' | 'valueMinor' | 'included'>[], nisabMinor: Minor): ZakatCalc {
  const assetsMinor = items.filter((i) => i.included && i.kind === 'asset').reduce((s, i) => s + i.valueMinor, 0);
  const liabilitiesMinor = items.filter((i) => i.included && i.kind === 'liability').reduce((s, i) => s + i.valueMinor, 0);
  const netMinor = Math.max(0, assetsMinor - liabilitiesMinor);
  const aboveNisab = netMinor >= nisabMinor;
  return { assetsMinor, liabilitiesMinor, netMinor, nisabMinor, aboveNisab, dueMinor: aboveNisab ? zakatDue(netMinor) : 0, shortfallToNisabMinor: aboveNisab ? 0 : nisabMinor - netMinor };
}
/** Split a total across n recipients as evenly as possible; the first recipients absorb the remainder cents. */
export function allocateEvenly(totalMinor: Minor, ids: string[]): { charityId: string; amountMinor: Minor }[] {
  if (!ids.length) return [];
  const base = Math.floor(totalMinor / ids.length);
  const rem = totalMinor - base * ids.length;
  return ids.map((charityId, i) => ({ charityId, amountMinor: base + (i < rem ? 1 : 0) }));
}
