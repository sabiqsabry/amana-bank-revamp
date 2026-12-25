// Small helpers shared by the accounts pages.
import { useCallback } from 'react';
import { useMeta } from '../../data/query';
import { formatDate } from '../../domain/dates';
import { hijriLabel } from '../../domain/hijri';
import type { Lang, TxnCategory } from '../../domain/models';

/** Hijri label for a Gregorian date, using the same offset as the top bar. Null until the meta has loaded. */
export function useHijri(): (ymd: string) => string {
  const off = useMeta().data?.hijriOffsetDays;
  return useCallback((ymd: string) => (off == null ? '' : hijriLabel(ymd, off)), [off]);
}
/** `24 Dec 2026 · 13 Rajab 1448` */
export function useDualDate(lang: Lang): (ymd: string) => string {
  const h = useHijri();
  return useCallback((ymd: string) => { const hj = h(ymd); return hj ? `${formatDate(ymd, lang)} · ${hj}` : formatDate(ymd, lang); }, [h, lang]);
}

export const CATEGORY_LABEL: Record<TxnCategory, string> = {
  income: 'Income', groceries: 'Groceries', bills: 'Bills', health: 'Health', transport: 'Transport', education: 'Education', financing: 'Financing', giving: 'Giving',
  transfer: 'Transfer', dining: 'Dining', shopping: 'Shopping', cash: 'Cash', savings: 'Savings', fees: 'Fees', profit: 'Profit',
};
export const RAIL_LABEL: Record<string, string> = {
  AMANA_INTERNAL: 'Amãna to Amãna', CEFTS: 'CEFTS', SLIPS: 'SLIPS', RTGS: 'RTGS', LANKAQR: 'LANKAQR', CARD_POS: 'Card at shop', CARD_ATM: 'Card at ATM', BILL: 'Bill payment', STANDING: 'Standing order', BANK: 'Bank',
};

export function downloadText(filename: string, text: string, mime = 'text/plain'): void {
  const blob = new Blob([text], { type: `${mime};charset=utf-8` });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a'); a.href = url; a.download = filename; document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
export async function copyText(text: string): Promise<boolean> {
  try { await navigator.clipboard.writeText(text); return true; }
  catch {
    try { const ta = document.createElement('textarea'); ta.value = text; ta.setAttribute('readonly', ''); ta.style.position = 'fixed'; ta.style.opacity = '0'; document.body.appendChild(ta); ta.select(); const ok = document.execCommand('copy'); ta.remove(); return ok; }
    catch { return false; }
  }
}
