// In-memory implementation of BankingRepository over shared/mock-data.json.
// Mutates a private deep copy, keeps every SCHEMA.md invariant (balances, holds, pots, balanceAfter chain),
// adds latency and can simulate failure, offline and the "unknown result" state. Screens never import the JSON.
import raw from '../shared/mock-data.json';
import { addDays, addMonths, daysBetween, monthOf, nextOccurrence, ymdOf } from '../domain/dates';
import { cardSpentToday } from '../domain/cards';
import { hijriLabel, offsetFromAnchor } from '../domain/hijri';
import { formatMoney } from '../domain/money';
import { chooseRail, limitKindForRail, limitHeadroom, validatePayment, type LimitKind } from '../domain/rules';
import { illustrativeTermProfit } from '../domain/share';
import type {
  Account, AppNotification, AttentionItem, AuthStep, BillAccount, BillAccountInput, BillLookup, Card, CardControlKey, CardLimitInput, Charity, DailyBalance, Device,
  EarlySettlementQuote, Financing, GivingEntry, GivingSettings, LimitSet, Limits, Meta, MockData, NotificationPrefs, Page, Payee, PayeeInput, PaymentRequest,
  Pot, PotInput, PotMoveInput, ProfitStatement, ProfitWorking, Rail, RailId, Receipt, Scheduled, ScheduledInput, Session, SpendingInsights, StatementDetail, StatementDoc,
  TermInvestmentView, TermQuote, TermQuoteRequest, Transaction, TransferOutcome, TransferQuote, TransferResult, TxnQuery, User, UserPreferencesPatch,
  ZakatPayInput, ZakatPayment, ZakatSettings, RoundUpSettings, QuoteIssue,
} from '../domain/models';
import { RepoError } from './errors';
import type { BankingRepository, OtpResult, SimulationControls } from './BankingRepository';
import { ServicingState } from './servicing';
import type { CardLostReason, DocumentRequestInput } from '../domain/servicing';

export const SEED = raw as unknown as MockData;
export const UNKNOWN_RESULT_DEMO_AMOUNT_MINOR = 444444; // LKR 4,444.44 always ends in an unknown result
export const FAILING_DEMO_AMOUNT_MINOR = 666666; // LKR 6,666.66 is always declined by the receiving bank
const OTP_THRESHOLD_MINOR = 10000000; // LKR 100,000: OTP asked at authorise
const MAX_ATTEMPTS = 5;

export interface MockOptions { data?: MockData; latencyMs?: [number, number]; failureRate?: number; seed?: number; /** Share an existing controls object (used by the lazy wrapper so `sim` is available before the data loads). */ sim?: SimulationControls }
type Listener = () => void;
const clone = <T,>(v: T): T => structuredClone(v);
const mulberry32 = (a: number) => () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const pad = (n: number, w = 2) => String(n).padStart(w, '0');

export class MockBankingRepository implements BankingRepository {
  readonly sim: SimulationControls;
  private d: MockData;
  private version = 0;
  private listeners = new Set<Listener>();
  private rng: () => number;
  private tick = 0; // mock minutes elapsed since `now`
  private txnSeq: number;
  private refSeq = 327600;
  private quotes = new Map<string, TransferQuote>();
  private results = new Map<string, TransferResult>();
  private unknownChecks = new Map<string, { txnId: string; checks: number; outcome: 'completed' | 'failed' }>();
  private challenges = new Map<string, { attemptsLeft: number }>();
  private failedLogins = 0;
  private hijriOffset: number;
  private zakatItems: ZakatSettings['items'];
  private zakatBasis: 'gold' | 'silver';
  private zakatReminders = { on: true, days: 14 };
  private lastZakat: ZakatSettings['lastPayment'];
  private idSeq = 100;
  private zakatByKey = new Map<string, ZakatPayment>();
  private termByKey = new Map<string, string>();
  private servicing = new ServicingState({ nowLocal: () => this.nowLocal(), today: () => this.today(), changed: () => this.bump() });
  private recurringGifts: import('../domain/models').RecurringGift[] = [{ id: 'rg-1', charityId: 'ch-hope', charityName: 'Hope Orphan Home, Kalutara (demo)', amountMinor: 250000, dayOfMonth: 1, kind: 'sadaqah', nextRunOn: '2027-01-01', status: 'active' }];

  constructor(o: MockOptions = {}) {
    this.d = clone(o.data ?? SEED);
    this.sim = o.sim ?? { latencyMs: o.latencyMs ?? [250, 700], failureRate: o.failureRate ?? 0, offline: false, failNext: 0, nextTransferOutcome: null };
    this.rng = mulberry32(o.seed ?? 1448);
    this.txnSeq = Math.max(...this.d.transactions.map((t) => Number(t.id.slice(4)))) + 1;
    // The shared demo gives other-bank payments a per-payment limit equal to the RTGS minimum, so RTGS
    // only worked at exactly LKR 500,000. Keep CEFTS/SLIPS/RTGS rail rules and raise the user-facing limits so a real range exists.
    // The shared copy writes "Rs 395,000" in places; every figure in this app says LKR, so say it the same way here.
    const lkr = (x: string) => x.replace(/\bRs\.? ?(?=\d)/g, 'LKR ');
    for (const n of this.d.notifications) { n.title = lkr(n.title); n.body = lkr(n.body); }
    for (const r of this.d.rails) r.note = lkr(r.note);
    const ob = this.d.limits.otherBank;
    this.d.limits.otherBank = { ...ob, perTxnMaxMinor: Math.max(ob.perTxnMaxMinor, 500_000_000), dailyMaxMinor: Math.max(ob.dailyMaxMinor, 1_000_000_000), dailyUserMinor: Math.max(ob.dailyUserMinor, 200_000_000) };
    this.hijriOffset = offsetFromAnchor(this.d.calendar.today, this.d.calendar.hijriApprox);
    this.zakatItems = this.d.zakat.assetSuggestions.map((s) => ({ ...s, included: true }));
    this.zakatBasis = this.d.zakat.nisab.defaultBasis;
    this.lastZakat = clone(this.d.zakat.lastPayment);
  }

  // ── plumbing ───────────────────────────────────────────────────────────────────────────────────
  subscribe(l: Listener) { this.listeners.add(l); return () => { this.listeners.delete(l); }; }
  getVersion() { return this.version; }
  private bump() { this.version++; this.listeners.forEach((l) => l()); }
  private nowLocal(): string {
    const base = this.d.nowLocal; // 2026-12-24T09:30:00+05:30
    const mins = Number(base.slice(11, 13)) * 60 + Number(base.slice(14, 16)) + this.tick;
    return `${base.slice(0, 11)}${pad(Math.floor(mins / 60) % 24)}:${pad(mins % 60)}:${pad(Math.floor(this.rng() * 60))}+05:30`;
  }
  private today() { return this.d.calendar.today; }
  private async delay() {
    const [a, b] = this.sim.latencyMs;
    const ms = b <= 0 ? 0 : a + this.rng() * (b - a);
    if (ms > 0) await new Promise((r) => setTimeout(r, ms));
  }
  /** Every public method goes through here: latency, failure simulation, then ONE synchronous step on the data. */
  private async call<T>(fn: () => T, o: { write?: boolean } = {}): Promise<T> {
    await this.delay();
    if (this.sim.offline) throw new RepoError('NETWORK', 'You appear to be offline.', true);
    if (this.sim.failNext > 0) { this.sim.failNext--; throw new RepoError('SERVER', 'The service had a problem.', true); }
    if (!o.write && this.sim.failureRate > 0 && this.rng() < this.sim.failureRate) throw new RepoError('SERVER', 'The service had a problem.', true);
    const out = fn();
    if (o.write) this.bump();
    return clone(out);
  }
  private acc(id: string): Account { const a = this.d.accounts.find((x) => x.id === id); if (!a) throw new RepoError('NOT_FOUND', 'That account does not exist.'); return a; }
  private pot(id: string): Pot { const p = this.d.pots.find((x) => x.id === id); if (!p) throw new RepoError('NOT_FOUND', 'That pot does not exist.'); return p; }
  private fin(id: string): Financing { const f = this.d.financing.find((x) => x.id === id); if (!f) throw new RepoError('NOT_FOUND', 'That financing does not exist.'); return f; }
  private txn(id: string): Transaction { const t = this.d.transactions.find((x) => x.id === id); if (!t) throw new RepoError('NOT_FOUND', 'That transaction does not exist.'); return t; }
  private nextId(prefix: string) { return `${prefix}-${++this.idSeq}`; }

