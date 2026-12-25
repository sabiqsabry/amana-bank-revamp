/// Typed, immutable models for everything in shared/SCHEMA.md. Money = integer minor units.
library;

import 'json.dart';
import 'l10n.dart';

enum ContractId {
  wadiah, qard, mudaraba, murabaha, ijara, diminishingMusharaka, wakala, tijara;
  static ContractId parse(String s) => ContractId.values.firstWhere((c) => c.name == s);
}

enum TxnStatus { completed, pending, held, failed;
  static TxnStatus parse(String s) => TxnStatus.values.byName(s);
}

enum InstalmentState { paid, due, overdue, upcoming;
  static InstalmentState parse(String s) => InstalmentState.values.byName(s);
}

class Contract {
  const Contract({required this.id, required this.name, required this.meaning, required this.appliesTo, required this.explainer});
  final ContractId id;
  final L10n name, meaning, explainer;
  final List<String> appliesTo;
  factory Contract.fromJson(Json j) => Contract(
        id: ContractId.parse(j['id'] as String), name: L10n.fromJson(j['name']), meaning: L10n.fromJson(j['meaning']),
        appliesTo: strList(j['appliesTo']), explainer: L10n.fromJson(j['explainer']));
}

class QuietWindow {
  const QuietWindow({required this.enabled, required this.minutesAround, required this.prayers, required this.city, required this.exceptions});
  final bool enabled;
  final int minutesAround;
  final List<String> prayers, exceptions;
  final String city;
  factory QuietWindow.fromJson(Json j) => QuietWindow(enabled: j['enabled'] as bool, minutesAround: asInt(j['minutesAround']),
      prayers: strList(j['prayers']), city: j['city'] as String, exceptions: strList(j['exceptions']));
  QuietWindow copyWith({bool? enabled, int? minutesAround, List<String>? prayers, String? city}) => QuietWindow(
      enabled: enabled ?? this.enabled, minutesAround: minutesAround ?? this.minutesAround, prayers: prayers ?? this.prayers, city: city ?? this.city, exceptions: exceptions);
}

class RoundUpSettings {
  const RoundUpSettings({required this.enabled, required this.incrementMinor, required this.monthlyCapMinor, required this.potId, required this.paused});
  final bool enabled, paused;
  final int incrementMinor, monthlyCapMinor;
  final String potId;
  factory RoundUpSettings.fromJson(Json j) => RoundUpSettings(enabled: j['enabled'] as bool, incrementMinor: asInt(j['incrementMinor']),
      monthlyCapMinor: asInt(j['monthlyCapMinor']), potId: j['potId'] as String, paused: j['paused'] as bool);
  RoundUpSettings copyWith({bool? enabled, bool? paused, int? incrementMinor, int? monthlyCapMinor, String? potId}) => RoundUpSettings(
      enabled: enabled ?? this.enabled, paused: paused ?? this.paused, incrementMinor: incrementMinor ?? this.incrementMinor,
      monthlyCapMinor: monthlyCapMinor ?? this.monthlyCapMinor, potId: potId ?? this.potId);
}

class Preferences {
  const Preferences({required this.language, required this.theme, required this.textScale, required this.reducedMotion, required this.hideBalances,
      required this.biometricEnabled, required this.hijriDates, required this.quietWindow, required this.roundUp, required this.ramadanMode});
  final Lang language;
  final String theme;
  final double textScale;
  final bool reducedMotion, hideBalances, biometricEnabled, hijriDates, ramadanMode;
  final QuietWindow quietWindow;
  final RoundUpSettings roundUp;
  factory Preferences.fromJson(Json j) => Preferences(
        language: Lang.parse(j['language'] as String?), theme: j['theme'] as String, textScale: (j['textScale'] as num).toDouble(),
        reducedMotion: j['reducedMotion'] as bool, hideBalances: j['hideBalances'] as bool, biometricEnabled: j['biometricEnabled'] as bool,
        hijriDates: j['hijriDates'] as bool, quietWindow: QuietWindow.fromJson(asJson(j['quietWindow'])),
        roundUp: RoundUpSettings.fromJson(asJson(asJson(j['giving'])['roundUp'])), ramadanMode: asJson(j['ramadanMode'])['enabled'] as bool);
  Preferences copyWith({bool? biometricEnabled, bool? hijriDates, bool? ramadanMode, QuietWindow? quietWindow, RoundUpSettings? roundUp}) => Preferences(
      language: language, theme: theme, textScale: textScale, reducedMotion: reducedMotion, hideBalances: hideBalances,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled, hijriDates: hijriDates ?? this.hijriDates,
      quietWindow: quietWindow ?? this.quietWindow, roundUp: roundUp ?? this.roundUp, ramadanMode: ramadanMode ?? this.ramadanMode);
}

class User {
  const User({required this.id, required this.firstName, required this.fullName, required this.initials, required this.dateOfBirth, required this.age,
      required this.occupation, required this.city, required this.address, required this.email, required this.mobile, required this.username,
      required this.lastLoginAt, required this.customerSince, required this.segment, required this.preferences});
  final String id, firstName, fullName, initials, dateOfBirth, occupation, city, address, email, mobile, username, lastLoginAt, customerSince, segment;
  final int age;
  final Preferences preferences;
  factory User.fromJson(Json j) => User(id: j['id'], firstName: j['firstName'], fullName: j['fullName'], initials: j['initials'], dateOfBirth: j['dateOfBirth'],
      age: asInt(j['age']), occupation: j['occupation'], city: j['city'], address: j['address'], email: j['email'], mobile: j['mobile'], username: j['username'],
      lastLoginAt: j['lastLoginAt'], customerSince: j['customerSince'], segment: j['segment'], preferences: Preferences.fromJson(asJson(j['preferences'])));
  User copyWith({Preferences? preferences, String? email, String? mobile}) => User(id: id, firstName: firstName, fullName: fullName, initials: initials,
      dateOfBirth: dateOfBirth, age: age, occupation: occupation, city: city, address: address, email: email ?? this.email, mobile: mobile ?? this.mobile,
      username: username, lastLoginAt: lastLoginAt, customerSince: customerSince, segment: segment, preferences: preferences ?? this.preferences);
}

class CalendarInfo {
  const CalendarInfo({required this.today, required this.hijriApprox, required this.hijriNote, required this.ramadanStartApprox, required this.daysToRamadan,
      required this.ledgerWindowStart, required this.prayerTimes, required this.prayerCity, required this.prayerLabel});
  final String today, hijriApprox, hijriNote, ramadanStartApprox, ledgerWindowStart, prayerCity, prayerLabel;
  final int daysToRamadan;
  final Map<String, String> prayerTimes;
  factory CalendarInfo.fromJson(Json j) {
    final p = asJson(j['prayerTimes']);
    return CalendarInfo(today: j['today'], hijriApprox: j['hijriApprox'], hijriNote: j['hijriNote'], ramadanStartApprox: j['ramadanStartApprox'],
        daysToRamadan: asInt(j['daysToRamadan']), ledgerWindowStart: j['ledgerWindowStart'], prayerCity: p['city'], prayerLabel: p['label'],
        prayerTimes: {for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) k: p[k] as String});
  }
}

// ------------------------------------------------------------------ accounts

class ProfitSharing {
  const ProfitSharing(this.customerPct, this.bankPct, this.label);
  final int customerPct, bankPct;
  final String label;
  factory ProfitSharing.fromJson(Json j) => ProfitSharing(asInt(j['customerPct']), asInt(j['bankPct']), j['label'] as String);
}

