// Account and card servicing shapes that are not in the shared mock data: document requests, card block and PIN state.
// Pure types. The repository stores them in memory (demo); nothing here is ever sent anywhere.
import type { Minor, YmdString } from './models';

export type DocumentKind = 'statement' | 'profit_certificate' | 'balance_letter';
export type DocumentFormat = 'pdf' | 'csv' | 'text';
export type DocumentStatus = 'processing' | 'ready';
export interface DocumentRequestInput {
  kind: DocumentKind; accountId: string; format: DocumentFormat;
  /** Statement and profit certificate. */ periodStart?: YmdString; periodEnd?: YmdString;
  /** Balance letter: the date the balance is confirmed as of. */ asOf?: YmdString;
  purpose?: string; idempotencyKey?: string;
}
export interface DocumentRequest {
  id: string; reference: string; kind: DocumentKind; accountId: string; format: DocumentFormat; title: string;
  periodStart: YmdString | null; periodEnd: YmdString | null; asOf: YmdString | null; purpose: string | null;
  requestedAt: string; status: DocumentStatus; readyAt: string | null;
}

export type CardLostReason = 'lost' | 'stolen' | 'compromised' | 'damaged';
export interface CardBlock { reference: string; at: string; reason: CardLostReason; replacementBy: YmdString }
export interface CardService { cardId: string; block: CardBlock | null; pinChangedAt: string | null; revealsToday: number }
export interface CardReveal { number: string; expiry: string; cvv: string; validForSeconds: number; demoNote: string }
export type { Minor };