  // ── ledger maths (keeps SCHEMA.md invariants after every mutation) ─────────────────────────────
  private rechain(accountId: string) {
    const a = this.acc(accountId);
    let running = a.openingBalanceMinor;
    for (const t of this.d.transactions.filter((x) => x.accountId === accountId).reverse()) {
      if (t.status === 'completed') { running += t.amount; t.balanceAfter = running; } else t.balanceAfter = null;
    }
  }
  private recompute(accountId: string) {
    const a = this.acc(accountId);
    const mine = this.d.transactions.filter((t) => t.accountId === accountId);
    a.balanceMinor = a.openingBalanceMinor + mine.filter((t) => t.status === 'completed').reduce((s, t) => s + t.amount, 0);
    a.holdsMinor = mine.filter((t) => (t.status === 'pending' || t.status === 'held') && t.amount < 0).reduce((s, t) => s - t.amount, 0);
    a.availableMinor = a.balanceMinor - a.holdsMinor;
    a.potsTotalMinor = this.d.pots.filter((p) => p.accountId === accountId).reduce((s, p) => s + p.balanceMinor, 0);
    a.freeToSpendMinor = a.availableMinor - a.potsTotalMinor;
    if (a.term) a.term.principalMinor = a.balanceMinor;
    this.rechain(accountId);
  }
  /** Public so tests can assert the invariants hold after a sequence of operations. */
  snapshotForTests(): MockData { return clone(this.d); }
  verifyInvariants(): string[] {
    const bad: string[] = [];
    for (const a of this.d.accounts) {
      const mine = this.d.transactions.filter((t) => t.accountId === a.id);
      const bal = a.openingBalanceMinor + mine.filter((t) => t.status === 'completed').reduce((s, t) => s + t.amount, 0);
      if (bal !== a.balanceMinor) bad.push(`${a.id} balance ${a.balanceMinor} != ${bal}`);
      if (a.availableMinor !== a.balanceMinor - a.holdsMinor) bad.push(`${a.id} available`);
      if (a.freeToSpendMinor !== a.availableMinor - a.potsTotalMinor) bad.push(`${a.id} free`);
      if (a.freeToSpendMinor < 0) bad.push(`${a.id} free negative`);
    }
    for (const p of this.d.pots) if (p.balanceMinor !== p.ledger.reduce((s, e) => s + e.amount, 0)) bad.push(`${p.id} ledger`);
    return bad;
  }
  private post(t: Omit<Transaction, 'id' | 'valueDate' | 'currency' | 'direction' | 'balanceAfter' | 'tags' | 'reference'> & { reference?: string; tags?: string[] }): Transaction {
    const id = `txn-${pad(this.txnSeq++, 4)}`;
    const tx: Transaction = { ...t, id, valueDate: ymdOf(t.postedAt), currency: 'LKR', direction: t.amount < 0 ? 'debit' : 'credit', balanceAfter: null, tags: t.tags ?? [], reference: t.reference ?? `AM${this.today().slice(2).replace(/-/g, '')}${pad(this.refSeq++, 6)}` };
    this.d.transactions.unshift(tx);
    this.recompute(t.accountId);
    return tx;
  }
  private recomputeAll() { for (const a of this.d.accounts) this.recompute(a.id); }

  // ── meta and content ───────────────────────────────────────────────────────────────────────────
  getMeta(): Promise<Meta> {
    return this.call(() => ({
      now: this.d.now, nowLocal: this.d.nowLocal, today: this.today(), hijriLabel: hijriLabel(this.today(), this.hijriOffset), hijriOffsetDays: this.hijriOffset,
      ramadanStart: this.d.calendar.ramadanStartApprox, daysToRamadan: this.d.calendar.daysToRamadan, prayerTimes: { ...this.d.calendar.prayerTimes },
      notice: this.d.notice, translationNote: this.d.translationNote, shariahDisclaimer: this.d.shariahDisclaimer, currency: 'LKR' as const,
    }));
  }
  getContracts() { return this.call(() => this.d.contracts); }
  getHelp() { return this.call(() => this.d.help); }
  listBranches() { return this.call(() => this.d.branches); }

  getAttention(): Promise<AttentionItem[]> {
    return this.call(() => {
      const today = this.today();
      const items: AttentionItem[] = [];
      const mur = this.d.financing.find((f) => f.type === 'murabaha');
      if (mur && mur.type === 'murabaha') {
        for (const r of mur.schedule.filter((x) => x.state === 'overdue')) {
          const days = daysBetween(r.dueDate, today);
          items.push({ id: `att-mur-${r.no}`, kind: 'overdue', severity: 'high', title: `Instalment ${r.no} of ${mur.instalmentCount} is overdue`, detail: `${mur.name}. Collection failed on ${r.dueDate.slice(8)} Dec because the account held less than the instalment. No late fee.`, on: r.dueDate, daysAway: -days, amountMinor: r.amountMinor, contractId: 'murabaha', action: { label: 'Pay instalment', target: { name: 'financing', id: mur.id } } });
        }
      }
      const dm = this.d.financing.find((f) => f.type === 'diminishing_musharaka');
      if (dm && dm.type === 'diminishing_musharaka') {
        const c = dm.current;
        items.push({ id: 'att-dm', kind: 'instalment', severity: daysBetween(today, c.nextDueDate) <= 14 ? 'warning' : 'info', title: `Home Finance instalment ${c.nextDueNo}`, detail: 'Rent on the bank\u2019s remaining share plus a buy-out of units. The amount changes each month.', on: c.nextDueDate, daysAway: daysBetween(today, c.nextDueDate), amountMinor: c.nextInstalmentMinor, amountIsVariable: true, contractId: 'diminishingMusharaka', action: { label: 'View schedule', target: { name: 'financing', id: dm.id } } });
      }
      const z = this.d.zakat.zakatDate;
      items.push({ id: 'att-zakat', kind: 'zakat', severity: 'info', title: `Zakat date: ${z.label}`, detail: 'Work out what you owe, then decide. Nothing is debited for you.', on: z.nextGregorianApprox, daysAway: daysBetween(today, z.nextGregorianApprox), amountMinor: null, hijri: `${z.label} 1448 (approximate)`, action: { label: 'Open Zakat helper', target: { name: 'zakat' } } });
      const bills = this.d.billAccounts.map((b) => ({ b, on: nextOccurrence(b.dueDay, today) })).sort((x, y) => x.on.localeCompare(y.on))[0];
      if (bills) {
        const biller = this.d.billers.find((x) => x.id === bills.b.billerId);
        items.push({ id: `att-bill-${bills.b.id}`, kind: 'bill', severity: 'info', title: `${bills.b.nickname} bill`, detail: `${biller?.name ?? 'Biller'} \u00b7 usually about ${formatMoney(bills.b.typicalAmountMinor)}`, on: bills.on, daysAway: daysBetween(today, bills.on), amountMinor: bills.b.typicalAmountMinor, amountIsVariable: true, action: { label: 'Pay bill', target: { name: 'payBills', id: bills.b.id } } });
      }
      const pend = this.d.transactions.find((t) => t.status === 'pending' && t.category === 'transfer');
      if (pend) items.push({ id: `att-pend-${pend.id}`, kind: 'pending', severity: 'warning', title: 'A transfer is waiting for the receiving bank', detail: `${pend.description}. It is not confirmed as received yet.`, on: ymdOf(pend.postedAt), daysAway: 0, amountMinor: -pend.amount, action: { label: 'See transfer', target: { name: 'transaction', id: pend.id } } });
      items.push({ id: 'att-ramadan', kind: 'ramadan', severity: 'info', title: 'Ramadan begins', detail: 'Approximate: the start depends on moon sighting.', on: this.d.calendar.ramadanStartApprox, daysAway: daysBetween(today, this.d.calendar.ramadanStartApprox), amountMinor: null, action: null });
      const rank = { high: 0, warning: 1, info: 2 } as const;
      return items.sort((a, b) => rank[a.severity] - rank[b.severity] || (a.daysAway ?? 0) - (b.daysAway ?? 0));
    });
  }

  // ── authentication ─────────────────────────────────────────────────────────────────────────────
  startSignIn(c: { username: string; password: string }): Promise<AuthStep> {
    return this.call(() => {
      if (this.failedLogins >= MAX_ATTEMPTS) throw new RepoError('LOCKED', 'Too many attempts. For this demo, reload the page to unlock.');
      if (c.username.trim().toLowerCase() === this.d.user.username && c.password === this.d.user.password) {
        this.failedLogins = 0;
        const challengeId = this.nextId('otp');
        this.challenges.set(challengeId, { attemptsLeft: 3 });
        return { status: 'otp', challengeId, maskedMobile: `${this.d.user.mobile.slice(0, 4)} \u2022\u2022\u2022 \u2022\u2022${this.d.user.mobile.slice(-2)}`, attemptsLeft: 3 } as AuthStep;
      }
      this.failedLogins++;
      const left = MAX_ATTEMPTS - this.failedLogins;
      return { status: 'failed', attemptsLeft: left, locked: left <= 0, message: left > 0 ? `That username and password do not match. ${left} ${left === 1 ? 'attempt' : 'attempts'} left.` : 'Too many attempts. Sign-in is locked for this demo until you reload.' } as AuthStep;
    });
  }
  private session(methods: Session['methods']): Session {
    const u = this.d.user;
    return { userId: u.id, firstName: u.firstName, initials: u.initials, fullName: u.fullName, signedInAt: this.d.nowLocal, methods };
  }
  verifyOtp(challengeId: string, code: string): Promise<OtpResult> {
    return this.call(() => {
      const ch = this.challenges.get(challengeId);
      if (!ch) throw new RepoError('AUTH', 'That sign-in step expired. Start again.');
      if (code.replace(/\s/g, '') === this.d.user.otp) { this.challenges.delete(challengeId); return { ok: true, session: this.session(['password', 'otp']) } as OtpResult; }
      ch.attemptsLeft--;
      if (ch.attemptsLeft <= 0) this.challenges.delete(challengeId);
      return { ok: false, attemptsLeft: Math.max(0, ch.attemptsLeft), locked: ch.attemptsLeft <= 0, message: ch.attemptsLeft > 0 ? `That code is not right. ${ch.attemptsLeft} ${ch.attemptsLeft === 1 ? 'attempt' : 'attempts'} left.` : 'Too many wrong codes. Go back and sign in again.' } as OtpResult;
    });
  }
  signInWithBiometric(): Promise<Session> { return this.call(() => this.session(['biometric'])); }
  signOut() { return this.call(() => undefined); }
  getProfile(): Promise<User> { return this.call(() => this.d.user); }
  updatePreferences(p: UserPreferencesPatch): Promise<User> {
    return this.call(() => {
      const pr = this.d.user.preferences;
      if (p.hijriDates !== undefined) pr.hijriDates = p.hijriDates;
      if (p.biometricEnabled !== undefined) pr.biometricEnabled = p.biometricEnabled;
      if (p.ramadanMode) pr.ramadanMode = { ...pr.ramadanMode, ...p.ramadanMode };
      if (p.quietWindow) pr.quietWindow = { ...pr.quietWindow, ...p.quietWindow };
      return this.d.user;
    }, { write: true });
  }

