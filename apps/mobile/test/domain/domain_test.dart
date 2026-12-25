import 'package:amana_refresh/domain/dates.dart';
import 'package:amana_refresh/domain/hijri.dart';
import 'package:amana_refresh/domain/money.dart';
import 'package:amana_refresh/domain/shares.dart';
import 'package:amana_refresh/domain/zakat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money', () {
    test('formats with currency and grouping', () {
      expect(Money.format(148693542), 'LKR 1,486,935.42');
      expect(Money.format(0), 'LKR 0.00');
      expect(Money.format(5), 'LKR 0.05');
      expect(Money.format(-50000), '\u2212LKR 500.00');
      expect(Money.format(100, signed: true), '+LKR 1.00');
    });
    test('parses user input', () {
      expect(Money.parse('1,500'), 150000);
      expect(Money.parse('Rs 1,500.5'), 150050);
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('1.234'), isNull);
    });
    test('roundHalfUp', () {
      expect(roundHalfUp(5, 2), 3);
      expect(roundHalfUp(4, 3), 1);
    });
  });

  group('Hijri (tabular)', () {
    final known = {
      '2000-01-01': (1420, 9, 24),
      '2025-03-01': (1446, 9, 1),
      '2026-02-18': (1447, 9, 1),
      '2027-02-08': (1448, 9, 1),
    };
    known.forEach((g, h) {
      test(g, () {
        final d = HijriDate.fromGregorian(Ymd.parse(g));
        expect((d.year, d.month, d.day), h);
        expect(d.toGregorian().iso, g);
      });
    });
    test('demo today is within a day of the data anchor (13 Rajab 1448)', () {
      final d = HijriDate.fromGregorian(Ymd.parse('2026-12-24'));
      expect(d.year, 1448);
      expect(d.month, 7);
      expect((d.day - 13).abs(), lessThanOrEqualTo(1));
    });
    test('next occurrence of 1 Ramadan', () {
      expect(HijriDate.nextOccurrence(9, 1, Ymd.parse('2026-12-24')).iso, '2027-02-08');
    });
  });

  group('Dates', () {
    test('add months clamps', () => expect(Ymd.parse('2026-01-31').addMonths(1).iso, '2026-02-28'));
    test('daysUntil', () => expect(Ymd.parse('2026-12-24').daysUntil(Ymd.parse('2027-02-08')), 46));
  });

  group('Share maths', () {
    test('shares always sum to 10000', () {
      for (final b in [0, 1, 3333, 6000, 9999, 10000]) {
        final s = ShareSplit.fromBps(b);
        expect(s.customerBps + s.bankBps, 10000);
      }
    });
    test('apportion loses no cent', () {
      final p = apportion(100001, [1, 1, 1]);
      expect(p.fold<int>(0, (a, b) => a + b), 100001);
    });
    test('profit formula', () {
      expect(profitCredited(avgDailyBalance: 100000000, grossRateBps: 800, customerRatioPct: 60, days: 30), 394521);
    });
    test('murabaha split reconciles', () {
      final s = murabahaSplit(costMinor: 29500000, marginMinor: 4100000, count: 24);
      expect(s.fold<int>(0, (a, b) => a + b.$1), 29500000);
      expect(s.fold<int>(0, (a, b) => a + b.$2), 4100000);
    });
    test('dm bank units reach 0 at final month', () {
      final rows = buildDmSchedule(unitMinor: 100000, bankUnits0: 100, totalUnits: 200, rentRateBps: 850, months: 24, firstDue: Ymd.parse('2027-01-05'), targetInstalment: 600000);
      expect(rows.last.bankUnitsAfter, 0);
      expect(rows.last.customerShareBpsAfter, 10000);
    });
  });

  group('Zakat', () {
    test('2.5 percent', () => expect(zakatDue(100000000), 2500000));
    test('below nisab owes nothing', () {
      final r = computeZakat([const ZakatInput(id: 'a', label: 'a', valueMinor: 1000000, isLiability: false)], nisab: 29393280);
      expect(r.dueMinor, 0);
      expect(r.aboveNisab, isFalse);
    });
    test('liabilities reduce net', () {
      final r = computeZakat([const ZakatInput(id: 'a', label: 'a', valueMinor: 50000000, isLiability: false), const ZakatInput(id: 'b', label: 'b', valueMinor: 10000000, isLiability: true)], nisab: 29393280);
      expect(r.netMinor, 40000000);
      expect(r.dueMinor, 1000000);
    });
    test('round-up', () {
      expect(roundUpMinor(123400, 5000), 1600);
      expect(roundUpMinor(125000, 5000), 0);
    });
  });
}
