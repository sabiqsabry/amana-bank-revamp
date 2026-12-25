/// In-memory implementation of [BankingRepository] over shared/mock-data.json.
/// Adds 250-700 ms latency, mutates state, simulates failures and the "unknown result" state.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/card_rules.dart';
import '../domain/dates.dart';
import '../domain/hijri.dart';
import '../domain/l10n.dart';
import '../domain/me_models.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/rules.dart';
import '../domain/shares.dart';
import '../domain/zakat.dart';
import 'banking_repository.dart';
import '../l10n/tr.dart';

class MockBankingRepository extends BankingRepository {
  /// [latency] fixed (use `Duration.zero` in tests); null = pseudo-random 250-700 ms.
  /// [jsonLoader] defaults to the bundled asset.
  MockBankingRepository({this.latency, Future<String> Function()? jsonLoader})
      : _loader = jsonLoader ?? (() => rootBundle.loadString('assets/shared/mock-data.json'));

  final Duration? latency;
  final Future<String> Function() _loader;
  final Random _rng = Random(7);
  @override
  final SimulationFlags sim = SimulationFlags();

  BankData? _d;
  bool _authed = false, _passwordOk = false;
  int _attempts = 3;
  String _password = 'demo1234';
  int _txnSeq = 170, _refSeq = 5000, _idSeq = 100;

  late List<Account> _accounts;
  late List<Transaction> _txns;
  late List<Pot> _pots;
  late List<Payee> _payees;
  late List<BillAccount> _billAccounts;
  late List<Scheduled> _scheduled;
  late List<BankCard> _cards;
  late List<Financing> _financing;
  late List<AppNotification> _notifications;
  late List<Device> _devices;
  late Map<String, LimitSet> _limits;
  late Preferences _prefs;
  late List<ZakatPayment> _zakatHistory;
  late ZakatSettings _zakatSettings;
  final Map<String, TransferOutcome> _outcomes = {};

  BankData get d => _d ?? (throw StateError('Repository not loaded. Call load() first.'));

  // ---------------------------------------------------------------- helpers
  Future<void> _wait() async {
    final ms = latency?.inMilliseconds ?? (250 + _rng.nextInt(450));
    final scaled = sim.slow ? ms * 4 : ms;
    if (scaled > 0) await Future<void>.delayed(Duration(milliseconds: scaled));
    if (sim.offline) throw const OfflineException();
  }

  String _nextTxnId() => 'txn-${(++_txnSeq).toString().padLeft(4, '0')}';
  String _nextRef(String prefix) => '$prefix${261224000000 + (++_refSeq)}';
  String _nextId(String p) => '$p-${++_idSeq}';

  void _replaceAccount(Account a) => _accounts = [for (final x in _accounts) x.id == a.id ? a : x];

  /// Posts a completed/pending txn, updating the account balance or holds. Returns the stored txn.
  Transaction _post({
    required String accountId, required int amount, required String description, required String category, required String rail, Counterparty? counterparty,
    TxnStatus status = TxnStatus.completed, TxnMeta meta = const TxnMeta(), String? reference,
  }) {
    final acc = _accounts.firstWhere((a) => a.id == accountId);
    final id = _nextTxnId();
    int? balanceAfter;
    if (status == TxnStatus.completed) {
      balanceAfter = acc.balanceMinor + amount;
      _replaceAccount(acc.copyWith(balanceMinor: balanceAfter));
    } else if (status == TxnStatus.pending || status == TxnStatus.held) {
      if (amount < 0) _replaceAccount(acc.copyWith(holdsMinor: acc.holdsMinor - amount));
    }
    final t = Transaction(id: id, accountId: accountId, postedAt: nowIso, valueDate: today.iso, amount: amount, description: description, counterparty: counterparty, category: category, rail: rail,
        reference: reference ?? _nextRef('AM'), status: status, balanceAfter: balanceAfter, tags: const [], meta: meta);
    _txns = [t, ..._txns];
    return t;
  }

  void _addPotEntry(String potId, int amount, String kind, {String? note, String? txnId}) {
    final p = _pots.firstWhere((x) => x.id == potId);
    final bal = p.balanceMinor + amount;
    final entry = PotLedgerEntry(_nextId('pl'), potId, nowIso, amount, kind, txnId, note, bal);
    final np = p.copyWith(balanceMinor: bal, ledger: [...p.ledger, entry]);
    _pots = [for (final x in _pots) x.id == potId ? np : x];
    final acc = _accounts.firstWhere((a) => a.id == p.accountId);
    _replaceAccount(acc.copyWith(potsTotalMinor: acc.potsTotalMinor + amount));
  }

  // ---------------------------------------------------------------- lifecycle
  @override
  bool get isLoaded => _d != null;

  @override
  Future<void> load() async {
    if (_d != null) return;
    final raw = jsonDecode(await _loader()) as Map<String, dynamic>;
    final data = BankData.fromJson(raw);
    _d = data;
    _reset(data);
    notifyListeners();
  }

  void _reset(BankData data) {
    HijriDate.sightingOffset = HijriDate.offsetFromAnchor(Ymd.parse(data.calendar.today), data.calendar.hijriApprox);
    _accounts = [...data.accounts];
    _txns = [...data.transactions];
    _pots = [...data.pots];
    _payees = [...data.payees];
    _billAccounts = [...data.billAccounts];
    _scheduled = [...data.scheduled];
    _cards = [...data.cards];
    _financing = [...data.financing];
    _notifications = [...data.notifications];
    _devices = [...data.devices];
    _limits = {...data.limits};
    // Same override as the web repository: the shared seed caps other-bank payments at the RTGS minimum, which
    // left RTGS usable at exactly LKR 500,000 only. Raise the user-facing limits so a real RTGS range exists.
    final ob = _limits['otherBank'];
    if (ob != null) {
      _limits['otherBank'] = ob.copyWith(perTxnMaxMinor: ob.perTxnMaxMinor < 500000000 ? 500000000 : ob.perTxnMaxMinor, dailyMaxMinor: ob.dailyMaxMinor < 1000000000 ? 1000000000 : ob.dailyMaxMinor, dailyUserMinor: ob.dailyUserMinor < 200000000 ? 200000000 : ob.dailyUserMinor);
    }
    _prefs = data.user.preferences;
    _zakatHistory = [data.zakat.lastPayment];
    _zakatSettings = ZakatSettings(basis: data.zakat.defaultBasis, reminderOn: true, included: const {}, overrides: const {}, customInputs: const []);
  }

  @override
  Future<void> refresh() async {
    await _wait();
    notifyListeners();
  }

  @override
  DateTime get now => DateTime.parse(d.now).toUtc().add(const Duration(hours: 5, minutes: 30));
  @override
  String get nowIso => '${d.calendar.today}T09:30:00+05:30';
  @override
  Ymd get today => Ymd.parse(d.calendar.today);
  @override
  CalendarInfo get calendar => d.calendar;
  @override
  String get notice => d.notice;
  @override
  String get translationNote => d.translationNote;
  @override
  L10n get shariahDisclaimer => d.shariahDisclaimer;
  @override
  Map<ContractId, Contract> get contracts => d.contracts;
  @override
  Contract contract(ContractId id) => d.contracts[id]!;