  // ── accounts and transactions ──────────────────────────────────────────────────────────────────
  listAccounts() { return this.call(() => this.d.accounts); }
  getAccount(id: string) { return this.call(() => this.acc(id)); }
  queryTransactions(q: TxnQuery = {}): Promise<Page<Transaction>> {
    return this.call(() => {
      let rows = this.d.transactions.filter((t) => this.matches(t, q));
      if (q.sort === 'oldest') rows = [...rows].reverse();
      if (q.sort === 'largest') rows = [...rows].sort((a, b) => Math.abs(b.amount) - Math.abs(a.amount));
      const start = Number(q.cursor ?? 0) || 0, limit = q.limit ?? 25;
      const items = rows.slice(start, start + limit);
      return { items, total: rows.length, nextCursor: start + limit < rows.length ? String(start + limit) : null };
    });
  }
  private matches(t: Transaction, q: TxnQuery): boolean {
    if (q.accountId && t.accountId !== q.accountId) return false;
    if (q.direction && t.direction !== q.direction) return false;
    if (q.status?.length && !q.status.includes(t.status)) return false;
    if (q.categories?.length && !q.categories.includes(t.category)) return false;
    if (q.rails?.length && !q.rails.includes(t.rail)) return false;
    if (q.potId && t.meta.potId !== q.potId) return false;
    if (q.from && t.valueDate < q.from) return false;
    if (q.to && t.valueDate > q.to) return false;
    const abs = Math.abs(t.amount);
    if (q.minMinor != null && abs < q.minMinor) return false;
    if (q.maxMinor != null && abs > q.maxMinor) return false;
    if (q.search?.trim()) {
      const s = q.search.trim().toLowerCase();
      const hay = `${t.description} ${t.counterparty?.name ?? ''} ${t.reference} ${t.category} ${formatMoney(Math.abs(t.amount), { currency: false })} ${t.meta.note ?? ''}`.toLowerCase();
      if (!hay.includes(s)) return false;
    }
    return true;
  }
  getTransaction(id: string) { return this.call(() => this.txn(id)); }
  getReceipt(id: string): Promise<Receipt> {
    return this.call(() => {
      const t = this.txn(id);
      const fee = this.d.transactions.find((x) => x.meta.parentTxnId === id) ?? null;
      const counter = t.meta.counterTxnId ? this.txn(t.meta.counterTxnId) : null;
      const potName = t.meta.potId ? this.pot(t.meta.potId).name : null;
      const shareable = `${t.description} \u00b7 ${formatMoney(Math.abs(t.amount))} \u00b7 ${t.valueDate} \u00b7 Ref ${t.reference}. Unofficial concept, demo data.`;
      return { transaction: t, account: this.acc(t.accountId), fee, counterTransaction: counter, potName, shareable };
    });
  }
  listStatements(accountId: string): Promise<StatementDoc[]> {
    return this.call(() => this.statementDocs(accountId));
  }
  private statementDocs(accountId: string): StatementDoc[] {
    const a = this.acc(accountId);
    const months = [...new Set(this.d.transactions.filter((t) => t.accountId === accountId).map((t) => monthOf(t.valueDate)))].sort().reverse();
    return months.map((month) => {
      const inMonth = this.d.transactions.filter((t) => t.accountId === accountId && t.status === 'completed' && monthOf(t.valueDate) === month);
      const before = this.d.transactions.filter((t) => t.accountId === accountId && t.status === 'completed' && monthOf(t.valueDate) < month);
      const opening = a.openingBalanceMinor + before.reduce((s, t) => s + t.amount, 0);
      const credits = inMonth.filter((t) => t.amount > 0).reduce((s, t) => s + t.amount, 0);
      const debits = inMonth.filter((t) => t.amount < 0).reduce((s, t) => s - t.amount, 0);
      const [y, m] = month.split('-').map(Number) as [number, number];
      const last = new Date(Date.UTC(y, m, 0)).getUTCDate();
      return { id: `st-${accountId}-${month}`, accountId, month, periodStart: `${month}-01`, periodEnd: month === monthOf(this.today()) ? this.today() : `${month}-${pad(last)}`, openingMinor: opening, closingMinor: opening + credits - debits, creditsMinor: credits, debitsMinor: debits, count: inMonth.length };
    });
  }
  getStatement(accountId: string, month: string): Promise<StatementDetail> {
    return this.call(() => {
      const doc = this.statementDocs(accountId).find((s) => s.month === month);
      if (!doc) throw new RepoError('NOT_FOUND', 'There is no statement for that month.');
      const transactions = this.d.transactions.filter((t) => t.accountId === accountId && monthOf(t.valueDate) === month && t.status === 'completed').reverse();
      return { ...doc, account: this.acc(accountId), transactions };
    });
  }
  getSpendingInsights(range: { from?: string; to?: string } = {}): Promise<SpendingInsights> {
    return this.call(() => {
      const from = range.from ?? this.d.calendar.ledgerWindowStart, to = range.to ?? this.today();
      const rows = this.d.transactions.filter((t) => t.status === 'completed' && t.valueDate >= from && t.valueDate <= to && !t.meta.counterTxnId);
      const spend = rows.filter((t) => t.amount < 0 && t.category !== 'savings');
      const byCat = new Map<string, { spentMinor: number; count: number }>();
      for (const t of spend) { const c = byCat.get(t.category) ?? { spentMinor: 0, count: 0 }; c.spentMinor -= t.amount; c.count++; byCat.set(t.category, c); }
      const byMonth = new Map<string, { spentMinor: number; receivedMinor: number }>();
      for (const t of rows) { const m = byMonth.get(monthOf(t.valueDate)) ?? { spentMinor: 0, receivedMinor: 0 }; if (t.amount < 0 && t.category !== 'savings') m.spentMinor -= t.amount; if (t.amount > 0) m.receivedMinor += t.amount; byMonth.set(monthOf(t.valueDate), m); }
      return {
        from, to, spentMinor: spend.reduce((s, t) => s - t.amount, 0), receivedMinor: rows.filter((t) => t.amount > 0).reduce((s, t) => s + t.amount, 0),
        byCategory: [...byCat.entries()].map(([category, v]) => ({ category: category as Transaction['category'], ...v })).sort((a, b) => b.spentMinor - a.spentMinor),
        byMonth: [...byMonth.entries()].sort(([a], [b]) => a.localeCompare(b)).map(([month, v]) => ({ month, ...v })),
        largest: [...spend].sort((a, b) => a.amount - b.amount).slice(0, 5),
      };
    });
  }

  // ── profit ─────────────────────────────────────────────────────────────────────────────────────
  listProfitStatements(accountId?: string) { return this.call(() => this.d.profitHistory.filter((p) => !accountId || p.accountId === accountId).sort((a, b) => b.month.localeCompare(a.month))); }
  getProfitStatement(id: string): Promise<ProfitStatement> { return this.call(() => { const p = this.d.profitHistory.find((x) => x.id === id); if (!p) throw new RepoError('NOT_FOUND', 'That profit statement does not exist.'); return p; }); }
  getProfitWorking(id: string): Promise<ProfitWorking> {
    return this.call(() => {
      const s = this.d.profitHistory.find((x) => x.id === id);
      if (!s) throw new RepoError('NOT_FOUND', 'That profit statement does not exist.');
      const a = this.acc(s.accountId);
      const done = this.d.transactions.filter((t) => t.accountId === s.accountId && t.status === 'completed').reverse();
      const daily: DailyBalance[] = [];
      for (let d = s.periodStart; d <= s.periodEnd; d = addDays(d, 1)) {
        const last = [...done].reverse().find((t) => t.valueDate <= d);
        daily.push({ date: d, closingMinor: last?.balanceAfter ?? a.openingBalanceMinor });
      }
      return { statement: s, daily, rate: { poolGrossRateBps: s.poolGrossRateBps, customerRatioPct: s.customerRatioPct, bankRatioPct: s.bankRatioPct, effectiveCustomerRateBps: s.effectiveCustomerRateBps } };
    });
  }
  listAnnouncedRates() { return this.call(() => this.d.announcedRates); }

