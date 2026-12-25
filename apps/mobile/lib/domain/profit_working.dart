/// "How this was worked out": reproduces a stored [ProfitStatement] from its own inputs, exactly as
/// shared/SCHEMA.md defines it. Pure Dart. The result is compared with the stored numbers, never
/// substituted for them: if they ever disagree the screen says so.
library;

import 'dates.dart';
import 'hijri.dart';
import 'l10n.dart';
import 'models.dart';
import 'money.dart';

/// 10000 (bps) x 100 (percent) x 365 (actual/365).
const int _profitDenominator = 10000 * 100 * 365;

class ProfitWorking {
  const ProfitWorking(this.s);
  final ProfitStatement s;

  /// Step 1 to 2: the average of each day's closing balance.
  int get averageFromSum => roundHalfUp(s.dailyBalanceSumMinor, s.days);

  /// Step 3: the customer's effective annual rate in basis points, kept exact as bps x 100 (pool bps x ratio pct).
  int get effectiveBpsTimes100 => s.poolGrossRateBps * s.customerRatioPct;
  double get effectiveRatePercent => effectiveBpsTimes100 / 10000;

  /// Step 4: profit = round(avg x pool bps x ratio pct x days / (10000 x 100 x 365)).
  int get profitFromAverage => roundHalfUp(s.avgDailyBalanceMinor * s.poolGrossRateBps * s.customerRatioPct * s.days, _profitDenominator);

  bool get averageMatches => averageFromSum == s.avgDailyBalanceMinor;
  bool get profitMatches => profitFromAverage == s.profitMinor;
  bool get ratioAddsUp => s.customerRatioPct + s.bankRatioPct == 100;
  bool get effectiveRateMatches => (effectiveBpsTimes100 / 100 - s.effectiveCustomerRateBps).abs() < 0.5;

  /// True only when every stored figure is reproduced from the inputs.
  bool get reconciles => averageMatches && profitMatches && ratioAddsUp && effectiveRateMatches;

  /// `8.30 %` from basis points.
  static String percentFromBps(num bps) => '${(bps / 100).toStringAsFixed(2)} %';

  /// What the bank's share of the same profit pool was (for the Share Bar caption): the stated ratio, not a forecast.
  String get ratioLabel => 'You ${s.customerRatioPct} % · Amãna ${s.bankRatioPct} %';
}

/// A calendar year of statements for one account, reduced the same way the months are.
class ProfitAnnual {
  const ProfitAnnual._(this.year, this.months, this.totalProfitMinor, this.totalDays, this.averageDailyMinor, this.openingMinor, this.closingMinor);
  final int year;
  final List<ProfitStatement> months;
  final int totalProfitMinor, totalDays, averageDailyMinor, openingMinor, closingMinor;

  /// [all] may be in any order. Only statements whose month starts with [year] are used.
  factory ProfitAnnual.of(List<ProfitStatement> all, int year) {
    final m = all.where((p) => p.month.startsWith('$year')).toList()..sort((a, b) => a.month.compareTo(b.month));
    final days = m.fold<int>(0, (a, p) => a + p.days);
    final sum = m.fold<int>(0, (a, p) => a + p.dailyBalanceSumMinor);
    return ProfitAnnual._(
      year, m, m.fold<int>(0, (a, p) => a + p.profitMinor), days, days == 0 ? 0 : roundHalfUp(sum, days),
      m.isEmpty ? 0 : m.first.openingBalanceMinor, m.isEmpty ? 0 : m.last.closingBalanceMinor,
    );
  }
  bool get isEmpty => months.isEmpty;
}

/// Plain-text version of one statement for share / export (clipboard).
String profitStatementText(ProfitStatement s, {required String accountName, required String accountMasked, Lang lang = Lang.en}) {
  final w = ProfitWorking(s);
  String d(String iso) => '${Dates.format(Ymd.parse(iso), lang)} (\u2248 ${HijriDate.fromGregorian(Ymd.parse(iso)).format()})';
  return [
    'AM\u00c3NA (CONCEPT) \u00b7 PROFIT STATEMENT \u00b7 ${Dates.monthYear(s.month, lang)}',
    'Unofficial redesign concept. Demo data. Illustrative. Not a Shariah ruling.',
    '',
    '$accountName $accountMasked',
    'Period: ${d(s.periodStart)} to ${d(s.periodEnd)} (${s.days} days)',
    'Opening balance: ${Money.format(s.openingBalanceMinor)}',
    'Closing balance: ${Money.format(s.closingBalanceMinor)}',
    'Average daily balance: ${Money.format(s.avgDailyBalanceMinor)}',
    'Pool gross rate announced (demo): ${ProfitWorking.percentFromBps(s.poolGrossRateBps)}',
    'Ratio applied: ${w.ratioLabel}',
    'Effective rate for you: ${w.effectiveRatePercent.toStringAsFixed(2)} % a year',
    'Announced profit credited: ${Money.format(s.profitMinor)} on ${d(s.creditedOn)}',
    '',
    'How this was worked out',
    '1. Sum of daily closing balances over ${s.days} days = ${Money.format(s.dailyBalanceSumMinor)}',
    '2. Average = ${Money.format(s.dailyBalanceSumMinor)} \u00f7 ${s.days} = ${Money.format(s.avgDailyBalanceMinor)}',
    '3. Profit = ${Money.format(s.avgDailyBalanceMinor)} \u00d7 ${ProfitWorking.percentFromBps(s.poolGrossRateBps)} \u00d7 ${s.customerRatioPct} % \u00d7 ${s.days} \u00f7 365 = ${Money.format(w.profitFromAverage)}',
    '',
    'Profit is announced, not guaranteed. It can differ next month.',
  ].join('\n');
}
