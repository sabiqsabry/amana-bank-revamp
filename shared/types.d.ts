// TypeScript view of shared/mock-data.json. UNOFFICIAL concept, demo data. See SCHEMA.md for units and invariants.
// Usage:  import type { MockData } from './types';  const data = mockJson as MockData;
// Conventions: `Minor` = integer LKR cents. `Bps` = basis points (1/100 of a percent). `Pct` = whole percent.
// Dates: `YmdString` 'YYYY-MM-DD' (Asia/Colombo calendar date); `IsoLocal` 'YYYY-MM-DDTHH:mm:ss+05:30'.

export type Minor = number;
export type Bps = number;
export type Pct = number;
export type YmdString = string;
export type IsoLocal = string;
export type Lang = 'en' | 'si' | 'ta';
export type L10n = Record<Lang, string>;
export type ContractId = 'wadiah' | 'qard' | 'mudaraba' | 'murabaha' | 'ijara' | 'diminishingMusharaka' | 'wakala' | 'tijara';
export type RailId = 'AMANA_INTERNAL' | 'CEFTS' | 'SLIPS' | 'RTGS' | 'LANKAQR' | 'CARD_POS' | 'CARD_ATM' | 'BILL' | 'STANDING' | 'BANK';
export type TxnStatus = 'completed' | 'pending' | 'held' | 'failed';
export type TxnCategory = 'income' | 'groceries' | 'bills' | 'health' | 'transport' | 'education' | 'financing' | 'giving' | 'transfer' | 'dining' | 'shopping' | 'cash' | 'savings' | 'fees' | 'profit';
export type InstalmentState = 'paid' | 'due' | 'overdue' | 'upcoming';

export interface Contract {
  id: ContractId;
  name: L10n;
  meaning: L10n;
  appliesTo: string[];
  /** Exactly two sentences in English; si/ta are drafts that need native review. */
  explainer: L10n;
}

export interface User {
  id: string; firstName: string; fullName: string; initials: string;
  dateOfBirth: YmdString; age: number; occupation: string; city: string; address: string;
  email: string; mobile: string; username: 'demo'; password: 'demo1234'; otp: '123456';
  lastLoginAt: IsoLocal; customerSince: YmdString; segment: string; preferredLanguage: Lang;
  preferences: {
    language: Lang; theme: 'system' | 'light' | 'dark'; textScale: number; reducedMotion: boolean; hideBalances: boolean; biometricEnabled: boolean; hijriDates: boolean;
    quietWindow: { enabled: boolean; minutesAround: number; prayers: PrayerName[]; city: string; exceptions: string[] };
    giving: { roundUp: RoundUpSettings & { paused: boolean } };
    ramadanMode: { enabled: boolean };
  };
}
export type PrayerName = 'fajr' | 'dhuhr' | 'asr' | 'maghrib' | 'isha';
export interface RoundUpSettings { enabled: boolean; incrementMinor: Minor; monthlyCapMinor: Minor; potId: string }

export interface TermInvestmentTerms {
  principalMinor: Minor; tenorMonths: number; openedOn: YmdString; maturityDate: YmdString;
  ratio: { customerPct: Pct; bankPct: Pct }; profitPayout: 'at_maturity' | 'monthly'; autoRenew: boolean; certificateNo: string;
  /** Past announcements only. There is deliberately no forward-looking figure. */
  announcedRatesPast: { month: string; annualisedRateBps: Bps; announcedOn: YmdString; basis: string }[];
  indicativeNote: string; earlyWithdrawalText: string;
}
export interface Account {
  id: string; type: 'savings' | 'current' | 'term_investment'; name: string; number: string; branch: string; currency: 'LKR';
  contractIds: ContractId[]; status: 'active'; openedOn: YmdString;
  openingBalanceMinor: Minor; openingDate: YmdString;
  /** Ledger balance = opening + sum of completed transactions. */
  balanceMinor: Minor; holdsMinor: Minor; /** balance - holds */ availableMinor: Minor;
  /** Sum of pot balances (savings only; money stays inside the account). */ potsTotalMinor: Minor;
  /** available - potsTotal */ freeToSpendMinor: Minor;
  profitSharing: { customerPct: Pct; bankPct: Pct; label: string } | null;
  minimumBalanceMinor: Minor; salaryAccount: boolean; private: boolean;
  term?: TermInvestmentTerms;
}

