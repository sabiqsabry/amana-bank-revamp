/// Pure maths for the Plan room: zakat worksheet, pot projection, Murabaha settlement,
/// Diminishing Musharaka simulator, Ijara, insights aggregation. No Flutter, no I/O.
/// Every figure here is a demo/illustrative helper, never a ruling or a promise.
library;

import 'dates.dart';
import 'models.dart';
import 'money.dart';
import 'shares.dart';
import 'zakat.dart';
import '../l10n/tr.dart';

// ====================================================================== ZAKAT

enum ZakatGroup { cash, gold, silver, receivables, stock, other, liability }

/// One line of the worksheet. [fromAmana] lines are only read after the user switches consent on.
class ZakatLine {
  const ZakatLine({required this.id, required this.group, required this.label, required this.valueMinor, this.included = true, this.fromAmana = false, this.note});
  final String id, label;
  final ZakatGroup group;
  final int valueMinor;
  final bool included, fromAmana;
  final String? note;
  ZakatLine copyWith({int? valueMinor, bool? included, String? label}) =>
      ZakatLine(id: id, group: group, label: label ?? this.label, valueMinor: valueMinor ?? this.valueMinor, included: included ?? this.included, fromAmana: fromAmana, note: note);
}

/// Gold or silver the user holds, in milligrams, valued at an overridable price per gram.
class MetalHolding {
  const MetalHolding({required this.milligrams, required this.pricePerGramMinor});
  final int milligrams, pricePerGramMinor;
  int get valueMinor => roundHalfUp(milligrams * pricePerGramMinor, 1000);
  MetalHolding copyWith({int? milligrams, int? pricePerGramMinor}) => MetalHolding(milligrams: milligrams ?? this.milligrams, pricePerGramMinor: pricePerGramMinor ?? this.pricePerGramMinor);
}

class WorksheetStep {
  const WorksheetStep(this.label, this.valueMinor, {this.note, this.emphasis = false});
  final String label;
  final int valueMinor;
  final String? note;
  final bool emphasis;
}

class ZakatWorksheet {
  const ZakatWorksheet({
    required this.lines, required this.gold, required this.silver, required this.basis, required this.goldNisabMg, required this.silverNisabMg,
    required this.goldNisabPricePerGram, required this.silverNisabPricePerGram, this.ratePermille = 25,
  });
  final List<ZakatLine> lines;
  final MetalHolding gold, silver;
  /// `gold` or `silver`.
  final String basis;
  final int goldNisabMg, silverNisabMg, goldNisabPricePerGram, silverNisabPricePerGram, ratePermille;

  int get nisabMinorValue => basis == 'gold' ? nisabMinor(goldNisabMg, goldNisabPricePerGram) : nisabMinor(silverNisabMg, silverNisabPricePerGram);

  int _sum(ZakatGroup g) => lines.where((l) => l.group == g && l.included).fold(0, (a, l) => a + l.valueMinor);
  int get cashMinor => _sum(ZakatGroup.cash);
  int get receivablesMinor => _sum(ZakatGroup.receivables);
  int get stockMinor => _sum(ZakatGroup.stock);
  int get otherMinor => _sum(ZakatGroup.other);
  int get liabilitiesMinor => _sum(ZakatGroup.liability);
  int get metalsMinor => gold.valueMinor + silver.valueMinor;
  int get assetsMinor => cashMinor + receivablesMinor + stockMinor + otherMinor + metalsMinor;
  int get netMinor => assetsMinor - liabilitiesMinor;
  bool get aboveNisab => netMinor >= nisabMinorValue;
  int get dueMinor => aboveNisab ? zakatDue(netMinor, ratePermille: ratePermille) : 0;

  /// The "how this was worked out" lines, in order.
  List<WorksheetStep> steps() => [
        WorksheetStep(tl('Cash and balances'), cashMinor),
        WorksheetStep(tl('Gold ({0} g)', [_g(gold.milligrams)]), gold.valueMinor, note: tl('{0} g x {1} per g', [_g(gold.milligrams), Money.format(gold.pricePerGramMinor)])),
        WorksheetStep(tl('Silver ({0} g)', [_g(silver.milligrams)]), silver.valueMinor, note: tl('{0} g x {1} per g', [_g(silver.milligrams), Money.format(silver.pricePerGramMinor)])),
        WorksheetStep(tl('Money owed to you'), receivablesMinor),
        WorksheetStep(tl('Business stock'), stockMinor),
        WorksheetStep(tl('Other zakatable wealth'), otherMinor),
        WorksheetStep(tl('Total assets'), assetsMinor, emphasis: true),
        WorksheetStep(tl('Less: liabilities you deduct'), -liabilitiesMinor),
        WorksheetStep(tl('Net zakatable wealth'), netMinor, emphasis: true),
        WorksheetStep(tl('Nisab ({0} basis)', [basis == 'gold' ? 'gold' : 'silver']), nisabMinorValue,
            note: basis == 'gold' ? '${_g(goldNisabMg)} g x ${Money.format(goldNisabPricePerGram)}' : '${_g(silverNisabMg)} g x ${Money.format(silverNisabPricePerGram)}'),
        WorksheetStep(aboveNisab ? tl('{0} of net wealth', [_pm(ratePermille)]) : tl('Below nisab: nothing due on these figures'), dueMinor, emphasis: true),
      ];