  // ── pots ───────────────────────────────────────────────────────────────────────────────────────
  listPots() { return this.call(() => this.d.pots); }
  getPot(id: string) { return this.call(() => this.pot(id)); }
  createPot(i: PotInput): Promise<Pot> {
    return this.call(() => {
      if (!i.name.trim()) throw new RepoError('VALIDATION', 'Give the pot a name.', false, 'name');
      const pot: Pot = { id: this.nextId('pot'), accountId: 'acc-sav', name: i.name.trim(), kind: i.kind, contractIds: ['mudaraba'], targetMinor: i.targetMinor, targetDate: i.targetDate, monthlyPlanMinor: i.monthlyPlanMinor, contributionDay: i.contributionDay, startMonth: monthOf(this.today()), balanceMinor: 0, planSeries: null, ledger: [] };
      this.d.pots.push(pot); this.recompute('acc-sav'); return pot;
    }, { write: true });
  }
  updatePot(id: string, patch: Partial<PotInput>): Promise<Pot> {
    return this.call(() => { const p = this.pot(id); Object.assign(p, Object.fromEntries(Object.entries(patch).filter(([, v]) => v !== undefined))); return p; }, { write: true });
  }
  addToPot(i: PotMoveInput): Promise<Pot> {
    return this.call(() => {
      const p = this.pot(i.potId), a = this.acc(p.accountId);
      if (!Number.isSafeInteger(i.amountMinor) || i.amountMinor <= 0) throw new RepoError('VALIDATION', 'Enter an amount greater than zero.', false, 'amount');
      if (i.amountMinor > a.freeToSpendMinor) throw new RepoError('VALIDATION', `Only ${formatMoney(a.freeToSpendMinor)} is free to set aside. Money already in pots stays in pots.`, false, 'amount');
      p.balanceMinor += i.amountMinor;
      p.ledger.push({ id: this.nextId('pl'), potId: p.id, at: this.nowLocal(), amount: i.amountMinor, kind: 'topup', txnId: null, note: i.note ?? 'Set aside by you', balanceAfter: p.balanceMinor });
      this.recompute(a.id); return p;
    }, { write: true });
  }
  releaseFromPot(i: PotMoveInput): Promise<Pot> {
    return this.call(() => {
      const p = this.pot(i.potId);
      if (!Number.isSafeInteger(i.amountMinor) || i.amountMinor <= 0) throw new RepoError('VALIDATION', 'Enter an amount greater than zero.', false, 'amount');
      if (i.amountMinor > p.balanceMinor) throw new RepoError('VALIDATION', `This pot holds ${formatMoney(p.balanceMinor)}.`, false, 'amount');
      p.balanceMinor -= i.amountMinor;
      p.ledger.push({ id: this.nextId('pl'), potId: p.id, at: this.nowLocal(), amount: -i.amountMinor, kind: 'payout', txnId: null, note: i.note ?? 'Released to free balance', balanceAfter: p.balanceMinor });
      this.recompute(p.accountId); return p;
    }, { write: true });
  }
  closePot(id: string) {
    return this.call(() => {
      const p = this.pot(id);
      if (p.balanceMinor > 0) throw new RepoError('VALIDATION', 'Release the money in this pot before closing it.');
      this.d.pots = this.d.pots.filter((x) => x.id !== id); this.recompute(p.accountId);
    }, { write: true });
  }

  // ── term investments ───────────────────────────────────────────────────────────────────────────
  private termView(a: Account): TermInvestmentView {
    const t = a.term!;
    const total = Math.max(1, daysBetween(t.openedOn, t.maturityDate));
    return { account: a, daysToMaturity: Math.max(0, daysBetween(this.today(), t.maturityDate)), elapsedPct: Math.min(100, Math.max(0, Math.round((daysBetween(t.openedOn, this.today()) * 100) / total))) };
  }
  listTermInvestments() { return this.call(() => this.d.accounts.filter((a) => a.term).map((a) => this.termView(a))); }
  getTermInvestment(id: string) { return this.call(() => { const a = this.acc(id); if (!a.term) throw new RepoError('NOT_FOUND', 'That is not a term investment.'); return this.termView(a); }); }
  listTermRatios() { return this.call(() => this.d.termInvestmentRatios); }
  private termQuote(r: TermQuoteRequest): TermQuote {
    const row = this.d.termInvestmentRatios.find((x) => x.tenor === `${r.tenorMonths} months`);
    if (!row) throw new RepoError('VALIDATION', 'Choose one of the listed tenors.', false, 'tenor');
    if (!Number.isSafeInteger(r.principalMinor) || r.principalMinor < 10000000) throw new RepoError('VALIDATION', `The smallest term investment is ${formatMoney(10000000)} (demo).`, false, 'amount');
    const last = [...this.d.accounts.flatMap((a) => a.term?.announcedRatesPast ?? [])].sort((a, b) => b.month.localeCompare(a.month))[0];
    const rate = last?.annualisedRateBps ?? 0;
    const profit = illustrativeTermProfit(r.principalMinor, rate, r.tenorMonths);
    return {
      principalMinor: r.principalMinor, tenorMonths: r.tenorMonths, ratio: { customerPct: row.customer, bankPct: row.bank }, ratioSource: row.source,
      illustrative: { lastAnnouncedMonth: last?.month ?? '', lastAnnouncedRateBps: rate, profitMinor: profit, maturityMinor: r.principalMinor + profit, label: 'Illustrative only, using the last announced rate. Profit is announced, not guaranteed.' },
      maturityDate: addMonths(this.today(), r.tenorMonths), disclaimer: this.d.shariahDisclaimer.en,
    };
  }
  quoteTermInvestment(r: TermQuoteRequest) { return this.call(() => this.termQuote(r)); }
  openTermInvestment(r: TermQuoteRequest & { fromAccountId: string; autoRenew: boolean; profitPayout: 'at_maturity' | 'monthly'; idempotencyKey: string }): Promise<TermInvestmentView> {
    return this.call(() => {
      const existing = this.termByKey.get(r.idempotencyKey);
      if (existing) return this.termView(this.acc(existing));
      const q = this.termQuote(r); const from = this.acc(r.fromAccountId);
      if (r.principalMinor > from.freeToSpendMinor) throw new RepoError('VALIDATION', `Free to spend is ${formatMoney(from.freeToSpendMinor)}, which does not cover this placement.`, false, 'amount');
      const id = this.nextId('acc-ti');
      const at = this.nowLocal();
      const acct: Account = { id, type: 'term_investment', name: `Amãna Term Investment (${r.tenorMonths} months)`, number: `1100${pad(this.idSeq, 8)}`, branch: from.branch, currency: 'LKR', contractIds: ['mudaraba'], status: 'active', openedOn: this.today(), openingBalanceMinor: 0, openingDate: this.today(), balanceMinor: 0, holdsMinor: 0, availableMinor: 0, potsTotalMinor: 0, freeToSpendMinor: 0, profitSharing: { customerPct: q.ratio.customerPct, bankPct: q.ratio.bankPct, label: 'demo ratio' }, minimumBalanceMinor: 0, salaryAccount: false, private: false,
        term: { principalMinor: 0, tenorMonths: r.tenorMonths, openedOn: this.today(), maturityDate: q.maturityDate, ratio: q.ratio, profitPayout: r.profitPayout, autoRenew: r.autoRenew, certificateNo: `TI-2026-${pad(this.idSeq, 6)}`, announcedRatesPast: [], indicativeNote: 'Profit is announced, not guaranteed. No profit for this term is promised or projected.', earlyWithdrawalText: 'Demo wording, not the contract.' } };
      this.d.accounts.push(acct);
      const out = this.post({ accountId: from.id, postedAt: at, amount: -r.principalMinor, description: `Placed in ${acct.name}`, counterparty: { name: acct.name }, category: 'savings', rail: 'AMANA_INTERNAL', status: 'completed', meta: { note: 'Term investment placement' } });
      const inn = this.post({ accountId: id, postedAt: at, amount: r.principalMinor, description: 'Term investment placement', counterparty: { name: from.name }, category: 'savings', rail: 'AMANA_INTERNAL', status: 'completed', meta: { counterTxnId: out.id } });
      out.meta.counterTxnId = inn.id;
      this.termByKey.set(r.idempotencyKey, id);
      return this.termView(this.acc(id));
    }, { write: true });
  }

  // ── financing ──────────────────────────────────────────────────────────────────────────────────
  listFinancing() { return this.call(() => this.d.financing); }
  getFinancing(id: string) { return this.call(() => this.fin(id)); }
  quoteEarlySettlement(id: string): Promise<EarlySettlementQuote> {
    return this.call(() => {
      const f = this.fin(id);
      const outstanding = f.type === 'murabaha' ? f.remainingMinor : f.type === 'ijara' ? f.remainingMinor : f.current.bankUnits * f.property.unitMinor;
      const text = f.type === 'murabaha' ? f.contractText.en : f.type === 'diminishing_musharaka' ? f.earlySettlementText : 'Ownership transfers at the end as agreed. Early closure terms are set by the lease contract (demo).';
      return { financingId: id, outstandingMinor: outstanding, rebateMinor: 0, payableMinor: outstanding, text, howToProceed: 'A rebate (ibra\u2019) is at the bank\u2019s discretion, not a right. To settle early, ask at a branch or call the centre. The portal does not close financing.' };
    });
  }

