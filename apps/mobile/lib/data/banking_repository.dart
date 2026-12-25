/// Everything the UI needs from a bank. A real backend replaces only the implementation.
/// Screens never touch JSON. Reads are synchronous from a snapshot (filled by [load]);
/// every mutation is async (latency, can fail) and calls notifyListeners on success.
///
/// Screens depend only on this interface. See `docs/architecture.md` for how to back it with a real service.
library;

import 'package:flutter/foundation.dart';

import 'document_requests.dart';

import '../domain/dates.dart';
import '../domain/documents.dart';
import '../domain/l10n.dart';
import '../domain/me_models.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../domain/zakat.dart';

// ------------------------------------------------------------------ errors

class RepositoryException implements Exception {
  const RepositoryException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

/// Sign-in problems. [attemptsLeft] is shown to the user; [locked] means self-service unlock is needed.
class AuthException extends RepositoryException {
  const AuthException(super.code, super.message, {this.attemptsLeft, this.locked = false});
  final int? attemptsLeft;
  final bool locked;
}

class OfflineException extends RepositoryException {
  const OfflineException() : super('offline', 'You are offline. Nothing was sent. Check your connection and try again.');
}

// ------------------------------------------------------------------ queries

enum DirectionFilter { all, credit, debit }

class TxnQuery {
  const TxnQuery({this.accountId, this.text = '', this.categories = const {}, this.direction = DirectionFilter.all, this.statuses = const {}, this.from, this.to,
      this.minMinor, this.maxMinor, this.offset = 0, this.limit = 40});
  final String? accountId;
  final String text;
  final Set<String> categories;
  final DirectionFilter direction;
  final Set<TxnStatus> statuses;
  /// Inclusive value dates.
  final Ymd? from, to;
  /// Compared against the absolute amount.
  final int? minMinor, maxMinor;
  final int offset, limit;
  TxnQuery copyWith({String? accountId, String? text, Set<String>? categories, DirectionFilter? direction, Set<TxnStatus>? statuses, Ymd? from, Ymd? to, int? minMinor, int? maxMinor, int? offset, int? limit}) =>
      TxnQuery(accountId: accountId ?? this.accountId, text: text ?? this.text, categories: categories ?? this.categories, direction: direction ?? this.direction, statuses: statuses ?? this.statuses,
          from: from ?? this.from, to: to ?? this.to, minMinor: minMinor ?? this.minMinor, maxMinor: maxMinor ?? this.maxMinor, offset: offset ?? this.offset, limit: limit ?? this.limit);
}

class TxnPage {
  const TxnPage(this.items, this.total);
  final List<Transaction> items;
  final int total;
  bool get hasMore => items.isNotEmpty && total > items.length;
}

class StatementDoc {
  const StatementDoc({required this.accountId, required this.month, required this.openingMinor, required this.closingMinor, required this.creditsMinor, required this.debitsMinor, required this.transactions});
  final String accountId, month;
  final int openingMinor, closingMinor, creditsMinor, debitsMinor;
  final List<Transaction> transactions;
}

class MonthTotal {
  const MonthTotal(this.month, this.inMinor, this.outMinor);
  final String month;
  final int inMinor, outMinor;
}

// ------------------------------------------------------------------ transfers

enum OutcomeStatus { success, pending, failed, unknown }

class NewPayee {
  const NewPayee({required this.name, required this.nickname, required this.bankName, required this.branch, required this.accountNumber});
  final String name, nickname, bankName, branch, accountNumber;
}

/// What the user wants to pay. [id] is the idempotency key: authorising the same id twice never moves money twice.
class TransferDraft {
  const TransferDraft({required this.id, required this.kind, required this.fromAccountId, required this.amountMinor, this.toAccountId, this.payeeId, this.newPayee, this.billAccountId, this.merchant,
      this.preferredRail, this.purpose, this.note, this.scheduleOn});
  final String id;
  final TransferKind kind;
  final String fromAccountId;
  final int amountMinor;
  final String? toAccountId, payeeId, billAccountId, preferredRail, purpose, note;
  final NewPayee? newPayee;
  final Merchant? merchant;
  /// Future-dated payment (creates a one-off schedule instead of moving money now).
  final Ymd? scheduleOn;
  TransferDraft copyWith({TransferKind? kind, String? fromAccountId, int? amountMinor, String? toAccountId, String? payeeId, NewPayee? newPayee, String? billAccountId, Merchant? merchant,
          String? preferredRail, String? purpose, String? note, Ymd? scheduleOn}) =>
      TransferDraft(id: id, kind: kind ?? this.kind, fromAccountId: fromAccountId ?? this.fromAccountId, amountMinor: amountMinor ?? this.amountMinor, toAccountId: toAccountId ?? this.toAccountId,
          payeeId: payeeId ?? this.payeeId, newPayee: newPayee ?? this.newPayee, billAccountId: billAccountId ?? this.billAccountId, merchant: merchant ?? this.merchant,
          preferredRail: preferredRail ?? this.preferredRail, purpose: purpose ?? this.purpose, note: note ?? this.note, scheduleOn: scheduleOn ?? this.scheduleOn);
}

/// The review screen's facts: fee, rail, arrival, recipient, balance after.
class TransferQuote {
  const TransferQuote({required this.railId, required this.railName, required this.feeMinor, required this.amountMinor, required this.arrival, required this.cutoff, required this.recipientName,
      required this.recipientDetail, required this.fromAvailableMinor, required this.balanceAfterMinor, required this.limitRemainingMinor, required this.problems, required this.railNote});
  final String railId, railName, arrival, recipientName, recipientDetail, railNote;
  final String? cutoff;
  final int feeMinor, amountMinor, fromAvailableMinor, balanceAfterMinor, limitRemainingMinor;
  final List<Problem> problems;
  int get totalMinor => amountMinor + feeMinor;
  bool get ok => problems.isEmpty;
}

class TransferOutcome {
  const TransferOutcome({required this.id, required this.status, required this.draft, required this.quote, required this.reference, required this.message, required this.at, this.txnId, this.feeTxnId, this.balanceAfterMinor});
  final String id, reference, message, at;
  final OutcomeStatus status;
  final TransferDraft draft;
  final TransferQuote quote;
  final String? txnId, feeTxnId;
  final int? balanceAfterMinor;
  /// UNKNOWN result: money has NOT been confirmed as moved. Do not retry yet.
  bool get isUnknown => status == OutcomeStatus.unknown;
  TransferOutcome copyWith({OutcomeStatus? status, String? message, String? txnId, int? balanceAfterMinor}) => TransferOutcome(id: id, status: status ?? this.status, draft: draft, quote: quote, reference: reference,
      message: message ?? this.message, at: at, txnId: txnId ?? this.txnId, feeTxnId: feeTxnId, balanceAfterMinor: balanceAfterMinor ?? this.balanceAfterMinor);
}

class QrPayload {
  const QrPayload({required this.merchant, this.amountMinor, required this.raw});
  final Merchant merchant;
  final int? amountMinor;
  final String raw;
}

// ------------------------------------------------------------------ planning

class TermQuote {
  const TermQuote({required this.tenorMonths, required this.customerPct, required this.bankPct, required this.principalMinor, required this.lastAnnouncedGrossRateBps, required this.illustrativeProfitMinor, required this.maturityDate, required this.note});
  final int tenorMonths, customerPct, bankPct, principalMinor, lastAnnouncedGrossRateBps, illustrativeProfitMinor;
  final Ymd maturityDate;
  /// Always carries "Illustrative. Not a promise. Profit is announced, not guaranteed."
  final String note;
}

class EarlySettlementQuote {
  const EarlySettlementQuote({required this.financingId, required this.remainingMinor, required this.note});
  final String financingId, note;
  /// Outstanding amount. Any rebate (ibra') is at the bank's discretion, not a right.
  final int remainingMinor;
}

class ZakatSettings {
  const ZakatSettings({required this.basis, required this.reminderOn, required this.included, required this.overrides, required this.customInputs});
  /// `gold` or `silver`.
  final String basis;
  final bool reminderOn;
  /// Suggestion ids the user switched off/on (true = included).
  final Map<String, bool> included;
  /// Suggestion id -> edited value (minor units).
  final Map<String, int> overrides;
  final List<ZakatInput> customInputs;
  ZakatSettings copyWith({String? basis, bool? reminderOn, Map<String, bool>? included, Map<String, int>? overrides, List<ZakatInput>? customInputs}) => ZakatSettings(
      basis: basis ?? this.basis, reminderOn: reminderOn ?? this.reminderOn, included: included ?? this.included, overrides: overrides ?? this.overrides, customInputs: customInputs ?? this.customInputs);
}

class ZakatPayRequest {
  const ZakatPayRequest({required this.id, required this.fromAccountId, required this.basis, required this.netZakatableMinor, required this.recipients});
  final String id, fromAccountId, basis;
  final int netZakatableMinor;
  final List<ZakatRecipient> recipients;
  int get totalMinor => recipients.fold(0, (a, r) => a + r.amountMinor);
}

/// Switches for demoing failure states. Mutable; the UI of Me > About (developer menu) may flip them.
class SimulationFlags extends ChangeNotifier {
  bool _offline = false, _unknownNext = false, _failNext = false, _slow = false;
  bool get offline => _offline;
  bool get unknownResultNext => _unknownNext;
  bool get failNext => _failNext;
  bool get slow => _slow;
  set offline(bool v) { _offline = v; notifyListeners(); }
  set unknownResultNext(bool v) { _unknownNext = v; notifyListeners(); }
  set failNext(bool v) { _failNext = v; notifyListeners(); }
  set slow(bool v) { _slow = v; notifyListeners(); }
  /// Reads and clears the one-shot flag.
  bool takeUnknown() { final v = _unknownNext; _unknownNext = false; return v; }
  bool takeFail() { final v = _failNext; _failNext = false; return v; }
}

// ------------------------------------------------------------------ the interface

abstract class BankingRepository extends ChangeNotifier {
  // ---- lifecycle & reference
  bool get isLoaded;
  Future<void> load();
  /// Re-reads the snapshot with latency (pull-to-refresh). Notifies listeners.
  Future<void> refresh();
  SimulationFlags get sim;
  /// "Now" of the demo world (2026-12-24 09:30 Colombo), never the system clock. Advances only with [advanceClock].
  DateTime get now;
  String get nowIso;
  Ymd get today;
  CalendarInfo get calendar;
  String get notice;
  String get translationNote;
  /// "Illustrative. Not a Shariah ruling."
  L10n get shariahDisclaimer;
  Map<ContractId, Contract> get contracts;
  Contract contract(ContractId id);

