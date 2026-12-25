// Domain models = the shared mock-data types, re-exported, plus the portal's own request/response shapes.
// No UI, no I/O. Money is always integer minor units (LKR cents).
export type * from '../shared/types';
import type { Account, Charity, Financing, Lang, Minor, Pot, RailId, Transaction, TxnCategory, TxnStatus, User, YmdString, Zakat, ZakatAssetSuggestion } from '../shared/types';

export type Theme = 'system' | 'light' | 'dark';
export type TextSize = 'default' | 'large' | 'larger';

/** Facts about "now" and the demo world. `now` comes from mock-data.json, never from the system clock. */
export interface Meta {
  now: string; nowLocal: string; today: YmdString; hijriLabel: string; hijriOffsetDays: number;
  ramadanStart: YmdString; daysToRamadan: number; prayerTimes: Record<string, string>;
  notice: string; translationNote: string; shariahDisclaimer: Record<Lang, string>; currency: 'LKR';
}

export type PageQuery = { cursor?: string | null; limit?: number };
export interface Page<T> { items: T[]; total: number; nextCursor: string | null }

export interface TxnQuery extends PageQuery {
  accountId?: string; search?: string; from?: YmdString; to?: YmdString;
  direction?: 'debit' | 'credit'; status?: TxnStatus[]; categories?: TxnCategory[]; rails?: RailId[];
  minMinor?: Minor; maxMinor?: Minor; potId?: string; sort?: 'newest' | 'oldest' | 'largest';
}

export interface StatementDoc { id: string; accountId: string; month: string; periodStart: YmdString; periodEnd: YmdString; openingMinor: Minor; closingMinor: Minor; creditsMinor: Minor; debitsMinor: Minor; count: number }
export interface StatementDetail extends StatementDoc { account: Account; transactions: Transaction[] }

export interface TermQuoteRequest { principalMinor: Minor; tenorMonths: number }
export interface TermQuote {
  principalMinor: Minor; tenorMonths: number; ratio: { customerPct: number; bankPct: number }; ratioSource: string;
  /** Illustrative only: principal x last announced annual rate x customer share, pro-rata. Not a promise. */
  illustrative: { lastAnnouncedMonth: string; lastAnnouncedRateBps: number; profitMinor: Minor; maturityMinor: Minor; label: string };
  maturityDate: YmdString; disclaimer: string;
}
export interface TermInvestmentView { account: Account; daysToMaturity: number; elapsedPct: number }

export interface PotInput { name: string; kind: Pot['kind']; targetMinor: Minor | null; targetDate: YmdString | null; monthlyPlanMinor: Minor; contributionDay: number }
export interface PotMoveInput { potId: string; amountMinor: Minor; note?: string }

export interface PayeeInput { name: string; nickname: string; bankName: string; branch: string; accountNumber: string; favourite?: boolean }
export interface BillLookup { billerId: string; reference: string; accountHolder: string; dueAmountMinor: Minor | null; dueOn: YmdString | null; note: string }
export interface BillAccountInput { billerId: string; nickname: string; reference: string; typicalAmountMinor: Minor; dueDay: number }

export type ScheduledInput = Omit<import('../shared/types').Scheduled, 'id' | 'lastRun' | 'status'> & { status?: 'active' | 'paused' };

/** Everything that can be paid goes through one pipeline: quote, authorise, result. */
export type PaymentTarget =
  | { type: 'ownAccount'; id: string }
  | { type: 'payee'; id: string }
  /** A recipient typed in once and not saved (can be saved from the result screen). */
  | { type: 'oneOff'; name: string; bankName: string; branch: string; accountNumber: string }
  | { type: 'billAccount'; id: string }
  | { type: 'biller'; id: string; reference: string }
  | { type: 'qr'; merchantName: string; qrId: string; city: string }
  | { type: 'financing'; id: string; instalmentNo?: number }
  | { type: 'charity'; id: string };
export interface PaymentRequest {
  fromAccountId: string; to: PaymentTarget; amountMinor: Minor; purpose?: string; note?: string;
  /** Force a rail (otherwise the cheapest suitable one is chosen). */
  rail?: RailId;
}
export interface QuoteIssue { code: 'INSUFFICIENT_FUNDS' | 'LIMIT_EXCEEDED' | 'BELOW_MINIMUM' | 'ABOVE_RAIL_MAX' | 'INVALID_AMOUNT' | 'SAME_ACCOUNT' | 'MINIMUM_BALANCE' | 'CUTOFF'; message: string; /** i18n key and values, so the UI can show the sentence in the chosen language. `message` stays the English fallback. */ key?: string; params?: Record<string, string | number>; field?: 'amount' | 'to' | 'from' }
export interface TransferQuote {
  quoteId: string; request: PaymentRequest; rail: RailId; railName: string; feeMinor: Minor; totalDebitMinor: Minor;
  arrival: string; recipient: { name: string; bank: string; account: string; isAmana: boolean }; balanceAfterMinor: Minor;
  limit: { dailyUserMinor: Minor; usedTodayMinor: Minor; remainingMinor: Minor };
  /** Blocking problems. If non-empty the quote cannot be authorised. */ issues: QuoteIssue[];
  /** Non-blocking notes (cut-off, first payment to this payee...). */ notices: string[];
  expiresAt: string; requiresOtp: boolean;
}
export type TransferOutcome = 'completed' | 'pending' | 'failed' | 'unknown';
export interface TransferResult {
  outcome: TransferOutcome; reference: string; idempotencyKey: string; quote: TransferQuote;
  transactionId: string | null; feeTransactionId: string | null; at: string; balanceAfterMinor: Minor | null;
  /** Copy for the result screen. For `unknown` it is: "Money has not been confirmed as moved. Do not retry yet." */
  message: string; failureReason?: string; canCheckStatus: boolean;
}
export interface Receipt { transaction: Transaction; account: Account; fee: Transaction | null; counterTransaction: Transaction | null; potName: string | null; shareable: string }

