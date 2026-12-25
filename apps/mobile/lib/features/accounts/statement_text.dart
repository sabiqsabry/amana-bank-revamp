import '../../data/banking_repository.dart';
import '../../domain/dates.dart';
import '../../domain/documents.dart';
import '../../domain/l10n.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';

String statementText(StatementDoc d, Account a, {Lang lang = Lang.en}) {
  final lines = <String>[
    'AM\u00c3NA (CONCEPT) \u00b7 STATEMENT \u00b7 ${Dates.monthYear(d.month, lang)}',
    docDisclaimer,
    '',
    '${a.name} ${a.maskedNumber}',
    'Opening balance: ${Money.format(d.openingMinor)}',
    'Credits: ${Money.format(d.creditsMinor)}',
    'Debits: ${Money.format(-d.debitsMinor)} (debit)',
    'Closing balance: ${Money.format(d.closingMinor)}',
    '',
    'Date | Description | Amount | Balance',
    for (final t in d.transactions.reversed)
      '${t.valueDate} | ${t.description} | ${Money.format(t.amount, signed: true)} ${t.directionWord} | ${t.balanceAfter == null ? '' : Money.format(t.balanceAfter!)}',
  ];
  return lines.join('\n');
}

