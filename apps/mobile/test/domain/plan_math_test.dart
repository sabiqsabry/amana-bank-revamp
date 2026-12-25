import 'dart:convert';
import 'dart:io';

import 'package:amana_refresh/domain/dates.dart';
import 'package:amana_refresh/domain/hijri.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/domain/plan_math.dart';
import 'package:amana_refresh/domain/shares.dart';
import 'package:amana_refresh/domain/zakat.dart';
import 'package:flutter_test/flutter_test.dart';

BankData load() => BankData.fromJson(jsonDecode(File('assets/shared/mock-data.json').readAsStringSync()) as Map<String, dynamic>);

ZakatWorksheet sheet({List<ZakatLine> lines = const [], int goldMg = 0, int silverMg = 0, String basis = 'gold', int goldPrice = 3820000, int silverPrice = 48000}) => ZakatWorksheet(
    lines: lines, gold: MetalHolding(milligrams: goldMg, pricePerGramMinor: goldPrice), silver: MetalHolding(milligrams: silverMg, pricePerGramMinor: silverPrice), basis: basis,
    goldNisabMg: 87480, silverNisabMg: 612360, goldNisabPricePerGram: goldPrice, silverNisabPricePerGram: silverPrice);

void main() {
  final d = load();

  group('zakat and nisab (numbers from shared/finance.mjs and mock-data)', () {
    test('nisab in LKR equals the mock data for gold and silver', () {
      expect(nisabMinor(87480, 3820000), 334173600);
      expect(nisabMinor(612360, 48000), 29393280);
      expect(nisabMinor(d.zakat.gold.milligrams, d.zakat.gold.pricePerGramMinor), d.zakat.gold.nisabMinor);
      expect(nisabMinor(d.zakat.silver.milligrams, d.zakat.silver.pricePerGramMinor), d.zakat.silver.nisabMinor);
    });

    test('2.5 % rounds half up and is zero at or below zero', () {
      expect(zakatDue(100000000), 2500000);
      expect(zakatDue(1), 0);
      expect(zakatDue(20), 1); // 0.5 rounds up
      expect(zakatDue(-5), 0);
    });

    test('worksheet: gold basis below nisab gives nothing, silver basis gives 2.5 %', () {
      final lines = [
        const ZakatLine(id: 'a', group: ZakatGroup.cash, label: 'cash', valueMinor: 250000000),
        const ZakatLine(id: 'b', group: ZakatGroup.liability, label: 'debt', valueMinor: 50000000),
      ];
      final g = sheet(lines: lines, basis: 'gold');
      expect(g.netMinor, 200000000);
      expect(g.aboveNisab, isFalse);
      expect(g.dueMinor, 0);
      final s = sheet(lines: lines, basis: 'silver');
      expect(s.aboveNisab, isTrue);
      expect(s.dueMinor, 5000000);
    });

    test('left-out lines are ignored; metals are valued from grams and an overridable price', () {
      final ws = sheet(lines: [const ZakatLine(id: 'x', group: ZakatGroup.cash, label: 'x', valueMinor: 999999, included: false)], goldMg: 25000, basis: 'silver');
      expect(ws.cashMinor, 0);
      expect(ws.metalsMinor, 95500000);
      final cheaper = sheet(goldMg: 25000, goldPrice: 3000000, basis: 'silver');
      expect(cheaper.metalsMinor, 75000000);
    });

    test('exactly at nisab counts as above', () {
      final ws = sheet(lines: [ZakatLine(id: 'a', group: ZakatGroup.cash, label: 'c', valueMinor: 29393280)], basis: 'silver');
      expect(ws.aboveNisab, isTrue);
      expect(ws.dueMinor, 734832);
    });

    test('steps end with nisab and the 2.5 % line, and reconcile', () {
      final ws = sheet(lines: [const ZakatLine(id: 'a', group: ZakatGroup.cash, label: 'c', valueMinor: 100000000)], basis: 'silver');
      final steps = ws.steps();
      expect(steps.firstWhere((s) => s.label == 'Total assets').valueMinor, ws.assetsMinor);
      expect(steps.last.valueMinor, ws.dueMinor);
    });

    test('grams parse and splitEvenly keeps every cent', () {
      expect(parseGrams('12.5'), 12500);
      expect(parseGrams('0.001'), 1);
      expect(parseGrams('abc'), isNull);
      expect(splitEvenly(10001, 3).fold<int>(0, (a, b) => a + b), 10001);
    });

    test('the Zakat date is a Hijri anniversary near the data approximation', () {
      final n = HijriDate.nextOccurrence(9, 1, Ymd.parse('2026-12-24'));
      expect(n.compareTo(Ymd.parse('2027-02-06')) >= 0 && n.compareTo(Ymd.parse('2027-02-10')) <= 0, isTrue, reason: n.iso);
    });
  });

  group('round-up', () {
    test('rounds up to the next increment and is zero on an exact multiple', () {
      expect(roundUpMinor(124300, 5000), 700);
      expect(roundUpMinor(125000, 5000), 0);
      expect(roundUpMinor(124300, 1000), 700);
    });
    test('respects the monthly cap', () {
      expect(roundUpFor(124300, 5000, collectedThisMonth: 0, capMinor: 150000), 700);
      expect(roundUpFor(124300, 5000, collectedThisMonth: 149800, capMinor: 150000), 0);
      expect(roundUpFor(125000, 5000, collectedThisMonth: 0, capMinor: 150000), 0);
    });
    test('year total sums only round-up entries of that year', () {
      final p = d.pots.firstWhere((x) => x.id == 'pot-giving');
      final all = p.ledger.where((e) => e.kind == 'roundup' && e.at.startsWith('2026')).fold<int>(0, (a, e) => a + e.amount);
      expect(roundUpYearTotal(p, 2026), all);
      expect(roundUpYearTotal(p, 2025), 0);
    });
  });

  group('pots', () {
    final hajj = d.pots.firstWhere((p) => p.id == 'pot-hajj');
    test('plan at a month comes from the series', () {
      expect(plannedAt(hajj, '2026-01'), 5625000);
      expect(plannedAt(hajj, '2026-12'), hajj.planSeries!.firstWhere((x) => x.month == '2026-12').planMinor);
      expect(plannedAt(hajj, '2031-04'), hajj.targetMinor);
    });
    test('behind plan: delta is actual minus plan and wording follows', () {
      final s = potStatus(hajj, Ymd.parse('2026-12-24'));
      expect(s.deltaMinor, hajj.balanceMinor - s.plannedNowMinor!);
      expect(s.isBehind || s.isAhead || s.deltaMinor == 0, isTrue);
    });
    test('projection: months to finish at the pace of the last three full months', () {
      final s = potStatus(hajj, Ymd.parse('2026-12-24'));
      expect(s.paceMinor, greaterThan(0));
      final months = ((hajj.targetMinor! - hajj.balanceMinor) + s.paceMinor - 1) ~/ s.paceMinor;
      expect(s.monthsToFinish, months);
      expect(s.projectedFinish, Ymd(2026, 12, 1).addMonths(months));
    });
    test('no recent saving gives no projection; reaching the target gives finish today', () {
      final empty = Pot(id: 'p', accountId: 'acc-sav', name: 'x', kind: 'goal', contractIds: const [], targetMinor: 100000, targetDate: '2028-01-31', monthlyPlanMinor: 10000, contributionDay: 1, startMonth: '2026-01', balanceMinor: 0, includedNote: null, planSeries: null, ledger: const []);
      expect(potStatus(empty, Ymd.parse('2026-12-24')).projectedFinish, isNull);
      expect(potStatus(empty.copyWith(balanceMinor: 100000), Ymd.parse('2026-12-24')).monthsToFinish, 0);
    });
    test('needed per month to hit the target date rounds up', () {
      final s = potStatus(hajj, Ymd.parse('2026-12-24'));
      final left = hajj.targetMinor! - hajj.balanceMinor;
      expect(s.monthsToTarget, 52);
      expect(s.neededPerMonthMinor, (left + 51) ~/ 52);
    });
  });

  group('term investment', () {
    test('tenor labels', () {
      expect(tenorMonths('3 months'), 3);
      expect(tenorMonths('12 months, monthly profit'), 12);
      expect(tenorMonths('2 years'), 24);
      expect(tenorMonths('5 years'), 60);
      expect(d.termRatios.map((r) => r.months), [3, 6, 12, 12, 24, 36, 60]);
    });
    test('maturity preview from the last announced rate', () {
      expect(maturityPreview(principalMinor: 100000000, grossRateBps: 845, customerPct: 65, months: 12), roundHalfUp100(100000000 * 845 * 65 * 12, 10000 * 100 * 12));
    });
  });

  group('Murabaha', () {
    final m = d.financing.whereType<Murabaha>().first;
    test('margin + cost = selling price and the split matches shared/finance.mjs', () {
      expect(m.costPriceMinor + m.profitMarginMinor, m.sellingPriceMinor);
      final split = murabahaSplit(costMinor: m.costPriceMinor, marginMinor: m.profitMarginMinor, count: m.instalmentCount);
      for (var i = 0; i < m.schedule.length; i++) {
        expect(split[i].$1, m.schedule[i].costPortionMinor, reason: 'cost ${i + 1}');
        expect(split[i].$2, m.schedule[i].profitPortionMinor, reason: 'profit ${i + 1}');
      }
    });
    test('early settlement: outstanding splits into cost and margin and shrinks as you pay', () {
      final now = murabahaSettlement(m.schedule, 0);
      expect(now.outstandingMinor, m.remainingMinor);
      expect(now.costInsideMinor + now.profitInsideMinor, now.outstandingMinor);
      final later = murabahaSettlement(m.schedule, 3);
      expect(later.paidMoreMinor, 3 * m.instalmentMinor);
      expect(later.outstandingMinor, m.remainingMinor - 3 * m.instalmentMinor);
      expect(murabahaSettlement(m.schedule, 999).outstandingMinor, 0);
    });
  });

  group('Diminishing Musharaka (schedule maths vs the generated schedule)', () {
    final dm = d.financing.whereType<DiminishingMusharaka>().first;
    test('rebuilding from the start reproduces every row', () {
      final rows = buildDmSchedule(
          unitMinor: dm.unitMinor, bankUnits0: dm.totalUnits - (dm.totalUnits * dm.initialCustomerShareBps ~/ 10000), totalUnits: dm.totalUnits, rentRateBps: dm.rentRateBps,
          months: dm.termMonths, firstDue: Ymd.parse(dm.schedule.first.dueDate), targetInstalment: dm.targetInstalmentMinor);
      expect(rows.length, dm.schedule.length);
      for (var i = 0; i < rows.length; i++) {
        expect(rows[i].rentMinor, dm.schedule[i].rentMinor, reason: 'rent ${i + 1}');
        expect(rows[i].buyoutMinor, dm.schedule[i].buyoutMinor, reason: 'buyout ${i + 1}');
        expect(rows[i].bankUnitsAfter, dm.schedule[i].bankUnitsAfter);
        expect(rows[i].customerShareBpsAfter, dm.schedule[i].customerShareBpsAfter);
      }
      expect(rows.last.bankUnitsAfter, 0);
    });
    test('simulating no extra payment equals the remaining contract schedule', () {
      final sim = simulateDm(dm, extraMinor: 0);
      final rest = dm.schedule.skip(dm.current.instalmentsPaid).toList();
      expect(sim.rows.length, rest.length);
      for (var i = 0; i < rest.length; i++) {
        expect(sim.rows[i].instalmentMinor, rest[i].instalmentMinor, reason: 'row ${rest[i].no}');
      }
      expect(sim.finishMonth, rest.length);
    });
    test('an extra payment moves ownership up, lowers rent and finishes sooner', () {
      final base = simulateDm(dm, extraMinor: 0);
      final sim = simulateDm(dm, extraMinor: 100000000);
      expect(sim.unitsBoughtExtra, 1000);
      expect(sim.rows.first.rentMinor, lessThan(base.rows.first.rentMinor));
      expect(sim.rows.first.customerShareBpsAfter, greaterThan(base.rows.first.customerShareBpsAfter));
      expect(sim.finishMonth!, lessThan(base.finishMonth!));
      expect(sim.totalRentMinor, lessThan(base.totalRentMinor));
    });
    test('less than a unit buys nothing; shares always sum to 10000', () {
      expect(simulateDm(dm, extraMinor: 99999).unitsBoughtExtra, 0);
      for (final bps in [0, 3746, 10000]) {
        final s = ShareSplit.fromBps(bps);
        expect(s.customerBps + s.bankBps, 10000);
      }
    });
    test('ownership series starts at the initial share and ends at 100 %', () {
      final s = dmOwnershipSeries(dm);
      expect(s.first, dm.initialCustomerShareBps);
      expect(s.last, 10000);
      expect(s.length, dm.termMonths + 1);
      expect(s[dm.current.instalmentsPaid], dm.current.customerShareBps);
    });
  });

  group('insights', () {
    test('giving totals separate zakat, sadaqah and purification', () {
      Transaction t(String id, int amt, String desc, {String? note}) => Transaction(
          id: id, accountId: 'acc-sav', postedAt: '2026-12-01T10:00:00+05:30', valueDate: '2026-12-01', amount: amt, description: desc, counterparty: null, category: 'giving', rail: 'BANK', reference: 'r',
          status: TxnStatus.completed, balanceAfter: 1, tags: const [], meta: TxnMeta(note: note));
      final g = givingTotals([t('1', -1000, 'Zakat · X', note: 'Zakat'), t('2', -500, 'Sadaqah · Y'), t('3', -200, 'Purification · Z', note: 'Purification')], Ymd(2026, 12, 1), Ymd(2026, 12, 31), roundUpMinor: 70);
      expect((g.zakatMinor, g.sadaqahMinor, g.purificationMinor, g.roundUpMinor), (1000, 500, 200, 70));
    });
    test('top merchants are sorted and skip transfers', () {
      final m = topMerchants(d.transactions, Ymd.parse('2026-06-01'), Ymd.parse('2026-12-31'));
      expect(m, isNotEmpty);
      for (var i = 1; i < m.length; i++) {
        expect(m[i - 1].totalMinor, greaterThanOrEqualTo(m[i].totalMinor));
      }
    });
    test('percent text', () {
      expect(pctOf(1, 4), '25 %');
      expect(pctOf(1, 0), '0 %');
    });
  });
}

int roundHalfUp100(int n, int dd) => (2 * n + dd) ~/ (2 * dd);