  // ---------------------------------------------------------------- auth
  @override
  bool get isAuthenticated => _authed;
  @override
  int get signInAttemptsLeft => _attempts;

  @override
  Future<void> signIn(String username, String password) async {
    await _wait();
    if (_attempts <= 0) {
      throw AuthException('locked', tl('Your sign-in is locked after 3 wrong attempts. Unlock it with your fingerprint and an SMS code. No need to call us.'), attemptsLeft: 0, locked: true);
    }
    if (username.trim().toLowerCase() != d.user.username || password != _password) {
      _attempts--;
      if (_attempts <= 0) {
        throw AuthException('locked', tl('Too many wrong attempts, so we locked sign-in to protect you. Unlock it with your fingerprint and an SMS code.'), attemptsLeft: 0, locked: true);
      }
      throw AuthException('bad_credentials', (_attempts == 1 ? tl('That username or password is not right. 1 attempt left before sign-in locks.') : tl('That username or password is not right. {0} attempts left before sign-in locks.').replaceAll('{0}', '$_attempts')), attemptsLeft: _attempts);
    }
    _passwordOk = true;
  }

  @override
  Future<void> verifyOtp(String code) async {
    await _wait();
    if (!_passwordOk) throw AuthException('no_step_one', tl('Enter your username and password first.'));
    if (code != '123456') {
      _attempts--;
      if (_attempts <= 0) throw AuthException('locked', tl('Too many wrong codes, so we locked sign-in. Unlock it with your fingerprint and an SMS code.'), attemptsLeft: 0, locked: true);
      throw AuthException('bad_otp', (_attempts == 1 ? tl('That code is not right. 1 attempt left. Codes are 6 digits.') : tl('That code is not right. {0} attempts left. Codes are 6 digits.').replaceAll('{0}', '$_attempts')), attemptsLeft: _attempts);
    }
    _authed = true;
    _passwordOk = false;
    _attempts = 3;
    notifyListeners();
  }

  @override
  Future<void> signInWithBiometrics() async {
    await _wait();
    if (!_prefs.biometricEnabled) throw AuthException('biometric_off', tl('Biometric sign-in is off. Use your password.'));
    _authed = true;
    _attempts = 3;
    notifyListeners();
  }

  @override
  Future<void> unlockAccount(String otp) async {
    await _wait();
    if (otp != '123456') throw AuthException('bad_otp', tl('That code is not right.'), attemptsLeft: 0, locked: true);
    _attempts = 3;
    notifyListeners();
  }

  @override
  void signOut() {
    _authed = false;
    _passwordOk = false;
    notifyListeners();
  }

  @override
  Future<void> changePassword(String current, String next) async {
    await _wait();
    if (current != _password) throw RepositoryException('bad_password', tl('Your current password is not right.'));
    if (next.length < 8) throw RepositoryException('weak_password', tl('Use at least 8 characters.'));
    _password = next;
    notifyListeners();
  }

  // ---------------------------------------------------------------- user
  @override
  User get user => d.user.copyWith(preferences: _prefs);
  @override
  Preferences get preferences => _prefs;
  @override
  Future<void> updatePreferences(Preferences prefs) async {
    await _wait();
    _prefs = prefs;
    notifyListeners();
  }

  // ---------------------------------------------------------------- accounts
  @override
  List<Account> get accounts => List.unmodifiable(_accounts);
  @override
  Account account(String id) => _accounts.firstWhere((a) => a.id == id);
  @override
  int get totalBalanceMinor => _accounts.fold(0, (a, b) => a + b.balanceMinor);

  @override
  List<Transaction> recentTransactions({int limit = 10, String? accountId}) =>
      _txns.where((t) => accountId == null || t.accountId == accountId).take(limit).toList(growable: false);

  @override
  Future<TxnPage> queryTransactions(TxnQuery q) async {
    await _wait();
    final text = q.text.trim().toLowerCase();
    final all = _txns.where((t) {
      if (q.accountId != null && t.accountId != q.accountId) return false;
      if (q.direction == DirectionFilter.credit && t.amount < 0) return false;
      if (q.direction == DirectionFilter.debit && t.amount > 0) return false;
      if (q.categories.isNotEmpty && !q.categories.contains(t.category)) return false;
      if (q.statuses.isNotEmpty && !q.statuses.contains(t.status)) return false;
      if (q.from != null && t.valueDate.compareTo(q.from!.iso) < 0) return false;
      if (q.to != null && t.valueDate.compareTo(q.to!.iso) > 0) return false;
      if (q.minMinor != null && t.amount.abs() < q.minMinor!) return false;
      if (q.maxMinor != null && t.amount.abs() > q.maxMinor!) return false;
      if (text.isNotEmpty) {
        final hay = '${t.description} ${t.counterparty?.name ?? ''} ${t.reference} ${t.category} ${t.meta.note ?? ''}'.toLowerCase();
        if (!hay.contains(text)) return false;
      }
      return true;
    }).toList();
    final end = min(all.length, q.offset + q.limit);
    final slice = q.offset >= all.length ? <Transaction>[] : all.sublist(q.offset, end);
    return TxnPage(slice, all.length);
  }

  @override
  Transaction? transaction(String id) => _txns.where((t) => t.id == id).firstOrNull;

  @override
  List<String> statementMonths(String accountId) {
    final months = <String>{for (final t in _txns.where((t) => t.accountId == accountId)) t.valueDate.substring(0, 7)}.toList()..sort((a, b) => b.compareTo(a));
    return months;
  }

  @override
  Future<StatementDoc> generateStatement(String accountId, String month) async {
    await _wait();
    final list = _txns.where((t) => t.accountId == accountId && t.status == TxnStatus.completed && t.valueDate.startsWith(month)).toList();
    final acc = account(accountId);
    final oldest = list.isEmpty ? null : list.last, newest = list.isEmpty ? null : list.first;
    final opening = oldest == null ? acc.balanceMinor : oldest.balanceAfter! - oldest.amount;
    final closing = newest?.balanceAfter ?? acc.balanceMinor;
    final credits = list.where((t) => t.amount > 0).fold<int>(0, (a, t) => a + t.amount);
    final debits = list.where((t) => t.amount < 0).fold<int>(0, (a, t) => a - t.amount);
    return StatementDoc(accountId: accountId, month: month, openingMinor: opening, closingMinor: closing, creditsMinor: credits, debitsMinor: debits, transactions: list);
  }

  @override
  List<MonthTotal> monthlyTotals({int months = 6, String? accountId}) {
    final keys = <String>[];
    var m = today;
    for (var i = 0; i < months; i++) {
      keys.add(m.monthKey);
      m = Ymd(m.y, m.m, 1).addMonths(-1);
    }
    return [
      for (final k in keys.reversed)
        MonthTotal(
          k,
          _txns.where((t) => t.status == TxnStatus.completed && t.amount > 0 && t.valueDate.startsWith(k) && t.category != 'transfer' && (accountId == null || t.accountId == accountId)).fold(0, (a, t) => a + t.amount),
          _txns.where((t) => t.status == TxnStatus.completed && t.amount < 0 && t.valueDate.startsWith(k) && t.category != 'transfer' && (accountId == null || t.accountId == accountId)).fold(0, (a, t) => a - t.amount),
        ),
    ];
  }