export interface Merchant { name: string; city: string; mcc: string; qrId: string | null }
export interface Counterparty { name: string; bank?: string; account?: string; merchant?: Merchant; charityId?: string }
export interface TxnMeta {
  payeeId?: string; billAccountId?: string; merchant?: Merchant; potId?: string; charityId?: string; roundUpMinor?: Minor;
  financingId?: string; instalmentNo?: number; parentTxnId?: string; counterTxnId?: string; failureReason?: string;
  holdExpiresAt?: IsoLocal; note?: string; purpose?: string; profitMonth?: string;
}
export interface Transaction {
  id: string; accountId: string; postedAt: IsoLocal; valueDate: YmdString; direction: 'debit' | 'credit';
  /** Signed: negative = money out. Non-zero integer. */ amount: Minor; currency: 'LKR';
  description: string; counterparty: Counterparty | null; category: TxnCategory; rail: RailId; reference: string;
  status: TxnStatus; /** Null unless status === 'completed'. */ balanceAfter: Minor | null; tags: string[]; meta: TxnMeta;
}

export interface PotLedgerEntry { id: string; potId: string; at: IsoLocal; amount: Minor; kind: 'initial' | 'contribution' | 'topup' | 'roundup' | 'payout'; txnId: string | null; note: string | null; balanceAfter: Minor }
export interface PlanPoint { month: string; planMinor: Minor; /** null for months that have not happened yet */ actualMinor: Minor | null }
export interface Pot {
  id: string; accountId: string; name: string; kind: 'goal' | 'dated' | 'buffer' | 'giving'; contractIds: ContractId[];
  targetMinor: Minor | null; targetDate: YmdString | null; monthlyPlanMinor: Minor; contributionDay: number; startMonth: string;
  balanceMinor: Minor; includedNote?: string; planSeries: PlanPoint[] | null; ledger: PotLedgerEntry[];
}

export interface ProfitStatement {
  id: string; accountId: string; month: string; periodStart: YmdString; periodEnd: YmdString; days: number;
  openingBalanceMinor: Minor; closingBalanceMinor: Minor; dailyBalanceSumMinor: Minor; avgDailyBalanceMinor: Minor;
  poolGrossRateBps: Bps; customerRatioPct: Pct; bankRatioPct: Pct; effectiveCustomerRateBps: number;
  profitMinor: Minor; creditedOn: YmdString; txnId: string; announcedOn: YmdString; note: string;
}
export interface AnnouncedRate { accountType: 'savings'; month: string; poolGrossRateBps: Bps; customerRatioPct: Pct; bankRatioPct: Pct; announcedOn: YmdString; label: 'demo' }
export interface TermRatioRow { tenor: string; customer: Pct; bank: Pct; source: string }

