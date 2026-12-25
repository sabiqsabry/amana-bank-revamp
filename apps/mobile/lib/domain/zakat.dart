/// Zakat helpers. A helper, never an automatic debit. Nisab prices are demo values.
library;

import 'money.dart';

int nisabMinor(int milligrams, int pricePerGramMinor) => roundHalfUp(milligrams * pricePerGramMinor, 1000);

/// 2.5 % of net zakatable wealth.
int zakatDue(int netMinor, {int ratePermille = 25}) => netMinor <= 0 ? 0 : roundHalfUp(netMinor * ratePermille, 1000);

class ZakatInput {
  const ZakatInput({required this.id, required this.label, required this.valueMinor, required this.isLiability, this.included = true});
  final String id, label;
  final int valueMinor;
  final bool isLiability, included;
  ZakatInput copyWith({int? valueMinor, bool? included}) =>
      ZakatInput(id: id, label: label, valueMinor: valueMinor ?? this.valueMinor, isLiability: isLiability, included: included ?? this.included);
}

class ZakatResult {
  const ZakatResult({required this.assetsMinor, required this.liabilitiesMinor, required this.netMinor, required this.nisabMinor, required this.dueMinor});
  final int assetsMinor, liabilitiesMinor, netMinor, nisabMinor, dueMinor;
  bool get aboveNisab => netMinor >= nisabMinor;
}

ZakatResult computeZakat(List<ZakatInput> inputs, {required int nisab, int ratePermille = 25}) {
  var a = 0, l = 0;
  for (final i in inputs.where((e) => e.included)) {
    if (i.isLiability) {
      l += i.valueMinor;
    } else {
      a += i.valueMinor;
    }
  }
  final net = a - l;
  return ZakatResult(assetsMinor: a, liabilitiesMinor: l, netMinor: net, nisabMinor: nisab, dueMinor: net >= nisab ? zakatDue(net, ratePermille: ratePermille) : 0);
}

/// Amount to round up to the next multiple of [incrementMinor]; 0 if already a multiple.
int roundUpMinor(int spendMinor, int incrementMinor) => (incrementMinor - (spendMinor.abs() % incrementMinor)) % incrementMinor;