  @override
  Map<String, int> spendByCategory(Ymd from, Ymd to, {String? accountId}) {
    final out = <String, int>{};
    for (final t in _txns) {
      if (t.status != TxnStatus.completed || t.amount >= 0) continue;
      if (accountId != null && t.accountId != accountId) continue;
      if (t.valueDate.compareTo(from.iso) < 0 || t.valueDate.compareTo(to.iso) > 0) continue;
      if (t.category == 'transfer' && t.rail == 'AMANA_INTERNAL' && t.meta.counterTxnId != null) continue;
      out[t.category] = (out[t.category] ?? 0) - t.amount;
    }
    return out;
  }

  // ---------------------------------------------------------------- profit
  @override
  List<ProfitStatement> profitStatements({String? accountId}) => [
        for (final p in d.profitHistory.reversed) if (accountId == null || p.accountId == accountId) p,
      ];
  @override
  ProfitStatement profitStatement(String id) => d.profitHistory.firstWhere((p) => p.id == id);
  @override
  List<AnnouncedRate> get announcedRates => d.announcedRates;
  @override
  List<TermRatioRow> get termRatios => d.termRatios;

  // ---------------------------------------------------------------- pots
  @override
  List<Pot> get pots => List.unmodifiable(_pots);
  @override
  Pot pot(String id) => _pots.firstWhere((p) => p.id == id);

  @override
  Future<Pot> createPot({required String name, required String kind, int? targetMinor, String? targetDate, required int monthlyPlanMinor, int contributionDay = 1}) async {
    await _wait();
    if (name.trim().isEmpty) throw RepositoryException('name_required', tl('Give the pot a name.'));
    final p = Pot(id: _nextId('pot'), accountId: 'acc-sav', name: name.trim(), kind: kind, contractIds: const [ContractId.mudaraba], targetMinor: targetMinor, targetDate: targetDate,
        monthlyPlanMinor: monthlyPlanMinor, contributionDay: contributionDay, startMonth: today.monthKey, balanceMinor: 0, includedNote: null, planSeries: null, ledger: const []);
    _pots = [..._pots, p];
    notifyListeners();
    return p;
  }

  @override
  Future<Pot> updatePot(String id, {String? name, int? targetMinor, int? monthlyPlanMinor}) async {
    await _wait();
    final np = pot(id).copyWith(name: name, targetMinor: targetMinor, monthlyPlanMinor: monthlyPlanMinor);
    _pots = [for (final p in _pots) p.id == id ? np : p];
    notifyListeners();
    return np;
  }

  @override
  Future<Pot> contributeToPot(String potId, int amountMinor, {String? note}) async {
    await _wait();
    final p = pot(potId);
    final acc = account(p.accountId);
    if (amountMinor <= 0) throw RepositoryException('amount_required', tl('Enter an amount.'));
    if (amountMinor > acc.freeToSpendMinor) throw RepositoryException('insufficient', tl('Only {0} is free to put aside.', [Money.format(acc.freeToSpendMinor)]));
    _addPotEntry(potId, amountMinor, 'topup', note: note);
    notifyListeners();
    return pot(potId);
  }

  @override
  Future<Pot> withdrawFromPot(String potId, int amountMinor, {String? note}) async {
    await _wait();
    final p = pot(potId);
    if (amountMinor <= 0) throw RepositoryException('amount_required', tl('Enter an amount.'));
    if (amountMinor > p.balanceMinor) throw RepositoryException('insufficient', tl('The pot holds {0}.', [Money.format(p.balanceMinor)]));
    _addPotEntry(potId, -amountMinor, 'payout', note: note ?? 'Released to free-to-spend');
    notifyListeners();
    return pot(potId);
  }

