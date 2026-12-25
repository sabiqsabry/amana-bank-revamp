// Murabaha tracker: cost price + fixed disclosed margin = selling price; instalments paid / due / overdue;
// pay an overdue instalment; early-settlement calculator that quotes the contract rule as text.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import 'financing_widgets.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class MurabahaScreen extends StatefulWidget {
  const MurabahaScreen({super.key, required this.financingId});
  final String financingId;
  @override
  State<MurabahaScreen> createState() => _MurabahaScreenState();
}

class _MurabahaScreenState extends State<MurabahaScreen> {
  bool _all = false;
  int _payMore = 0;
  String? _from;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final Murabaha m;
    try {
      m = repo.financingById(widget.financingId) as Murabaha;
    } on Object {
      return missing(context, tl('Murabaha'));
    }
    final t = context.t;
    final lang = context.lang;
    final today = repo.today;
    final from = _from ?? m.accountId;
    final over = m.overdueRow;
    final due = m.schedule.where((r) => r.state == InstalmentState.due).firstOrNull;
    final open = m.schedule.where((r) => r.state != InstalmentState.paid).length;
    final settle = murabahaSettlement(m.schedule, _payMore.clamp(0, open));
    final accounts = repo.accounts.where((a) => !a.isTerm).toList();
    final payRow = over ?? due;

    final rows = m.schedule.where((r) => _all || r.state != InstalmentState.paid && (r.state != InstalmentState.upcoming || r.no <= (due?.no ?? over?.no ?? 0) + 3)).toList();
    final paidCount = m.schedule.where((r) => r.state == InstalmentState.paid).length;

    return PlanPage(
      title: tl('Murabaha'),
      subtitle: m.name,
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(m.assetDescription, style: t.body),
          Text(tl('Supplier: {0}', [m.supplier]), style: t.labelMuted),
          const SizedBox(height: Sp.sm),
          ContractChips(contracts: [for (final id in m.contractIds) repo.contract(id)]),

          SectionHeader(tl('What you agreed')),
          FigureRow(tl('Cost price'), minor: m.costPriceMinor, note: tl('What Amãna paid the supplier')),
          FigureRow(tl('Disclosed margin'), minor: m.profitMarginMinor, signed: true, note: tl('Fixed on the contract day. It never grows if you pay late.')),
          FigureRow(tl('Selling price'), minor: m.sellingPriceMinor, bold: true, note: tl('{0} instalments of {1}', [m.instalmentCount, Money.format(m.instalmentMinor)]), divider: false),
          const SizedBox(height: Sp.lg),
          ShareBar(customerBps: m.sellingPriceMinor == 0 ? 0 : (m.paidMinor * 10000 ~/ m.sellingPriceMinor), customerLabel: tl('Paid {0}', [Money.formatWhole(m.paidMinor, code: false)]), bankLabel: tl('Left {0}', [Money.formatWhole(m.remainingMinor, code: false)]), financingTrack: true, height: 16, semanticLabel: tl('Paid {0} of {1}', [Money.spoken(m.paidMinor), Money.spoken(m.sellingPriceMinor)])),

          if (payRow != null) ...[
            const SizedBox(height: Sp.xl),
            if (over != null)
              AmanaBanner(
                kind: BannerKind.error, title: tl('Instalment {0} is overdue', [over.no]),
                text: tl('It was due {0}, {1} days ago. {2}', [Dates.format(Ymd.parse(over.dueDate), lang), Ymd.parse(over.dueDate).daysUntil(today), kNoLateFee]),
              ),
            const SizedBox(height: Sp.md),
            Text(tl('Pay from'), style: t.label),
            const SizedBox(height: Sp.xs),
            Segmented<String>(items: [for (final a in accounts) SegmentItem(a.id, a.name.replaceFirst('Amãna ', ''))], value: from, onChanged: (v) => setState(() => _from = v)),
            const SizedBox(height: Sp.xs),
            Text(tl('{0}: {1} free to spend', [repo.account(from).name, Money.format(repo.account(from).freeToSpendMinor)]), style: t.labelMuted),
            const SizedBox(height: Sp.md),
            AmanaButton(
              label: '${over != null ? 'Pay overdue instalment' : 'Pay instalment'} ${payRow.no}: ${Money.format(payRow.amountMinor)}', icon: LucideIcons.wallet,
              onPressed: () => payInstalmentFlow(context, f: m, no: payRow.no, amountMinor: payRow.amountMinor, fromAccountId: from, title: tl('Instalment {0}', [payRow.no])),
            ),
          ],

          SectionHeader(tl('Instalments')),
          for (final r in rows)
            InstalmentTile(no: r.no, dueDate: r.dueDate, amountMinor: r.amountMinor, state: r.state, paidOn: r.paidOn, note: tl('cost {0} · margin {1}', [Money.formatWhole(r.costPortionMinor, code: false), Money.formatWhole(r.profitPortionMinor, code: false)])),
          const SizedBox(height: Sp.sm),
          AmanaButton(label: _all ? tl('Show fewer') : tl('Show all {0} ({1} paid)', [m.instalmentCount, paidCount]), variant: ButtonVariant.quiet, onPressed: () => setState(() => _all = !_all)),

          SectionHeader(tl('If you settle early')),
          Text(tl('Pay the next'), style: t.label),
          const SizedBox(height: Sp.xs),
          _Stepper(value: _payMore.clamp(0, open), max: open, onChanged: (v) => setState(() => _payMore = v), label: tl('instalments as normal, then settle the rest')),
          const SizedBox(height: Sp.md),
          Semantics(
            liveRegion: true,
            child: Column(children: [
              FigureRow(tl('To settle the rest'), minor: settle.outstandingMinor, bold: true, note: tl('{0} instalments left', [settle.instalmentsLeft])),
              FigureRow(tl('of which cost price'), minor: settle.costInsideMinor),
              FigureRow(tl('of which margin'), minor: settle.profitInsideMinor, note: tl('Any rebate would be considered against this part only.'), divider: false),
            ]),
          ),
          const SizedBox(height: Sp.md),
          Text(tl('What the contract says'), style: t.label),
          const SizedBox(height: Sp.xs),
          Text(context.tr(m.contractText), style: t.body),
          const SizedBox(height: Sp.sm),
          Text(repo.earlySettlementQuote(m.id).note, style: t.labelMuted),
          IllustrativeNote(context.tr(m.disclaimer)),
        ])),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.max, required this.onChanged, required this.label});
  final int value, max;
  final ValueChanged<int> onChanged;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    Widget btn(IconData i, String l, VoidCallback? f) => Tappable(
          onTap: f, semanticLabel: l, minSize: 48, radius: Rad.pill, haptic: true,
          child: Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: f == null ? c.line : c.outline, width: 1.5)), child: Icon(i, size: 20, color: f == null ? c.line : c.ink)),
        );
    return Row(children: [
      btn(LucideIcons.minus, tl('Fewer instalments'), value > 0 ? () => onChanged(value - 1) : null),
      SizedBox(width: 56, child: Semantics(label: '$value $label', child: Text('$value', style: t.money(28, w: FontWeight.w600), textAlign: TextAlign.center))),
      btn(LucideIcons.plus, tl('More instalments'), value < max ? () => onChanged(value + 1) : null),
      const SizedBox(width: Sp.md),
      Expanded(child: Text(label, style: t.labelMuted)),
    ]);
  }
}
