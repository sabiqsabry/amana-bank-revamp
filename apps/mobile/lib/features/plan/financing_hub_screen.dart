// Financing hub: Murabaha, Diminishing Musharaka and Ijara, each saying what it is held as and what is next.
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/shares.dart';
import '../../l10n/plan_strings.dart';
import 'financing_widgets.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class FinancingHubScreen extends StatelessWidget {
  const FinancingHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final lang = context.lang;
    final fins = repo.financing;
    final overdue = fins.whereType<Murabaha>().fold<int>(0, (a, m) => a + m.overdueCount);

    String describe(Financing f) => switch (f) {
          Murabaha m => m.overdueCount > 0
              ? tl('Instalment {0} of {1} is overdue (due {2}). Paid {3} of {4}.', [m.overdueRow!.no, m.instalmentCount, Dates.short(Ymd.parse(m.overdueRow!.dueDate), lang), Money.formatWhole(m.paidMinor), Money.formatWhole(m.sellingPriceMinor)])
              : tl('Paid {0} of {1}. Next {2}.', [Money.formatWhole(m.paidMinor), Money.formatWhole(m.sellingPriceMinor), m.nextRow == null ? 'none' : Dates.short(Ymd.parse(m.nextRow!.dueDate), lang)]),
          DiminishingMusharaka d => tl('You own {0} % of the property. Next instalment {1}.', [(d.current.customerShareBps / 100).toStringAsFixed(1), Dates.short(Ymd.parse(d.current.nextDueDate), lang)]),
          Ijara i => tl('{0} of {1} rentals paid. Next {2}.', [i.paidCount, i.termMonths, Dates.short(Ymd.parse(i.schedule.firstWhere((r) => r.state != InstalmentState.paid, orElse: () => i.schedule.last).dueDate), lang)]),
        };

    int figure(Financing f) => switch (f) {
          Murabaha m => m.overdueRow?.amountMinor ?? m.instalmentMinor,
          DiminishingMusharaka d => d.current.nextInstalmentMinor,
          Ijara i => i.rentalMinor,
        };

    return PlanPage(
      title: context.tr(PlanStr.financing),
      subtitle: context.tr(PlanStr.financingSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(overdue > 0 ? tl('{0} instalment needs paying. {1}', [overdue, kNoLateFee]) : tl('Nothing overdue. {0}', [kNoLateFee]), style: t.body.copyWith(color: overdue > 0 ? c.error : c.muted)),
          SectionHeader(tl('Your financing')),
          if (fins.isEmpty) Text(tl('You have no financing. Anything you open will be tracked here.'), style: t.body),
          for (final f in fins)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              EditorialRow(
                title: f.name, status: describe(f), divider: false,
                figure: MoneyText(figure(f), size: 18, showCode: false, weight: FontWeight.w600), figureCaption: f is DiminishingMusharaka ? tl('next instalment') : (f is Murabaha && f.overdueCount > 0 ? null : tl('a month')),
                tone: f is Murabaha && f.overdueCount > 0 ? Tone.error : Tone.neutral, toneLabel: f is Murabaha && f.overdueCount > 0 ? tl('Overdue') : null,
                onTap: () => Routes.toFinancing(context, f),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.sm),
                child: ContractChips(contracts: [for (final id in f.contractIds) repo.contract(id)], dense: true),
              ),
              // Ownership is a share, so it always carries the Share Bar.
              if (f is DiminishingMusharaka)
                Padding(
                  padding: const EdgeInsets.only(bottom: Sp.sm),
                  child: ShareBar(customerBps: f.current.customerShareBps, showLabels: true, financingTrack: true, height: 10, compact: true, semanticLabel: tl('You own {0}, Amãna {1}', [ShareSplit.pct(f.current.customerShareBps), ShareSplit.pct(f.current.bankShareBps)])),
                ),
              Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Divider(height: 1, color: c.line)),
            ]),
          IllustrativeNote(tl('Ratios, rentals and margins are demo values, not offers.')),
        ])),
      ],
    );
  }
}
