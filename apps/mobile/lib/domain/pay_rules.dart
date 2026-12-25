/// Pay-feature rules that are pure Dart: which rails fit an amount, when money arrives, recurring dates,
/// and the LANKAQR (EMV-style TLV) parser. All values are demo values.
library;

import 'dates.dart';
import 'models.dart';
import 'money.dart';
import '../l10n/tr.dart';

// ------------------------------------------------------------------ rails

class RailOption {
  const RailOption({required this.rail, required this.eligible, this.reason});
  final Rail rail;
  final bool eligible;
  /// Why it cannot be used for this amount (null when eligible).
  final String? reason;
  int get feeMinor => rail.feeMinor;
}

/// The three interbank rails, in suggestion order.
const interbankRailIds = ['CEFTS', 'SLIPS', 'RTGS'];

/// Which interbank rails can carry [amountMinor], with a plain reason when one cannot.
List<RailOption> railOptions(List<Rail> rails, int amountMinor, LimitSet limit) {
  final out = <RailOption>[];
  for (final id in interbankRailIds) {
    final r = rails.where((x) => x.id == id).firstOrNull;
    if (r == null) continue;
    String? reason;
    if (amountMinor > 0 && amountMinor < r.minMinor) {
      reason = tl('From {0}', [Money.formatWhole(r.minMinor)]);
    } else if (amountMinor > r.maxMinor) {
      reason = 'Up to ${Money.formatWhole(r.maxMinor)}';
    } else if (amountMinor > limit.perTxnMaxMinor) {
      reason = tl('Over your per-payment maximum');
    }
    out.add(RailOption(rail: r, eligible: reason == null, reason: reason));
  }
  return out;
}

/// The rail we pick for the user: CEFTS if it fits, else RTGS (high value), else SLIPS.
String suggestRail(List<RailOption> options) {
  for (final id in const ['CEFTS', 'RTGS', 'SLIPS']) {
    final o = options.where((x) => x.rail.id == id && x.eligible).firstOrNull;
    if (o != null) return o.rail.id;
  }
  return 'CEFTS';
}

// ------------------------------------------------------------------ arrival

/// Demo public holidays (not a calendar of record).
final demoHolidays = <Ymd>{Ymd(2026, 12, 25), Ymd(2027, 1, 14), Ymd(2027, 2, 4)};

bool isBusinessDay(Ymd d, {Set<Ymd>? holidays}) => d.weekday < 6 && !(holidays ?? demoHolidays).contains(d);

Ymd nextBusinessDay(Ymd from, {Set<Ymd>? holidays}) {
  var d = from.addDays(1);
  while (!isBusinessDay(d, holidays: holidays)) {
    d = d.addDays(1);
  }
  return d;
}

class Arrival {
  const Arrival(this.headline, this.detail, {this.date});
  /// "Within minutes" / "Mon 28 Dec".
  final String headline;
  /// One sentence on why.
  final String detail;
  final Ymd? date;
}