class AnnouncedRatePast {
  const AnnouncedRatePast(this.month, this.annualisedRateBps, this.announcedOn, this.basis);
  final String month, announcedOn, basis;
  final int annualisedRateBps;
  factory AnnouncedRatePast.fromJson(Json j) => AnnouncedRatePast(j['month'], asInt(j['annualisedRateBps']), j['announcedOn'], j['basis']);
}

class TermTerms {
  const TermTerms({required this.principalMinor, required this.tenorMonths, required this.openedOn, required this.maturityDate, required this.customerPct,
      required this.bankPct, required this.profitPayout, required this.autoRenew, required this.certificateNo, required this.announcedRatesPast,
      required this.indicativeNote, required this.earlyWithdrawalText});
  final int principalMinor, tenorMonths, customerPct, bankPct;
  final String openedOn, maturityDate, profitPayout, certificateNo, indicativeNote, earlyWithdrawalText;
  final bool autoRenew;
  final List<AnnouncedRatePast> announcedRatesPast;
  factory TermTerms.fromJson(Json j) {
    final r = asJson(j['ratio']);
    return TermTerms(principalMinor: asInt(j['principalMinor']), tenorMonths: asInt(j['tenorMonths']), openedOn: j['openedOn'], maturityDate: j['maturityDate'],
        customerPct: asInt(r['customerPct']), bankPct: asInt(r['bankPct']), profitPayout: j['profitPayout'], autoRenew: j['autoRenew'], certificateNo: j['certificateNo'],
        announcedRatesPast: jsonList(j['announcedRatesPast']).map(AnnouncedRatePast.fromJson).toList(), indicativeNote: j['indicativeNote'], earlyWithdrawalText: j['earlyWithdrawalText']);
  }
}

class Account {
  const Account({required this.id, required this.type, required this.name, required this.number, required this.branch, required this.contractIds, required this.openedOn,
      required this.openingBalanceMinor, required this.balanceMinor, required this.holdsMinor, required this.availableMinor, required this.potsTotalMinor,
      required this.freeToSpendMinor, required this.profitSharing, required this.minimumBalanceMinor, required this.salaryAccount, required this.isPrivate, required this.term});
  final String id, type, name, number, branch, openedOn;
  final List<ContractId> contractIds;
  final int openingBalanceMinor, balanceMinor, holdsMinor, availableMinor, potsTotalMinor, freeToSpendMinor, minimumBalanceMinor;
  final ProfitSharing? profitSharing;
  final bool salaryAccount, isPrivate;
  final TermTerms? term;
  bool get isTerm => type == 'term_investment';
  /// `•••• 4417`
  String get maskedNumber => number.length <= 4 ? number : '\u2022\u2022\u2022\u2022 ${number.substring(number.length - 4)}';
  factory Account.fromJson(Json j) => Account(id: j['id'], type: j['type'], name: j['name'], number: j['number'], branch: j['branch'],
      contractIds: strList(j['contractIds']).map(ContractId.parse).toList(), openedOn: j['openedOn'], openingBalanceMinor: asInt(j['openingBalanceMinor']),
      balanceMinor: asInt(j['balanceMinor']), holdsMinor: asInt(j['holdsMinor']), availableMinor: asInt(j['availableMinor']), potsTotalMinor: asInt(j['potsTotalMinor']),
      freeToSpendMinor: asInt(j['freeToSpendMinor']), profitSharing: j['profitSharing'] == null ? null : ProfitSharing.fromJson(asJson(j['profitSharing'])),
      minimumBalanceMinor: asInt(j['minimumBalanceMinor']), salaryAccount: j['salaryAccount'], isPrivate: j['private'], term: j['term'] == null ? null : TermTerms.fromJson(asJson(j['term'])));
  Account copyWith({int? balanceMinor, int? holdsMinor, int? potsTotalMinor}) {
    final b = balanceMinor ?? this.balanceMinor, h = holdsMinor ?? this.holdsMinor, p = potsTotalMinor ?? this.potsTotalMinor;
    return Account(id: id, type: type, name: name, number: number, branch: branch, contractIds: contractIds, openedOn: openedOn, openingBalanceMinor: openingBalanceMinor,
        balanceMinor: b, holdsMinor: h, availableMinor: b - h, potsTotalMinor: p, freeToSpendMinor: b - h - p, profitSharing: profitSharing,
        minimumBalanceMinor: minimumBalanceMinor, salaryAccount: salaryAccount, isPrivate: isPrivate, term: term);
  }
}

// ------------------------------------------------------------------ transactions

class Merchant {
  const Merchant(this.name, this.city, this.mcc, this.qrId);
  final String name, city, mcc;
  final String? qrId;
  factory Merchant.fromJson(Json j) => Merchant(j['name'], j['city'], j['mcc'], j['qrId'] as String?);
}

class Counterparty {
  const Counterparty({required this.name, this.bank, this.account, this.merchant, this.charityId});
  final String name;
  final String? bank, account, charityId;
  final Merchant? merchant;
  factory Counterparty.fromJson(Json j) => Counterparty(name: j['name'], bank: j['bank'], account: j['account'], charityId: j['charityId'],
      merchant: j['merchant'] == null ? null : Merchant.fromJson(asJson(j['merchant'])));
}

class TxnMeta {
  const TxnMeta({this.payeeId, this.billAccountId, this.merchant, this.potId, this.charityId, this.roundUpMinor, this.financingId, this.instalmentNo,
      this.parentTxnId, this.counterTxnId, this.failureReason, this.holdExpiresAt, this.note, this.purpose, this.profitMonth});
  final String? payeeId, billAccountId, potId, charityId, financingId, parentTxnId, counterTxnId, failureReason, holdExpiresAt, note, purpose, profitMonth;
  final Merchant? merchant;
  final int? roundUpMinor, instalmentNo;
  factory TxnMeta.fromJson(Json j) => TxnMeta(payeeId: j['payeeId'], billAccountId: j['billAccountId'], merchant: j['merchant'] == null ? null : Merchant.fromJson(asJson(j['merchant'])),
      potId: j['potId'], charityId: j['charityId'], roundUpMinor: asIntN(j['roundUpMinor']), financingId: j['financingId'], instalmentNo: asIntN(j['instalmentNo']),
      parentTxnId: j['parentTxnId'], counterTxnId: j['counterTxnId'], failureReason: j['failureReason'], holdExpiresAt: j['holdExpiresAt'], note: j['note'], purpose: j['purpose'], profitMonth: j['profitMonth']);
}

class Transaction {
  const Transaction({required this.id, required this.accountId, required this.postedAt, required this.valueDate, required this.amount, required this.description,
      required this.counterparty, required this.category, required this.rail, required this.reference, required this.status, required this.balanceAfter, required this.tags, required this.meta});
  final String id, accountId, postedAt, valueDate, description, category, rail, reference;
  final int amount;
  final Counterparty? counterparty;
  final TxnStatus status;
  final int? balanceAfter;
  final List<String> tags;
  final TxnMeta meta;
  bool get isDebit => amount < 0;
  String get directionWord => isDebit ? 'debit' : 'credit';
  factory Transaction.fromJson(Json j) => Transaction(id: j['id'], accountId: j['accountId'], postedAt: j['postedAt'], valueDate: j['valueDate'], amount: asInt(j['amount']),
      description: j['description'], counterparty: j['counterparty'] == null ? null : Counterparty.fromJson(asJson(j['counterparty'])), category: j['category'], rail: j['rail'],
      reference: j['reference'], status: TxnStatus.parse(j['status']), balanceAfter: asIntN(j['balanceAfter']), tags: strList(j['tags']), meta: TxnMeta.fromJson(asJson(j['meta'])));
  Transaction copyWith({TxnStatus? status, int? balanceAfter, TxnMeta? meta}) => Transaction(id: id, accountId: accountId, postedAt: postedAt, valueDate: valueDate, amount: amount,
      description: description, counterparty: counterparty, category: category, rail: rail, reference: reference, status: status ?? this.status,
      balanceAfter: balanceAfter ?? this.balanceAfter, tags: tags, meta: meta ?? this.meta);
}

