/// Statement, certificate and balance-confirmation requests (pure model + plain-text rendering).
library;

import 'dates.dart';
import 'hijri.dart';
import 'models.dart';
import 'money.dart';
import 'profit_working.dart';

enum DocKind { statement, profitCertificate, balanceConfirmation;
  static DocKind parse(String s) => DocKind.values.byName(s);
}

enum DocStatus { processing, ready }

/// One request. [period] is `YYYY-MM` (statement), `YYYY` (profit certificate) or `YYYY-MM-DD` (balance as at).
/// [figures] freezes the numbers the document was issued with (balance confirmation shows what was true when asked).
class DocRequest {
  const DocRequest({required this.id, required this.kind, required this.accountId, required this.period, required this.requestedAt, required this.status, required this.reference, this.figures = const {}});
  final String id, accountId, period, requestedAt, reference;
  final DocKind kind;
  final DocStatus status;
  final Map<String, int> figures;
  DocRequest copyWith({DocStatus? status}) => DocRequest(id: id, kind: kind, accountId: accountId, period: period, requestedAt: requestedAt, status: status ?? this.status, reference: reference, figures: figures);
  Map<String, Object?> toJson() => {'id': id, 'kind': kind.name, 'accountId': accountId, 'period': period, 'requestedAt': requestedAt, 'status': status.name, 'reference': reference, 'figures': figures};
  factory DocRequest.fromJson(Map<String, Object?> j) => DocRequest(
      id: j['id'] as String, kind: DocKind.parse(j['kind'] as String), accountId: j['accountId'] as String, period: j['period'] as String, requestedAt: j['requestedAt'] as String,
      status: DocStatus.values.byName(j['status'] as String), reference: j['reference'] as String, figures: {for (final e in (j['figures'] as Map).entries) e.key as String: e.value as int});
}

const String docDisclaimer = 'UNOFFICIAL redesign concept. Demo data. This is not a bank document and has no legal effect.';

String _hijri(String iso) => '\u2248 ${HijriDate.fromGregorian(Ymd.parse(iso)).format()}';

String profitCertificateText(Account a, ProfitAnnual summary, {required String requestedAt}) {
  return [
    'AM\u00c3NA (CONCEPT) \u00b7 PROFIT CERTIFICATE \u00b7 ${summary.year}',
    docDisclaimer,
    '',
    '${a.name} ${a.maskedNumber}',
    'Announced profit credited in ${summary.year}: ${Money.format(summary.totalProfitMinor)} over ${summary.months.length} months (${summary.totalDays} days).',
    'Average daily balance over those months: ${Money.format(summary.averageDailyMinor)}',
    for (final p in summary.months) '${Dates.monthYear(p.month)}: ${Money.format(p.profitMinor)} at ${p.customerRatioPct} % of a ${(p.poolGrossRateBps / 100).toStringAsFixed(2)} % pool (credited ${p.creditedOn}, ${_hijri(p.creditedOn)})',
    '',
    'Profit is announced, not guaranteed. Illustrative. Not a Shariah ruling.',
    'Issued ${requestedAt.substring(0, 10)}.',
  ].join('\n');
}

String balanceConfirmationText(Account a, DocRequest r) {
  final f = r.figures;
  return [
    'AM\u00c3NA (CONCEPT) \u00b7 BALANCE CONFIRMATION',
    docDisclaimer,
    '',
    '${a.name} ${a.maskedNumber}',
    'As at ${r.period} (${_hijri(r.period)}):',
    'Balance: ${Money.format(f['balance'] ?? 0)}',
    'On hold: ${Money.format(f['holds'] ?? 0)}',
    'Available: ${Money.format(f['available'] ?? 0)}',
    'Reference ${r.reference}',
  ].join('\n');
}
