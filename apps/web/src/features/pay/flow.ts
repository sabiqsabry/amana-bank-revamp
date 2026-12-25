// The payment draft that travels between /pay/transfer, /pay/review and /pay/result. Held in memory and mirrored to
// sessionStorage so a reload on the review screen does not lose what was typed. Only non-secret details are kept.
import { useSyncExternalStore } from 'react';
import type { PaymentRequest, Scheduled, TransferQuote, TransferResult } from '../../domain/models';
import { newIdempotencyKey, type ScheduleChoice } from '../../domain/pay';

export type FlowKind = 'transfer' | 'own' | 'bill' | 'qr';
export interface OneOffRecipient { name: string; bankName: string; branch: string; accountNumber: string }
export interface Draft {
  kind: FlowKind; request: PaymentRequest; schedule: ScheduleChoice;
  /** Who is being paid, for headings and summaries. */ recipientName: string; recipientNote?: string;
  /** Typed-in recipient that is not a saved payee yet (offered for saving after the payment). */ oneOff?: OneOffRecipient;
  /** A bill that was paid but not saved yet (offered for saving after the payment). */ unsavedBill?: { billerId: string; reference: string; typicalAmountMinor: number; billerName: string; dueDay: number };
  /** Where "Change details" goes. */ editPath: string; /** True when the person picked the rail by hand. */ railPicked: boolean;
  /** Name to show for a scheduled payment. */ label: string;
  /** Held for the whole life of the draft so a retry can never pay twice. */ idempotencyKey: string;
}
export type Outcome = { type: 'sent'; result: TransferResult } | { type: 'scheduled'; items: Scheduled[]; draft: Draft };
export interface FlowState { draft: Draft | null; quote: TransferQuote | null; outcome: Outcome | null; /** Step the transfer page should open on after "Edit". */ resume: 'payee' | 'amount' | null }

const KEY = 'amana.pay.flow.v1';
const empty: FlowState = { draft: null, quote: null, outcome: null, resume: null };
let state: FlowState = load();
const listeners = new Set<() => void>();

function load(): FlowState {
  try { const raw = typeof sessionStorage !== 'undefined' ? sessionStorage.getItem(KEY) : null; return raw ? { ...empty, ...(JSON.parse(raw) as FlowState) } : empty; } catch { return empty; }
}
function commit(next: FlowState) {
  state = next;
  try { sessionStorage.setItem(KEY, JSON.stringify(next)); } catch { /* storage may be unavailable; memory still works */ }
  listeners.forEach((l) => l());
}
const subscribe = (l: () => void) => { listeners.add(l); return () => { listeners.delete(l); }; };
/** The draft of this kind that may be resumed (edited), or null. A finished payment is never resumed; a declined one is, when the person chose to change details. */
export const resumableDraft = (f: FlowState, kind: Draft['kind']): Draft | null => (f.draft && f.draft.kind === kind && (!f.outcome || f.resume) ? f.draft : null);
export const getFlow = (): FlowState => state;
export const useFlow = (): FlowState => useSyncExternalStore(subscribe, getFlow, getFlow);

export const flow = {
  /** Start or replace the draft. Keeps the idempotency key when the same draft is edited, so an edit never creates a second payment. */
  setDraft(d: Omit<Draft, 'idempotencyKey'> & { idempotencyKey?: string }, o: { newKey?: boolean } = {}) {
    // Reuse the key only while no payment has been attempted for this draft; a finished or failed attempt never shares its key.
    const key = o.newKey ? newIdempotencyKey() : (d.idempotencyKey ?? (state.outcome ? undefined : state.draft?.idempotencyKey) ?? newIdempotencyKey());
    commit({ ...state, draft: { ...d, idempotencyKey: key }, quote: null, outcome: null, resume: null });
  },
  setQuote(quote: TransferQuote | null) { commit({ ...state, quote }); },
  setOutcome(outcome: Outcome | null) { commit({ ...state, outcome }); },
  updateResult(result: TransferResult) { if (state.outcome?.type === 'sent') commit({ ...state, outcome: { type: 'sent', result } }); },
  setResume(resume: FlowState['resume']) { commit({ ...state, resume }); },
  /** A definite failure moved no money, so the next attempt may use a fresh key. */
  freshKey() { if (state.draft) commit({ ...state, draft: { ...state.draft, idempotencyKey: newIdempotencyKey() }, outcome: null, quote: null }); },
  clear() { commit(empty); },
};
