/// Opening-hours parser for the demo strings ("Mon to Fri 9:00 to 16:00, Sat 9:00 to 13:00 (demo)", "24 hours"). Pure.
library;

const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class HoursSpan {
  const HoursSpan(this.days, this.open, this.close);
  final List<int> days;
  final int open, close;
}

class OpenState {
  const OpenState(this.open, this.known, this.kind, {this.closeMin, this.openMin, this.nextDay});
  final bool open, known;
  /// always | until | opensToday | opensLater | unknown | closed
  final String kind;
  final int? closeMin, openMin;
  /// 0..6 (Sunday = 0) of the next opening, or null for today.
  final int? nextDay;
}

int _mins(String s) {
  final p = s.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// Returns spans, the string 'always', or null when unparseable.
Object? parseHours(String text) {
  if (RegExp(r'24\s*hours', caseSensitive: false).hasMatch(text)) return 'always';
  final spans = <HoursSpan>[];
  final re = RegExp(r'(Mon|Tue|Wed|Thu|Fri|Sat|Sun)(?:\s+to\s+(Mon|Tue|Wed|Thu|Fri|Sat|Sun))?\s+(\d{1,2}:\d{2})\s+to\s+(\d{1,2}:\d{2})');
  for (final part in text.replaceAll(RegExp(r'\(.*?\)'), '').split(',')) {
    final m = re.firstMatch(part);
    if (m == null) continue;
    final a = _days.indexOf(m[1]!), b = m[2] != null ? _days.indexOf(m[2]!) : a;
    final ds = <int>[];
    for (var d = a;; d = (d + 1) % 7) {
      ds.add(d);
      if (d == b) break;
    }
    spans.add(HoursSpan(ds, _mins(m[3]!), _mins(m[4]!)));
  }
  return spans.isEmpty ? null : spans;
}

/// [weekday]: 0 = Sunday. [minute]: minutes since midnight, Colombo time.
OpenState openNow(String text, int weekday, int minute) {
  final p = parseHours(text);
  if (p == 'always') return const OpenState(true, true, 'always');
  if (p == null) return const OpenState(false, false, 'unknown');
  final spans = p as List<HoursSpan>;
  final today = spans.where((s) => s.days.contains(weekday)).firstOrNull;
  if (today != null && minute >= today.open && minute < today.close) return OpenState(true, true, 'until', closeMin: today.close);
  if (today != null && minute < today.open) return OpenState(false, true, 'opensToday', openMin: today.open);
  for (var i = 1; i <= 7; i++) {
    final d = (weekday + i) % 7;
    final s = spans.where((x) => x.days.contains(d)).firstOrNull;
    if (s != null) return OpenState(false, true, 'opensLater', openMin: s.open, nextDay: i == 1 ? -1 : d);
  }
  return const OpenState(false, true, 'closed');
}