export interface Payee { id: string; name: string; nickname: string; bankName: string; branch: string; accountNumber: string; isAmana: boolean; favourite: boolean; addedOn: YmdString }
export interface Rail { id: RailId; name: string; feeMinor: Minor; minMinor: Minor; maxMinor: Minor; arrival: string; cutoff: string | null; note: string }
export interface Biller { id: string; name: string; short: string; category: string; referenceLabel: string; referenceHint: string }
export interface BillAccount { id: string; billerId: string; nickname: string; reference: string; typicalAmountMinor: Minor; dueDay: number }
export interface Scheduled {
  id: string; name: string; kind: 'financing' | 'transfer' | 'pot' | 'bill'; fromAccountId: string;
  to: { type: 'financing' | 'account' | 'pot' | 'billAccount' | 'payee'; id: string };
  amountMinor: Minor; amountIsVariable: boolean; frequency: 'monthly'; dayOfMonth: number; nextRunOn: YmdString; status: 'active' | 'paused';
  lastRun: { txnId: string | null; date: YmdString; status: TxnStatus } | null; note?: string;
}
export interface Card {
  id: string; kind: 'debit'; network: 'Visa'; productName: string; last4: string; holderName: string; expiry: string; accountId: string;
  status: 'active' | 'frozen'; frozen: boolean; controls: { online: boolean; overseas: boolean; contactless: boolean; atm: boolean };
  limits: { atmDailyBankMaxMinor: Minor; posDailyBankMaxMinor: Minor; atmDailyUserMinor: Minor; posDailyUserMinor: Minor; atmSpentTodayMinor: Minor; posSpentTodayMinor: Minor };
  hotline: string; onlineEnableNote: string; issuedOn: YmdString; note: string;
}

interface FinancingBase { id: string; name: string; contractIds: ContractId[]; status: 'active'; accountId: string; disclaimer: L10n }
export interface DmRow {
  no: number; dueDate: YmdString; bankUnitsBefore: number; rentMinor: Minor; unitsBought: number; buyoutMinor: Minor; instalmentMinor: Minor;
  bankUnitsAfter: number; customerUnitsAfter: number; customerShareBpsAfter: Bps; bankShareBpsAfter: Bps;
  state: InstalmentState; paidOn: YmdString | null; txnId: string | null;
}
export interface DiminishingMusharaka extends FinancingBase {
  type: 'diminishing_musharaka';
  property: { description: string; valueMinor: Minor; totalUnits: number; unitMinor: Minor };
  startedOn: YmdString; termMonths: 240; rentRateBps: Bps; rentRateLabel: string; dueDay: number;
  initial: { customerUnits: number; bankUnits: number; customerShareBps: Bps; bankShareBps: Bps };
  current: { instalmentsPaid: number; bankUnits: number; customerUnits: number; customerShareBps: Bps; bankShareBps: Bps; paidRentMinor: Minor; paidBuyoutMinor: Minor; nextDueNo: number; nextDueDate: YmdString; nextInstalmentMinor: Minor; nextRentMinor: Minor; nextBuyoutMinor: Minor };
  targetInstalmentMinor: Minor; scheduleNote: string; earlySettlementText: string; schedule: DmRow[];
}
export interface MurabahaRow { no: number; dueDate: YmdString; amountMinor: Minor; costPortionMinor: Minor; profitPortionMinor: Minor; state: InstalmentState; paidOn: YmdString | null; txnId: string | null; failedTxnId: string | null }
export interface Murabaha extends FinancingBase {
  type: 'murabaha'; asset: { description: string; supplier: string };
  costPriceMinor: Minor; profitMarginMinor: Minor; /** = cost + margin */ sellingPriceMinor: Minor; instalmentCount: number; instalmentMinor: Minor;
  startedOn: YmdString; dueDay: number; paidCount: number; paidMinor: Minor; remainingMinor: Minor; overdueCount: number;
  contractText: L10n; schedule: MurabahaRow[];
}
export interface IjaraRow { no: number; dueDate: YmdString; rentalMinor: Minor; state: InstalmentState; paidOn: YmdString | null; txnId: string | null }
export interface Ijara extends FinancingBase {
  type: 'ijara'; asset: { description: string; supplier: string }; assetCostMinor: Minor; rentalMinor: Minor; termMonths: number; startedOn: YmdString; dueDay: number;
  paidCount: number; paidMinor: Minor; remainingMinor: Minor; ownershipAtEnd: string; schedule: IjaraRow[];
}
export type Financing = DiminishingMusharaka | Murabaha | Ijara;