  static String _g(int mg) => mg % 1000 == 0 ? '${mg ~/ 1000}' : (mg / 1000).toStringAsFixed(mg % 100 == 0 ? 1 : 3);
  static String _pm(int permille) => permille % 10 == 0 ? '${permille ~/ 10} %' : '${(permille / 10).toStringAsFixed(1)} %';
}

/// Splits [total] across [n] recipients with no cent lost (largest remainder).
List<int> splitEvenly(int total, int n) => n <= 0 ? const [] : apportion(total, List.filled(n, 1));

/// Grams as typed ("12.5") to milligrams. Null if invalid.
int? parseGrams(String s) {
  final t = s.trim().replaceAll(',', '');
  if (!RegExp(r'^\d+(\.\d{0,3})?$').hasMatch(t)) return null;
  final p = t.split('.');
  return int.parse(p[0]) * 1000 + (p.length > 1 ? int.parse(p[1].padRight(3, '0')) : 0);
}

// ====================================================================== GIVING

/// What a spend of [spendMinor] rounds up to for the sadaqah round-up, respecting the monthly cap.
int roundUpFor(int spendMinor, int incrementMinor, {required int collectedThisMonth, required int capMinor}) {
  final add = roundUpMinor(spendMinor, incrementMinor);
  if (add == 0 || collectedThisMonth + add > capMinor) return 0;
  return add;
}

/// Sum of pot ledger round-up entries inside [year].
int roundUpYearTotal(Pot pot, int year) => pot.ledger.where((e) => e.kind == 'roundup' && e.at.startsWith('$year')).fold(0, (a, e) => a + e.amount);

// ====================================================================== POTS

class PotStatus {
  const PotStatus({required this.plannedNowMinor, required this.actualMinor, required this.deltaMinor, required this.projectedFinish, required this.paceMinor, required this.monthsToFinish, required this.neededPerMonthMinor, required this.monthsToTarget});
  final int? plannedNowMinor;
  final int actualMinor;
  /// actual minus plan; null when the pot has no plan.
  final int? deltaMinor;
  final Ymd? projectedFinish;
  final int paceMinor;
  final int? monthsToFinish, neededPerMonthMinor, monthsToTarget;
  bool get isAhead => (deltaMinor ?? 0) > 0;
  bool get isBehind => (deltaMinor ?? 0) < 0;
  /// Positive: finishes after the target date.
  int? monthsLate(Pot pot) {
    if (projectedFinish == null || pot.targetDate == null) return null;
    final t = Ymd.parse(pot.targetDate!);
    return (projectedFinish!.y * 12 + projectedFinish!.m) - (t.y * 12 + t.m);
  }
}

/// Planned balance at the end of [monthKey]: from `planSeries` when present, else `min(target, monthly x n)`.
int? plannedAt(Pot pot, String monthKey) {
  final s = pot.planSeries;
  if (s != null && s.isNotEmpty) {
    PlanPoint? best;
    for (final p in s) {
      if (p.month.compareTo(monthKey) <= 0) best = p;
    }
    return best?.planMinor ?? 0;
  }
  if (pot.monthlyPlanMinor <= 0) return null;
  final a = pot.startMonth.split('-'), b = monthKey.split('-');
  final n = (int.parse(b[0]) * 12 + int.parse(b[1])) - (int.parse(a[0]) * 12 + int.parse(a[1])) + 1;
  if (n <= 0) return 0;
  final v = pot.monthlyPlanMinor * n;
  return pot.targetMinor == null ? v : (v > pot.targetMinor! ? pot.targetMinor! : v);
}