  // ── payees, billers ────────────────────────────────────────────────────────────────────────────
  listPayees() { return this.call(() => [...this.d.payees].sort((a, b) => Number(b.favourite) - Number(a.favourite) || a.name.localeCompare(b.name))); }
  getPayee(id: string): Promise<Payee> { return this.call(() => { const p = this.d.payees.find((x) => x.id === id); if (!p) throw new RepoError('NOT_FOUND', 'That payee does not exist.'); return p; }); }
  private validatePayee(i: Partial<PayeeInput>, full: boolean) {
    if ((full || i.name !== undefined) && !i.name?.trim()) throw new RepoError('VALIDATION', 'Enter the payee\u2019s name.', false, 'name');
    if ((full || i.nickname !== undefined) && !i.nickname?.trim()) throw new RepoError('VALIDATION', 'Give this payee a nickname so you can recognise them later.', false, 'nickname');
    if ((full || i.accountNumber !== undefined) && !/^\d{8,18}$/.test((i.accountNumber ?? '').replace(/\s/g, ''))) throw new RepoError('VALIDATION', 'Account numbers have 8 to 18 digits.', false, 'accountNumber');
    if ((full || i.bankName !== undefined) && !i.bankName?.trim()) throw new RepoError('VALIDATION', 'Choose the bank.', false, 'bankName');
  }
  createPayee(i: PayeeInput): Promise<Payee> {
    return this.call(() => {
      this.validatePayee(i, true);
      const acct = i.accountNumber.replace(/\s/g, '');
      if (this.d.payees.some((p) => p.accountNumber === acct && p.bankName === i.bankName)) throw new RepoError('CONFLICT', 'You already have a payee with that account.', false, 'accountNumber');
      const p: Payee = { id: this.nextId('pay'), name: i.name.trim(), nickname: i.nickname.trim(), bankName: i.bankName, branch: i.branch, accountNumber: acct, isAmana: i.bankName === 'Amãna Bank', favourite: !!i.favourite, addedOn: this.today() };
      this.d.payees.push(p); return p;
    }, { write: true });
  }
  updatePayee(id: string, patch: Partial<PayeeInput>): Promise<Payee> {
    return this.call(() => {
      const p = this.d.payees.find((x) => x.id === id); if (!p) throw new RepoError('NOT_FOUND', 'That payee does not exist.');
      this.validatePayee(patch, false);
      Object.assign(p, Object.fromEntries(Object.entries(patch).filter(([, v]) => v !== undefined)));
      p.isAmana = p.bankName === 'Amãna Bank'; return p;
    }, { write: true });
  }
  deletePayee(id: string) {
    return this.call(() => {
      if (!this.d.payees.some((p) => p.id === id)) throw new RepoError('NOT_FOUND', 'That payee does not exist.');
      if (this.d.scheduled.some((s) => s.to.type === 'payee' && s.to.id === id && s.status === 'active')) throw new RepoError('CONFLICT', 'An active scheduled payment uses this payee. Pause or delete it first.');
      this.d.payees = this.d.payees.filter((p) => p.id !== id);
    }, { write: true });
  }
  listBanks() { return this.call(() => this.d.banks); }
  listPurposes() { return this.call(() => this.d.purposes); }
  listBillers() { return this.call(() => this.d.billers); }
  listBillAccounts() { return this.call(() => this.d.billAccounts); }
  lookupBill(billerId: string, reference: string): Promise<BillLookup> {
    return this.call(() => {
      const b = this.d.billers.find((x) => x.id === billerId); if (!b) throw new RepoError('NOT_FOUND', 'That biller does not exist.');
      const ref = reference.replace(/\s/g, '');
      if (ref.length < 6) throw new RepoError('VALIDATION', `${b.referenceLabel} looks too short. ${b.referenceHint}`, false, 'reference');
      const saved = this.d.billAccounts.find((x) => x.billerId === billerId && x.reference === ref);
      const seed = [...ref].reduce((s, c) => s + c.charCodeAt(0), 0);
      return { billerId, reference: ref, accountHolder: saved?.nickname ?? `Account holder ${ref.slice(-3)} (demo)`, dueAmountMinor: saved?.typicalAmountMinor ?? 150000 + (seed % 90) * 10000, dueOn: nextOccurrence(saved?.dueDay ?? 1 + (seed % 27), this.today()), note: 'Amount from the biller (simulated). You can pay a different amount.' };
    });
  }
  createBillAccount(i: BillAccountInput): Promise<BillAccount> {
    return this.call(() => {
      if (!this.d.billers.some((b) => b.id === i.billerId)) throw new RepoError('NOT_FOUND', 'That biller does not exist.');
      if (!i.nickname.trim()) throw new RepoError('VALIDATION', 'Give this bill a nickname.', false, 'nickname');
      if (i.reference.replace(/\s/g, '').length < 6) throw new RepoError('VALIDATION', 'Check the reference number.', false, 'reference');
      const b: BillAccount = { id: this.nextId('bill'), billerId: i.billerId, nickname: i.nickname.trim(), reference: i.reference.replace(/\s/g, ''), typicalAmountMinor: i.typicalAmountMinor, dueDay: i.dueDay };
      this.d.billAccounts.push(b); return b;
    }, { write: true });
  }
  deleteBillAccount(id: string) {
    return this.call(() => {
      if (!this.d.billAccounts.some((b) => b.id === id)) throw new RepoError('NOT_FOUND', 'That bill does not exist.');
      if (this.d.scheduled.some((s) => s.to.type === 'billAccount' && s.to.id === id && s.status === 'active')) throw new RepoError('CONFLICT', 'An active scheduled payment pays this bill. Pause or delete it first.');
      this.d.billAccounts = this.d.billAccounts.filter((b) => b.id !== id);
    }, { write: true });
  }

  // ── scheduled ──────────────────────────────────────────────────────────────────────────────────
  listScheduled() { return this.call(() => [...this.d.scheduled].sort((a, b) => a.nextRunOn.localeCompare(b.nextRunOn))); }
  createScheduled(i: ScheduledInput): Promise<Scheduled> {
    return this.call(() => {
      if (!i.name.trim()) throw new RepoError('VALIDATION', 'Give this payment a name.', false, 'name');
      if (!Number.isSafeInteger(i.amountMinor) || i.amountMinor <= 0) throw new RepoError('VALIDATION', 'Enter an amount greater than zero.', false, 'amount');
      this.acc(i.fromAccountId);
      const s: Scheduled = { ...i, id: this.nextId('sch'), status: i.status ?? 'active', lastRun: null, nextRunOn: i.nextRunOn > this.today() ? i.nextRunOn : nextOccurrence(i.dayOfMonth, addDays(this.today(), 1)) };
      this.d.scheduled.push(s); return s;
    }, { write: true });
  }
  updateScheduled(id: string, patch: Partial<ScheduledInput>): Promise<Scheduled> {
    return this.call(() => {
      const s = this.d.scheduled.find((x) => x.id === id); if (!s) throw new RepoError('NOT_FOUND', 'That scheduled payment does not exist.');
      Object.assign(s, Object.fromEntries(Object.entries(patch).filter(([, v]) => v !== undefined)));
      if (patch.dayOfMonth && !patch.nextRunOn) s.nextRunOn = nextOccurrence(patch.dayOfMonth, addDays(this.today(), 1));
      return s;
    }, { write: true });
  }
  deleteScheduled(id: string) {
    return this.call(() => { if (!this.d.scheduled.some((s) => s.id === id)) throw new RepoError('NOT_FOUND', 'That scheduled payment does not exist.'); this.d.scheduled = this.d.scheduled.filter((s) => s.id !== id); }, { write: true });
  }

