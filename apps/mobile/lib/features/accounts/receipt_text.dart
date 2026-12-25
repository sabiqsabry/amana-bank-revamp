import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';

/// Plain-text receipt for the clipboard / share. Pure.
String receiptText(Transaction t, {required String accountName, required String accountMasked, required String railName, String? explanation}) {
  final d = Ymd.parse(t.valueDate);
  final status = switch (t.status) { TxnStatus.completed => 'Completed', TxnStatus.pending => 'Pending', TxnStatus.held => 'On hold', TxnStatus.failed => 'Failed' };
  return [
    'AM\u00c3NA (CONCEPT) \u00b7 RECEIPT',
    'Unofficial redesign concept. Demo data. Not a bank document.',
    '',
    t.description,
    '${Money.format(t.amount, signed: true)} (${t.directionWord})',
    'Status: $status',
    if (t.counterparty != null) '${t.isDebit ? 'To' : 'From'}: ${t.counterparty!.name}${t.counterparty!.bank == null ? '' : ', ${t.counterparty!.bank}'}',
    'Account: $accountName $accountMasked',
    'Rail: $railName',
    'Date: ${Dates.format(d)} ${Dates.time(t.postedAt)} (\u2248 ${HijriDate.fromGregorian(d).format()})',
    'Reference: ${t.reference}',
    if (t.balanceAfter != null) 'Balance after: ${Money.format(t.balanceAfter!)}',
    if (explanation != null && explanation.isNotEmpty) '\n$explanation',
  ].join('\n');
}
