/// Share maths. Two shares always sum to exactly 10000 bps. Reference: shared/finance.mjs.
library;

import 'dates.dart';
import 'money.dart';

/// A customer/bank split in basis points; always sums to 10000.
class ShareSplit {
  const ShareSplit._(this.customerBps);
  final int customerBps;
  int get bankBps => 10000 - customerBps;

  factory ShareSplit.fromBps(int customerBps) => ShareSplit._(customerBps.clamp(0, 10000));
  factory ShareSplit.fromPct(int customerPct) => ShareSplit._((customerPct * 100).clamp(0, 10000));
  /// From units: customer owns [customerUnits] of [totalUnits].
  factory ShareSplit.fromUnits(int customerUnits, int totalUnits) =>
      ShareSplit._(totalUnits == 0 ? 0 : ((customerUnits * 10000 + totalUnits ~/ 2) ~/ totalUnits).clamp(0, 10000));
  /// From money: [paid] of [total].
  factory ShareSplit.fromAmounts(int paid, int total) => ShareSplit.fromUnits(paid, total);

  double get customerFraction => customerBps / 10000;
  /// `60 %` or `62.5 %`
  static String pct(int bps) => bps % 100 == 0 ? '${bps ~/ 100} %' : '${(bps / 100).toStringAsFixed(1)} %';
  String get customerLabel => pct(customerBps);
  String get bankLabel => pct(bankBps);
}

/// Largest-remainder apportionment: splits [total] by [weights] with no cent lost.
List<int> apportion(int total, List<int> weights) {
  final sum = weights.fold<int>(0, (a, b) => a + b);
  if (sum == 0) return List.filled(weights.length, 0);
  final base = [for (final w in weights) total * w ~/ sum];
  var left = total - base.fold<int>(0, (a, b) => a + b);
  final order = List<int>.generate(weights.length, (i) => i)
    ..sort((a, b) => ((total * weights[b]) % sum).compareTo((total * weights[a]) % sum));
  for (var k = 0; left > 0; k = (k + 1) % order.length, left--) {
    base[order[k]]++;
  }
  return base;
}

/// profit = round(avgDaily x grossRateBps x customerRatioPct x days / (10000 x 100 x 365)).
int profitCredited({required int avgDailyBalance, required int grossRateBps, required int customerRatioPct, required int days}) =>
    roundHalfUp(avgDailyBalance * grossRateBps * customerRatioPct * days, 10000 * 100 * 365);

/// Effective annualised customer rate in bps (display only; may be fractional).
double effectiveRateBps(int grossRateBps, int customerRatioPct) => grossRateBps * customerRatioPct / 100;

/// Illustrative maturity preview from the LAST announced rate. Never a promise.
int illustrativeTermProfit({required int principalMinor, required int grossRateBps, required int customerRatioPct, required int tenorMonths}) =>
    roundHalfUp(principalMinor * grossRateBps * customerRatioPct * tenorMonths, 10000 * 100 * 12);

/// Diminishing Musharaka rent on the bank's remaining share for one month.
int dmRent({required int bankUnits, required int unitMinor, required int rentRateBps}) =>
    roundHalfUp(bankUnits * unitMinor * rentRateBps, 10000 * 12);

class DmRowCalc {
  const DmRowCalc(this.no, this.dueDate, this.rentMinor, this.unitsBought, this.buyoutMinor, this.bankUnitsAfter, this.customerShareBpsAfter);
  final int no;
  final Ymd dueDate;
  final int rentMinor, unitsBought, buyoutMinor, bankUnitsAfter, customerShareBpsAfter;
  int get instalmentMinor => rentMinor + buyoutMinor;
}

List<DmRowCalc> buildDmSchedule({
  required int unitMinor, required int bankUnits0, required int totalUnits, required int rentRateBps,
  required int months, required Ymd firstDue, required int targetInstalment,
}) {
  final rows = <DmRowCalc>[];
  var bank = bankUnits0;
  for (var t = 1; t <= months; t++) {
    final rent = dmRent(bankUnits: bank, unitMinor: unitMinor, rentRateBps: rentRateBps);
    final bought = t == months ? bank : (roundHalfUp((targetInstalment - rent).clamp(0, 1 << 60), unitMinor)).clamp(0, bank);
    final after = bank - bought;
    final share = ((totalUnits - after) * 10000 / totalUnits).round();
    rows.add(DmRowCalc(t, firstDue.addMonths(t - 1), rent, bought, bought * unitMinor, after, share));
    bank = after;
  }
  return rows;
}

/// Murabaha straight-line split of each instalment into cost and profit portions (last absorbs rounding).
List<(int cost, int profit)> murabahaSplit({required int costMinor, required int marginMinor, required int count}) {
  final inst = (costMinor + marginMinor) ~/ count;
  var costLeft = costMinor;
  final out = <(int, int)>[];
  for (var n = 1; n <= count; n++) {
    final cost = n == count ? costLeft : roundHalfUp(costMinor, count);
    out.add((cost, inst - cost));
    costLeft -= cost;
  }
  return out;
}
