// Limit editing rules. Pure. Money is integer minor units.
import type { LimitSet } from '../../../domain/models';
import { formatMoney } from '../../../domain/money';

export interface LimitCheck { ok: boolean; message?: string; warn?: string }
/** A daily limit you set yourself: a whole-cent amount, zero or more, never above the bank's daily maximum. */
export function checkUserLimit(newMinor: number | null, set: LimitSet): LimitCheck {
  if (newMinor == null) return { ok: false, message: 'Enter an amount. Use 0.00 to stop this kind of payment.' };
  if (!Number.isSafeInteger(newMinor) || newMinor < 0) return { ok: false, message: 'Enter an amount of zero or more.' };
  if (newMinor > set.dailyMaxMinor) return { ok: false, message: `The bank maximum is ${formatMoney(set.dailyMaxMinor)} a day. Choose that or less.` };
  if (newMinor < set.usedTodayMinor) return { ok: true, warn: `You have already used ${formatMoney(set.usedTodayMinor)} today, so nothing more can be sent this way until tomorrow.` };
  return { ok: true };
}
/** A temporary increase must go above the current limit and stay within the bank maximum. */
export function checkTemporaryIncrease(newMinor: number | null, set: LimitSet): LimitCheck {
  const base = checkUserLimit(newMinor, set);
  if (!base.ok) return base;
  if (newMinor! <= set.dailyUserMinor) return { ok: false, message: `Choose more than your current limit of ${formatMoney(set.dailyUserMinor)}, or change the limit itself instead.` };
  return { ok: true };
}
export const DEMO_OTP = '123456';