  // ---- auth & session
  bool get isAuthenticated;
  int get signInAttemptsLeft;
  /// Step 1. Throws [AuthException] with attempts left / lock. Success moves to the OTP step.
  Future<void> signIn(String username, String password);
  /// Step 2. Throws [AuthException] for a wrong code.
  Future<void> verifyOtp(String code);
  /// Simulated biometrics: skips both steps when the user enabled it.
  Future<void> signInWithBiometrics();
  /// Self-service unlock after too many attempts (simulated biometrics + OTP).
  Future<void> unlockAccount(String otp);
  void signOut();
  Future<void> changePassword(String current, String next);

  // ---- user & settings (server side; app-level theme/language/text scale live in AppState)
  User get user;
  Preferences get preferences;
  Future<void> updatePreferences(Preferences prefs);

  // ---- accounts & transactions
  List<Account> get accounts;
  Account account(String id);
  /// Sum of balances of all accounts (ledger balance, includes pots and term investment).
  int get totalBalanceMinor;
  /// Newest first, synchronous, for dashboards.
  List<Transaction> recentTransactions({int limit = 10, String? accountId});
  /// Filter/search/paginate (latency applies).
  Future<TxnPage> queryTransactions(TxnQuery query);
  Transaction? transaction(String id);
  /// `YYYY-MM` months with data, newest first.
  List<String> statementMonths(String accountId);
  Future<StatementDoc> generateStatement(String accountId, String month);
  List<MonthTotal> monthlyTotals({int months = 6, String? accountId});
  /// Absolute debit totals by category in [from, to] (completed only), for insights.
  Map<String, int> spendByCategory(Ymd from, Ymd to, {String? accountId});