// ------------------------------------------------------------------ pots, profit

class PotLedgerEntry {
  const PotLedgerEntry(this.id, this.potId, this.at, this.amount, this.kind, this.txnId, this.note, this.balanceAfter);
  final String id, potId, at, kind;
  final int amount, balanceAfter;
  final String? txnId, note;
  factory PotLedgerEntry.fromJson(Json j) => PotLedgerEntry(j['id'], j['potId'], j['at'], asInt(j['amount']), j['kind'], j['txnId'], j['note'], asInt(j['balanceAfter']));
}

class PlanPoint {
  const PlanPoint(this.month, this.planMinor, this.actualMinor);
  final String month;
  final int planMinor;
  final int? actualMinor;
  factory PlanPoint.fromJson(Json j) => PlanPoint(j['month'], asInt(j['planMinor']), asIntN(j['actualMinor']));
}

class Pot {
  const Pot({required this.id, required this.accountId, required this.name, required this.kind, required this.contractIds, required this.targetMinor, required this.targetDate,
      required this.monthlyPlanMinor, required this.contributionDay, required this.startMonth, required this.balanceMinor, required this.includedNote, required this.planSeries, required this.ledger});
  final String id, accountId, name, kind, startMonth;
  final List<ContractId> contractIds;
  final int? targetMinor;
  final String? targetDate, includedNote;
  final int monthlyPlanMinor, contributionDay, balanceMinor;
  final List<PlanPoint>? planSeries;
  final List<PotLedgerEntry> ledger;
  factory Pot.fromJson(Json j) => Pot(id: j['id'], accountId: j['accountId'], name: j['name'], kind: j['kind'], contractIds: strList(j['contractIds']).map(ContractId.parse).toList(),
      targetMinor: asIntN(j['targetMinor']), targetDate: j['targetDate'], monthlyPlanMinor: asInt(j['monthlyPlanMinor']), contributionDay: asInt(j['contributionDay']),
      startMonth: j['startMonth'], balanceMinor: asInt(j['balanceMinor']), includedNote: j['includedNote'],
      planSeries: j['planSeries'] == null ? null : jsonList(j['planSeries']).map(PlanPoint.fromJson).toList(), ledger: jsonList(j['ledger']).map(PotLedgerEntry.fromJson).toList());
  Pot copyWith({int? balanceMinor, List<PotLedgerEntry>? ledger, int? monthlyPlanMinor, int? targetMinor, String? name}) => Pot(id: id, accountId: accountId, name: name ?? this.name, kind: kind,
      contractIds: contractIds, targetMinor: targetMinor ?? this.targetMinor, targetDate: targetDate, monthlyPlanMinor: monthlyPlanMinor ?? this.monthlyPlanMinor, contributionDay: contributionDay,
      startMonth: startMonth, balanceMinor: balanceMinor ?? this.balanceMinor, includedNote: includedNote, planSeries: planSeries, ledger: ledger ?? this.ledger);
  /// Fraction of target reached (0..1); null when no target.
  double? get progress => targetMinor == null || targetMinor == 0 ? null : (balanceMinor / targetMinor!).clamp(0.0, 1.0);
}

class ProfitStatement {
  const ProfitStatement({required this.id, required this.accountId, required this.month, required this.periodStart, required this.periodEnd, required this.days,
      required this.openingBalanceMinor, required this.closingBalanceMinor, required this.dailyBalanceSumMinor, required this.avgDailyBalanceMinor, required this.poolGrossRateBps,
      required this.customerRatioPct, required this.bankRatioPct, required this.effectiveCustomerRateBps, required this.profitMinor, required this.creditedOn,
      required this.txnId, required this.announcedOn, required this.note});
  final String id, accountId, month, periodStart, periodEnd, creditedOn, txnId, announcedOn, note;
  final int days, openingBalanceMinor, closingBalanceMinor, dailyBalanceSumMinor, avgDailyBalanceMinor, poolGrossRateBps, customerRatioPct, bankRatioPct, profitMinor;
  final num effectiveCustomerRateBps;
  factory ProfitStatement.fromJson(Json j) => ProfitStatement(id: j['id'], accountId: j['accountId'], month: j['month'], periodStart: j['periodStart'], periodEnd: j['periodEnd'],
      days: asInt(j['days']), openingBalanceMinor: asInt(j['openingBalanceMinor']), closingBalanceMinor: asInt(j['closingBalanceMinor']), dailyBalanceSumMinor: asInt(j['dailyBalanceSumMinor']),
      avgDailyBalanceMinor: asInt(j['avgDailyBalanceMinor']), poolGrossRateBps: asInt(j['poolGrossRateBps']), customerRatioPct: asInt(j['customerRatioPct']), bankRatioPct: asInt(j['bankRatioPct']),
      effectiveCustomerRateBps: j['effectiveCustomerRateBps'] as num, profitMinor: asInt(j['profitMinor']), creditedOn: j['creditedOn'], txnId: j['txnId'], announcedOn: j['announcedOn'], note: j['note']);
}

class AnnouncedRate {
  const AnnouncedRate(this.month, this.poolGrossRateBps, this.customerRatioPct, this.bankRatioPct, this.announcedOn);
  final String month, announcedOn;
  final int poolGrossRateBps, customerRatioPct, bankRatioPct;
  factory AnnouncedRate.fromJson(Json j) => AnnouncedRate(j['month'], asInt(j['poolGrossRateBps']), asInt(j['customerRatioPct']), asInt(j['bankRatioPct']), j['announcedOn']);
}

class TermRatioRow {
  const TermRatioRow(this.tenor, this.customer, this.bank, this.source);
  final String tenor, source;
  final int customer, bank;
  /// Months parsed from labels like "12 months".
  int get months => (int.tryParse(RegExp(r'\d+').firstMatch(tenor)?.group(0) ?? '') ?? 0) * (tenor.toLowerCase().contains('year') ? 12 : 1);
  factory TermRatioRow.fromJson(Json j) => TermRatioRow(j['tenor'], asInt(j['customer']), asInt(j['bank']), j['source']);
}

// ------------------------------------------------------------------ payments

class Payee {
  const Payee({required this.id, required this.name, required this.nickname, required this.bankName, required this.branch, required this.accountNumber, required this.isAmana, required this.favourite, required this.addedOn});
  final String id, name, nickname, bankName, branch, accountNumber, addedOn;
  final bool isAmana, favourite;
  String get maskedAccount => accountNumber.length <= 4 ? accountNumber : '\u2022\u2022\u2022\u2022 ${accountNumber.substring(accountNumber.length - 4)}';
  String get displayName => nickname.isEmpty ? name : nickname;
  factory Payee.fromJson(Json j) => Payee(id: j['id'], name: j['name'], nickname: j['nickname'], bankName: j['bankName'], branch: j['branch'], accountNumber: j['accountNumber'],
      isAmana: j['isAmana'], favourite: j['favourite'], addedOn: j['addedOn']);
  Payee copyWith({String? name, String? nickname, String? bankName, String? branch, String? accountNumber, bool? favourite}) => Payee(id: id, name: name ?? this.name, nickname: nickname ?? this.nickname,
      bankName: bankName ?? this.bankName, branch: branch ?? this.branch, accountNumber: accountNumber ?? this.accountNumber, isAmana: (bankName ?? this.bankName) == 'Amãna Bank', favourite: favourite ?? this.favourite, addedOn: addedOn);
}

