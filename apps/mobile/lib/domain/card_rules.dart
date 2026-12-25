/// Card limit rules (pure). A user limit is a whole number of rupees, at least [minDailyMinor] and never
/// above the bank's maximum for that channel.
library;

import '../l10n/tr.dart';
import 'dates.dart';
import 'models.dart';
import 'money.dart';
import 'rules.dart';

abstract final class CardRules {
  static const int minDailyMinor = 100000; // LKR 1,000.00

  /// Null when [valueMinor] is acceptable, otherwise a plain sentence saying what to change.
  static Problem? validateDailyLimit(int? valueMinor, {required int bankMaxMinor, required String channel}) {
    if (valueMinor == null || valueMinor <= 0) return Problem('required', tl('Enter a daily {0} limit.', [channel]));
    if (valueMinor % 100 != 0) return Problem('whole_rupees', tl('Use whole rupees, without cents.'));
    if (valueMinor < minDailyMinor) return Problem('below_min', tl('The smallest daily limit is {0}.', [Money.format(minDailyMinor, code: true)]));
    if (valueMinor > bankMaxMinor) return Problem('over_bank_max', tl('The most the bank allows is {0} a day.', [Money.format(bankMaxMinor)]));
    return null;
  }

  /// 0..1 of the limit already used today (clamped).
  static double usedFraction(int spentMinor, int limitMinor) => limitMinor <= 0 ? 0 : (spentMinor / limitMinor).clamp(0.0, 1.0);

  /// A new PIN must be four digits, not all the same, not a straight run, and different from the old one.
  static Problem? validatePin(String pin, {String? current}) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return Problem('pin_format', tl('Use exactly four digits.'));
    if (RegExp(r'^(\d)\1{3}$').hasMatch(pin)) return Problem('pin_repeat', tl('Avoid the same digit four times.'));
    const up = '0123456789', down = '9876543210';
    if (up.contains(pin) || down.contains(pin)) return Problem('pin_run', tl('Avoid a straight run like 1234.'));
    if (current != null && current == pin) return Problem('pin_same', tl('Choose a PIN different from your current one.'));
    return null;
  }
}

/// Spent against today's card limits: debits dated today plus authorisations still held or pending (they count
/// until they settle or lapse). Failed and reversed payments never count. Mirrors `cardSpentToday` on the web.
({int atm, int pos}) cardSpentToday(Iterable<Transaction> txns, Ymd today) {
  var atm = 0, pos = 0;
  for (final x in txns) {
    if (!x.isDebit || (x.rail != 'CARD_ATM' && x.rail != 'CARD_POS')) continue;
    final open = x.status == TxnStatus.held || x.status == TxnStatus.pending;
    if (!(open || (x.status == TxnStatus.completed && x.valueDate == today.iso))) continue;
    if (x.rail == 'CARD_ATM') {
      atm += x.amount.abs();
    } else {
      pos += x.amount.abs();
    }
  }
  return (atm: atm, pos: pos);
}
