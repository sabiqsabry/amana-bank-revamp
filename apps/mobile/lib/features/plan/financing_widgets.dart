/// Shared pieces of the three financing screens: instalment row, pay-an-instalment flow, quiet notes.
library;

import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

String kNoLateFee = tl('No late-payment fee is charged on Amãna financing (as published; demo wording).');

/// One instalment line. States are words and an icon, never colour alone.
class InstalmentTile extends StatelessWidget {
  const InstalmentTile({super.key, required this.no, required this.dueDate, required this.amountMinor, required this.state, this.paidOn, this.note, this.showHijri = false});
  final int no, amountMinor;
  final String dueDate;
  final InstalmentState state;
  final String? paidOn, note;
  final bool showHijri;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final today = context.repo.today;
    final due = Ymd.parse(dueDate);
    final late = due.daysUntil(today);
    final (label, tone) = switch (state) {
      InstalmentState.paid => (tl('Paid{0}', [paidOn == null ? '' : ' ${Dates.short(Ymd.parse(paidOn!), context.lang)}']), Tone.ok),
      InstalmentState.due => (due.compareTo(today) <= 0 ? tl('Due today') : tl('Due in {0} days', [today.daysUntil(due)]), Tone.warn),
      InstalmentState.overdue => (tl('Overdue · {0}', [late > 0 ? '$late days late' : 'today']), Tone.error),
      InstalmentState.upcoming => (tl('Upcoming'), Tone.neutral),
    };
    final hijri = showHijri ? ' · ≈ ${HijriDate.fromGregorian(due).formatShort()}' : '';
    return Semantics(
      container: true, label: tl('Instalment {0}, due {1}{2}, {3}, {4}', [no, Dates.format(due), hijri, Money.spoken(amountMinor), label]),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Sp.md),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              SizedBox(width: 34, child: Text('$no', style: t.figure.copyWith(color: c.muted))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${Dates.format(due, context.lang)}$hijri', style: t.body),
                  if (note != null) Text(note!, style: t.caption),
                  Padding(padding: const EdgeInsets.only(top: 4), child: Align(alignment: Alignment.centerLeft, child: StatePill(label, tone: tone))),
                ]),
              ),
              Text(Money.format(amountMinor), style: t.money(16)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Review -> authorise -> result for paying an instalment that is due or overdue.
Future<void> payInstalmentFlow(BuildContext context, {required Financing f, required int no, required int amountMinor, required String fromAccountId, required String title}) async {
  final repo = context.repo;
  final from = repo.account(fromAccountId);
  final key = 'inst-${f.id}-$no-${DateTime.now().microsecondsSinceEpoch}';
  await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
    title: tl('Review instalment'), headline: title, amountMinor: amountMinor, beforeMinor: from.freeToSpendMinor,
    lines: [(tl('Financing'), f.name), (tl('Instalment'), '$no'), (tl('Paid from'), from.name), (tl('Fee'), 'None')],
    notes: [kNoLateFee],
    confirmBody: tl('This pays {0} from {1} now.', [Money.format(amountMinor), from.name]),
    run: () async {
      final before = repo.account(fromAccountId).freeToSpendMinor;
      final o = await repo.payInstalment(financingId: f.id, instalmentNo: no, fromAccountId: fromAccountId, idempotencyKey: key);
      if (o.status != OutcomeStatus.success) throw RepositoryException('not_done', o.message);
      return FlowResult(title: tl('Instalment paid'), message: tl('Instalment {0} is paid', [no]), amountMinor: amountMinor, balanceBeforeMinor: before, balanceAfterMinor: repo.account(fromAccountId).freeToSpendMinor, reference: o.reference, rows: [(tl('Financing'), f.name)]);
    },
  )));
}