class Rail {
  const Rail({required this.id, required this.name, required this.feeMinor, required this.minMinor, required this.maxMinor, required this.arrival, required this.cutoff, required this.note});
  final String id, name, arrival, note;
  final int feeMinor, minMinor, maxMinor;
  final String? cutoff;
  factory Rail.fromJson(Json j) => Rail(id: j['id'], name: j['name'], feeMinor: asInt(j['feeMinor']), minMinor: asInt(j['minMinor']), maxMinor: asInt(j['maxMinor']), arrival: j['arrival'], cutoff: j['cutoff'], note: j['note']);
}

class Biller {
  const Biller(this.id, this.name, this.short, this.category, this.referenceLabel, this.referenceHint);
  final String id, name, short, category, referenceLabel, referenceHint;
  factory Biller.fromJson(Json j) => Biller(j['id'], j['name'], j['short'], j['category'], j['referenceLabel'], j['referenceHint']);
}

class BillAccount {
  const BillAccount(this.id, this.billerId, this.nickname, this.reference, this.typicalAmountMinor, this.dueDay);
  final String id, billerId, nickname, reference;
  final int typicalAmountMinor, dueDay;
  factory BillAccount.fromJson(Json j) => BillAccount(j['id'], j['billerId'], j['nickname'], j['reference'], asInt(j['typicalAmountMinor']), asInt(j['dueDay']));
}

class ScheduledRun {
  const ScheduledRun(this.txnId, this.date, this.status);
  final String? txnId;
  final String date;
  final TxnStatus status;
}

class Scheduled {
  const Scheduled({required this.id, required this.name, required this.kind, required this.fromAccountId, required this.toType, required this.toId, required this.amountMinor,
      required this.amountIsVariable, required this.dayOfMonth, required this.nextRunOn, required this.active, required this.lastRun, required this.note});
  final String id, name, kind, fromAccountId, toType, toId, nextRunOn;
  final int amountMinor, dayOfMonth;
  final bool amountIsVariable, active;
  final ScheduledRun? lastRun;
  final String? note;
  factory Scheduled.fromJson(Json j) {
    final to = asJson(j['to']);
    final lr = j['lastRun'] == null ? null : asJson(j['lastRun']);
    return Scheduled(id: j['id'], name: j['name'], kind: j['kind'], fromAccountId: j['fromAccountId'], toType: to['type'], toId: to['id'], amountMinor: asInt(j['amountMinor']),
        amountIsVariable: j['amountIsVariable'], dayOfMonth: asInt(j['dayOfMonth']), nextRunOn: j['nextRunOn'], active: j['status'] == 'active',
        lastRun: lr == null ? null : ScheduledRun(lr['txnId'], lr['date'], TxnStatus.parse(lr['status'])), note: j['note']);
  }
  Scheduled copyWith({bool? active, int? amountMinor, String? nextRunOn}) => Scheduled(id: id, name: name, kind: kind, fromAccountId: fromAccountId, toType: toType, toId: toId,
      amountMinor: amountMinor ?? this.amountMinor, amountIsVariable: amountIsVariable, dayOfMonth: dayOfMonth, nextRunOn: nextRunOn ?? this.nextRunOn, active: active ?? this.active, lastRun: lastRun, note: note);
}

class CardControls {
  const CardControls({required this.online, required this.overseas, required this.contactless, required this.atm});
  final bool online, overseas, contactless, atm;
  factory CardControls.fromJson(Json j) => CardControls(online: j['online'], overseas: j['overseas'], contactless: j['contactless'], atm: j['atm']);
  CardControls copyWith({bool? online, bool? overseas, bool? contactless, bool? atm}) =>
      CardControls(online: online ?? this.online, overseas: overseas ?? this.overseas, contactless: contactless ?? this.contactless, atm: atm ?? this.atm);
}

class CardLimits {
  const CardLimits(this.atmDailyBankMaxMinor, this.posDailyBankMaxMinor, this.atmDailyUserMinor, this.posDailyUserMinor, this.atmSpentTodayMinor, this.posSpentTodayMinor);
  final int atmDailyBankMaxMinor, posDailyBankMaxMinor, atmDailyUserMinor, posDailyUserMinor, atmSpentTodayMinor, posSpentTodayMinor;
  factory CardLimits.fromJson(Json j) => CardLimits(asInt(j['atmDailyBankMaxMinor']), asInt(j['posDailyBankMaxMinor']), asInt(j['atmDailyUserMinor']), asInt(j['posDailyUserMinor']), asInt(j['atmSpentTodayMinor']), asInt(j['posSpentTodayMinor']));
  CardLimits copyWith({int? atmDailyUserMinor, int? posDailyUserMinor, int? atmSpentTodayMinor, int? posSpentTodayMinor}) => CardLimits(atmDailyBankMaxMinor, posDailyBankMaxMinor, atmDailyUserMinor ?? this.atmDailyUserMinor, posDailyUserMinor ?? this.posDailyUserMinor, atmSpentTodayMinor ?? this.atmSpentTodayMinor, posSpentTodayMinor ?? this.posSpentTodayMinor);
}

class BankCard {
  const BankCard({required this.id, required this.productName, required this.last4, required this.holderName, required this.expiry, required this.accountId, required this.frozen,
      required this.controls, required this.limits, required this.hotline, required this.onlineEnableNote, required this.issuedOn, required this.note});
  final String id, productName, last4, holderName, expiry, accountId, hotline, onlineEnableNote, issuedOn, note;
  final bool frozen;
  final CardControls controls;
  final CardLimits limits;
  factory BankCard.fromJson(Json j) => BankCard(id: j['id'], productName: j['productName'], last4: j['last4'], holderName: j['holderName'], expiry: j['expiry'], accountId: j['accountId'],
      frozen: j['frozen'], controls: CardControls.fromJson(asJson(j['controls'])), limits: CardLimits.fromJson(asJson(j['limits'])), hotline: j['hotline'], onlineEnableNote: j['onlineEnableNote'], issuedOn: j['issuedOn'], note: j['note']);
  BankCard copyWith({bool? frozen, CardControls? controls, CardLimits? limits}) => BankCard(id: id, productName: productName, last4: last4, holderName: holderName, expiry: expiry, accountId: accountId,
      frozen: frozen ?? this.frozen, controls: controls ?? this.controls, limits: limits ?? this.limits, hotline: hotline, onlineEnableNote: onlineEnableNote, issuedOn: issuedOn, note: note);
}

// ------------------------------------------------------------------ financing

sealed class Financing {
  const Financing({required this.id, required this.name, required this.contractIds, required this.accountId, required this.disclaimer});
  final String id, name, accountId;
  final List<ContractId> contractIds;
  final L10n disclaimer;