  // ---- profit
  List<ProfitStatement> profitStatements({String? accountId});
  ProfitStatement profitStatement(String id);
  List<AnnouncedRate> get announcedRates;
  List<TermRatioRow> get termRatios;

  // ---- pots
  List<Pot> get pots;
  Pot pot(String id);
  Future<Pot> createPot({required String name, required String kind, int? targetMinor, String? targetDate, required int monthlyPlanMinor, int contributionDay = 1});
  Future<Pot> updatePot(String id, {String? name, int? targetMinor, int? monthlyPlanMinor});
  /// Moves nothing out of the account: the money is carved out of free-to-spend into the pot.
  Future<Pot> contributeToPot(String potId, int amountMinor, {String? note});
  /// Releases money from the pot back to free-to-spend.
  Future<Pot> withdrawFromPot(String potId, int amountMinor, {String? note});
  /// Closing a pot releases its whole balance.
  Future<void> closePot(String potId);

  // ---- term investments (Mudaraba)
  TermQuote quoteTermInvestment({required int principalMinor, required int tenorMonths});
  Future<Account> openTermInvestment({required int principalMinor, required int tenorMonths, required String fromAccountId, String payout = 'at_maturity', bool autoRenew = false});
  Future<void> setTermAutoRenew(String accountId, bool autoRenew);

