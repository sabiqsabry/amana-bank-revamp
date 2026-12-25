/// Prayer-aware quiet window: pure policy, no I/O, no location. Times are DEMO values for late December,
/// bundled so nothing needs GPS or a network. Not astronomical data.
library;

const prayerOrder = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

class DemoCity {
  const DemoCity(this.id, this.times);
  final String id;
  /// prayer -> "HH:mm"
  final Map<String, String> times;
}

const demoTimesLabel = 'demo times for late December';

const demoCities = <DemoCity>[
  DemoCity('Colombo', {'fajr': '04:58', 'dhuhr': '12:09', 'asr': '15:32', 'maghrib': '18:06', 'isha': '19:17'}),
  DemoCity('Kandy', {'fajr': '04:56', 'dhuhr': '12:08', 'asr': '15:31', 'maghrib': '18:04', 'isha': '19:15'}),
  DemoCity('Galle', {'fajr': '04:59', 'dhuhr': '12:10', 'asr': '15:33', 'maghrib': '18:07', 'isha': '19:18'}),
  DemoCity('Jaffna', {'fajr': '04:57', 'dhuhr': '12:07', 'asr': '15:28', 'maghrib': '18:00', 'isha': '19:11'}),
  DemoCity('Batticaloa', {'fajr': '04:49', 'dhuhr': '12:01', 'asr': '15:24', 'maghrib': '17:57', 'isha': '19:08'}),
  DemoCity('Kalmunai', {'fajr': '04:49', 'dhuhr': '12:01', 'asr': '15:25', 'maghrib': '17:58', 'isha': '19:09'}),
  DemoCity('Beruwala', {'fajr': '04:59', 'dhuhr': '12:10', 'asr': '15:33', 'maghrib': '18:07', 'isha': '19:18'}),
  DemoCity('Negombo', {'fajr': '04:58', 'dhuhr': '12:09', 'asr': '15:32', 'maghrib': '18:06', 'isha': '19:17'}),
];

DemoCity cityById(String id) => demoCities.firstWhere((c) => c.id == id, orElse: () => demoCities.first);

int toMinutes(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String fromMinutes(int min) {
  final m = ((min % 1440) + 1440) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

class QuietSpan {
  const QuietSpan(this.prayer, this.startMin, this.endMin, this.at);
  final String prayer, at;
  final int startMin, endMin;
  bool contains(int minute) => minute >= startMin && minute <= endMin;
}

/// One span per chosen prayer: [time - around, time + around].
List<QuietSpan> quietSpans(Map<String, String> times, int minutesAround, [List<String>? prayers]) => [
      for (final p in prayerOrder)
        if ((prayers ?? prayerOrder).contains(p) && times[p] != null) QuietSpan(p, toMinutes(times[p]!) - minutesAround, toMinutes(times[p]!) + minutesAround, times[p]!),
    ];

QuietSpan? spanAt(int minute, List<QuietSpan> spans) {
  for (final s in spans) {
    if (s.contains(minute)) return s;
  }
  return null;
}

enum QuietReason { off, outside, alwaysPasses, held }

class QuietDecision {
  const QuietDecision(this.held, this.span, this.releaseAtMin, this.reason);
  final bool held;
  final QuietSpan? span;
  final int? releaseAtMin;
  final QuietReason reason;
}

/// Security and fraud notices ALWAYS pass. Everything else created inside a span is held until the span ends.
QuietDecision decideQuiet({required String kind, required bool alwaysDeliver, required int minute, required bool enabled, required List<QuietSpan> spans}) {
  if (!enabled) return const QuietDecision(false, null, null, QuietReason.off);
  final s = spanAt(minute, spans);
  if (s == null) return const QuietDecision(false, null, null, QuietReason.outside);
  if (kind == 'security' || alwaysDeliver) return QuietDecision(false, s, null, QuietReason.alwaysPasses);
  return QuietDecision(true, s, s.endMin, QuietReason.held);
}