  factory Financing.fromJson(Json j) => switch (j['type'] as String) {
        'diminishing_musharaka' => DiminishingMusharaka.fromJson(j),
        'murabaha' => Murabaha.fromJson(j),
        'ijara' => Ijara.fromJson(j),
        final t => throw FormatException('Unknown financing type $t'),
      };
}

class DmRow {
  const DmRow({required this.no, required this.dueDate, required this.bankUnitsBefore, required this.rentMinor, required this.unitsBought, required this.buyoutMinor, required this.instalmentMinor,
      required this.bankUnitsAfter, required this.customerUnitsAfter, required this.customerShareBpsAfter, required this.bankShareBpsAfter, required this.state, required this.paidOn, required this.txnId});
  final int no, bankUnitsBefore, rentMinor, unitsBought, buyoutMinor, instalmentMinor, bankUnitsAfter, customerUnitsAfter, customerShareBpsAfter, bankShareBpsAfter;
  final String dueDate;
  final InstalmentState state;
  final String? paidOn, txnId;
  DmRow withState(InstalmentState st, {String? paidOn, String? txnId}) => DmRow(no: no, dueDate: dueDate, bankUnitsBefore: bankUnitsBefore, rentMinor: rentMinor, unitsBought: unitsBought, buyoutMinor: buyoutMinor,
      instalmentMinor: instalmentMinor, bankUnitsAfter: bankUnitsAfter, customerUnitsAfter: customerUnitsAfter, customerShareBpsAfter: customerShareBpsAfter, bankShareBpsAfter: bankShareBpsAfter, state: st, paidOn: paidOn ?? this.paidOn, txnId: txnId ?? this.txnId);
  factory DmRow.fromJson(Json j) => DmRow(no: asInt(j['no']), dueDate: j['dueDate'], bankUnitsBefore: asInt(j['bankUnitsBefore']), rentMinor: asInt(j['rentMinor']), unitsBought: asInt(j['unitsBought']),
      buyoutMinor: asInt(j['buyoutMinor']), instalmentMinor: asInt(j['instalmentMinor']), bankUnitsAfter: asInt(j['bankUnitsAfter']), customerUnitsAfter: asInt(j['customerUnitsAfter']),
      customerShareBpsAfter: asInt(j['customerShareBpsAfter']), bankShareBpsAfter: asInt(j['bankShareBpsAfter']), state: InstalmentState.parse(j['state']), paidOn: j['paidOn'], txnId: j['txnId']);
}

class DmCurrent {
  const DmCurrent({required this.instalmentsPaid, required this.bankUnits, required this.customerUnits, required this.customerShareBps, required this.bankShareBps, required this.paidRentMinor,
      required this.paidBuyoutMinor, required this.nextDueNo, required this.nextDueDate, required this.nextInstalmentMinor, required this.nextRentMinor, required this.nextBuyoutMinor});
  final int instalmentsPaid, bankUnits, customerUnits, customerShareBps, bankShareBps, paidRentMinor, paidBuyoutMinor, nextDueNo, nextInstalmentMinor, nextRentMinor, nextBuyoutMinor;
  final String nextDueDate;
  factory DmCurrent.fromJson(Json j) => DmCurrent(instalmentsPaid: asInt(j['instalmentsPaid']), bankUnits: asInt(j['bankUnits']), customerUnits: asInt(j['customerUnits']), customerShareBps: asInt(j['customerShareBps']),
      bankShareBps: asInt(j['bankShareBps']), paidRentMinor: asInt(j['paidRentMinor']), paidBuyoutMinor: asInt(j['paidBuyoutMinor']), nextDueNo: asInt(j['nextDueNo']), nextDueDate: j['nextDueDate'],
      nextInstalmentMinor: asInt(j['nextInstalmentMinor']), nextRentMinor: asInt(j['nextRentMinor']), nextBuyoutMinor: asInt(j['nextBuyoutMinor']));
}

class DiminishingMusharaka extends Financing {
  const DiminishingMusharaka({required super.id, required super.name, required super.contractIds, required super.accountId, required super.disclaimer, required this.propertyDescription,
      required this.propertyValueMinor, required this.totalUnits, required this.unitMinor, required this.startedOn, required this.termMonths, required this.rentRateBps, required this.rentRateLabel,
      required this.dueDay, required this.initialCustomerShareBps, required this.current, required this.targetInstalmentMinor, required this.scheduleNote, required this.earlySettlementText, required this.schedule});
  final String propertyDescription, startedOn, rentRateLabel, scheduleNote, earlySettlementText;
  final int propertyValueMinor, totalUnits, unitMinor, termMonths, rentRateBps, dueDay, initialCustomerShareBps, targetInstalmentMinor;
  final DmCurrent current;
  final List<DmRow> schedule;
  factory DiminishingMusharaka.fromJson(Json j) {
    final p = asJson(j['property']);
    return DiminishingMusharaka(id: j['id'], name: j['name'], contractIds: strList(j['contractIds']).map(ContractId.parse).toList(), accountId: j['accountId'], disclaimer: L10n.fromJson(j['disclaimer']),
        propertyDescription: p['description'], propertyValueMinor: asInt(p['valueMinor']), totalUnits: asInt(p['totalUnits']), unitMinor: asInt(p['unitMinor']), startedOn: j['startedOn'],
        termMonths: asInt(j['termMonths']), rentRateBps: asInt(j['rentRateBps']), rentRateLabel: j['rentRateLabel'], dueDay: asInt(j['dueDay']), initialCustomerShareBps: asInt(asJson(j['initial'])['customerShareBps']),
        current: DmCurrent.fromJson(asJson(j['current'])), targetInstalmentMinor: asInt(j['targetInstalmentMinor']), scheduleNote: j['scheduleNote'], earlySettlementText: j['earlySettlementText'],
        schedule: jsonList(j['schedule']).map(DmRow.fromJson).toList());
  }

  /// Marks instalment [no] paid and recomputes [current] from the schedule (plan feature, payInstalment support).
  DiminishingMusharaka withPaid(int no, String paidOn, String txnId) {
    final rows = <DmRow>[];
    for (final r in schedule) {
      if (r.no == no) {
        rows.add(r.withState(InstalmentState.paid, paidOn: paidOn, txnId: txnId));
      } else if (r.no == no + 1 && r.state == InstalmentState.upcoming) {
        rows.add(r.withState(InstalmentState.due));
      } else {
        rows.add(r);
      }
    }
    final paid = rows.where((r) => r.state == InstalmentState.paid).toList();
    final next = rows.where((r) => r.state != InstalmentState.paid).firstOrNull ?? rows.last;
    final last = paid.isEmpty ? null : paid.last;
    final bankUnits = last?.bankUnitsAfter ?? totalUnits - (totalUnits * initialCustomerShareBps ~/ 10000);
    final cur = DmCurrent(
        instalmentsPaid: paid.length, bankUnits: bankUnits, customerUnits: totalUnits - bankUnits, customerShareBps: last?.customerShareBpsAfter ?? initialCustomerShareBps,
        bankShareBps: last?.bankShareBpsAfter ?? 10000 - initialCustomerShareBps, paidRentMinor: paid.fold(0, (a, r) => a + r.rentMinor), paidBuyoutMinor: paid.fold(0, (a, r) => a + r.buyoutMinor),
        nextDueNo: next.no, nextDueDate: next.dueDate, nextInstalmentMinor: next.instalmentMinor, nextRentMinor: next.rentMinor, nextBuyoutMinor: next.buyoutMinor);
    return DiminishingMusharaka(id: id, name: name, contractIds: contractIds, accountId: accountId, disclaimer: disclaimer, propertyDescription: propertyDescription, propertyValueMinor: propertyValueMinor,
        totalUnits: totalUnits, unitMinor: unitMinor, startedOn: startedOn, termMonths: termMonths, rentRateBps: rentRateBps, rentRateLabel: rentRateLabel, dueDay: dueDay, initialCustomerShareBps: initialCustomerShareBps,
        current: cur, targetInstalmentMinor: targetInstalmentMinor, scheduleNote: scheduleNote, earlySettlementText: earlySettlementText, schedule: rows);
  }
}