  // ---- financing
  List<Financing> get financing;
  Financing financingById(String id);
  Future<TransferOutcome> payInstalment({required String financingId, required int instalmentNo, required String fromAccountId, required String idempotencyKey});
  EarlySettlementQuote earlySettlementQuote(String financingId);

  // ---- payees
  List<Payee> get payees;
  Payee payee(String id);
  List<String> get banks;
  List<String> get purposes;
  /// Simulated name-check of a destination account; returns the account holder name or null if not found.
  Future<String?> lookupAccountName({required String bankName, required String accountNumber});
  Future<Payee> addPayee(NewPayee payee);
  Future<Payee> updatePayee(String id, {String? name, String? nickname, bool? favourite});
  Future<void> deletePayee(String id);

  // ---- billers
  List<Biller> get billers;
  Biller biller(String id);
  List<BillAccount> get billAccounts;
  Future<BillAccount> addBillAccount({required String billerId, required String nickname, required String reference});
  Future<void> removeBillAccount(String id);
  /// Simulated outstanding amount for a saved bill (minor units).
  Future<int> fetchBillAmount(String billAccountId);

  // ---- scheduled payments
  List<Scheduled> get scheduled;
  Future<Scheduled> createScheduled({required String name, required String kind, required String fromAccountId, required String toType, required String toId, required int amountMinor, required int dayOfMonth});
  Future<void> setScheduledActive(String id, bool active);
  Future<void> updateScheduledAmount(String id, int amountMinor);
  Future<void> cancelScheduled(String id);

  // ---- transfers & payments (own, Amana, other bank, bill, QR)
  List<Rail> get rails;
  Rail rail(String id);
  /// Pure, synchronous: fee, rail, arrival, recipient, balance after, plus problems (limit, funds, min/max).
  TransferQuote quote(TransferDraft draft);
  /// Step-up (OTP "123456") then moves money. Idempotent per [TransferDraft.id].
  /// Throws [RepositoryException] ('invalid_otp', 'validation', 'offline'). May return [OutcomeStatus.unknown]
  /// (rail timed out: do NOT retry; call [checkOutcome]). Magic: other-bank amount of exactly LKR 13,000.00 yields unknown.
  Future<TransferOutcome> authorise(TransferDraft draft, {required String otp});
  /// Re-checks an unknown/pending outcome with the rail; resolves to success or failed.
  Future<TransferOutcome> checkOutcome(String outcomeId);
  TransferOutcome? outcome(String id);
  /// Simulated LANKAQR decode. Accepts any string; a "demo:" prefix plus part of a merchant name picks that merchant.
  Future<QrPayload> decodeQr(String raw);

  // ---- cards (Visa debit)
  List<BankCard> get cards;
  BankCard card(String id);
  Future<BankCard> setCardFrozen(String cardId, bool frozen);
  /// [control] is one of online, overseas, contactless, atm.
  Future<BankCard> setCardControl(String cardId, String control, bool enabled);
  Future<BankCard> setCardLimits(String cardId, {int? atmDailyMinor, int? posDailyMinor});
  Future<void> reportCardLost(String cardId);

  // ---- zakat
  Zakat get zakat;
  ZakatSettings get zakatSettings;
  Future<void> saveZakatSettings(ZakatSettings settings);
  /// Suggestions merged with the user's edits and custom entries.
  List<ZakatInput> zakatInputs();
  List<ZakatPayment> get zakatHistory;
  Future<ZakatPayment> payZakat(ZakatPayRequest request);

