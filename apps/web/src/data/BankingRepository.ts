// The ONLY way screens read or change banking data. See docs/architecture.md for how to back it with a real service.
import type {
  Account, AppNotification, AttentionItem, AuthStep, Biller, BillAccount, BillAccountInput, BillLookup, Branch, Card, CardControlKey, CardLimitInput, Charity,
  Contract, ContractId, Device, EarlySettlementQuote, Financing, GivingEntry, GivingSettings, LimitSet, Limits, Meta, NotificationPrefs, Page, Payee, PayeeInput, PaymentRequest,
  Pot, PotInput, PotMoveInput, ProfitStatement, ProfitWorking, Rail, Receipt, Scheduled, ScheduledInput, Session, SpendingInsights, StatementDetail, StatementDoc,
  TermInvestmentView, TermQuote, TermQuoteRequest, TermRatioRow, AnnouncedRate, Transaction, TransferQuote, TransferResult, TxnQuery, User, UserPreferencesPatch,
  ZakatPayInput, ZakatPayment, ZakatSettings, Faq, RoundUpSettings,
} from '../domain/models';
import type { LimitKind } from '../domain/rules';

/** Knobs for demos and tests: latency, random failure, offline, and the "unknown result" state. */
export interface SimulationControls {
  /** [min, max] ms added to every call. Default [250, 700]. */
  latencyMs: [number, number];
  /** 0..1 chance that a READ fails with a retryable error. Writes never fail randomly (use failNext). */
  failureRate: number;
  /** All calls fail with NETWORK until set back to false. */
  offline: boolean;
  /** The next N calls fail with SERVER. */
  failNext: number;
  /** Force the outcome of the next authorised transfer. */
  nextTransferOutcome: null | 'unknown' | 'failed' | 'pending';
}

export type OtpResult = { ok: true; session: Session } | { ok: false; attemptsLeft: number; locked: boolean; message: string };

export interface BankingRepository {
  readonly sim: SimulationControls;
  /** Changes whenever data is mutated; the query layer refetches on change. */
  subscribe(listener: () => void): () => void;
  getVersion(): number;

  // ── Meta, content ────────────────────────────────────────────────────────────────────────────────
  getMeta(): Promise<Meta>;
  getContracts(): Promise<Record<ContractId, Contract>>;
  getHelp(): Promise<{ contacts: import('../domain/models').MockData['help']['contacts']; faqs: Faq[] }>;
  listBranches(): Promise<Branch[]>;
  /** What needs attention today: overdue and upcoming instalments, Zakat date, bills, Ramadan, pending transfers. */
  getAttention(): Promise<AttentionItem[]>;

  // ── Authentication (demo: demo / demo1234, OTP 123456) ──────────────────────────────────────────
  startSignIn(creds: { username: string; password: string }): Promise<AuthStep>;
  verifyOtp(challengeId: string, code: string): Promise<OtpResult>;
  signInWithBiometric(): Promise<Session>;
  signOut(): Promise<void>;
  getProfile(): Promise<User>;
  updatePreferences(patch: UserPreferencesPatch): Promise<User>;

  // ── Accounts, transactions, statements ──────────────────────────────────────────────────────────
  listAccounts(): Promise<Account[]>;
  getAccount(id: string): Promise<Account>;
  queryTransactions(q?: TxnQuery): Promise<Page<Transaction>>;
  getTransaction(id: string): Promise<Transaction>;
  getReceipt(transactionId: string): Promise<Receipt>;
  listStatements(accountId: string): Promise<StatementDoc[]>;
  getStatement(accountId: string, month: string): Promise<StatementDetail>;
  getSpendingInsights(range?: { from?: string; to?: string }): Promise<SpendingInsights>;

  // ── Profit (announced, never promised) ──────────────────────────────────────────────────────────
  listProfitStatements(accountId?: string): Promise<ProfitStatement[]>;
  getProfitStatement(id: string): Promise<ProfitStatement>;
  /** The "how this was worked out" view: statement + each day's closing balance + rates. */
  getProfitWorking(id: string): Promise<ProfitWorking>;
  listAnnouncedRates(): Promise<AnnouncedRate[]>;

  // ── Pots (sub-ledgers of savings; money stays in the account) ───────────────────────────────────
  listPots(): Promise<Pot[]>;
  getPot(id: string): Promise<Pot>;
  createPot(input: PotInput): Promise<Pot>;
  updatePot(id: string, patch: Partial<PotInput>): Promise<Pot>;
  addToPot(input: PotMoveInput): Promise<Pot>;
  releaseFromPot(input: PotMoveInput): Promise<Pot>;
  closePot(id: string): Promise<void>;

  // ── Term investments (Mudaraba) ─────────────────────────────────────────────────────────────────
  listTermInvestments(): Promise<TermInvestmentView[]>;
  getTermInvestment(accountId: string): Promise<TermInvestmentView>;
  listTermRatios(): Promise<TermRatioRow[]>;
  quoteTermInvestment(req: TermQuoteRequest): Promise<TermQuote>;
  openTermInvestment(req: TermQuoteRequest & { fromAccountId: string; autoRenew: boolean; profitPayout: 'at_maturity' | 'monthly'; idempotencyKey: string }): Promise<TermInvestmentView>;