class MurabahaRow {
  const MurabahaRow({required this.no, required this.dueDate, required this.amountMinor, required this.costPortionMinor, required this.profitPortionMinor, required this.state, required this.paidOn, required this.txnId, required this.failedTxnId});
  final int no, amountMinor, costPortionMinor, profitPortionMinor;
  final String dueDate;
  final InstalmentState state;
  final String? paidOn, txnId, failedTxnId;
  factory MurabahaRow.fromJson(Json j) => MurabahaRow(no: asInt(j['no']), dueDate: j['dueDate'], amountMinor: asInt(j['amountMinor']), costPortionMinor: asInt(j['costPortionMinor']),
      profitPortionMinor: asInt(j['profitPortionMinor']), state: InstalmentState.parse(j['state']), paidOn: j['paidOn'], txnId: j['txnId'], failedTxnId: j['failedTxnId']);
  MurabahaRow copyWith({InstalmentState? state, String? paidOn, String? txnId}) => MurabahaRow(no: no, dueDate: dueDate, amountMinor: amountMinor, costPortionMinor: costPortionMinor,
      profitPortionMinor: profitPortionMinor, state: state ?? this.state, paidOn: paidOn ?? this.paidOn, txnId: txnId ?? this.txnId, failedTxnId: failedTxnId);
}

class Murabaha extends Financing {
  const Murabaha({required super.id, required super.name, required super.contractIds, required super.accountId, required super.disclaimer, required this.assetDescription, required this.supplier,
      required this.costPriceMinor, required this.profitMarginMinor, required this.sellingPriceMinor, required this.instalmentCount, required this.instalmentMinor, required this.startedOn,
      required this.dueDay, required this.paidCount, required this.paidMinor, required this.remainingMinor, required this.overdueCount, required this.contractText, required this.schedule});
  final String assetDescription, supplier, startedOn;
  final int costPriceMinor, profitMarginMinor, sellingPriceMinor, instalmentCount, instalmentMinor, dueDay, paidCount, paidMinor, remainingMinor, overdueCount;
  final L10n contractText;
  final List<MurabahaRow> schedule;
  MurabahaRow? get overdueRow => schedule.where((r) => r.state == InstalmentState.overdue).firstOrNull;
  MurabahaRow? get nextRow => schedule.where((r) => r.state == InstalmentState.due || r.state == InstalmentState.upcoming).firstOrNull;
  factory Murabaha.fromJson(Json j) {
    final a = asJson(j['asset']);
    return Murabaha(id: j['id'], name: j['name'], contractIds: strList(j['contractIds']).map(ContractId.parse).toList(), accountId: j['accountId'], disclaimer: L10n.fromJson(j['disclaimer']),
        assetDescription: a['description'], supplier: a['supplier'], costPriceMinor: asInt(j['costPriceMinor']), profitMarginMinor: asInt(j['profitMarginMinor']), sellingPriceMinor: asInt(j['sellingPriceMinor']),
        instalmentCount: asInt(j['instalmentCount']), instalmentMinor: asInt(j['instalmentMinor']), startedOn: j['startedOn'], dueDay: asInt(j['dueDay']), paidCount: asInt(j['paidCount']), paidMinor: asInt(j['paidMinor']),
        remainingMinor: asInt(j['remainingMinor']), overdueCount: asInt(j['overdueCount']), contractText: L10n.fromJson(j['contractText']), schedule: jsonList(j['schedule']).map(MurabahaRow.fromJson).toList());
  }
  Murabaha withSchedule(List<MurabahaRow> s) {
    final paid = s.where((r) => r.state == InstalmentState.paid).fold<int>(0, (a, r) => a + r.amountMinor);
    return Murabaha(id: id, name: name, contractIds: contractIds, accountId: accountId, disclaimer: disclaimer, assetDescription: assetDescription, supplier: supplier, costPriceMinor: costPriceMinor,
        profitMarginMinor: profitMarginMinor, sellingPriceMinor: sellingPriceMinor, instalmentCount: instalmentCount, instalmentMinor: instalmentMinor, startedOn: startedOn, dueDay: dueDay,
        paidCount: s.where((r) => r.state == InstalmentState.paid).length, paidMinor: paid, remainingMinor: sellingPriceMinor - paid,
        overdueCount: s.where((r) => r.state == InstalmentState.overdue).length, contractText: contractText, schedule: s);
  }
}

class IjaraRow {
  const IjaraRow({required this.no, required this.dueDate, required this.rentalMinor, required this.state, required this.paidOn, required this.txnId});
  final int no, rentalMinor;
  final String dueDate;
  final InstalmentState state;
  final String? paidOn, txnId;
  IjaraRow withState(InstalmentState st, {String? paidOn, String? txnId}) => IjaraRow(no: no, dueDate: dueDate, rentalMinor: rentalMinor, state: st, paidOn: paidOn ?? this.paidOn, txnId: txnId ?? this.txnId);
  factory IjaraRow.fromJson(Json j) => IjaraRow(no: asInt(j['no']), dueDate: j['dueDate'], rentalMinor: asInt(j['rentalMinor']), state: InstalmentState.parse(j['state']), paidOn: j['paidOn'], txnId: j['txnId']);
}

class Ijara extends Financing {
  const Ijara({required super.id, required super.name, required super.contractIds, required super.accountId, required super.disclaimer, required this.assetDescription, required this.supplier,
      required this.assetCostMinor, required this.rentalMinor, required this.termMonths, required this.startedOn, required this.dueDay, required this.paidCount, required this.paidMinor,
      required this.remainingMinor, required this.ownershipAtEnd, required this.schedule});
  final String assetDescription, supplier, startedOn, ownershipAtEnd;
  final int assetCostMinor, rentalMinor, termMonths, dueDay, paidCount, paidMinor, remainingMinor;
  final List<IjaraRow> schedule;
  factory Ijara.fromJson(Json j) {
    final a = asJson(j['asset']);
    return Ijara(id: j['id'], name: j['name'], contractIds: strList(j['contractIds']).map(ContractId.parse).toList(), accountId: j['accountId'], disclaimer: L10n.fromJson(j['disclaimer']),
        assetDescription: a['description'], supplier: a['supplier'], assetCostMinor: asInt(j['assetCostMinor']), rentalMinor: asInt(j['rentalMinor']), termMonths: asInt(j['termMonths']), startedOn: j['startedOn'],
        dueDay: asInt(j['dueDay']), paidCount: asInt(j['paidCount']), paidMinor: asInt(j['paidMinor']), remainingMinor: asInt(j['remainingMinor']), ownershipAtEnd: j['ownershipAtEnd'], schedule: jsonList(j['schedule']).map(IjaraRow.fromJson).toList());
  }

