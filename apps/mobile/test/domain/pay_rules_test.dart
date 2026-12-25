import 'package:amana_refresh/domain/dates.dart';
import 'package:amana_refresh/domain/models.dart';
import 'package:amana_refresh/domain/pay_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Rail r(String id, int fee, int min, int max, {String? cutoff}) => Rail(id: id, name: id, feeMinor: fee, minMinor: min, maxMinor: max, arrival: 'x', cutoff: cutoff, note: '');
final rails = [r('CEFTS', 2500, 100, 50000000), r('SLIPS', 1500, 100, 500000000, cutoff: '14:00'), r('RTGS', 30000, 50000000, 100000000000, cutoff: '15:30')];
const limit = LimitSet(perTxnMaxMinor: 50000000, dailyMaxMinor: 100000000, dailyUserMinor: 50000000, usedTodayMinor: 0);

void main() {
  test('rail options: small amounts use CEFTS/SLIPS, RTGS has a minimum', () {
    final o = railOptions(rails, 2500000, limit);
    expect(o.map((e) => e.rail.id), ['CEFTS', 'SLIPS', 'RTGS']);
    expect(o[0].eligible, isTrue);
    expect(o[2].eligible, isFalse);
    expect(o[2].reason, contains('From'));
    expect(suggestRail(o), 'CEFTS');
  });
  test('over the per-payment limit nothing is eligible', () {
    final o = railOptions(rails, 60000000, limit);
    expect(o.every((e) => !e.eligible), isTrue);
  });
  test('fees come from the rail', () {
    expect(railOptions(rails, 100000, limit).firstWhere((e) => e.rail.id == 'SLIPS').feeMinor, 1500);
  });
  test('business days skip weekends and the 25 Dec demo holiday', () {
    expect(nextBusinessDay(const Ymd(2026, 12, 24)), const Ymd(2026, 12, 28));
    expect(isBusinessDay(const Ymd(2026, 12, 26)), isFalse);
  });
  test('arrival: SLIPS next business day, CEFTS minutes, RTGS cutoff', () {
    const today = Ymd(2026, 12, 24);
    expect(arrivalFor(rails[1], today, 570).date, const Ymd(2026, 12, 28));
    expect(arrivalFor(rails[1], today, 15 * 60).date, const Ymd(2026, 12, 29));
    expect(arrivalFor(rails[0], today, 570).headline, 'Within minutes');
    expect(arrivalFor(rails[2], today, 570).headline, startsWith('Today'));
    expect(arrivalFor(rails[2], today, 16 * 60).date, const Ymd(2026, 12, 28));
  });
  test('monthly run is after today, day clamped to 28', () {
    expect(nextMonthlyRun(const Ymd(2026, 12, 24), 5), const Ymd(2027, 1, 5));
    expect(nextMonthlyRun(const Ymd(2026, 12, 24), 30), const Ymd(2026, 12, 28));
    expect(upcomingRuns(const Ymd(2027, 1, 5)).last, const Ymd(2027, 3, 5));
  });
  test('LANKAQR round trip, fixed amount, damaged and foreign codes', () {
    final s = LankaQr.build(name: 'Green Leaf Cafe', city: 'Colombo 7', amountMinor: 185000);
    final p = LankaQr.parse(s);
    expect(p.ok, isTrue);
    expect(p.qr!.merchantName, 'Green Leaf Cafe');
    expect(p.qr!.amountMinor, 185000);
    expect(LankaQr.parse(LankaQr.build(name: 'X', city: 'Y')).qr!.amountMinor, isNull);
    expect(LankaQr.parse(s.replaceFirst('Green', 'Greem')).error, contains('damaged'));
    expect(LankaQr.parse('hello').error, contains('not a LANKAQR'));
    expect(LankaQr.parse('').ok, isFalse);
    expect(LankaQr.crc16('123456789'), '29B1');
  });
}
