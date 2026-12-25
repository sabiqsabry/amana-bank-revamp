/// Fee, limit and arrival rules. All values are demo values from mock-data (rails, limits).
library;

import 'models.dart';
import 'money.dart';
import '../l10n/tr.dart';

enum TransferKind { own, amana, otherBank, bill, qr }

enum LimitKey { ownAccount, amana, otherBank, bills, lankaQr }

LimitKey limitKeyFor(TransferKind k) => switch (k) {
      TransferKind.own => LimitKey.ownAccount,
      TransferKind.amana => LimitKey.amana,
      TransferKind.otherBank => LimitKey.otherBank,
      TransferKind.bill => LimitKey.bills,
      TransferKind.qr => LimitKey.lankaQr,
    };

/// Cheapest suitable rail, as on the web: other-bank is CEFTS up to its maximum, then SLIPS, then RTGS (also the
/// fallback when nothing fits). Without [rails] the demo bands are used: CEFTS to 500,000, SLIPS to 5,000,000.
String railFor(TransferKind kind, int amountMinor, {String? preferred, Map<String, (int, int)>? rails}) {
  switch (kind) {
    case TransferKind.own:
    case TransferKind.amana:
      return 'AMANA_INTERNAL';
    case TransferKind.bill:
      return 'BILL';
    case TransferKind.qr:
      return 'LANKAQR';
    case TransferKind.otherBank:
      if (preferred != null) return preferred;
      final band = rails ?? const {'CEFTS': (100, 50000000), 'SLIPS': (100, 500000000), 'RTGS': (50000000, 100000000000)};
      for (final id in const ['CEFTS', 'SLIPS', 'RTGS']) {
        final b = band[id];
        if (b != null && amountMinor >= b.$1 && amountMinor <= b.$2) return id;
      }
      return 'RTGS';
  }
}

class Problem {
  const Problem(this.code, this.message);
  final String code, message;
  @override
  String toString() => message;
}

/// Pure validation shared by the repository and (for live hints) the UI.
List<Problem> validateAmount({
  required int amountMinor, required Rail rail, required LimitSet limit, required int availableMinor, required int feeMinor,
}) {
  final out = <Problem>[];
  if (amountMinor <= 0) {
    out.add(Problem('amount_required', tl('Enter an amount.')));
    return out;
  }
  if (amountMinor < rail.minMinor) out.add(Problem('below_min', tl('The smallest amount is {0}.', [Money.format(rail.minMinor)])));
  if (amountMinor > rail.maxMinor) out.add(Problem('rail_max', tl('{0} allows up to {1} in one go.', [rail.name, Money.format(rail.maxMinor)])));
  if (amountMinor > limit.perTxnMaxMinor) out.add(Problem('txn_max', tl('Over the per-payment maximum of {0}.', [Money.format(limit.perTxnMaxMinor)])));
  final remaining = limit.dailyUserMinor - limit.usedTodayMinor;
  if (amountMinor > remaining) {
    out.add(Problem('daily_limit', tl('Over your daily limit. {0} left today. You can change it in Limits.', [Money.format(remaining < 0 ? 0 : remaining)])));
  }
  if (amountMinor + feeMinor > availableMinor) {
    out.add(Problem('insufficient', tl('Not enough free to spend. You have {0} (holds and pots are set aside).', [Money.format(availableMinor)])));
  }
  return out;
}