  /// Marks rental [no] paid (plan feature, payInstalment support).
  Ijara withPaid(int no, String paidOn, String txnId) {
    final rows = [
      for (final r in schedule)
        if (r.no == no) r.withState(InstalmentState.paid, paidOn: paidOn, txnId: txnId) else if (r.no == no + 1 && r.state == InstalmentState.upcoming) r.withState(InstalmentState.due) else r
    ];
    final paid = rows.where((r) => r.state == InstalmentState.paid).fold<int>(0, (a, r) => a + r.rentalMinor);
    return Ijara(id: id, name: name, contractIds: contractIds, accountId: accountId, disclaimer: disclaimer, assetDescription: assetDescription, supplier: supplier, assetCostMinor: assetCostMinor, rentalMinor: rentalMinor,
        termMonths: termMonths, startedOn: startedOn, dueDay: dueDay, paidCount: rows.where((r) => r.state == InstalmentState.paid).length, paidMinor: paid, remainingMinor: rows.where((r) => r.state != InstalmentState.paid).fold<int>(0, (a, r) => a + r.rentalMinor),
        ownershipAtEnd: ownershipAtEnd, schedule: rows);
  }
}

// ------------------------------------------------------------------ giving, zakat

class Charity {
  const Charity(this.id, this.name, this.cause, this.description, this.zakatEligible, this.registrationNote);
  final String id, name, cause, description, registrationNote;
  final bool zakatEligible;
  factory Charity.fromJson(Json j) => Charity(j['id'], j['name'], j['cause'], j['description'], j['zakatEligible'], asJson(j['registration'])['note'] as String);
}

class NisabBasis {
  const NisabBasis(this.milligrams, this.pricePerGramMinor, this.nisabMinor, this.explainer);
  final int milligrams, pricePerGramMinor, nisabMinor;
  final String explainer;
  factory NisabBasis.fromJson(Json j) => NisabBasis(asInt(j['milligrams']), asInt(j['pricePerGramMinor']), asInt(j['nisabMinor']), asJson(j['explainer'])['en'] as String);
}

class ZakatSuggestion {
  const ZakatSuggestion({required this.id, required this.isLiability, required this.label, required this.sourceAccountId, required this.valueMinor, required this.readWithConsent, required this.editable, required this.note});
  final String id, label;
  final bool isLiability, readWithConsent, editable;
  final String? sourceAccountId, note;
  final int valueMinor;
  factory ZakatSuggestion.fromJson(Json j) => ZakatSuggestion(id: j['id'], isLiability: j['kind'] == 'liability', label: j['label'], sourceAccountId: j['sourceAccountId'], valueMinor: asInt(j['valueMinor']),
      readWithConsent: j['readWithConsent'], editable: j['editable'], note: j['note']);
}

class ZakatRecipient {
  const ZakatRecipient(this.charityId, this.amountMinor);
  final String charityId;
  final int amountMinor;
}

class ZakatPayment {
  const ZakatPayment({required this.paidOn, required this.hijriLabel, required this.receiptNo, required this.totalMinor, required this.basis, required this.netZakatableMinor, required this.recipients, required this.note, required this.aqad});
  final String paidOn, hijriLabel, receiptNo, basis, note, aqad;
  final int totalMinor, netZakatableMinor;
  final List<ZakatRecipient> recipients;
  factory ZakatPayment.fromJson(Json j) => ZakatPayment(paidOn: j['paidOn'], hijriLabel: j['hijriLabel'], receiptNo: j['receiptNo'], totalMinor: asInt(j['totalMinor']), basis: j['basis'],
      netZakatableMinor: asInt(j['netZakatableMinor']), recipients: jsonList(j['recipients']).map((r) => ZakatRecipient(r['charityId'], asInt(r['amountMinor']))).toList(), note: j['note'], aqad: j['aqad']);
}

class Zakat {
  const Zakat({required this.gold, required this.silver, required this.priceDate, required this.sourceNote, required this.defaultBasis, required this.ratePermille, required this.zakatHijriMonth,
      required this.zakatHijriDay, required this.zakatLabel, required this.nextGregorianApprox, required this.daysAway, required this.dateNote, required this.lastPayment, required this.suggestions, required this.disclaimer});
  final NisabBasis gold, silver;
  final String priceDate, sourceNote, defaultBasis, zakatLabel, nextGregorianApprox, dateNote, disclaimer;
  final int ratePermille, zakatHijriMonth, zakatHijriDay, daysAway;
  final ZakatPayment lastPayment;
  final List<ZakatSuggestion> suggestions;
  NisabBasis basis(String b) => b == 'gold' ? gold : silver;
  factory Zakat.fromJson(Json j) {
    final n = asJson(j['nisab']), d = asJson(j['zakatDate']);
    return Zakat(gold: NisabBasis.fromJson(asJson(n['gold'])), silver: NisabBasis.fromJson(asJson(n['silver'])), priceDate: n['priceDate'], sourceNote: n['sourceNote'], defaultBasis: n['defaultBasis'],
        ratePermille: asInt(n['ratePermille']), zakatHijriMonth: asInt(d['hijriMonth']), zakatHijriDay: asInt(d['hijriDay']), zakatLabel: d['label'], nextGregorianApprox: d['nextGregorianApprox'],
        daysAway: asInt(d['daysAway']), dateNote: d['note'], lastPayment: ZakatPayment.fromJson(asJson(j['lastPayment'])), suggestions: jsonList(j['assetSuggestions']).map(ZakatSuggestion.fromJson).toList(), disclaimer: j['disclaimer']);
  }
}

// ------------------------------------------------------------------ account hygiene

class AppNotification {
  const AppNotification({required this.id, required this.kind, required this.title, required this.body, required this.createdAt, required this.deliveredAt, required this.read, required this.severity,
      required this.alwaysDeliver, required this.quietInWindow, required this.quietPrayer, required this.quietDelayed, required this.quietReason, required this.linkScreen, required this.linkId});
  final String id, kind, title, body, createdAt, deliveredAt, severity;
  final bool read, alwaysDeliver, quietInWindow, quietDelayed;
  final String? quietPrayer, quietReason, linkScreen, linkId;
  factory AppNotification.fromJson(Json j) {
    final q = asJson(j['quiet']);
    final l = j['link'] == null ? null : asJson(j['link']);
    return AppNotification(id: j['id'], kind: j['kind'], title: j['title'], body: j['body'], createdAt: j['createdAt'], deliveredAt: j['deliveredAt'], read: j['read'], severity: j['severity'],
        alwaysDeliver: j['alwaysDeliver'], quietInWindow: q['inWindow'], quietPrayer: q['prayer'], quietDelayed: q['delayed'], quietReason: q['reason'], linkScreen: l?['screen'], linkId: l?['id']);
  }
  AppNotification copyWith({bool? read}) => AppNotification(id: id, kind: kind, title: title, body: body, createdAt: createdAt, deliveredAt: deliveredAt, read: read ?? this.read, severity: severity,
      alwaysDeliver: alwaysDeliver, quietInWindow: quietInWindow, quietPrayer: quietPrayer, quietDelayed: quietDelayed, quietReason: quietReason, linkScreen: linkScreen, linkId: linkId);
}