/// When money lands. [nowMinutes] is minutes since midnight in Colombo.
Arrival arrivalFor(Rail rail, Ymd today, int nowMinutes, {Set<Ymd>? holidays}) {
  String day(Ymd d) => '${Dates.weekdayName(d.weekday)} ${Dates.short(d)}';
  int cutoff() {
    final c = rail.cutoff;
    if (c == null) return 24 * 60;
    final p = c.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  switch (rail.id) {
    case 'AMANA_INTERNAL':
    case 'LANKAQR':
      return Arrival(tl('Instant'), tl('Both accounts are with Amãna.'));
    case 'CEFTS':
      return Arrival(tl('Within minutes'), tl('CEFTS runs every day, including weekends and holidays.'));
    case 'BILL':
      return Arrival(tl('Same day'), tl('The biller is told today ({0}).', [day(today)]), date: today);
    case 'SLIPS':
      var d = nextBusinessDay(today, holidays: holidays);
      final late = nowMinutes >= cutoff() && isBusinessDay(today, holidays: holidays);
      if (late) d = nextBusinessDay(d, holidays: holidays);
      final why = late
          ? tl('Past the {0} cut-off, so it joins the next batch.', [rail.cutoff])
          : tl('A batch service: it arrives on the next business day.');
      final skipped = today.addDays(1);
      final note = !isBusinessDay(skipped, holidays: holidays) && !late ? tl(' {0} is not a business day.', [day(skipped)]) : '';
      return Arrival(day(d), '$why$note', date: d);
    case 'RTGS':
      final ok = isBusinessDay(today, holidays: holidays) && nowMinutes < cutoff();
      final d = ok ? today : nextBusinessDay(today, holidays: holidays);
      return Arrival(ok ? tl('Today, within the hour') : day(d), ok ? tl('Same business day, before the {0} cut-off.', [rail.cutoff]) : tl('Past the cut-off or not a business day. It goes out on {0}.', [day(d)]), date: d);
    default:
      return Arrival(rail.arrival, rail.note);
  }
}

// ------------------------------------------------------------------ recurring

/// The first run of a monthly instruction on [day] (clamped 1..28, as the repository does) after [today].
Ymd nextMonthlyRun(Ymd today, int day) {
  var next = Ymd(today.y, today.m, day.clamp(1, 28));
  if (next.compareTo(today) <= 0) next = next.addMonths(1);
  return next;
}

List<Ymd> upcomingRuns(Ymd first, {int count = 3}) => [for (var i = 0; i < count; i++) first.addMonths(i)];

// ------------------------------------------------------------------ LANKAQR (EMV merchant-presented style)

class ParsedQr {
  const ParsedQr({required this.merchantName, required this.city, required this.mcc, required this.qrId, this.amountMinor});
  final String merchantName, city, mcc, qrId;
  final int? amountMinor;
}

class QrParseResult {
  const QrParseResult.ok(ParsedQr this.qr) : error = null;
  const QrParseResult.fail(String this.error) : qr = null;
  final ParsedQr? qr;
  final String? error;
  bool get ok => qr != null;
}

abstract final class LankaQr {
  /// CRC-16/CCITT-FALSE as used by EMVCo QR (poly 0x1021, init 0xFFFF), 4 upper-case hex digits.
  static String crc16(String data) {
    var crc = 0xFFFF;
    for (final b in data.codeUnits) {
      crc ^= (b & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static String _tlv(String id, String v) => '$id${v.length.toString().padLeft(2, '0')}$v';

  /// Builds a demo payload (valid CRC). Used for the "Use demo QR" control and tests.
  static String build({required String name, required String city, String mcc = '5812', String qrId = 'LK-QR-0044', int? amountMinor}) {
    final b = StringBuffer()
      ..write(_tlv('00', '01'))
      ..write(_tlv('01', amountMinor == null ? '11' : '12'))
      ..write(_tlv('26', _tlv('00', 'LK.LANKAQR') + _tlv('01', qrId)))
      ..write(_tlv('52', mcc))
      ..write(_tlv('53', '144'));
    if (amountMinor != null) {
      final (major, cents) = Money.parts(amountMinor);
      b.write(_tlv('54', '${major.replaceAll(',', '')}.$cents'));
    }
    b
      ..write(_tlv('58', 'LK'))
      ..write(_tlv('59', name))
      ..write(_tlv('60', city))
      ..write('6304');
    final s = b.toString();
    return '$s${crc16(s)}';
  }

  static Map<String, String>? _tlvMap(String s) {
    final m = <String, String>{};
    var i = 0;
    while (i < s.length) {
      if (i + 4 > s.length) return null;
      final id = s.substring(i, i + 2);
      final len = int.tryParse(s.substring(i + 2, i + 4));
      if (len == null || i + 4 + len > s.length) return null;
      m[id] = s.substring(i + 4, i + 4 + len);
      i += 4 + len;
    }
    return m;
  }

  /// Returns the merchant, or a plain-language reason. Never throws.
  static QrParseResult parse(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return QrParseResult.fail(tl('Paste the text of the QR code, or use the demo code.'));
    if (!s.startsWith('000201')) return QrParseResult.fail(tl('This is not a LANKAQR code. Nothing was read.'));
    if (s.length < 12 || s.substring(s.length - 8, s.length - 4) != '6304') return QrParseResult.fail(tl('This code looks cut off. Scan it again.'));
    final body = s.substring(0, s.length - 4);
    if (crc16(body) != s.substring(s.length - 4).toUpperCase()) return QrParseResult.fail(tl('This code looks damaged (the check digits do not match). Do not pay it.'));
    final m = _tlvMap(body.substring(0, body.length - 4));
    if (m == null) return QrParseResult.fail(tl('This code could not be read.'));
    final name = m['59'];
    if (name == null || name.isEmpty) return QrParseResult.fail(tl('This code has no merchant name, so we cannot confirm who you would pay.'));
    final acct = m['26'] == null ? null : _tlvMap(m['26']!);
    final amt = m['54'] == null ? null : Money.parse(m['54']!);
    return QrParseResult.ok(ParsedQr(merchantName: name, city: m['60'] ?? '', mcc: m['52'] ?? '', qrId: acct?['01'] ?? 'unknown', amountMinor: m['01'] == '12' ? amt : null));
  }
}