/// Mean net movement of the last [n] FULL months before [today]'s month (includes top-ups and releases).
int paceMinor(Pot pot, Ymd today, {int n = 3}) {
  var total = 0;
  var m = Ymd(today.y, today.m, 1);
  for (var i = 0; i < n; i++) {
    m = m.addMonths(-1);
    final key = m.monthKey;
    total += pot.ledger.where((e) => e.at.startsWith(key)).fold(0, (a, e) => a + e.amount);
  }
  return roundHalfUp(total < 0 ? 0 : total, n);
}

PotStatus potStatus(Pot pot, Ymd today) {
  final planned = plannedAt(pot, today.monthKey);
  final pace = paceMinor(pot, today);
  Ymd? finish;
  int? months;
  int? needed;
  int? toTarget;
  final target = pot.targetMinor;
  if (target != null && target > 0) {
    final left = target - pot.balanceMinor;
    if (left <= 0) {
      months = 0;
      finish = today;
    } else if (pace > 0) {
      months = (left + pace - 1) ~/ pace;
      finish = Ymd(today.y, today.m, 1).addMonths(months);
    }
    if (pot.targetDate != null) {
      final t = Ymd.parse(pot.targetDate!);
      toTarget = (t.y * 12 + t.m) - (today.y * 12 + today.m);
      if (toTarget > 0 && left > 0) needed = (left + toTarget - 1) ~/ toTarget;
    }
  }
  return PotStatus(
    plannedNowMinor: planned, actualMinor: pot.balanceMinor, deltaMinor: planned == null ? null : pot.balanceMinor - planned, projectedFinish: finish, paceMinor: pace,
    monthsToFinish: months, neededPerMonthMinor: needed, monthsToTarget: toTarget,
  );
}

// ====================================================================== TERM INVESTMENTS

/// Months from tenor labels: "3 months", "12 months, monthly profit", "2 years".
int tenorMonths(String label) {
  final n = int.tryParse(RegExp(r'\d+').firstMatch(label)?.group(0) ?? '') ?? 0;
  return label.toLowerCase().contains('year') ? n * 12 : n;
}

/// Illustrative profit for [months] at the LAST announced rate. Never forward-looking promise.
int maturityPreview({required int principalMinor, required int grossRateBps, required int customerPct, required int months}) =>
    illustrativeTermProfit(principalMinor: principalMinor, grossRateBps: grossRateBps, customerRatioPct: customerPct, tenorMonths: months);

// ====================================================================== MURABAHA

class MurabahaSettlement {
  const MurabahaSettlement({required this.paidMoreMinor, required this.outstandingMinor, required this.costInsideMinor, required this.profitInsideMinor, required this.instalmentsLeft});
  /// What the customer pays through the next [payMore] instalments before settling.
  final int paidMoreMinor, outstandingMinor, costInsideMinor, profitInsideMinor, instalmentsLeft;
}

/// Outstanding if the customer pays the next [payMore] instalments as scheduled and settles the rest.
/// The profit portion left inside the outstanding is what any rebate (ibra') would be considered against;
/// the rebate itself is at the bank's discretion per the contract text.
MurabahaSettlement murabahaSettlement(List<MurabahaRow> rows, int payMore) {
  final open = rows.where((r) => r.state != InstalmentState.paid).toList();
  final k = payMore.clamp(0, open.length);
  final paying = open.take(k);
  final rest = open.skip(k);
  return MurabahaSettlement(
    paidMoreMinor: paying.fold(0, (a, r) => a + r.amountMinor),
    outstandingMinor: rest.fold(0, (a, r) => a + r.amountMinor),
    costInsideMinor: rest.fold(0, (a, r) => a + r.costPortionMinor),
    profitInsideMinor: rest.fold(0, (a, r) => a + r.profitPortionMinor),
    instalmentsLeft: rest.length,
  );
}

// ====================================================================== DIMINISHING MUSHARAKA

class DmSim {
  const DmSim({required this.rows, required this.unitsBoughtExtra});
  final List<DmRowCalc> rows;
  final int unitsBoughtExtra;
  /// 1-based index of the month the bank's share reaches 0 (null if never within the rows).
  int? get finishMonth {
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].bankUnitsAfter == 0) return i + 1;
    }
    return null;
  }

  int get totalRentMinor => rows.fold(0, (a, r) => a + r.rentMinor);
}

