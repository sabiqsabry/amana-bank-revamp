/// Tabular (Kuwaiti) Islamic calendar, computed locally. Moon sighting can differ by a day;
/// always label results approximate ("about").
library;

import 'dates.dart';

class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year, month, day;

  /// Same spellings as the web app (apps/web/src/domain/hijri.ts).
  static const monthNames = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Awwal', 'Jumada al-Thani',
    'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhul Qadah', 'Dhul Hijjah',
  ];
  static const monthNamesShort = ['Muharram', 'Safar', 'Rabi I', 'Rabi II', 'Jumada I', 'Jumada II', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhul Qadah', 'Dhul Hijjah'];

  /// Moon-sighting convention used by this demo, mirrored from the web app. Sri Lanka's sighted months run about
  /// a day behind the tabular calendar, and the mock data anchors 24 Dec 2026 at 13 Rajab 1448 (tabular says 14).
  /// [sightingOffset] (-1) is therefore applied up to the end of Rajab 1448, taken as a 29-day month; from
  /// 1 Shaban 1448 sighted and tabular dates agree again, so 1 Ramadan 1448 is 8 Feb 2027 as the data says.
  /// Set once by the repository from `calendar.hijriApprox`. Zero means pure tabular. Never a religious ruling.
  static int sightingOffset = 0;
  static const _windowEnd = HijriDate(1448, 8, 1);
  static int get _windowEndJdn => _windowEnd._jdn;
  static int _shifted(int jdn) => sightingOffset != 0 && jdn < _windowEndJdn ? jdn + sightingOffset : jdn;

  /// Offset that makes [today] land on an anchor label such as `13 Rajab 1448` (0 if the label is unreadable).
  static int offsetFromAnchor(Ymd today, String anchor) {
    final m = RegExp(r'^(\d+)\s+(.+?)\s+(\d{4})$').firstMatch(anchor.trim());
    if (m == null) return 0;
    final idx = monthNames.indexWhere((n) => n.toLowerCase() == m.group(2)!.toLowerCase());
    if (idx < 0) return 0;
    return HijriDate(int.parse(m.group(3)!), idx + 1, int.parse(m.group(1)!))._jdn - _gjdn(today.y, today.m, today.d);
  }

  int get _jdn => (11 * year + 3) ~/ 30 + 354 * year + 30 * month - (month - 1) ~/ 2 + day + 1948440 - 385;

  String get monthName => monthNames[month - 1];
  /// `13 Rajab 1448`
  String format() => '$day ${monthNames[month - 1]} $year';
  String formatShort() => '$day ${monthNamesShort[month - 1]} $year';

  @override
  bool operator ==(Object other) => other is HijriDate && other.year == year && other.month == month && other.day == day;
  @override
  int get hashCode => Object.hash(year, month, day);
  @override
  String toString() => format();

  /// Gregorian -> Hijri (tabular, 30-year cycle with 11 leap years).
  static HijriDate fromGregorian(Ymd g) {
    final jd = _shifted(_gjdn(g.y, g.m, g.d));
    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
    final m = (24 * l) ~/ 709;
    final d = l - (709 * m) ~/ 24;
    final y = 30 * n + j - 30;
    return HijriDate(y, m, d);
  }

  /// Hijri -> Gregorian (inverse of [fromGregorian]).
  Ymd toGregorian() {
    final j = _jdn;
    return _fromJdn(sightingOffset != 0 && j < _windowEndJdn + (sightingOffset < 0 ? sightingOffset : 0) ? j - sightingOffset : j);
  }

  /// First Gregorian date on or after [from] that falls on this month/day of any Hijri year.
  static Ymd nextOccurrence(int month, int day, Ymd from) {
    var y = fromGregorian(from).year;
    for (var i = 0; i < 3; i++) {
      final g = HijriDate(y + i, month, day).toGregorian();
      if (g.compareTo(from) >= 0) return g;
    }
    return HijriDate(y + 3, month, day).toGregorian();
  }

  static int _gjdn(int y, int m, int d) {
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045;
  }

  static Ymd _fromJdn(int jd) {
    final a = jd + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - 146097 * b ~/ 4;
    final d = (4 * c + 3) ~/ 1461;
    final e = c - 1461 * d ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - (153 * m + 2) ~/ 5 + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + m ~/ 10;
    return Ymd(year, month, day);
  }
}