  // ── pay: quote → authorise → result ────────────────────────────────────────────────────────────
  listRails() { return this.call(() => this.d.rails); }
  private railOf(id: RailId): Rail { const r = this.d.rails.find((x) => x.id === id); if (!r) throw new RepoError('NOT_FOUND', 'Unknown rail.'); return r; }
  private resolveTarget(req: PaymentRequest): { recipient: TransferQuote['recipient']; railId: RailId; description: string; category: Transaction['category']; counterparty: Transaction['counterparty']; meta: Transaction['meta']; sameAccount: boolean; extraIssue?: QuoteIssue; notices: string[] } {
    const t = req.to; const notices: string[] = [];
    switch (t.type) {
      case 'ownAccount': { const a = this.acc(t.id); return { recipient: { name: a.name, bank: 'Amãna Bank', account: a.number, isAmana: true }, railId: 'AMANA_INTERNAL', description: `Transfer to ${a.name}`, category: 'transfer', counterparty: { name: a.name, bank: 'Amãna Bank', account: a.number }, meta: { purpose: req.purpose, note: req.note }, sameAccount: t.id === req.fromAccountId, notices }; }
      case 'payee': {
        const p = this.d.payees.find((x) => x.id === t.id); if (!p) throw new RepoError('NOT_FOUND', 'That payee does not exist.');
        const railId = req.rail ?? chooseRail(this.d.rails, { toAmana: p.isAmana, amountMinor: req.amountMinor });
        if (!this.d.transactions.some((x) => x.meta.payeeId === p.id && x.status === 'completed')) notices.push('First payment to this payee. Check the name and account number with them before you confirm.');
        return { recipient: { name: p.name, bank: p.bankName, account: p.accountNumber, isAmana: p.isAmana }, railId, description: `Transfer to ${p.nickname}`, category: 'transfer', counterparty: { name: p.name, bank: p.bankName, account: p.accountNumber }, meta: { payeeId: p.id, purpose: req.purpose, note: req.note }, sameAccount: false, notices };
      }
      case 'oneOff': { // Recipient not saved as a payee
        const acct = t.accountNumber.replace(/\s/g, ''); const toAmana = t.bankName === 'Am\u00e3na Bank';
        if (!t.name.trim()) throw new RepoError('VALIDATION', 'Enter the recipient\u2019s name.', false, 'to');
        if (!/^\d{8,18}$/.test(acct)) throw new RepoError('VALIDATION', 'Account numbers have 8 to 18 digits.', false, 'to');
        const railId = req.rail ?? chooseRail(this.d.rails, { toAmana, amountMinor: req.amountMinor });
        notices.push('New recipient, not saved. Check the name and account number with them before you confirm.');
        return { recipient: { name: t.name.trim(), bank: t.bankName, account: acct, isAmana: toAmana }, railId, description: `Transfer to ${t.name.trim()}`, category: 'transfer', counterparty: { name: t.name.trim(), bank: t.bankName, account: acct }, meta: { purpose: req.purpose, note: req.note }, sameAccount: false, notices };
      }
      case 'billAccount': { const b = this.d.billAccounts.find((x) => x.id === t.id); if (!b) throw new RepoError('NOT_FOUND', 'That bill does not exist.'); const bl = this.d.billers.find((x) => x.id === b.billerId)!; return { recipient: { name: `${bl.name} \u00b7 ${b.nickname}`, bank: bl.name, account: b.reference, isAmana: false }, railId: 'BILL', description: `${bl.short} \u00b7 ${b.nickname}`, category: 'bills', counterparty: { name: bl.name }, meta: { billAccountId: b.id }, sameAccount: false, notices }; }
      case 'biller': { const bl = this.d.billers.find((x) => x.id === t.id); if (!bl) throw new RepoError('NOT_FOUND', 'That biller does not exist.'); return { recipient: { name: bl.name, bank: bl.name, account: t.reference, isAmana: false }, railId: 'BILL', description: `${bl.short} bill`, category: 'bills', counterparty: { name: bl.name }, meta: {}, sameAccount: false, notices }; }
      case 'qr': return { recipient: { name: t.merchantName, bank: 'LANKAQR', account: t.qrId, isAmana: false }, railId: 'LANKAQR', description: `QR payment \u00b7 ${t.merchantName}`, category: 'shopping', counterparty: { name: t.merchantName, merchant: { name: t.merchantName, city: t.city, mcc: '5499', qrId: t.qrId } }, meta: { merchant: { name: t.merchantName, city: t.city, mcc: '5499', qrId: t.qrId } }, sameAccount: false, notices };
      case 'charity': { const c = this.d.charities.find((x) => x.id === t.id); if (!c) throw new RepoError('NOT_FOUND', 'That charity does not exist.'); notices.push('Demo charity. Illustrative, no real money moves.'); return { recipient: { name: c.name, bank: 'Amãna Bank', account: c.id, isAmana: true }, railId: 'AMANA_INTERNAL', description: `Donation \u00b7 ${c.name}`, category: 'giving', counterparty: { name: c.name, charityId: c.id }, meta: { charityId: c.id, purpose: req.purpose ?? 'Charity (Sadaqah)' }, sameAccount: false, notices }; }
      case 'financing': {
        const f = this.fin(t.id); let due: number | null = null; let no = t.instalmentNo;
        if (f.type === 'murabaha') { const r = f.schedule.find((x) => (no ? x.no === no : x.state === 'overdue' || x.state === 'due')); if (r) { no = r.no; due = r.amountMinor; } }
        if (f.type === 'ijara') { const r = f.schedule.find((x) => (no ? x.no === no : x.state !== 'paid')); if (r) { no = r.no; due = r.rentalMinor; } }
        if (f.type === 'diminishing_musharaka') { const r = f.schedule.find((x) => x.no === (no ?? f.current.nextDueNo)); if (r) { no = r.no; due = r.instalmentMinor; } }
        const extraIssue: QuoteIssue | undefined = due != null && req.amountMinor !== due ? { code: 'INVALID_AMOUNT', field: 'amount', message: `Instalment ${no} is ${formatMoney(due)}. Pay that amount.` } : undefined;
        return { recipient: { name: f.name, bank: 'Amãna Bank', account: f.id, isAmana: true }, railId: 'AMANA_INTERNAL', description: `${f.name} instalment ${no ?? ''}`.trim(), category: 'financing', counterparty: { name: f.name }, meta: { financingId: f.id, instalmentNo: no }, sameAccount: false, extraIssue, notices };
      }
    }
  }
  private buildQuote(req: PaymentRequest): TransferQuote {
    const from = this.acc(req.fromAccountId);
    if (from.type === 'term_investment') throw new RepoError('VALIDATION', 'Term investments cannot pay out before maturity.', false, 'from');
    const tgt = this.resolveTarget(req);
    const rail = this.railOf(req.rail ?? tgt.railId);
    const issues = validatePayment({ amountMinor: req.amountMinor, rail, limits: this.d.limits, availableMinor: from.availableMinor, minimumBalanceMinor: from.minimumBalanceMinor, balanceMinor: from.balanceMinor, sameAccount: tgt.sameAccount });
    if (tgt.extraIssue) issues.unshift(tgt.extraIssue);
    const notices = [...tgt.notices];
    const time = this.nowLocal().slice(11, 16);
    if (rail.cutoff && time > rail.cutoff) notices.push(`${rail.name} cut-off (${rail.cutoff}) has passed. It will go on the next business day.`);
    else if (rail.cutoff) notices.push(`${rail.name}: ${rail.arrival.toLowerCase()}, cut-off ${rail.cutoff}.`);
    const h = limitHeadroom(this.d.limits, limitKindForRail(rail.id));
    const total = req.amountMinor + rail.feeMinor;
    const quote: TransferQuote = {
      quoteId: this.nextId('q'), request: req, rail: rail.id, railName: rail.name, feeMinor: rail.feeMinor, totalDebitMinor: total, arrival: rail.arrival, recipient: tgt.recipient,
      balanceAfterMinor: from.balanceMinor - total, limit: { dailyUserMinor: this.d.limits[limitKindForRail(rail.id)].dailyUserMinor, usedTodayMinor: h.usedTodayMinor, remainingMinor: h.remainingMinor },
      issues, notices, expiresAt: this.nowLocalPlus(5), requiresOtp: req.amountMinor >= OTP_THRESHOLD_MINOR,
    };
    this.quotes.set(quote.quoteId, quote);
    return quote;
  }
  private nowLocalPlus(min: number): string { const n = this.nowLocal(); const m = Number(n.slice(11, 13)) * 60 + Number(n.slice(14, 16)) + min; return `${n.slice(0, 11)}${pad(Math.floor(m / 60) % 24)}:${pad(m % 60)}:00+05:30`; }
  quoteTransfer(req: PaymentRequest) { return this.call(() => this.buildQuote(req)); }
  authoriseTransfer(input: { quoteId: string; otp?: string; idempotencyKey: string }): Promise<TransferResult> {
    return this.call(() => {
      const prior = this.results.get(input.idempotencyKey);
      if (prior) return prior;
      const quote = this.quotes.get(input.quoteId);
      if (!quote) throw new RepoError('QUOTE_EXPIRED', 'This review has expired. Go back and review the payment again.');
      if (quote.requiresOtp && input.otp !== this.d.user.otp) throw new RepoError('AUTH', 'That code is not right. Check the code and try again. Nothing was sent.', false, 'otp');
      const fresh = this.buildQuote(quote.request); // balances and limits may have changed since review
      if (fresh.issues.length) throw new RepoError('VALIDATION', fresh.issues[0]!.message, false, fresh.issues[0]!.field);
      const res = this.execute(fresh, input.idempotencyKey);
      this.results.set(input.idempotencyKey, res);
      this.bump();
      return res;
    });
  }
  private execute(q: TransferQuote, key: string): TransferResult {
    const req = q.request; const tgt = this.resolveTarget(req); const at = this.nowLocal(); this.tick += 1;
    const forced = this.sim.nextTransferOutcome; this.sim.nextTransferOutcome = null;
    let outcome: TransferOutcome = forced ?? (req.amountMinor === UNKNOWN_RESULT_DEMO_AMOUNT_MINOR ? 'unknown' : req.amountMinor === FAILING_DEMO_AMOUNT_MINOR ? 'failed' : q.rail === 'SLIPS' || q.rail === 'RTGS' ? 'pending' : 'completed');
    if (q.rail === 'AMANA_INTERNAL' || q.rail === 'BILL' || q.rail === 'LANKAQR') if (outcome === 'unknown') outcome = 'pending';
    const ref = `${({ AMANA_INTERNAL: 'AM', CEFTS: 'CF', SLIPS: 'SL', RTGS: 'RT', LANKAQR: 'QR', BILL: 'BL' } as Record<string, string>)[q.rail] ?? 'AM'}${this.today().slice(2).replace(/-/g, '')}${pad(this.refSeq++, 6)}`;
    const base = { accountId: req.fromAccountId, postedAt: at, amount: -req.amountMinor, description: tgt.description, counterparty: tgt.counterparty, category: tgt.category, rail: q.rail, reference: ref, meta: { ...tgt.meta } as Transaction['meta'] };
    const mk = (message: string, tx: Transaction | null, fee: Transaction | null, o: TransferOutcome, extra: Partial<TransferResult> = {}): TransferResult => ({
      outcome: o, reference: ref, idempotencyKey: key, quote: q, transactionId: tx?.id ?? null, feeTransactionId: fee?.id ?? null, at, balanceAfterMinor: o === 'completed' ? this.acc(req.fromAccountId).balanceMinor : null, message, canCheckStatus: o === 'unknown' || o === 'pending', ...extra,
    });
    if (outcome === 'failed') {
      const reason = 'The receiving bank declined the payment. Your money did not move.';
      const tx = this.post({ ...base, status: 'failed', meta: { ...base.meta, failureReason: reason } });
      return mk(reason, tx, null, 'failed', { failureReason: reason, canCheckStatus: false });
    }
    const status = outcome === 'completed' ? 'completed' : 'pending';
    const note = outcome === 'unknown' ? 'Result not confirmed. Do not retry yet. Check the status here.' : outcome === 'pending' ? 'Waiting for the receiving bank to confirm. Money has left your available balance; you will see the result here.' : undefined;
    const tx = this.post({ ...base, status, meta: { ...base.meta, ...(note ? { note } : {}) } });
    let fee: Transaction | null = null;
    if (q.feeMinor > 0) fee = this.post({ accountId: req.fromAccountId, postedAt: at, amount: -q.feeMinor, description: `${q.railName} fee (demo)`, counterparty: null, category: 'fees', rail: q.rail, status, meta: { parentTxnId: tx.id } });
    // The other side of an own-account or Amãna-internal movement.
    if (req.to.type === 'ownAccount' && status === 'completed') { const c = this.post({ accountId: req.to.id, postedAt: at, amount: req.amountMinor, description: `Transfer from ${this.acc(req.fromAccountId).name}`, counterparty: { name: this.acc(req.fromAccountId).name }, category: 'transfer', rail: 'AMANA_INTERNAL', status: 'completed', meta: { counterTxnId: tx.id } }); tx.meta.counterTxnId = c.id; }
    if (req.to.type === 'financing' && status === 'completed') this.markInstalmentPaid(req.to.id, tx);
    // Used-today counters.
    const kind = limitKindForRail(q.rail); this.d.limits[kind].usedTodayMinor += req.amountMinor;
    if (outcome === 'unknown') this.unknownChecks.set(ref, { txnId: tx.id, checks: 0, outcome: 'completed' });
    if (outcome === 'pending') this.unknownChecks.set(ref, { txnId: tx.id, checks: 1, outcome: 'completed' });
    const msg = outcome === 'completed' ? 'Payment sent.' : outcome === 'pending' ? `Sent to ${q.railName}. ${q.arrival}. Not confirmed as received yet.` : 'Money has not been confirmed as moved. Do not retry yet.';
    return mk(msg, tx, fee, outcome);
  }
  private markInstalmentPaid(finId: string, tx: Transaction) {
    const f = this.fin(finId); const no = tx.meta.instalmentNo; if (!no) return;
    const paidOn = ymdOf(tx.postedAt);
    if (f.type === 'murabaha') {
      const r = f.schedule.find((x) => x.no === no); if (!r) return;
      r.state = 'paid'; r.paidOn = paidOn; r.txnId = tx.id;
      f.paidCount = f.schedule.filter((x) => x.state === 'paid').length; f.paidMinor = f.schedule.filter((x) => x.state === 'paid').reduce((s, x) => s + x.amountMinor, 0);
      f.remainingMinor = f.sellingPriceMinor - f.paidMinor; f.overdueCount = f.schedule.filter((x) => x.state === 'overdue').length;
      const next = f.schedule.find((x) => x.state === 'upcoming'); if (next && !f.schedule.some((x) => x.state === 'due')) next.state = 'due';
    } else if (f.type === 'ijara') {
      const r = f.schedule.find((x) => x.no === no); if (!r) return;
      r.state = 'paid'; r.paidOn = paidOn; r.txnId = tx.id;
      f.paidCount = f.schedule.filter((x) => x.state === 'paid').length; f.paidMinor = f.schedule.filter((x) => x.state === 'paid').reduce((s, x) => s + x.rentalMinor, 0); f.remainingMinor = f.schedule.reduce((s, x) => s + x.rentalMinor, 0) - f.paidMinor;
    } else {
      const r = f.schedule.find((x) => x.no === no); if (!r) return;
      r.state = 'paid'; r.paidOn = paidOn; r.txnId = tx.id;
      const nx = f.schedule.find((x) => x.no === no + 1);
      f.current.instalmentsPaid = f.schedule.filter((x) => x.state === 'paid').length; f.current.bankUnits = r.bankUnitsAfter; f.current.customerUnits = r.customerUnitsAfter; f.current.customerShareBps = r.customerShareBpsAfter; f.current.bankShareBps = r.bankShareBpsAfter;
      f.current.paidRentMinor += r.rentMinor; f.current.paidBuyoutMinor += r.buyoutMinor;
      if (nx) { f.current.nextDueNo = nx.no; f.current.nextDueDate = nx.dueDate; f.current.nextInstalmentMinor = nx.instalmentMinor; f.current.nextRentMinor = nx.rentMinor; f.current.nextBuyoutMinor = nx.buyoutMinor; }
    }
  }
  checkTransferStatus(reference: string): Promise<TransferResult> {
    return this.call(() => {
      const rec = [...this.results.values()].find((r) => r.reference === reference);
      const u = this.unknownChecks.get(reference);
      if (!rec || !u) throw new RepoError('NOT_FOUND', 'We could not find that payment.');
      u.checks++;
      if (u.checks < 2) return { ...rec, message: 'Still not confirmed. Money has not been confirmed as moved. Do not retry yet.' };
      const t = this.txn(u.txnId);
      if (t.status !== 'completed') {
        t.status = 'completed'; delete t.meta.note;
        const fee = this.d.transactions.find((x) => x.meta.parentTxnId === t.id); if (fee) fee.status = 'completed';
        this.recomputeAll();
        if (rec.quote.request.to.type === 'financing') this.markInstalmentPaid(rec.quote.request.to.id, t);
      }
      const done: TransferResult = { ...rec, outcome: 'completed', message: 'Confirmed. The payment has been received.', canCheckStatus: false, balanceAfterMinor: this.acc(rec.quote.request.fromAccountId).balanceMinor };
      this.results.set(rec.idempotencyKey, done); this.unknownChecks.delete(reference); return done;
    }, { write: true });
  }