/// Re-runs the remaining schedule from the bank's current units after an extra one-off buy-out of [extraMinor]
/// (whole units of [dm.unitMinor] only). Keeps the contract's target instalment, so the plan finishes sooner.
DmSim simulateDm(DiminishingMusharaka dm, {required int extraMinor}) {
  final units = (extraMinor ~/ dm.unitMinor).clamp(0, dm.current.bankUnits);
  final remainingMonths = dm.termMonths - dm.current.instalmentsPaid;
  final rows = buildDmSchedule(
    unitMinor: dm.unitMinor, bankUnits0: dm.current.bankUnits - units, totalUnits: dm.totalUnits, rentRateBps: dm.rentRateBps, months: remainingMonths,
    firstDue: Ymd.parse(dm.current.nextDueDate), targetInstalment: dm.targetInstalmentMinor,
  );
  return DmSim(rows: rows, unitsBoughtExtra: units);
}

/// Customer ownership (bps) by month index for the stacked chart: month 0 = start, then after every instalment.
List<int> dmOwnershipSeries(DiminishingMusharaka dm) => [dm.initialCustomerShareBps, for (final r in dm.schedule) r.customerShareBpsAfter];

/// Customer ownership after each remaining month of a simulated schedule, prefixed by the share right now.
List<int> dmSimSeries(DiminishingMusharaka dm, DmSim sim) {
  final extraUnits = sim.unitsBoughtExtra;
  final nowShare = ShareSplit.fromUnits(dm.current.customerUnits + extraUnits, dm.totalUnits).customerBps;
  return [nowShare, for (final r in sim.rows) r.customerShareBpsAfter];
}

// ====================================================================== INSIGHTS

class MerchantTotal {
  const MerchantTotal(this.name, this.totalMinor, this.count);
  final String name;
  final int totalMinor, count;
}

/// Top merchants by spend (completed card/QR/POS debits with a merchant or counterparty name) in [from]..[to].
List<MerchantTotal> topMerchants(Iterable<Transaction> txns, Ymd from, Ymd to, {int limit = 5}) {
  final totals = <String, int>{};
  final counts = <String, int>{};
  for (final t in txns) {
    if (t.status != TxnStatus.completed || t.amount >= 0) continue;
    if (t.valueDate.compareTo(from.iso) < 0 || t.valueDate.compareTo(to.iso) > 0) continue;
    if (const {'transfer', 'financing', 'fees', 'savings', 'giving', 'cash'}.contains(t.category)) continue;
    final name = t.meta.merchant?.name ?? t.counterparty?.merchant?.name ?? t.counterparty?.name;
    if (name == null || name.isEmpty) continue;
    totals[name] = (totals[name] ?? 0) - t.amount;
    counts[name] = (counts[name] ?? 0) + 1;
  }
  final out = [for (final e in totals.entries) MerchantTotal(e.key, e.value, counts[e.key]!)]..sort((a, b) => b.totalMinor.compareTo(a.totalMinor));
  return out.take(limit).toList();
}

class GivingTotals {
  const GivingTotals({required this.zakatMinor, required this.sadaqahMinor, required this.purificationMinor, required this.roundUpMinor});
  final int zakatMinor, sadaqahMinor, purificationMinor, roundUpMinor;
  int get totalMinor => zakatMinor + sadaqahMinor + purificationMinor;
}

/// Sadaqah, zakat and purification paid in [from]..[to] (category giving, completed debits) plus round-up collected.
GivingTotals givingTotals(Iterable<Transaction> txns, Ymd from, Ymd to, {int roundUpMinor = 0}) {
  var z = 0, s = 0, p = 0;
  for (final t in txns) {
    if (t.category != 'giving' || t.status != TxnStatus.completed || t.amount >= 0) continue;
    if (t.valueDate.compareTo(from.iso) < 0 || t.valueDate.compareTo(to.iso) > 0) continue;
    final note = (t.meta.note ?? '').toLowerCase();
    final d = t.description.toLowerCase();
    if (note == 'zakat' || d.startsWith('zakat')) {
      z -= t.amount;
    } else if (note == 'purification' || d.startsWith('purification')) {
      p -= t.amount;
    } else {
      s -= t.amount;
    }
  }
  return GivingTotals(zakatMinor: z, sadaqahMinor: s, purificationMinor: p, roundUpMinor: roundUpMinor);
}

/// Round-up collected in [from]..[to] from a pot's ledger.
int roundUpBetween(Pot pot, Ymd from, Ymd to) =>
    pot.ledger.where((e) => e.kind == 'roundup' && e.at.substring(0, 10).compareTo(from.iso) >= 0 && e.at.substring(0, 10).compareTo(to.iso) <= 0).fold(0, (a, e) => a + e.amount);

/// Share of [part] in [whole] as whole percent text, "0 %" when whole is 0.
String pctOf(int part, int whole) => whole <= 0 ? '0 %' : '${roundHalfUp(part * 100, whole)} %';