  // ── Financing (Murabaha, Diminishing Musharaka, Ijara) ──────────────────────────────────────────
  listFinancing(): Promise<Financing[]>;
  getFinancing(id: string): Promise<Financing>;
  quoteEarlySettlement(id: string): Promise<EarlySettlementQuote>;

  // ── Payees, billers, bills ──────────────────────────────────────────────────────────────────────
  listPayees(): Promise<Payee[]>;
  getPayee(id: string): Promise<Payee>;
  createPayee(input: PayeeInput): Promise<Payee>;
  updatePayee(id: string, patch: Partial<PayeeInput>): Promise<Payee>;
  deletePayee(id: string): Promise<void>;
  listBanks(): Promise<string[]>;
  listPurposes(): Promise<string[]>;
  listBillers(): Promise<Biller[]>;
  listBillAccounts(): Promise<BillAccount[]>;
  lookupBill(billerId: string, reference: string): Promise<BillLookup>;
  createBillAccount(input: BillAccountInput): Promise<BillAccount>;
  deleteBillAccount(id: string): Promise<void>;

  // ── Scheduled (standing) payments ───────────────────────────────────────────────────────────────
  listScheduled(): Promise<Scheduled[]>;
  createScheduled(input: ScheduledInput): Promise<Scheduled>;
  updateScheduled(id: string, patch: Partial<ScheduledInput>): Promise<Scheduled>;
  deleteScheduled(id: string): Promise<void>;

  // ── Pay: quote → authorise → result (own, Amãna, other banks via CEFTS/SLIPS/RTGS, bills, LANKAQR, financing, charity) ──
  listRails(): Promise<Rail[]>;
  quoteTransfer(req: PaymentRequest): Promise<TransferQuote>;
  /** Idempotent on `idempotencyKey`: the same key returns the same result and never debits twice. */
  authoriseTransfer(input: { quoteId: string; otp?: string; idempotencyKey: string }): Promise<TransferResult>;
  /** For an `unknown` result: ask the (simulated) rail again. First check still unknown, second resolves. */
  checkTransferStatus(reference: string): Promise<TransferResult>;

  // ── Cards ───────────────────────────────────────────────────────────────────────────────────────
  listCards(): Promise<Card[]>;
  getCard(id: string): Promise<Card>;
  setCardControl(id: string, key: CardControlKey, value: boolean): Promise<Card>;
  setCardFrozen(id: string, frozen: boolean): Promise<Card>;
  setCardLimits(id: string, limits: CardLimitInput): Promise<Card>;

  // ── Zakat, giving ───────────────────────────────────────────────────────────────────────────────
  getZakatSettings(): Promise<ZakatSettings>;
  saveZakatSettings(patch: Partial<Pick<ZakatSettings, 'basis' | 'remindersOn' | 'reminderDaysBefore'>> & { items?: { id: string; included?: boolean; valueMinor?: number }[] }): Promise<ZakatSettings>;
  payZakat(input: ZakatPayInput & { idempotencyKey: string }): Promise<ZakatPayment>;
  listCharities(): Promise<Charity[]>;
  getGivingSettings(): Promise<GivingSettings>;
  updateRoundUp(patch: Partial<RoundUpSettings> & { paused?: boolean }): Promise<GivingSettings>;
  listGivingHistory(): Promise<GivingEntry[]>;

  // ── Notifications, devices, limits, settings ────────────────────────────────────────────────────
  listNotifications(): Promise<AppNotification[]>;
  markNotificationRead(id: string, read?: boolean): Promise<AppNotification>;
  markAllNotificationsRead(): Promise<void>;
  getNotificationPrefs(): Promise<NotificationPrefs>;
  updateNotificationPrefs(patch: Partial<NotificationPrefs>): Promise<NotificationPrefs>;
  listDevices(): Promise<Device[]>;
  revokeDevice(id: string): Promise<Device>;
  setDeviceTrusted(id: string, trusted: boolean): Promise<Device>;
  getLimits(): Promise<Limits>;
  setUserLimit(kind: LimitKind, dailyUserMinor: number): Promise<LimitSet>;

  // ── FURTHER METHODS ──────────────────────────────────────────────────────────────
  // Add new methods below this line only, with a comment saying which feature needed them.
  // accounts (Statements): requests for statements, certificates and letters, persisted with a status
  listDocumentRequests(accountId?: string): Promise<import('../domain/servicing').DocumentRequest[]>;
  requestDocument(input: import('../domain/servicing').DocumentRequestInput): Promise<import('../domain/servicing').DocumentRequest>;
  // cards: block (lost/stolen), simulated PIN change and details reveal (both need the demo one-time code)
  getCardService(cardId: string): Promise<import('../domain/servicing').CardService>;
  reportCardLost(cardId: string, reason: import('../domain/servicing').CardLostReason): Promise<import('../domain/servicing').CardService>;
  changeCardPin(cardId: string, input: { otp: string; newPin: string; confirmPin: string }): Promise<import('../domain/servicing').CardService>;
  revealCardDetails(cardId: string, otp: string): Promise<import('../domain/servicing').CardReveal>;
  // plan (Give): recurring gifts, simulated
  listRecurringGifts(): Promise<import('../domain/models').RecurringGift[]>;
  createRecurringGift(input: import('../domain/models').RecurringGiftInput): Promise<import('../domain/models').RecurringGift>;
  cancelRecurringGift(id: string): Promise<void>;
  /** me: self-service device rename (Devices page). */
  renameDevice(id: string, name: string): Promise<Device>;
}
