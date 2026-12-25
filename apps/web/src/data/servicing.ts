// Document requests and card servicing state for the mock repository (kept out of MockBankingRepository to keep that file small).
// Demo only: the PIN is validated and discarded; the "card number" is a fictional number.
import { addDays } from '../domain/dates';
import { DOCUMENT_TITLES } from '../domain/documents';
import { formatDate } from '../domain/dates';
import { validatePin } from '../domain/cards';
import type { Card } from '../domain/models';
import type { CardLostReason, CardReveal, CardService, DocumentRequest, DocumentRequestInput } from '../domain/servicing';
import { RepoError } from './errors';

export const DEMO_OTP = '123456';
const clone = <T,>(v: T): T => structuredClone(v);

export class ServicingState {
  private docs: DocumentRequest[] = [];
  private docKeys = new Map<string, string>();
  private cards = new Map<string, CardService>();
  private seq = 0;
  constructor(private hooks: { nowLocal: () => string; today: () => string; changed: () => void; setTimer?: (fn: () => void, ms: number) => void }) {}

  private svc(cardId: string): CardService {
    let s = this.cards.get(cardId);
    if (!s) { s = { cardId, block: null, pinChangedAt: null, revealsToday: 0 }; this.cards.set(cardId, s); }
    return s;
  }

  listDocuments(accountId?: string): DocumentRequest[] { return clone(this.docs.filter((d) => !accountId || d.accountId === accountId)); }
  requestDocument(i: DocumentRequestInput, accountName: string): DocumentRequest {
    const key = i.idempotencyKey; const prior = key ? this.docKeys.get(key) : undefined;
    if (prior) return clone(this.docs.find((d) => d.id === prior)!);
    if (i.kind !== 'balance_letter' && (!i.periodStart || !i.periodEnd)) throw new RepoError('VALIDATION', 'Choose the period first.', false, 'period');
    if (i.periodStart && i.periodEnd && i.periodStart > i.periodEnd) throw new RepoError('VALIDATION', 'The start date is after the end date. Swap them.', false, 'period');
    if (i.periodEnd && i.periodEnd > this.hooks.today()) throw new RepoError('VALIDATION', `The period cannot end after today (${formatDate(this.hooks.today())}).`, false, 'period');
    if (i.kind === 'balance_letter' && !i.asOf) throw new RepoError('VALIDATION', 'Choose the date the balance is confirmed as of.', false, 'asOf');
    if (i.asOf && i.asOf > this.hooks.today()) throw new RepoError('VALIDATION', 'A balance cannot be confirmed for a future date.', false, 'asOf');
    const n = ++this.seq;
    const req: DocumentRequest = {
      id: `doc-${String(n).padStart(3, '0')}`, reference: `DOC-1448-${String(327600 + n * 7)}`, kind: i.kind, accountId: i.accountId, format: i.format, title: `${DOCUMENT_TITLES[i.kind]}, ${accountName}`,
      periodStart: i.periodStart ?? null, periodEnd: i.periodEnd ?? null, asOf: i.asOf ?? null, purpose: i.purpose?.trim() || null, requestedAt: this.hooks.nowLocal(), status: 'processing', readyAt: null,
    };
    this.docs.unshift(req); if (key) this.docKeys.set(key, req.id);
    (this.hooks.setTimer ?? ((fn, ms) => { setTimeout(fn, ms); }))(() => { req.status = 'ready'; req.readyAt = this.hooks.nowLocal(); this.hooks.changed(); }, 1200);
    return clone(req);
  }

  getCardService(cardId: string): CardService { return clone(this.svc(cardId)); }
  reportLost(card: Card, reason: CardLostReason): CardService {
    const s = this.svc(card.id);
    if (s.block) return clone(s); // idempotent: reporting twice never creates a second block
    card.frozen = true; card.status = 'frozen';
    for (const k of Object.keys(card.controls) as (keyof Card['controls'])[]) card.controls[k] = false;
    s.block = { reference: `CB-1448-${String(900100 + ++this.seq)}`, at: this.hooks.nowLocal(), reason, replacementBy: addDays(this.hooks.today(), 7) };
    return clone(s);
  }
  changePin(card: Card, input: { otp: string; newPin: string; confirmPin: string }): CardService {
    const s = this.svc(card.id);
    if (s.block) throw new RepoError('CONFLICT', 'This card is blocked. Your replacement card will have its own PIN.');
    if (input.otp !== DEMO_OTP) throw new RepoError('AUTH', 'That code did not match. Check the 6-digit code and try again.', false, 'otp');
    const issue = validatePin(input.newPin, input.confirmPin);
    if (issue) throw new RepoError('VALIDATION', issue.message, false, 'pin');
    s.pinChangedAt = this.hooks.nowLocal(); // the PIN itself is not kept
    return clone(s);
  }
  reveal(card: Card, otp: string): CardReveal {
    const s = this.svc(card.id);
    if (s.block) throw new RepoError('CONFLICT', 'This card is blocked, so its details are no longer available.');
    if (card.frozen) throw new RepoError('CONFLICT', 'Unfreeze the card to see its details.');
    if (otp !== DEMO_OTP) throw new RepoError('AUTH', 'That code did not match. Check the 6-digit code and try again.', false, 'otp');
    s.revealsToday++;
    return { number: `4539 7010 2244 ${card.last4}`, expiry: card.expiry, cvv: '417', validForSeconds: 30, demoNote: 'Fictional demo number. It is not a working card.' };
  }
}