  @override
  Future<void> closePot(String potId) async {
    await _wait();
    final p = pot(potId);
    if (p.balanceMinor > 0) _addPotEntry(potId, -p.balanceMinor, 'payout', note: tl('Pot closed'));
    _pots = _pots.where((x) => x.id != potId).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------- term investments
  @override
  TermQuote quoteTermInvestment({required int principalMinor, required int tenorMonths}) {
    final row = d.termRatios.firstWhere((r) => r.months == tenorMonths, orElse: () => d.termRatios.first);
    final lastRate = d.announcedRates.last.poolGrossRateBps;
    return TermQuote(
      tenorMonths: tenorMonths, customerPct: row.customer, bankPct: row.bank, principalMinor: principalMinor, lastAnnouncedGrossRateBps: lastRate,
      illustrativeProfitMinor: illustrativeTermProfit(principalMinor: principalMinor, grossRateBps: lastRate, customerRatioPct: row.customer, tenorMonths: tenorMonths),
      maturityDate: today.addMonths(tenorMonths),
      note: 'Illustrative. Computed from the last announced rate, which can change. Profit is announced, not guaranteed. Not a Shariah ruling.',
    );
  }

  @override
  Future<Account> openTermInvestment({required int principalMinor, required int tenorMonths, required String fromAccountId, String payout = 'at_maturity', bool autoRenew = false}) async {
    await _wait();
    final from = account(fromAccountId);
    if (principalMinor < 10000000) throw RepositoryException('below_min', tl('The smallest term investment is {0} (demo).', [Money.format(10000000)]));
    if (principalMinor > from.freeToSpendMinor) throw RepositoryException('insufficient', tl('Only {0} is free to invest.', [Money.format(from.freeToSpendMinor)]));
    final q = quoteTermInvestment(principalMinor: principalMinor, tenorMonths: tenorMonths);
    _post(accountId: fromAccountId, amount: -principalMinor, description: tl('Term investment opened'), category: 'savings', rail: 'AMANA_INTERNAL');
    final id = _nextId('acc-ti');
    final a = Account(id: id, type: 'term_investment', name: 'Amãna Term Investment ($tenorMonths months)', number: '9${(100000000 + _rng.nextInt(899999999))}', branch: from.branch, contractIds: const [ContractId.mudaraba],
        openedOn: today.iso, openingBalanceMinor: principalMinor, balanceMinor: principalMinor, holdsMinor: 0, availableMinor: principalMinor, potsTotalMinor: 0, freeToSpendMinor: principalMinor,
        profitSharing: ProfitSharing(q.customerPct, q.bankPct, '${q.customerPct}:${q.bankPct} (demo)'), minimumBalanceMinor: 0, salaryAccount: false, isPrivate: false,
        term: TermTerms(principalMinor: principalMinor, tenorMonths: tenorMonths, openedOn: today.iso, maturityDate: q.maturityDate.iso, customerPct: q.customerPct, bankPct: q.bankPct, profitPayout: payout, autoRenew: autoRenew,
            certificateNo: 'TI-${_idSeq + 1}', announcedRatesPast: const [], indicativeNote: q.note, earlyWithdrawalText: tl('Early withdrawal is at the bank\'s discretion and may forfeit announced profit. Demo text.')));
    _accounts = [..._accounts, a];
    notifyListeners();
    return a;
  }

  @override
  Future<void> setTermAutoRenew(String accountId, bool autoRenew) async {
    await _wait();
    final a = account(accountId);
    final t = a.term;
    if (t == null) throw RepositoryException('not_term', tl('This is not a term investment.'));
    final nt = TermTerms(principalMinor: t.principalMinor, tenorMonths: t.tenorMonths, openedOn: t.openedOn, maturityDate: t.maturityDate, customerPct: t.customerPct, bankPct: t.bankPct,
        profitPayout: t.profitPayout, autoRenew: autoRenew, certificateNo: t.certificateNo, announcedRatesPast: t.announcedRatesPast, indicativeNote: t.indicativeNote, earlyWithdrawalText: t.earlyWithdrawalText);
    _replaceAccount(Account(id: a.id, type: a.type, name: a.name, number: a.number, branch: a.branch, contractIds: a.contractIds, openedOn: a.openedOn, openingBalanceMinor: a.openingBalanceMinor,
        balanceMinor: a.balanceMinor, holdsMinor: a.holdsMinor, availableMinor: a.availableMinor, potsTotalMinor: a.potsTotalMinor, freeToSpendMinor: a.freeToSpendMinor, profitSharing: a.profitSharing,
        minimumBalanceMinor: a.minimumBalanceMinor, salaryAccount: a.salaryAccount, isPrivate: a.isPrivate, term: nt));
    notifyListeners();
  }

  // ---------------------------------------------------------------- financing
  @override
  List<Financing> get financing => List.unmodifiable(_financing);
  @override
  Financing financingById(String id) => _financing.firstWhere((f) => f.id == id);

  @override
  EarlySettlementQuote earlySettlementQuote(String financingId) {
    final f = financingById(financingId);
    final remaining = switch (f) {
      Murabaha m => m.remainingMinor,
      Ijara i => i.remainingMinor,
      DiminishingMusharaka dm => dm.current.bankUnits * dm.unitMinor,
    };
    return EarlySettlementQuote(financingId: financingId, remainingMinor: remaining,
        note: tl('Any rebate (ibra\') on early settlement is at the bank\'s discretion, not a right. No late-payment fee applies. Illustrative. Not a Shariah ruling.'));
  }

  @override
  Future<TransferOutcome> payInstalment({required String financingId, required int instalmentNo, required String fromAccountId, required String idempotencyKey}) async {
    final existing = _outcomes[idempotencyKey];
    if (existing != null) return existing;
    await _wait();
    final f = financingById(financingId);
    final int amount;
    if (f is Murabaha) {
      final row = f.schedule.firstWhere((r) => r.no == instalmentNo);
      if (row.state != InstalmentState.overdue && row.state != InstalmentState.due) throw RepositoryException('not_due', tl('This instalment is not due yet.'));
      amount = row.amountMinor;
    } else if (f is DiminishingMusharaka) {
      final row = f.schedule.firstWhere((r) => r.no == instalmentNo);
      if (row.state != InstalmentState.due && row.state != InstalmentState.overdue) throw RepositoryException('not_due', tl('This instalment is not due yet.'));
      amount = row.instalmentMinor;
    } else if (f is Ijara) {
      final row = f.schedule.firstWhere((r) => r.no == instalmentNo);
      if (row.state != InstalmentState.due && row.state != InstalmentState.overdue) throw RepositoryException('not_due', tl('This rental is not due yet.'));
      amount = row.rentalMinor;
    } else {
      throw RepositoryException('not_due', tl('Nothing is due on this plan right now.'));
    }
    final from = account(fromAccountId);
    final quote = TransferQuote(railId: 'STANDING', railName: tl('Instalment'), feeMinor: 0, amountMinor: amount, arrival: tl('Instant'), cutoff: null, recipientName: f.name, recipientDetail: tl('Instalment {0}', [instalmentNo]),
        fromAvailableMinor: from.freeToSpendMinor, balanceAfterMinor: from.balanceMinor - amount, limitRemainingMinor: 0, problems: [], railNote: '');
    final draft = TransferDraft(id: idempotencyKey, kind: TransferKind.bill, fromAccountId: fromAccountId, amountMinor: amount);
    if (amount > from.freeToSpendMinor) {
      throw RepositoryException('insufficient', tl('Not enough free to spend. You have {0}.', [Money.format(from.freeToSpendMinor)]));
    }
    final t = _post(accountId: fromAccountId, amount: -amount, description: '${f.name} instalment $instalmentNo', category: 'financing', rail: 'STANDING',
        meta: TxnMeta(financingId: f.id, instalmentNo: instalmentNo));
    final Financing updated;
    if (f is Murabaha) {
      final rows = [for (final r in f.schedule) r.no == instalmentNo ? r.copyWith(state: InstalmentState.paid, paidOn: today.iso, txnId: t.id) : r];
      updated = f.withSchedule(rows);
    } else if (f is DiminishingMusharaka) {
      updated = f.withPaid(instalmentNo, today.iso, t.id);
    } else {
      updated = (f as Ijara).withPaid(instalmentNo, today.iso, t.id);
    }
    _financing = [for (final x in _financing) x.id == f.id ? updated : x];
    final o = TransferOutcome(id: idempotencyKey, status: OutcomeStatus.success, draft: draft, quote: quote, reference: t.reference, message: 'Instalment $instalmentNo paid. No late fee was charged.', at: nowIso, txnId: t.id, balanceAfterMinor: t.balanceAfter);
    _outcomes[idempotencyKey] = o;
    notifyListeners();
    return o;
  }

  // ---------------------------------------------------------------- payees
  @override
  List<Payee> get payees => List.unmodifiable(_payees);
  @override
  Payee payee(String id) => _payees.firstWhere((p) => p.id == id);
  @override
  List<String> get banks => d.banks;
  @override
  List<String> get purposes => d.purposes;

  @override
  Future<String?> lookupAccountName({required String bankName, required String accountNumber}) async {
    await _wait();
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 8) return null;
    final known = _payees.where((p) => p.accountNumber == digits).firstOrNull;
    if (known != null) return known.name;
    if (digits.endsWith('0000')) return null;
    return 'Demo Account Holder ${digits.substring(digits.length - 4)}';
  }

  @override
  Future<Payee> addPayee(NewPayee n) async {
    await _wait();
    if (n.name.trim().isEmpty) throw RepositoryException('name_required', tl('Enter the account holder\'s name.'));
    if (n.nickname.trim().isEmpty) throw RepositoryException('nickname_required', tl('Give this payee a nickname so you can tell them apart.'));
    if (RegExp(r'\D').hasMatch(n.accountNumber) || n.accountNumber.length < 8) throw RepositoryException('bad_account', tl('Account numbers are digits only, at least 8.'));
    if (_payees.any((p) => p.accountNumber == n.accountNumber && p.bankName == n.bankName)) throw RepositoryException('duplicate', tl('You already have this payee.'));
    final p = Payee(id: _nextId('pay'), name: n.name.trim(), nickname: n.nickname.trim(), bankName: n.bankName, branch: n.branch, accountNumber: n.accountNumber, isAmana: n.bankName == 'Amãna Bank', favourite: false, addedOn: today.iso);
    _payees = [..._payees, p];
    notifyListeners();
    return p;
  }

  @override
  Future<Payee> updatePayee(String id, {String? name, String? nickname, bool? favourite}) async {
    await _wait();
    final np = payee(id).copyWith(name: name, nickname: nickname, favourite: favourite);
    _payees = [for (final p in _payees) p.id == id ? np : p];
    notifyListeners();
    return np;
  }