  // ── cards ──────────────────────────────────────────────────────────────────────────────────────
  private card(id: string): Card { const c = this.d.cards.find((x) => x.id === id); if (!c) throw new RepoError('NOT_FOUND', 'That card does not exist.'); return c; }
  // accounts + cards servicing (data/servicing.ts)
  listDocumentRequests(accountId?: string) { return this.call(() => this.servicing.listDocuments(accountId)); }
  requestDocument(i: DocumentRequestInput) { return this.call(() => this.servicing.requestDocument(i, this.acc(i.accountId).name), { write: true }); }
  getCardService(cardId: string) { return this.call(() => { this.card(cardId); return this.servicing.getCardService(cardId); }); }
  reportCardLost(cardId: string, reason: CardLostReason) { return this.call(() => this.servicing.reportLost(this.card(cardId), reason), { write: true }); }
  changeCardPin(cardId: string, input: { otp: string; newPin: string; confirmPin: string }) { return this.call(() => this.servicing.changePin(this.card(cardId), input), { write: true }); }
  revealCardDetails(cardId: string, otp: string) { return this.call(() => this.servicing.reveal(this.card(cardId), otp)); }
  // Spent-today is derived from held, pending and today's card debits instead of the seed's 0.
  private withSpent(c: Card): Card { const sp = cardSpentToday(this.d.transactions, this.today()); return { ...c, limits: { ...c.limits, atmSpentTodayMinor: sp.atmMinor, posSpentTodayMinor: sp.posMinor } }; }
  listCards() { return this.call(() => this.d.cards.map((c) => this.withSpent(c))); }
  getCard(id: string) { return this.call(() => this.withSpent(this.card(id))); }
  setCardControl(id: string, key: CardControlKey, value: boolean) { return this.call(() => { const c = this.card(id); if (c.frozen) throw new RepoError('CONFLICT', 'Unfreeze the card first.'); c.controls[key] = value; return this.withSpent(c); }, { write: true }); }
  setCardFrozen(id: string, frozen: boolean) { return this.call(() => { const c = this.card(id); c.frozen = frozen; c.status = frozen ? 'frozen' : 'active'; return this.withSpent(c); }, { write: true }); }
  setCardLimits(id: string, l: CardLimitInput) {
    return this.call(() => {
      const c = this.card(id);
      if (l.atmDailyUserMinor != null) { if (l.atmDailyUserMinor < 0 || l.atmDailyUserMinor > c.limits.atmDailyBankMaxMinor) throw new RepoError('VALIDATION', `ATM limit can be up to ${formatMoney(c.limits.atmDailyBankMaxMinor)}.`, false, 'atm'); c.limits.atmDailyUserMinor = l.atmDailyUserMinor; }
      if (l.posDailyUserMinor != null) { if (l.posDailyUserMinor < 0 || l.posDailyUserMinor > c.limits.posDailyBankMaxMinor) throw new RepoError('VALIDATION', `Shop limit can be up to ${formatMoney(c.limits.posDailyBankMaxMinor)}.`, false, 'pos'); c.limits.posDailyUserMinor = l.posDailyUserMinor; }
      return this.withSpent(c);
    }, { write: true });
  }