export interface Charity { id: string; name: string; cause: string; description: string; zakatEligible: boolean; registration: { status: 'demo'; label: 'demo'; note: string } }
export interface NisabBasis { milligrams: number; pricePerGramMinor: Minor; nisabMinor: Minor; explainer: { en: string } }
export interface ZakatAssetSuggestion { id: string; kind: 'asset' | 'liability'; label: string; sourceAccountId: string | null; valueMinor: Minor; milligrams?: number; readWithConsent: boolean; editable: boolean; note?: string }
export interface Zakat {
  nisab: { gold: NisabBasis; silver: NisabBasis; priceDate: YmdString; source: 'demo'; sourceNote: string; defaultBasis: 'gold' | 'silver'; ratePermille: 25 };
  zakatDate: { hijriMonth: number; hijriDay: number; label: string; nextGregorianApprox: YmdString; daysAway: number; note: string };
  lastPayment: { paidOn: YmdString; hijriLabel: string; zakatDateGregorian: YmdString; receiptNo: string; totalMinor: Minor; basis: 'gold' | 'silver'; netZakatableMinor: Minor; recipients: { charityId: string; amountMinor: Minor }[]; note: string; aqad: string };
  assetSuggestions: ZakatAssetSuggestion[]; disclaimer: string;
}

export interface AppNotification {
  id: string; kind: 'payment' | 'reminder' | 'security' | 'financing' | 'profit'; title: string; body: string;
  createdAt: IsoLocal; deliveredAt: IsoLocal; read: boolean; severity: 'info' | 'warning' | 'high';
  /** Fraud and security alerts: true, and never delayed by the quiet window. */ alwaysDeliver: boolean;
  quiet: { inWindow: boolean; prayer: PrayerName | null; delayed: boolean; reason?: string };
  link: { screen: string; id?: string } | null;
}
export interface Device { id: string; name: string; platform: 'android' | 'ios' | 'web'; kind: 'mobile' | 'browser'; lastActiveAt: IsoLocal; location: string; trusted: boolean; biometric: boolean; current: boolean; addedOn: YmdString; revokedOn?: YmdString }
export interface LimitSet { perTxnMaxMinor: Minor; dailyMaxMinor: Minor; dailyUserMinor: Minor; usedTodayMinor: Minor; note?: string }
export interface Limits { ownAccount: LimitSet; amana: LimitSet; otherBank: LimitSet; bills: LimitSet; lankaQr: LimitSet; card: { atmDailyMaxMinor: Minor; posDailyMaxMinor: Minor } }
export interface Branch { id: string; kind: 'branch' | 'atm' | 'cdm'; name: string; address: string; city: string; lat: number; lng: number; hours: string; services: string[]; source: 'public' | 'demo'; note?: string }
export interface Faq { id: string; category: string; q: L10n; a: L10n }

export interface MockData {
  notice: string; translationNote: string; shariahDisclaimer: L10n; schemaVersion: 1;
  /** UTC instant of "now": 2026-12-24T04:00:00Z. */ now: string; nowLocal: IsoLocal; timezone: 'Asia/Colombo'; currency: 'LKR';
  calendar: { today: YmdString; hijriApprox: string; hijriNote: string; ramadanStartApprox: YmdString; daysToRamadan: number; ledgerWindowStart: YmdString; prayerTimes: { city: string; label: string } & Record<PrayerName, string> };
  user: User; accounts: Account[]; contracts: Record<ContractId, Contract>; pots: Pot[];
  profitHistory: ProfitStatement[]; announcedRates: AnnouncedRate[]; termInvestmentRatios: TermRatioRow[];
  /** Newest first. */ transactions: Transaction[];
  payees: Payee[]; banks: string[]; purposes: string[]; rails: Rail[]; billers: Biller[]; billAccounts: BillAccount[]; scheduled: Scheduled[];
  cards: Card[]; financing: Financing[]; charities: Charity[]; zakat: Zakat; notifications: AppNotification[]; devices: Device[]; limits: Limits; branches: Branch[];
  help: { contacts: { callCentre: string; callCentreHours: string; whatsapp: string; cardHotline: string; ombudsmanNote: string; note: string }; faqs: Faq[] };
}
