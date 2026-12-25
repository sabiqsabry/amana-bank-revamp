// Ijara summary: a lease. Amãna owns the asset and rents it to you; ownership transfers at the end as agreed.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import 'financing_widgets.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class IjaraScreen extends StatefulWidget {
  const IjaraScreen({super.key, required this.financingId});
  final String financingId;
  @override
  State<IjaraScreen> createState() => _IjaraScreenState();
}

class _IjaraScreenState extends State<IjaraScreen> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final Ijara i;
    try {
      i = repo.financingById(widget.financingId) as Ijara;
    } on Object {
      return missing(context, tl('Ijara'));
    }
    final t = context.t;
    final lang = context.lang;
    final due = i.schedule.where((r) => r.state == InstalmentState.due || r.state == InstalmentState.overdue).firstOrNull;
    final total = i.rentalMinor * i.termMonths;
    final rows = _all ? i.schedule : i.schedule.where((r) => r.state != InstalmentState.paid).take(6).toList();
    final from = repo.account(i.accountId);

    return PlanPage(
      title: tl('Ijara'),
      subtitle: i.name,
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(i.assetDescription, style: t.body),
          Text(tl('Supplier: {0}', [i.supplier]), style: t.labelMuted),
          const SizedBox(height: Sp.sm),
          ContractChips(contracts: [for (final id in i.contractIds) repo.contract(id)]),
          SectionHeader(tl('What you agreed')),
          FigureRow(tl('Asset cost to Amãna'), minor: i.assetCostMinor, note: tl('Amãna owns the asset during the lease.')),
          FigureRow(tl('Monthly rental'), minor: i.rentalMinor, note: tl('{0} rentals, due on day {1}', [i.termMonths, i.dueDay])),
          FigureRow(tl('Total of rentals'), minor: total, divider: false),
          const SizedBox(height: Sp.lg),
          ShareBar(customerBps: total == 0 ? 0 : i.paidMinor * 10000 ~/ total, customerLabel: tl('{0} paid', [i.paidCount]), bankLabel: '${i.termMonths - i.paidCount} to go', financingTrack: true, height: 16, semanticLabel: tl('{0} of {1} rentals paid', [i.paidCount, i.termMonths])),
          if (due != null) ...[
            const SizedBox(height: Sp.xl),
            AmanaButton(
              label: tl('Pay rental {0}: {1}', [due.no, Money.format(due.rentalMinor)]), icon: LucideIcons.wallet,
              onPressed: () => payInstalmentFlow(context, f: i, no: due.no, amountMinor: due.rentalMinor, fromAccountId: i.accountId, title: tl('Rental {0}', [due.no])),
            ),
            const SizedBox(height: Sp.xs),
            Text(tl('From {0}, {1} free to spend. Due {2}.', [from.name, Money.format(from.freeToSpendMinor), Dates.format(Ymd.parse(due.dueDate), lang)]), style: t.labelMuted),
          ],
          SectionHeader(tl('Rentals')),
          for (final r in rows) InstalmentTile(no: r.no, dueDate: r.dueDate, amountMinor: r.rentalMinor, state: r.state, paidOn: r.paidOn, showHijri: true),
          const SizedBox(height: Sp.sm),
          AmanaButton(label: _all ? tl('Show fewer') : tl('Show all {0} rentals', [i.termMonths]), variant: ButtonVariant.quiet, onPressed: () => setState(() => _all = !_all)),
          SectionHeader(tl('At the end of the lease')),
          Text(i.ownershipAtEnd, style: t.body),
          const SizedBox(height: Sp.sm),
          Text(kNoLateFee, style: t.labelMuted),
          IllustrativeNote(context.tr(i.disclaimer)),
        ])),
      ],
    );
  }
}