  // ── zakat, giving ──────────────────────────────────────────────────────────────────────────────
  private zakatSettings(): ZakatSettings {
    return { basis: this.zakatBasis, items: this.zakatItems, remindersOn: this.zakatReminders.on, reminderDaysBefore: this.zakatReminders.days, nisab: this.d.zakat.nisab, zakatDate: this.d.zakat.zakatDate, lastPayment: this.lastZakat, disclaimer: this.d.zakat.disclaimer };
  }
  getZakatSettings() { return this.call(() => this.zakatSettings()); }
  saveZakatSettings(p: Parameters<BankingRepository['saveZakatSettings']>[0]) {
    return this.call(() => {
      if (p.basis) this.zakatBasis = p.basis;
      if (p.remindersOn !== undefined) this.zakatReminders.on = p.remindersOn;
      if (p.reminderDaysBefore !== undefined) this.zakatReminders.days = p.reminderDaysBefore;
      for (const it of p.items ?? []) { const x = this.zakatItems.find((i) => i.id === it.id); if (x) { if (it.included !== undefined) x.included = it.included; if (it.valueMinor !== undefined && x.editable) x.valueMinor = Math.max(0, it.valueMinor); } }
      return this.zakatSettings();
    }, { write: true });
  }
  payZakat(i: ZakatPayInput & { idempotencyKey: string }): Promise<ZakatPayment> {
    return this.call(() => {
      const prior = this.zakatByKey.get(i.idempotencyKey); if (prior) return prior;
      const total = i.allocations.reduce((s, a) => s + a.amountMinor, 0);
      if (!i.allocations.length || total <= 0) throw new RepoError('VALIDATION', 'Choose at least one recipient and an amount.');
      for (const a of i.allocations) { const c = this.d.charities.find((x) => x.id === a.charityId); if (!c) throw new RepoError('NOT_FOUND', 'Unknown charity.'); if (!c.zakatEligible) throw new RepoError('VALIDATION', `${c.name} is not eligible to receive Zakat.`); if (a.amountMinor <= 0) throw new RepoError('VALIDATION', 'Each amount must be greater than zero.'); }
      const from = this.acc(i.fromAccountId);
      if (total > from.freeToSpendMinor && total > from.availableMinor) throw new RepoError('VALIDATION', `Available balance is ${formatMoney(from.availableMinor)}, which does not cover ${formatMoney(total)}.`);
      const at = this.nowLocal(); const ids: string[] = [];
      for (const a of i.allocations) { const c = this.d.charities.find((x) => x.id === a.charityId)!; ids.push(this.post({ accountId: from.id, postedAt: at, amount: -a.amountMinor, description: `Zakat \u00b7 ${c.name}`, counterparty: { name: c.name, charityId: c.id }, category: 'giving', rail: 'AMANA_INTERNAL', status: 'completed', meta: { charityId: c.id, purpose: 'Zakat', note: i.note } }).id); }
      const pay: ZakatPayment = { receiptNo: `ZK-1448-${pad(this.idSeq++, 6)}`, paidOn: this.today(), hijriLabel: hijriLabel(this.today(), this.hijriOffset), totalMinor: total, basis: i.basis, netZakatableMinor: i.netZakatableMinor, allocations: i.allocations, transactionIds: ids, aqad: this.d.zakat.lastPayment.aqad };
      this.zakatByKey.set(i.idempotencyKey, pay);
      this.lastZakat = { ...this.lastZakat, paidOn: pay.paidOn, hijriLabel: pay.hijriLabel, receiptNo: pay.receiptNo, totalMinor: total, basis: i.basis, netZakatableMinor: i.netZakatableMinor, recipients: i.allocations };
      return pay;
    }, { write: true });
  }
  listCharities(): Promise<Charity[]> { return this.call(() => this.d.charities); }
  private giving(): GivingSettings {
    const m = monthOf(this.today());
    const given = this.d.transactions.filter((t) => t.status === 'completed' && t.category === 'giving');
    const pot = this.d.pots.find((p) => p.id === this.d.user.preferences.giving.roundUp.potId);
    const ru = pot?.ledger.filter((e) => e.kind === 'roundup') ?? [];
    return { roundUp: { ...this.d.user.preferences.giving.roundUp }, monthToDateMinor: given.filter((t) => monthOf(t.valueDate) === m).reduce((s, t) => s - t.amount, 0) + ru.filter((e) => monthOf(ymdOf(e.at)) === m).reduce((s, e) => s + e.amount, 0), allTimeMinor: given.reduce((s, t) => s - t.amount, 0) + ru.reduce((s, e) => s + e.amount, 0), charities: this.d.charities };
  }
  getGivingSettings() { return this.call(() => this.giving()); }
  updateRoundUp(p: Partial<RoundUpSettings> & { paused?: boolean }): Promise<GivingSettings> {
    return this.call(() => {
      const r = this.d.user.preferences.giving.roundUp;
      if (p.incrementMinor !== undefined) { if (![1000, 2500, 5000, 10000].includes(p.incrementMinor)) throw new RepoError('VALIDATION', 'Round up to the nearest LKR 10, 25, 50 or 100.'); r.incrementMinor = p.incrementMinor; }
      if (p.monthlyCapMinor !== undefined) { if (p.monthlyCapMinor < 0 || p.monthlyCapMinor > 1000000) throw new RepoError('VALIDATION', 'The monthly cap can be up to LKR 10,000.'); r.monthlyCapMinor = p.monthlyCapMinor; }
      if (p.enabled !== undefined) r.enabled = p.enabled;
      if (p.paused !== undefined) r.paused = p.paused;
      return this.giving();
    }, { write: true });
  }
  listGivingHistory(): Promise<GivingEntry[]> {
    return this.call(() => {
      const names = new Map(this.d.charities.map((c) => [c.id, c.name]));
      const direct: GivingEntry[] = this.d.transactions.filter((t) => t.status === 'completed' && t.category === 'giving').map((t) => ({ id: t.id, at: t.postedAt, charityId: t.meta.charityId ?? null, charityName: names.get(t.meta.charityId ?? '') ?? t.description, amountMinor: -t.amount, kind: t.meta.purpose === 'Zakat' ? 'zakat' : t.meta.purpose === 'Purification' ? 'purification' : 'sadaqah' }));
      const pot = this.d.pots.find((p) => p.id === this.d.user.preferences.giving.roundUp.potId);
      const ru: GivingEntry[] = (pot?.ledger ?? []).filter((e) => e.kind === 'roundup').map((e) => ({ id: e.id, at: e.at, charityId: null, charityName: 'Round-up into Giving pot', amountMinor: e.amount, kind: 'roundup' }));
      return [...direct, ...ru].sort((a, b) => b.at.localeCompare(a.at));
    });
  }

  // ── recurring gifts (plan: Give; simulated, they do not run inside the demo) ───────────────────
  listRecurringGifts() { return this.call(() => this.recurringGifts); }
  createRecurringGift(i: import('../domain/models').RecurringGiftInput) {
    return this.call(() => {
      const c = this.d.charities.find((x) => x.id === i.charityId); if (!c) throw new RepoError('VALIDATION', 'Choose a charity.', false, 'charity');
      if (!Number.isSafeInteger(i.amountMinor) || i.amountMinor < 10000) throw new RepoError('VALIDATION', 'The smallest monthly gift is LKR 100.', false, 'amount');
      if (i.dayOfMonth < 1 || i.dayOfMonth > 28) throw new RepoError('VALIDATION', 'Pick a day from 1 to 28.', false, 'day');
      const g = { id: this.nextId('rg'), charityId: c.id, charityName: c.name, amountMinor: i.amountMinor, dayOfMonth: i.dayOfMonth, kind: i.kind, nextRunOn: nextOccurrence(i.dayOfMonth, this.today()), status: 'active' as const };
      this.recurringGifts.push(g); return g;
    }, { write: true });
  }
  cancelRecurringGift(id: string) { return this.call(() => { this.recurringGifts = this.recurringGifts.filter((g) => g.id !== id); }, { write: true }); }

  // ── notifications, devices, limits ─────────────────────────────────────────────────────────────
  listNotifications() { return this.call(() => [...this.d.notifications].sort((a, b) => b.deliveredAt.localeCompare(a.deliveredAt))); }
  markNotificationRead(id: string, read = true): Promise<AppNotification> { return this.call(() => { const n = this.d.notifications.find((x) => x.id === id); if (!n) throw new RepoError('NOT_FOUND', 'That notification does not exist.'); n.read = read; return n; }, { write: true }); }
  markAllNotificationsRead() { return this.call(() => { this.d.notifications.forEach((n) => { n.read = true; }); }, { write: true }); }
  getNotificationPrefs(): Promise<NotificationPrefs> { return this.call(() => ({ quietWindow: this.d.user.preferences.quietWindow, ramadanMode: this.d.user.preferences.ramadanMode.enabled })); }
  updateNotificationPrefs(p: Partial<NotificationPrefs>): Promise<NotificationPrefs> {
    return this.call(() => {
      const pr = this.d.user.preferences;
      if (p.quietWindow) pr.quietWindow = { ...pr.quietWindow, ...p.quietWindow, exceptions: pr.quietWindow.exceptions }; // security alerts are never delayed
      if (p.ramadanMode !== undefined) pr.ramadanMode.enabled = p.ramadanMode;
      return { quietWindow: pr.quietWindow, ramadanMode: pr.ramadanMode.enabled };
    }, { write: true });
  }
  listDevices() { return this.call(() => this.d.devices); }
  revokeDevice(id: string): Promise<Device> {
    return this.call(() => { const d = this.d.devices.find((x) => x.id === id); if (!d) throw new RepoError('NOT_FOUND', 'That device does not exist.'); if (d.current) throw new RepoError('CONFLICT', 'This is the device you are using. Sign out instead.'); d.revokedOn = this.today(); d.trusted = false; return d; }, { write: true });
  }
  setDeviceTrusted(id: string, trusted: boolean): Promise<Device> {
    return this.call(() => { const d = this.d.devices.find((x) => x.id === id); if (!d) throw new RepoError('NOT_FOUND', 'That device does not exist.'); if (d.revokedOn) throw new RepoError('CONFLICT', 'This device was removed.'); d.trusted = trusted; return d; }, { write: true });
  }
  getLimits(): Promise<Limits> { return this.call(() => this.d.limits); }
  setUserLimit(kind: LimitKind, dailyUserMinor: number): Promise<LimitSet> {
    return this.call(() => {
      const l = this.d.limits[kind];
      if (!Number.isSafeInteger(dailyUserMinor) || dailyUserMinor < 0) throw new RepoError('VALIDATION', 'Enter an amount of zero or more.');
      if (dailyUserMinor > l.dailyMaxMinor) throw new RepoError('VALIDATION', `The bank maximum is ${formatMoney(l.dailyMaxMinor)} a day.`);
      l.dailyUserMinor = dailyUserMinor; return l;
    }, { write: true });
  }

  // me: self-service device rename
  renameDevice(id: string, name: string): Promise<Device> {
    return this.call(() => {
      const d = this.d.devices.find((x) => x.id === id); if (!d) throw new RepoError('NOT_FOUND', 'That device does not exist.');
      const n = name.trim(); if (n.length < 1 || n.length > 40) throw new RepoError('VALIDATION', 'Use 1 to 40 characters for the device name.');
      d.name = n; return d;
    }, { write: true });
  }
}