class Device {
  const Device({required this.id, required this.name, required this.platform, required this.kind, required this.lastActiveAt, required this.location, required this.trusted, required this.biometric, required this.current, required this.addedOn, required this.revokedOn});
  final String id, name, platform, kind, lastActiveAt, location, addedOn;
  final bool trusted, biometric, current;
  final String? revokedOn;
  factory Device.fromJson(Json j) => Device(id: j['id'], name: j['name'], platform: j['platform'], kind: j['kind'], lastActiveAt: j['lastActiveAt'], location: j['location'], trusted: j['trusted'],
      biometric: j['biometric'], current: j['current'], addedOn: j['addedOn'], revokedOn: j['revokedOn']);
  Device copyWith({bool? trusted, String? revokedOn, String? name}) => Device(id: id, name: name ?? this.name, platform: platform, kind: kind, lastActiveAt: lastActiveAt, location: location, trusted: trusted ?? this.trusted,
      biometric: biometric, current: current, addedOn: addedOn, revokedOn: revokedOn ?? this.revokedOn);
}

class LimitSet {
  const LimitSet({required this.perTxnMaxMinor, required this.dailyMaxMinor, required this.dailyUserMinor, required this.usedTodayMinor, this.note});
  final int perTxnMaxMinor, dailyMaxMinor, dailyUserMinor, usedTodayMinor;
  final String? note;
  int get remainingTodayMinor => (dailyUserMinor - usedTodayMinor).clamp(0, dailyUserMinor);
  factory LimitSet.fromJson(Json j) => LimitSet(perTxnMaxMinor: asInt(j['perTxnMaxMinor']), dailyMaxMinor: asInt(j['dailyMaxMinor']), dailyUserMinor: asInt(j['dailyUserMinor']), usedTodayMinor: asInt(j['usedTodayMinor']), note: j['note']);
  LimitSet copyWith({int? perTxnMaxMinor, int? dailyMaxMinor, int? dailyUserMinor, int? usedTodayMinor}) => LimitSet(perTxnMaxMinor: perTxnMaxMinor ?? this.perTxnMaxMinor, dailyMaxMinor: dailyMaxMinor ?? this.dailyMaxMinor, dailyUserMinor: dailyUserMinor ?? this.dailyUserMinor, usedTodayMinor: usedTodayMinor ?? this.usedTodayMinor, note: note);
}

class Branch {
  const Branch(this.id, this.kind, this.name, this.address, this.city, this.lat, this.lng, this.hours, this.services, this.isPublic, this.note);
  final String id, kind, name, address, city, hours;
  final double lat, lng;
  final List<String> services;
  final bool isPublic;
  final String? note;
  factory Branch.fromJson(Json j) => Branch(j['id'], j['kind'], j['name'], j['address'], j['city'], (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble(), j['hours'], strList(j['services']), j['source'] == 'public', j['note']);
}

class Faq {
  const Faq(this.id, this.category, this.q, this.a);
  final String id, category;
  final L10n q, a;
  factory Faq.fromJson(Json j) => Faq(j['id'], j['category'], L10n.fromJson(j['q']), L10n.fromJson(j['a']));
}

class HelpInfo {
  const HelpInfo({required this.callCentre, required this.callCentreHours, required this.whatsapp, required this.cardHotline, required this.ombudsmanNote, required this.note, required this.faqs});
  final String callCentre, callCentreHours, whatsapp, cardHotline, ombudsmanNote, note;
  final List<Faq> faqs;
  factory HelpInfo.fromJson(Json j) {
    final c = asJson(j['contacts']);
    return HelpInfo(callCentre: c['callCentre'], callCentreHours: c['callCentreHours'], whatsapp: c['whatsapp'], cardHotline: c['cardHotline'], ombudsmanNote: c['ombudsmanNote'], note: c['note'], faqs: jsonList(j['faqs']).map(Faq.fromJson).toList());
  }
}

/// Everything loaded from mock-data.json.
class BankData {
  const BankData({required this.notice, required this.translationNote, required this.shariahDisclaimer, required this.now, required this.calendar, required this.user, required this.accounts,
      required this.contracts, required this.pots, required this.profitHistory, required this.announcedRates, required this.termRatios, required this.transactions, required this.payees, required this.banks,
      required this.purposes, required this.rails, required this.billers, required this.billAccounts, required this.scheduled, required this.cards, required this.financing, required this.charities,
      required this.zakat, required this.notifications, required this.devices, required this.limits, required this.cardAtmMaxMinor, required this.cardPosMaxMinor, required this.branches, required this.help});
  final String notice, translationNote, now;
  final L10n shariahDisclaimer;
  final CalendarInfo calendar;
  final User user;
  final List<Account> accounts;
  final Map<ContractId, Contract> contracts;
  final List<Pot> pots;
  final List<ProfitStatement> profitHistory;
  final List<AnnouncedRate> announcedRates;
  final List<TermRatioRow> termRatios;
  final List<Transaction> transactions;
  final List<Payee> payees;
  final List<String> banks, purposes;
  final List<Rail> rails;
  final List<Biller> billers;
  final List<BillAccount> billAccounts;
  final List<Scheduled> scheduled;
  final List<BankCard> cards;
  final List<Financing> financing;
  final List<Charity> charities;
  final Zakat zakat;
  final List<AppNotification> notifications;
  final List<Device> devices;
  final Map<String, LimitSet> limits;
  final int cardAtmMaxMinor, cardPosMaxMinor;
  final List<Branch> branches;
  final HelpInfo help;

  factory BankData.fromJson(Json j) {
    final lim = asJson(j['limits']);
    final card = asJson(lim['card']);
    return BankData(
      notice: j['notice'], translationNote: j['translationNote'], shariahDisclaimer: L10n.fromJson(j['shariahDisclaimer']), now: j['now'], calendar: CalendarInfo.fromJson(asJson(j['calendar'])),
      user: User.fromJson(asJson(j['user'])), accounts: jsonList(j['accounts']).map(Account.fromJson).toList(),
      contracts: {for (final e in asJson(j['contracts']).entries) ContractId.parse(e.key): Contract.fromJson(asJson(e.value))},
      pots: jsonList(j['pots']).map(Pot.fromJson).toList(), profitHistory: jsonList(j['profitHistory']).map(ProfitStatement.fromJson).toList(),
      announcedRates: jsonList(j['announcedRates']).map(AnnouncedRate.fromJson).toList(), termRatios: jsonList(j['termInvestmentRatios']).map(TermRatioRow.fromJson).toList(),
      transactions: jsonList(j['transactions']).map(Transaction.fromJson).toList(), payees: jsonList(j['payees']).map(Payee.fromJson).toList(), banks: strList(j['banks']), purposes: strList(j['purposes']),
      rails: jsonList(j['rails']).map(Rail.fromJson).toList(), billers: jsonList(j['billers']).map(Biller.fromJson).toList(), billAccounts: jsonList(j['billAccounts']).map(BillAccount.fromJson).toList(),
      scheduled: jsonList(j['scheduled']).map(Scheduled.fromJson).toList(), cards: jsonList(j['cards']).map(BankCard.fromJson).toList(), financing: jsonList(j['financing']).map(Financing.fromJson).toList(),
      charities: jsonList(j['charities']).map(Charity.fromJson).toList(), zakat: Zakat.fromJson(asJson(j['zakat'])), notifications: jsonList(j['notifications']).map(AppNotification.fromJson).toList(),
      devices: jsonList(j['devices']).map(Device.fromJson).toList(),
      limits: {for (final k in ['ownAccount', 'amana', 'otherBank', 'bills', 'lankaQr']) k: LimitSet.fromJson(asJson(lim[k]))},
      cardAtmMaxMinor: asInt(card['atmDailyMaxMinor']), cardPosMaxMinor: asInt(card['posDailyMaxMinor']), branches: jsonList(j['branches']).map(Branch.fromJson).toList(), help: HelpInfo.fromJson(asJson(j['help'])),
    );
  }
}
