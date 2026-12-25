/// Calendar helpers. Dates are `YYYY-MM-DD` strings (Asia/Colombo calendar days).
/// "Today" is the mock `now`, never the system clock.
library;

import '../l10n/tr.dart';
import 'l10n.dart';

class Ymd implements Comparable<Ymd> {
  const Ymd(this.y, this.m, this.d);
  final int y, m, d;

  factory Ymd.parse(String s) {
    final p = s.substring(0, 10).split('-');
    return Ymd(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }
  factory Ymd.fromDayNumber(int n) {
    final dt = DateTime.utc(1970, 1, 1).add(Duration(days: n));
    return Ymd(dt.year, dt.month, dt.day);
  }

  int get dayNumber => DateTime.utc(y, m, d).difference(DateTime.utc(1970, 1, 1)).inDays;
  /// 1 = Monday .. 7 = Sunday.
  int get weekday => DateTime.utc(y, m, d).weekday;
  Ymd addDays(int n) => Ymd.fromDayNumber(dayNumber + n);
  Ymd addMonths(int n) {
    final idx = y * 12 + (m - 1) + n;
    final ny = idx ~/ 12, nm = idx % 12 + 1;
    final dim = daysInMonth(ny, nm);
    return Ymd(ny, nm, d > dim ? dim : d);
  }

  int daysUntil(Ymd other) => other.dayNumber - dayNumber;
  String get iso => '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
  String get monthKey => iso.substring(0, 7);
  @override
  int compareTo(Ymd other) => dayNumber.compareTo(other.dayNumber);
  @override
  bool operator ==(Object other) => other is Ymd && other.y == y && other.m == m && other.d == d;
  @override
  int get hashCode => Object.hash(y, m, d);
  @override
  String toString() => iso;
}

int daysInMonth(int y, int m) => DateTime.utc(y, m + 1, 0).day;

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsSi = ['ජනවාරි', 'පෙබරවාරි', 'මාර්තු', 'අප්‍රේල්', 'මැයි', 'ජූනි', 'ජූලි', 'අගෝස්තු', 'සැප්තැම්බර්', 'ඔක්තෝබර්', 'නොවැම්බර්', 'දෙසැම්බර්'];
const _monthsTa = ['ஜனவரி', 'பிப்ரவரி', 'மார்ச்', 'ஏப்ரல்', 'மே', 'ஜூன்', 'ஜூலை', 'ஆகஸ்ட்', 'செப்டம்பர்', 'அக்டோபர்', 'நவம்பர்', 'டிசம்பர்'];
const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysSi = ['සඳුදා', 'අඟහරුවාදා', 'බදාදා', 'බ්‍රහස්පතින්දා', 'සිකුරාදා', 'සෙනසුරාදා', 'ඉරිදා'];
const _weekdaysTa = ['திங்கள்', 'செவ்வாய்', 'புதன்', 'வியாழன்', 'வெள்ளி', 'சனி', 'ஞாயிறு'];

class Dates {
  Dates._();

  static String monthName(int m, [Lang? lang]) => switch (lang ?? Tr.lang) { Lang.en => _monthsEn[m - 1], Lang.si => _monthsSi[m - 1], Lang.ta => _monthsTa[m - 1] };
  static String weekdayName(int wd, [Lang? lang]) => switch (lang ?? Tr.lang) { Lang.en => _weekdaysEn[wd - 1], Lang.si => _weekdaysSi[wd - 1], Lang.ta => _weekdaysTa[wd - 1] };

  /// `24 Dec 2026`
  static String format(Ymd d, [Lang? lang]) => '${d.d} ${monthName(d.m, lang)} ${d.y}';
  /// `24 Dec`
  static String short(Ymd d, [Lang? lang]) => '${d.d} ${monthName(d.m, lang)}';
  /// `Dec 2026`
  static String monthYear(String monthKey, [Lang? lang]) {
    final p = monthKey.split('-');
    return '${monthName(int.parse(p[1]), lang)} ${p[0]}';
  }

  /// Day-group label: Today / Yesterday / `Tue 22 Dec` (adds year when not [today]'s year).
  static String dayLabel(Ymd d, Ymd today, [Lang? lang]) {
    final diff = d.daysUntil(today);
    if (diff == 0) return tl('Today');
    if (diff == 1) return tl('Yesterday');
    final base = '${weekdayName(d.weekday, lang)} ${d.d} ${monthName(d.m, lang)}';
    return d.y == today.y ? base : '$base ${d.y}';
  }

  /// `09:30` from an ISO timestamp with offset (the wall-clock part as written).
  static String time(String iso) => iso.substring(11, 16);
  static Ymd ymdOf(String iso) => Ymd.parse(iso);
}
