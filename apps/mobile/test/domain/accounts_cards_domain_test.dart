import 'dart:convert';
import 'dart:io';

import 'package:amana_refresh/domain/card_rules.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/domain/profit_working.dart';
import 'package:flutter_test/flutter_test.dart';

List<ProfitStatement> _stored() {
  final j = jsonDecode(File('assets/shared/mock-data.json').readAsStringSync()) as Map<String, dynamic>;
  return [for (final p in j['profitHistory'] as List) ProfitStatement.fromJson((p as Map).cast<String, dynamic>())];
}

void main() {
  test('profit working reproduces every stored statement exactly', () {
    final all = _stored();
    expect(all, isNotEmpty);
    for (final s in all) {
      final w = ProfitWorking(s);
      expect(w.averageFromSum, s.avgDailyBalanceMinor, reason: s.id);
      expect(w.profitFromAverage, s.profitMinor, reason: s.id);
      expect(w.ratioAddsUp, isTrue);
      expect(w.reconciles, isTrue, reason: s.id);
    }
  });

  test('annual summary adds up the months', () {
    final all = _stored();
    final a = ProfitAnnual.of(all, 2026);
    expect(a.totalProfitMinor, all.fold<int>(0, (x, p) => x + p.profitMinor));
    expect(a.totalDays, all.fold<int>(0, (x, p) => x + p.days));
    expect(ProfitAnnual.of(all, 2020).isEmpty, isTrue);
  });

  test('card limit rules', () {
    const max = 20000000;
    expect(CardRules.validateDailyLimit(10000000, bankMaxMinor: max, channel: 'ATM'), isNull);
    expect(CardRules.validateDailyLimit(max + 100, bankMaxMinor: max, channel: 'ATM')?.code, 'over_bank_max');
    expect(CardRules.validateDailyLimit(50, bankMaxMinor: max, channel: 'ATM')?.code, 'whole_rupees');
    expect(CardRules.validateDailyLimit(1000, bankMaxMinor: max, channel: 'ATM')?.code, 'below_min');
    expect(CardRules.validateDailyLimit(null, bankMaxMinor: max, channel: 'ATM')?.code, 'required');
    expect(CardRules.validatePin('1234')?.code, 'pin_run');
    expect(CardRules.validatePin('1111')?.code, 'pin_repeat');
    expect(CardRules.validatePin('4821', current: '4821')?.code, 'pin_same');
    expect(CardRules.validatePin('4821', current: '1357'), isNull);
    expect(CardRules.usedFraction(500, 1000), 0.5);
  });
}