  @override
  Future<void> deletePayee(String id) async {
    await _wait();
    if (_scheduled.any((s) => s.toType == 'payee' && s.toId == id && s.active)) throw RepositoryException('in_use', tl('A scheduled payment uses this payee. Cancel it first.'));
    _payees = _payees.where((p) => p.id != id).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------- billers
  @override
  List<Biller> get billers => d.billers;
  @override
  Biller biller(String id) => d.billers.firstWhere((b) => b.id == id);
  @override
  List<BillAccount> get billAccounts => List.unmodifiable(_billAccounts);

  @override
  Future<BillAccount> addBillAccount({required String billerId, required String nickname, required String reference}) async {
    await _wait();
    if (reference.trim().length < 4) throw RepositoryException('bad_reference', tl('Enter the {0} ({1}).', [biller(billerId).referenceLabel.toLowerCase(), biller(billerId).referenceHint]));
    final b = BillAccount(_nextId('bill'), billerId, nickname.trim().isEmpty ? biller(billerId).short : nickname.trim(), reference.trim(), 0, 15);
    _billAccounts = [..._billAccounts, b];
    notifyListeners();
    return b;
  }

  @override
  Future<void> removeBillAccount(String id) async {
    await _wait();
    _billAccounts = _billAccounts.where((b) => b.id != id).toList();
    notifyListeners();
  }

  @override
  Future<int> fetchBillAmount(String billAccountId) async {
    await _wait();
    final b = _billAccounts.firstWhere((x) => x.id == billAccountId);
    return b.typicalAmountMinor == 0 ? 245000 : b.typicalAmountMinor;
  }

  // ---------------------------------------------------------------- scheduled
  @override
  List<Scheduled> get scheduled => List.unmodifiable(_scheduled);

  @override
  Future<Scheduled> createScheduled({required String name, required String kind, required String fromAccountId, required String toType, required String toId, required int amountMinor, required int dayOfMonth}) async {
    await _wait();
    if (amountMinor <= 0) throw RepositoryException('amount_required', tl('Enter an amount.'));
    var next = Ymd(today.y, today.m, dayOfMonth.clamp(1, 28));
    if (next.compareTo(today) <= 0) next = next.addMonths(1);
    final s = Scheduled(id: _nextId('sch'), name: name, kind: kind, fromAccountId: fromAccountId, toType: toType, toId: toId, amountMinor: amountMinor, amountIsVariable: false, dayOfMonth: dayOfMonth, nextRunOn: next.iso, active: true, lastRun: null, note: null);
    _scheduled = [..._scheduled, s];
    notifyListeners();
    return s;
  }

  @override
  Future<void> setScheduledActive(String id, bool active) async {
    await _wait();
    _scheduled = [for (final s in _scheduled) s.id == id ? s.copyWith(active: active) : s];
    notifyListeners();
  }

  @override
  Future<void> updateScheduledAmount(String id, int amountMinor) async {
    await _wait();
    _scheduled = [for (final s in _scheduled) s.id == id ? s.copyWith(amountMinor: amountMinor) : s];
    notifyListeners();
  }

  @override
  Future<void> cancelScheduled(String id) async {
    await _wait();
    _scheduled = _scheduled.where((s) => s.id != id).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------- transfers
  @override
  List<Rail> get rails => d.rails;
  @override
  Rail rail(String id) => d.rails.firstWhere((r) => r.id == id);

  @override
  TransferQuote quote(TransferDraft draft) {
    final from = account(draft.fromAccountId);
    final railId = railFor(draft.kind, draft.amountMinor, preferred: draft.preferredRail, rails: {for (final x in d.rails) x.id: (x.minMinor, x.maxMinor)});
    final r = rail(railId);
    final fee = r.feeMinor;
    var name = '', detail = '';
    final extra = <Problem>[];
    switch (draft.kind) {
      case TransferKind.own:
        final to = draft.toAccountId == null ? null : account(draft.toAccountId!);
        name = to?.name ?? '';
        detail = to == null ? '' : to.maskedNumber;
        if (to == null) extra.add(Problem('recipient_required', tl('Choose where the money goes.')));
        if (to != null && to.id == from.id) extra.add(Problem('same_account', tl('Choose a different account to move money into.')));
      case TransferKind.amana:
      case TransferKind.otherBank:
        final p = draft.payeeId == null ? null : payee(draft.payeeId!);
        name = p?.name ?? draft.newPayee?.name ?? '';
        detail = p == null ? (draft.newPayee == null ? '' : '${draft.newPayee!.bankName} ${draft.newPayee!.accountNumber}') : '${p.bankName} ${p.maskedAccount}';
        if (p == null && draft.newPayee == null) extra.add(Problem('recipient_required', tl('Choose a payee.')));
      case TransferKind.bill:
        final b = draft.billAccountId == null ? null : _billAccounts.where((x) => x.id == draft.billAccountId).firstOrNull;
        name = b == null ? '' : biller(b.billerId).name;
        detail = b == null ? '' : '${b.nickname} · ${b.reference}';
        if (b == null) extra.add(Problem('recipient_required', tl('Choose a bill.')));
      case TransferKind.qr:
        name = draft.merchant?.name ?? '';
        detail = draft.merchant == null ? '' : tl('{0} · LANKAQR', [draft.merchant!.city]);
        if (draft.merchant == null) extra.add(Problem('recipient_required', tl('Scan a merchant code first.')));
    }
    final limit = _limits[limitKeyFor(draft.kind).name]!;
    final problems = [
      ...extra,
      ...validateAmount(amountMinor: draft.amountMinor, rail: r, limit: limit, availableMinor: from.freeToSpendMinor, feeMinor: fee),
    ];
    return TransferQuote(railId: railId, railName: r.name, feeMinor: fee, amountMinor: draft.amountMinor, arrival: r.arrival, cutoff: r.cutoff, recipientName: name, recipientDetail: detail,
        fromAvailableMinor: from.freeToSpendMinor, balanceAfterMinor: from.balanceMinor - draft.amountMinor - fee, limitRemainingMinor: limit.remainingTodayMinor, problems: problems, railNote: r.note);
  }

  @override
  TransferOutcome? outcome(String id) => _outcomes[id];

  @override
  Future<TransferOutcome> authorise(TransferDraft draft, {required String otp}) async {
    final prior = _outcomes[draft.id];
    if (prior != null) return prior;
    await _wait();
    if (otp != '123456') throw RepositoryException('invalid_otp', tl('That code is not right. Check the SMS and try again. Nothing was sent.'));
    final q = quote(draft);
    if (!q.ok) throw RepositoryException('validation', q.problems.first.message);

    final isOther = draft.kind == TransferKind.otherBank;
    final unknown = sim.takeUnknown() || (isOther && draft.amountMinor == 1300000);
    final fail = sim.takeFail();

    if (draft.scheduleOn != null) {
      final s = Scheduled(id: _nextId('sch'), name: 'One-off to ${q.recipientName}', kind: 'transfer', fromAccountId: draft.fromAccountId, toType: draft.kind == TransferKind.own ? 'account' : 'payee',
          toId: draft.toAccountId ?? draft.payeeId ?? '', amountMinor: draft.amountMinor, amountIsVariable: false, dayOfMonth: draft.scheduleOn!.d, nextRunOn: draft.scheduleOn!.iso, active: true, lastRun: null, note: tl('One-off'));
      _scheduled = [..._scheduled, s];
      return _finish(draft, q, OutcomeStatus.success, tl('Scheduled for {0}. Nothing has moved yet.', [Dates.format(draft.scheduleOn!)]), _nextRef('SC'));
    }
    if (fail) {
      final t = _post(accountId: draft.fromAccountId, amount: -draft.amountMinor, description: _describe(draft, q), category: _category(draft), rail: q.railId, status: TxnStatus.failed,
          meta: TxnMeta(failureReason: tl('The receiving side declined it. You were not charged.'), purpose: draft.purpose));
      return _finish(draft, q, OutcomeStatus.failed, tl('It did not go through. You were not charged. Nothing moved, so it is safe to try again.'), t.reference, txnId: t.id);
    }
    if (unknown) {
      final t = _post(accountId: draft.fromAccountId, amount: -draft.amountMinor, description: _describe(draft, q), category: _category(draft), rail: q.railId, status: TxnStatus.pending,
          counterparty: _cp(draft, q), meta: TxnMeta(purpose: draft.purpose, payeeId: draft.payeeId, note: tl('Waiting for the receiving bank to confirm.')));
      return _finish(draft, q, OutcomeStatus.unknown, tl('Money has not been confirmed as moved. Do not retry yet. Check the status in a few minutes.'), t.reference, txnId: t.id);
    }
    return _complete(draft, q);
  }

  String _describe(TransferDraft d, TransferQuote q) => switch (d.kind) {
        TransferKind.own => 'Transfer to ${q.recipientName}',
        TransferKind.amana || TransferKind.otherBank => 'Transfer to ${q.recipientName}',
        TransferKind.bill => 'Bill payment · ${q.recipientName}',
        TransferKind.qr => 'LANKAQR · ${q.recipientName}',
      };
  String _category(TransferDraft d) => switch (d.kind) { TransferKind.own => 'transfer', TransferKind.amana || TransferKind.otherBank => 'transfer', TransferKind.bill => 'bills', TransferKind.qr => 'shopping' };
  Counterparty? _cp(TransferDraft d, TransferQuote q) {
    if (d.kind == TransferKind.qr) return Counterparty(name: q.recipientName, merchant: d.merchant);
    if (d.payeeId != null) {
      final p = payee(d.payeeId!);
      return Counterparty(name: p.name, bank: p.bankName, account: p.accountNumber);
    }
    return Counterparty(name: q.recipientName);
  }

  TransferOutcome _complete(TransferDraft draft, TransferQuote q) {
    final cp = _cp(draft, q);
    final meta = TxnMeta(payeeId: draft.payeeId, billAccountId: draft.billAccountId, merchant: draft.merchant, purpose: draft.purpose, note: draft.note);
    final t = _post(accountId: draft.fromAccountId, amount: -draft.amountMinor, description: _describe(draft, q), category: _category(draft), rail: q.railId, counterparty: cp, meta: meta);
    String? feeId;
    if (q.feeMinor > 0) {
      final f = _post(accountId: draft.fromAccountId, amount: -q.feeMinor, description: '${q.railName} fee', category: 'fees', rail: q.railId, meta: TxnMeta(parentTxnId: t.id));
      feeId = f.id;
    }
    if (draft.kind == TransferKind.own && draft.toAccountId != null) {
      _post(accountId: draft.toAccountId!, amount: draft.amountMinor, description: 'Transfer from ${account(draft.fromAccountId).name}', category: 'transfer', rail: 'AMANA_INTERNAL', meta: TxnMeta(counterTxnId: t.id));
    }
    // Sadaqah round-up on QR spend.
    final cfg = _prefs.roundUp;
    if (draft.kind == TransferKind.qr && cfg.enabled && !cfg.paused) {
      final add = roundUpMinor(draft.amountMinor, cfg.incrementMinor);
      if (add > 0 && roundUpThisMonthMinor + add <= cfg.monthlyCapMinor && account(draft.fromAccountId).freeToSpendMinor >= add + q.feeMinor) {
        _addPotEntry(cfg.potId, add, 'roundup', note: 'Round-up on ${q.recipientName}', txnId: t.id);
      }
    }
    final key = limitKeyFor(draft.kind).name;
    final lim = _limits[key]!;
    _limits = {..._limits, key: lim.copyWith(usedTodayMinor: lim.usedTodayMinor + draft.amountMinor)};
    final o = TransferOutcome(id: draft.id, status: OutcomeStatus.success, draft: draft, quote: q, reference: t.reference, message: 'Sent. ${Money.format(draft.amountMinor)} to ${q.recipientName}.', at: nowIso,
        txnId: t.id, feeTxnId: feeId, balanceAfterMinor: account(draft.fromAccountId).balanceMinor);
    _outcomes[draft.id] = o;
    notifyListeners();
    return o;
  }

  TransferOutcome _finish(TransferDraft draft, TransferQuote q, OutcomeStatus s, String msg, String ref, {String? txnId}) {
    final o = TransferOutcome(id: draft.id, status: s, draft: draft, quote: q, reference: ref, message: msg, at: nowIso, txnId: txnId, balanceAfterMinor: account(draft.fromAccountId).balanceMinor);
    _outcomes[draft.id] = o;
    notifyListeners();
    return o;
  }

  @override
  Future<TransferOutcome> checkOutcome(String outcomeId) async {
    await _wait();
    final o = _outcomes[outcomeId];
    if (o == null) throw RepositoryException('unknown_outcome', tl('We cannot find that payment.'));
    if (o.status != OutcomeStatus.unknown && o.status != OutcomeStatus.pending) return o;
    final t = o.txnId == null ? null : transaction(o.txnId!);
    if (t == null) return o;
    // Resolve: the receiving bank confirmed it.
    final acc = account(t.accountId);
    final settledBalance = acc.balanceMinor + t.amount;
    _replaceAccount(acc.copyWith(balanceMinor: settledBalance, holdsMinor: acc.holdsMinor + t.amount));
    final nt = t.copyWith(status: TxnStatus.completed, balanceAfter: settledBalance);
    _txns = [for (final x in _txns) x.id == t.id ? nt : x];
    if (o.quote.feeMinor > 0) _post(accountId: t.accountId, amount: -o.quote.feeMinor, description: '${o.quote.railName} fee', category: 'fees', rail: o.quote.railId, meta: TxnMeta(parentTxnId: t.id));
    final key = limitKeyFor(o.draft.kind).name;
    final lim = _limits[key]!;
    _limits = {..._limits, key: lim.copyWith(usedTodayMinor: lim.usedTodayMinor + o.draft.amountMinor)};
    final r = o.copyWith(status: OutcomeStatus.success, message: 'Confirmed. ${Money.format(o.draft.amountMinor)} reached ${o.quote.recipientName}.', balanceAfterMinor: account(t.accountId).balanceMinor);
    _outcomes[outcomeId] = r;
    notifyListeners();
    return r;
  }

  @override
  Future<QrPayload> decodeQr(String raw) async {
    await _wait();
    const merchants = [
      Merchant('Perera & Sons Pharmacy', 'Colombo 4', '5912', 'LK-QR-0012'),
      Merchant('Green Leaf Cafe', 'Colombo 7', '5812', 'LK-QR-0044'),
      Merchant('Keells Super (demo)', 'Colombo 3', '5411', 'LK-QR-0071'),
    ];
    final i = raw.hashCode.abs() % merchants.length;
    final named = merchants.where((m) => raw.toLowerCase().startsWith('demo:') && m.name.toLowerCase().contains(raw.substring(5).toLowerCase())).firstOrNull;
    return QrPayload(merchant: named ?? merchants[i], raw: raw);
  }

  // ---------------------------------------------------------------- cards
  @override
  List<BankCard> get cards => List.unmodifiable([for (final c in _cards) _withSpent(c)]);

  /// Spent today is derived from the ledger (held and pending card debits plus today's completed ones), as on the web.
  BankCard _withSpent(BankCard c) {
    final sp = cardSpentToday(_txns, today);
    return c.copyWith(limits: c.limits.copyWith(atmSpentTodayMinor: sp.atm, posSpentTodayMinor: sp.pos));
  }
  @override
  BankCard card(String id) => _withSpent(_cards.firstWhere((c) => c.id == id));
  Future<BankCard> _putCard(BankCard c) async {
    _cards = [for (final x in _cards) x.id == c.id ? c : x];
    notifyListeners();
    return c;
  }

  @override
  Future<BankCard> setCardFrozen(String cardId, bool frozen) async {
    await _wait();
    return _putCard(card(cardId).copyWith(frozen: frozen));
  }

  @override
  Future<BankCard> setCardControl(String cardId, String control, bool enabled) async {
    await _wait();
    final c = card(cardId);
    final nc = switch (control) {
      'online' => c.controls.copyWith(online: enabled),
      'overseas' => c.controls.copyWith(overseas: enabled),
      'contactless' => c.controls.copyWith(contactless: enabled),
      'atm' => c.controls.copyWith(atm: enabled),
      _ => throw RepositoryException('bad_control', tl('Unknown control {0}.', [control])),
    };
    return _putCard(c.copyWith(controls: nc));
  }

  @override
  Future<BankCard> setCardLimits(String cardId, {int? atmDailyMinor, int? posDailyMinor}) async {
    await _wait();
    final c = card(cardId);
    if (atmDailyMinor != null && atmDailyMinor > c.limits.atmDailyBankMaxMinor) throw RepositoryException('over_bank_max', tl('The ATM limit cannot go above {0}.', [Money.format(c.limits.atmDailyBankMaxMinor)]));
    if (posDailyMinor != null && posDailyMinor > c.limits.posDailyBankMaxMinor) throw RepositoryException('over_bank_max', tl('The card spend limit cannot go above {0}.', [Money.format(c.limits.posDailyBankMaxMinor)]));
    return _putCard(c.copyWith(limits: c.limits.copyWith(atmDailyUserMinor: atmDailyMinor, posDailyUserMinor: posDailyMinor)));
  }

  @override
  Future<void> reportCardLost(String cardId) async {
    await _wait();
    await _putCard(card(cardId).copyWith(frozen: true));
  }

  // ---------------------------------------------------------------- zakat
  @override
  Zakat get zakat => d.zakat;
  @override
  ZakatSettings get zakatSettings => _zakatSettings;
  @override
  Future<void> saveZakatSettings(ZakatSettings s) async {
    await _wait();
    _zakatSettings = s;
    notifyListeners();
  }

  @override
  List<ZakatInput> zakatInputs() {
    final out = <ZakatInput>[];
    for (final s in d.zakat.suggestions) {
      var value = s.valueMinor;
      if (s.sourceAccountId != null) value = account(s.sourceAccountId!).balanceMinor;
      value = _zakatSettings.overrides[s.id] ?? value;
      out.add(ZakatInput(id: s.id, label: s.label, valueMinor: value, isLiability: s.isLiability, included: _zakatSettings.included[s.id] ?? true));
    }
    return [...out, ..._zakatSettings.customInputs];
  }

  @override
  List<ZakatPayment> get zakatHistory => List.unmodifiable(_zakatHistory);

  @override
  Future<ZakatPayment> payZakat(ZakatPayRequest r) async {
    final dup = _zakatHistory.where((z) => z.receiptNo == 'ZK-${r.id}').firstOrNull;
    if (dup != null) return dup;
    await _wait();
    if (r.totalMinor <= 0) throw RepositoryException('amount_required', tl('Choose who receives your Zakat.'));
    final acc = account(r.fromAccountId);
    if (r.totalMinor > acc.freeToSpendMinor) throw RepositoryException('insufficient', tl('Not enough free to spend. You have {0}.', [Money.format(acc.freeToSpendMinor)]));
    for (final rec in r.recipients.where((x) => x.amountMinor > 0)) {
      final c = charity(rec.charityId);
      _post(accountId: r.fromAccountId, amount: -rec.amountMinor, description: 'Zakat · ${c.name}', category: 'giving', rail: 'BANK', counterparty: Counterparty(name: c.name, charityId: c.id), meta: TxnMeta(charityId: c.id, note: 'Zakat'));
    }
    final p = ZakatPayment(paidOn: today.iso, hijriLabel: HijriDate.fromGregorian(today).format(), receiptNo: 'ZK-${r.id}', totalMinor: r.totalMinor, basis: r.basis, netZakatableMinor: r.netZakatableMinor, recipients: r.recipients, note: 'Paid from ${acc.name}.', aqad: d.zakat.lastPayment.aqad);
    _zakatHistory = [p, ..._zakatHistory];
    notifyListeners();
    return p;
  }

  // ---------------------------------------------------------------- giving
  @override
  List<Charity> get charities => d.charities;
  @override
  Charity charity(String id) => d.charities.firstWhere((c) => c.id == id);

  @override
  Future<TransferOutcome> donate({required String charityId, required int amountMinor, required String fromAccountId, required String idempotencyKey}) async {
    final prior = _outcomes[idempotencyKey];
    if (prior != null) return prior;
    await _wait();
    final c = charity(charityId);
    final from = account(fromAccountId);
    final draft = TransferDraft(id: idempotencyKey, kind: TransferKind.amana, fromAccountId: fromAccountId, amountMinor: amountMinor, purpose: 'Charity (Sadaqah)');
    final q = TransferQuote(railId: 'BANK', railName: 'Donation', feeMinor: 0, amountMinor: amountMinor, arrival: tl('Instant'), cutoff: null, recipientName: c.name, recipientDetail: 'demo charity', fromAvailableMinor: from.freeToSpendMinor,
        balanceAfterMinor: from.balanceMinor - amountMinor, limitRemainingMinor: 0, problems: const [], railNote: '');
    if (amountMinor <= 0) throw RepositoryException('amount_required', tl('Enter an amount.'));
    if (amountMinor > from.freeToSpendMinor) throw RepositoryException('insufficient', tl('Not enough free to spend. You have {0}.', [Money.format(from.freeToSpendMinor)]));
    final t = _post(accountId: fromAccountId, amount: -amountMinor, description: 'Sadaqah · ${c.name}', category: 'giving', rail: 'BANK', counterparty: Counterparty(name: c.name, charityId: c.id), meta: TxnMeta(charityId: c.id, purpose: 'Charity (Sadaqah)'));
    final o = TransferOutcome(id: idempotencyKey, status: OutcomeStatus.success, draft: draft, quote: q, reference: t.reference, message: 'Given. ${Money.format(amountMinor)} to ${c.name}.', at: nowIso, txnId: t.id, balanceAfterMinor: t.balanceAfter);
    _outcomes[idempotencyKey] = o;
    notifyListeners();
    return o;
  }

  @override
  Future<TransferOutcome> purify({required String charityId, required int amountMinor, required String fromAccountId, required String idempotencyKey}) async {
    final prior = _outcomes[idempotencyKey];
    if (prior != null) return prior;
    await _wait();
    final c = charity(charityId);
    final from = account(fromAccountId);
    if (amountMinor <= 0) throw RepositoryException('amount_required', tl('Enter an amount.'));
    if (amountMinor > from.freeToSpendMinor) throw RepositoryException('insufficient', tl('Not enough free to spend. You have {0}.', [Money.format(from.freeToSpendMinor)]));
    final draft = TransferDraft(id: idempotencyKey, kind: TransferKind.amana, fromAccountId: fromAccountId, amountMinor: amountMinor, purpose: tl('Purification'));
    final q = TransferQuote(railId: 'BANK', railName: 'Donation', feeMinor: 0, amountMinor: amountMinor, arrival: tl('Instant'), cutoff: null, recipientName: c.name, recipientDetail: 'demo charity', fromAvailableMinor: from.freeToSpendMinor,
        balanceAfterMinor: from.balanceMinor - amountMinor, limitRemainingMinor: 0, problems: const [], railNote: '');
    final t = _post(accountId: fromAccountId, amount: -amountMinor, description: 'Purification · ${c.name}', category: 'giving', rail: 'BANK', counterparty: Counterparty(name: c.name, charityId: c.id), meta: TxnMeta(charityId: c.id, note: tl('Purification')));
    final o = TransferOutcome(id: idempotencyKey, status: OutcomeStatus.success, draft: draft, quote: q, reference: t.reference, message: 'Given as purification. ${Money.format(amountMinor)} to ${c.name}.', at: nowIso, txnId: t.id, balanceAfterMinor: t.balanceAfter);
    _outcomes[idempotencyKey] = o;
    notifyListeners();
    return o;
  }

  @override
  RoundUpSettings get roundUp => _prefs.roundUp;
  @override
  Future<void> setRoundUp(RoundUpSettings s) async {
    await _wait();
    _prefs = _prefs.copyWith(roundUp: s);
    notifyListeners();
  }

  @override
  int get roundUpThisMonthMinor {
    final pot = _pots.where((p) => p.id == _prefs.roundUp.potId).firstOrNull;
    if (pot == null) return 0;
    return pot.ledger.where((e) => e.kind == 'roundup' && e.at.startsWith(today.monthKey)).fold(0, (a, e) => a + e.amount);
  }

  @override
  List<Transaction> givingHistory() => _txns.where((t) => t.category == 'giving').toList(growable: false);

  // ---------------------------------------------------------------- notifications
  @override
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  @override
  int get unreadCount => _notifications.where((n) => !n.read).length;
  @override
  Future<void> markNotificationRead(String id) async {
    _notifications = [for (final n in _notifications) n.id == id ? n.copyWith(read: true) : n];
    notifyListeners();
  }

  @override
  Future<void> markAllNotificationsRead() async {
    await _wait();
    _notifications = [for (final n in _notifications) n.copyWith(read: true)];
    notifyListeners();
  }

  @override
  Future<void> setQuietWindow(QuietWindow w) async {
    await _wait();
    _prefs = _prefs.copyWith(quietWindow: w);
    notifyListeners();
  }

  // ---------------------------------------------------------------- devices & limits
  @override
  List<Device> get devices => List.unmodifiable(_devices);
  @override
  Future<void> revokeDevice(String id) async {
    await _wait();
    final dv = _devices.firstWhere((x) => x.id == id);
    if (dv.current) throw RepositoryException('current_device', tl('This is the phone you are using. Sign out instead.'));
    _devices = [for (final x in _devices) x.id == id ? x.copyWith(revokedOn: today.iso, trusted: false) : x];
    notifyListeners();
  }

  @override
  Future<void> setDeviceTrusted(String id, bool trusted) async {
    await _wait();
    _devices = [for (final x in _devices) x.id == id ? x.copyWith(trusted: trusted) : x];
    notifyListeners();
  }

  @override
  LimitSet limit(LimitKey key) => _limits[key.name]!;
  @override
  Map<LimitKey, LimitSet> get limits => {for (final k in LimitKey.values) k: _limits[k.name]!};
  @override
  int get cardAtmBankMaxMinor => d.cardAtmMaxMinor;
  @override
  int get cardPosBankMaxMinor => d.cardPosMaxMinor;
  @override
  Future<void> setUserLimit(LimitKey key, int dailyUserMinor) async {
    await _wait();
    final l = limit(key);
    if (dailyUserMinor > l.dailyMaxMinor) throw RepositoryException('over_bank_max', tl('Your limit cannot go above the bank maximum of {0}.', [Money.format(l.dailyMaxMinor)]));
    if (dailyUserMinor < 0) throw RepositoryException('bad_limit', tl('Enter a limit of zero or more.'));
    _limits = {..._limits, key.name: l.copyWith(dailyUserMinor: dailyUserMinor)};
    notifyListeners();
  }

  // ---------------------------------------------------------------- branches & help
  @override
  List<Branch> get branches => d.branches;
  @override
  HelpInfo get help => d.help;

  // ---------------------------------------------------------------- Me feature extensions
  Map<LimitKey, TempIncrease> _temp = {};

  @override
  Future<void> renameDevice(String id, String name) async {
    await _wait();
    final n = name.trim();
    if (n.isEmpty || n.length > 40) throw RepositoryException('bad_name', tl('Use 1 to 40 characters for a device name.'));
    _devices = [for (final x in _devices) x.id == id ? x.copyWith(name: n) : x];
    notifyListeners();
  }

  @override
  Map<LimitKey, TempIncrease> get tempIncreases => Map.unmodifiable(_temp);

  @override
  Future<void> requestTemporaryIncrease(LimitKey key, int newMinor, {required String otp}) async {
    await _wait();
    if (otp != '123456') throw RepositoryException('invalid_otp', tl('That code is not right. Check the SMS and try again. Nothing was changed.'));
    final l = limit(key);
    if (newMinor > l.dailyMaxMinor) throw RepositoryException('over_bank_max', tl('The bank maximum is {0} a day.', [Money.format(l.dailyMaxMinor)]));
    if (newMinor <= l.dailyUserMinor) throw RepositoryException('not_above', tl('Choose more than your current limit.'));
    _temp = {..._temp, key: TempIncrease(key: key, previousMinor: _temp[key]?.previousMinor ?? l.dailyUserMinor, raisedToMinor: newMinor, until: '${today.iso}T23:59:59+05:30')};
    _limits = {..._limits, key.name: l.copyWith(dailyUserMinor: newMinor)};
    notifyListeners();
  }

  @override
  Future<void> endTemporaryIncrease(LimitKey key) async {
    await _wait();
    final t = _temp[key];
    if (t == null) return;
    _limits = {..._limits, key.name: limit(key).copyWith(dailyUserMinor: t.previousMinor)};
    _temp = {..._temp}..remove(key);
    notifyListeners();
  }

  @override
  Future<void> resetDemoData() async {
    await _wait();
    _reset(d);
    _temp = {};
    notifyListeners();
  }
}
