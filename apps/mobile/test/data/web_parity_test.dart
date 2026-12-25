// Rules mirrored from apps/web/src/domain so the two apps agree on the same demo data:
// Hijri sighting offset, RTGS range, card spent-today derivation, split-decimal money spacing.
import 'package:amana_refresh/data/banking_repository.dart';
import 'package:amana_refresh/design/components/money_text.dart';
import 'package:amana_refresh/domain/card_rules.dart';
import 'package:amana_refresh/domain/dates.dart';
import 'package:amana_refresh/domain/hijri.dart';
import 'package:amana_refresh/domain/pay_rules.dart';
import 'package:amana_refresh/domain/rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  tearDown(() => HijriDate.sightingOffset = 0);

  group('Hijri sighting offset (web parity)', () {
    test('anchor offset from mock data is -1 and demo today is 13 Rajab 1448', () async {
      final r = await loadedRepo();
      expect(HijriDate.sightingOffset, -1);
      expect(HijriDate.fromGregorian(r.today).format(), '13 Rajab 1448');
    });
    test('1 Ramadan 1448 is 8 Feb 2027 and the offset ends at 1 Shaban 1448', () async {
      await loadedRepo();
      expect(HijriDate.fromGregorian(Ymd.parse('2027-02-08')).format(), '1 Ramadan 1448');
      expect(HijriDate.fromGregorian(Ymd.parse('2027-02-07')).format(), '29 Shaban 1448');
      // 1 Shaban 1448 (10 Jan 2027) is unshifted: sighted and tabular agree again.
      expect(HijriDate.fromGregorian(Ymd.parse('2027-01-10')).format(), '1 Shaban 1448');
      expect(HijriDate.fromGregorian(Ymd.parse('2027-01-09')).format(), '29 Rajab 1448');
    });
    test('toGregorian is the inverse inside and outside the window', () async {
      await loadedRepo();
      for (final iso in ['2026-12-24', '2027-01-09', '2027-01-10', '2027-02-08', '2027-06-01']) {
        final g = Ymd.parse(iso);
        expect(HijriDate.fromGregorian(g).toGregorian(), g, reason: iso);
      }
      expect(HijriDate.nextOccurrence(9, 1, Ymd.parse('2026-12-24')).iso, '2027-02-08');
    });
    test('without an offset it is the plain tabular calendar (14 Rajab)', () {
      expect(HijriDate.fromGregorian(Ymd.parse('2026-12-24')).format(), '14 Rajab 1448');
    });
  });

  group('RTGS range (web parity)', () {
    TransferDraft draft(String id, int amount) => TransferDraft(id: id, kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: amount, payeeId: 'pay-1');
    test('other-bank limit is raised so RTGS has a range above LKR 500,000', () async {
      final r = await loadedRepo();
      final l = r.limit(LimitKey.otherBank);
      expect(l.perTxnMaxMinor, greaterThanOrEqualTo(500000000));
      expect(l.dailyMaxMinor, greaterThanOrEqualTo(1000000000));
      // Default pick is the cheapest rail that fits (web chooseRail): LKR 600,000 is past CEFTS, inside SLIPS.
      expect(r.quote(draft('rt0', 60000000)).railId, 'SLIPS');
      // RTGS can be chosen anywhere from LKR 500,000 up to the other-bank limit.
      final q = r.quote(TransferDraft(id: 'rt1', kind: TransferKind.otherBank, fromAccountId: 'acc-sav', amountMinor: 60000000, payeeId: 'pay-1', preferredRail: 'RTGS'));
      expect(q.railId, 'RTGS');
      expect(q.problems.where((p) => p.code == 'txn_max' || p.code == 'rail_max'), isEmpty);
      // Above SLIPS's own maximum the fallback is RTGS, and the per-payment limit is what stops it.
      expect(r.quote(draft('rt2', 600000000)).railId, 'RTGS');
      final opts = railOptions(r.rails, 60000000, r.limit(LimitKey.otherBank));
      expect(opts.firstWhere((o) => o.rail.id == 'RTGS').eligible, isTrue);
      expect(opts.firstWhere((o) => o.rail.id == 'CEFTS').eligible, isFalse);
    });
  });

  group('Card spent today (web parity)', () {
    test('derived from held, pending and today completed card debits; failed never counts', () async {
      final r = await loadedRepo();
      final c = r.cards.first;
      // Seed: held 8,000.00 + pending 1,240.00 at the POS = LKR 9,240.00; the ATM withdrawal was on the 22nd.
      expect(c.limits.posSpentTodayMinor, 924000);
      expect(c.limits.atmSpentTodayMinor, 0);
    });
    test('pure function counts only what the rule says', () async {
      final r = await loadedRepo();
      final txns = r.recentTransactions(limit: 5000);
      final sp = cardSpentToday(txns, r.today);
      expect(sp.pos, 924000);
      expect(cardSpentToday(txns, Ymd.parse('2026-12-22')).atm, 3000000);
    });
  });

  group('Money spacing (web parity)', () {
    testWidgets('code, thin gap, whole part, decimals attached with no gap', (t) async {
      await t.pumpWidget(host(const MoneyText(2200000)));
      final rich = t.widget<RichText>(find.descendant(of: find.byType(MoneyText), matching: find.byType(RichText)).first);
      final text = rich.text.toPlainText();
      expect(text, 'LKR\u200222,000.00');
      expect(text.contains(' .'), isFalse);
      var node = rich.text as TextSpan;
      while (node.children != null && node.children!.length == 1 && node.text == null) {
        node = node.children!.single as TextSpan;
      }
      final spans = node.children!.cast<TextSpan>();
      final sizes = [for (final s in spans) s.style!.fontSize!];
      // currency 0.5 em, whole 1 em, decimals 0.62 em
      expect(sizes[0] / sizes[1], closeTo(0.5, 0.001));
      expect(sizes[2] / sizes[1], closeTo(0.62, 0.001));
    });
  });
}