  // ---- giving
  List<Charity> get charities;
  Charity charity(String id);
  Future<TransferOutcome> donate({required String charityId, required int amountMinor, required String fromAccountId, required String idempotencyKey});
  RoundUpSettings get roundUp;
  Future<void> setRoundUp(RoundUpSettings settings);
  /// Round-up collected in the current calendar month.
  int get roundUpThisMonthMinor;
  List<Transaction> givingHistory();

  // ---- notifications
  List<AppNotification> get notifications;
  int get unreadCount;
  Future<void> markNotificationRead(String id);
  Future<void> markAllNotificationsRead();
  Future<void> setQuietWindow(QuietWindow window);

  // ---- devices & limits
  List<Device> get devices;
  Future<void> revokeDevice(String id);
  Future<void> setDeviceTrusted(String id, bool trusted);
  LimitSet limit(LimitKey key);
  Map<LimitKey, LimitSet> get limits;
  int get cardAtmBankMaxMinor;
  int get cardPosBankMaxMinor;
  /// Raising above the bank maximum throws 'over_bank_max'.
  Future<void> setUserLimit(LimitKey key, int dailyUserMinor);

  // ---- branches & help
  List<Branch> get branches;
  HelpInfo get help;

  // =================================================================================================
  // Extensions. Each has a default body, so other implementers keep compiling.
  // =================================================================================================

  /// Purification: a gift that is kept apart from sadaqah (plan feature). Same shape as [donate].
  Future<TransferOutcome> purify({required String charityId, required int amountMinor, required String fromAccountId, required String idempotencyKey}) =>
      throw const RepositoryException('unsupported', 'Purification is not available.');

  // ---- Me feature (owner: me)
  /// Self-service rename of any device you own, from any signed-in device.
  Future<void> renameDevice(String id, String name) async => throw UnimplementedError('renameDevice');
  /// Demo sign-in history.
  List<SignInEvent> get signInHistory => demoSignInHistory;
  /// Active temporary limit increases by key.
  Map<LimitKey, TempIncrease> get tempIncreases => const {};
  /// Raises a daily limit until the end of the demo day after an SMS code (demo OTP 123456). Throws [RepositoryException] 'invalid_otp' / 'over_bank_max'.
  Future<void> requestTemporaryIncrease(LimitKey key, int newMinor, {required String otp}) async => throw UnimplementedError('requestTemporaryIncrease');
  /// Ends a temporary increase now and restores the previous limit.
  Future<void> endTemporaryIncrease(LimitKey key) async {}
  /// Restores all demo data (accounts, devices, limits, notifications) to its first state. Preferences on this device are kept.
  Future<void> resetDemoData() async {}

  // ---- accounts and cards (statements, certificates, card block). Defaults use [storeFor].
  /// Newest first.
  List<DocRequest> get docRequests => List.unmodifiable(storeFor(this).requests.reversed);
  /// Creates (or returns the existing) statement / certificate / balance-confirmation request. [period]: `YYYY-MM`, `YYYY` or `YYYY-MM-DD`.
  Future<DocRequest> requestDocument({required DocKind kind, required String accountId, required String period}) async {
    if (sim.offline) throw const OfflineException();
    final a = account(accountId);
    final st = storeFor(this);
    final existing = st.requests.where((r) => r.kind == kind && r.accountId == accountId && r.period == period).firstOrNull;
    if (existing != null) return existing;
    final n = ++st.seq;
    final r = DocRequest(
      id: 'doc-${n.toString().padLeft(3, '0')}', kind: kind, accountId: accountId, period: period, requestedAt: nowIso, status: DocStatus.ready, reference: 'DOC${261224000000 + n}',
      figures: kind == DocKind.balanceConfirmation ? {'balance': a.balanceMinor, 'holds': a.holdsMinor, 'available': a.availableMinor} : const {},
    );
    st.requests.add(r);
    notifyListeners();
    return r;
  }
  /// True after [blockCard]: lost or stolen, cannot be unfrozen.
  bool isCardBlocked(String cardId) => storeFor(this).blockedCards.contains(cardId);
  /// Report lost or stolen: freezes the card for good and records it as blocked.
  Future<void> blockCard(String cardId) async {
    await reportCardLost(cardId);
    storeFor(this).blockedCards.add(cardId);
    notifyListeners();
  }
}