export interface CardLimitInput { atmDailyUserMinor?: Minor; posDailyUserMinor?: Minor }
export type CardControlKey = 'online' | 'overseas' | 'contactless' | 'atm';

export interface ZakatSettings {
  basis: 'gold' | 'silver'; items: ZakatItemSetting[]; remindersOn: boolean; reminderDaysBefore: number;
  nisab: Zakat['nisab']; zakatDate: Zakat['zakatDate']; lastPayment: Zakat['lastPayment']; disclaimer: string;
}
export type ZakatItemSetting = ZakatAssetSuggestion & { included: boolean };
export interface ZakatPayInput { fromAccountId: string; allocations: { charityId: string; amountMinor: Minor }[]; basis: 'gold' | 'silver'; netZakatableMinor: Minor; note?: string }
export interface ZakatPayment { receiptNo: string; paidOn: YmdString; hijriLabel: string; totalMinor: Minor; basis: 'gold' | 'silver'; netZakatableMinor: Minor; allocations: ZakatPayInput['allocations']; transactionIds: string[]; aqad: string }

export interface GivingSettings { roundUp: User['preferences']['giving']['roundUp']; monthToDateMinor: Minor; allTimeMinor: Minor; charities: Charity[] }
export interface GivingEntry { id: string; at: string; charityId: string | null; charityName: string; amountMinor: Minor; kind: 'sadaqah' | 'roundup' | 'zakat' | 'purification' }
/** Plan feature: a simulated monthly gift. Runs on `nextRunOn`; the person can cancel at any time. */
export interface RecurringGift { id: string; charityId: string; charityName: string; amountMinor: Minor; dayOfMonth: number; kind: 'sadaqah' | 'purification'; nextRunOn: YmdString; status: 'active' }
export interface RecurringGiftInput { charityId: string; amountMinor: Minor; dayOfMonth: number; kind: 'sadaqah' | 'purification' }

export interface NotificationPrefs { quietWindow: User['preferences']['quietWindow']; ramadanMode: boolean }
export interface SpendingInsights {
  from: YmdString; to: YmdString; spentMinor: Minor; receivedMinor: Minor;
  byCategory: { category: TxnCategory; spentMinor: Minor; count: number }[]; byMonth: { month: string; spentMinor: Minor; receivedMinor: Minor }[];
  largest: Transaction[];
}
export interface UserPreferencesPatch { hijriDates?: boolean; biometricEnabled?: boolean; ramadanMode?: { enabled: boolean }; quietWindow?: Partial<User['preferences']['quietWindow']> }

export interface Session { userId: string; firstName: string; initials: string; fullName: string; signedInAt: string; methods: ('password' | 'otp' | 'biometric')[] }
export type AuthStep =
  | { status: 'otp'; challengeId: string; maskedMobile: string; attemptsLeft: number }
  | { status: 'failed'; attemptsLeft: number; locked: boolean; message: string };
export type FinancingView = Financing;

export interface AttentionItem {
  id: string; kind: 'overdue' | 'instalment' | 'zakat' | 'bill' | 'ramadan' | 'pending' | 'card';
  severity: 'high' | 'warning' | 'info'; title: string; detail: string;
  /** Calendar date it concerns (due, start...). */ on: YmdString | null; daysAway: number | null;
  amountMinor: Minor | null; amountIsVariable?: boolean; contractId?: import('../shared/types').ContractId;
  /** Hijri label, shown for the Zakat date. */ hijri?: string;
  action: { label: string; target: AppTarget } | null;
}
/** Where an item leads. The route registry (app/routes.tsx) turns this into a URL; data code never knows URLs. */
export type AppTarget =
  | { name: 'financing'; id?: string } | { name: 'zakat' } | { name: 'payBills'; id?: string } | { name: 'transaction'; id: string }
  | { name: 'pots'; id?: string } | { name: 'cards' } | { name: 'notifications' } | { name: 'accounts'; id?: string };
export interface DailyBalance { date: YmdString; closingMinor: Minor }
export interface ProfitWorking { statement: import('../shared/types').ProfitStatement; daily: DailyBalance[]; rate: { poolGrossRateBps: number; customerRatioPct: number; bankRatioPct: number; effectiveCustomerRateBps: number } }
export interface EarlySettlementQuote { financingId: string; outstandingMinor: Minor; rebateMinor: Minor; payableMinor: Minor; text: string; howToProceed: string }
