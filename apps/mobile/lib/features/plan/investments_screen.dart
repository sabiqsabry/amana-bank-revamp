// Investments: Mudaraba term investments. List, ratio table by tenor (demo), open a new term
// through review / authorise / result. Profit is announced after each period, not guaranteed.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../data/banking_repository.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/stepper.dart';
import '../../design/components/tappable.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../l10n/plan_strings.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

String kAnnouncedNotGuaranteed = tl('Profit is announced after each period, not guaranteed.');

class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final lang = context.lang;
    final terms = repo.accounts.where((a) => a.isTerm && a.term != null).toList();
    final total = terms.fold<int>(0, (a, e) => a + e.balanceMinor);
    final last = repo.announcedRates.isEmpty ? null : repo.announcedRates.last;
    final ratios = repo.termRatios;

    return PlanPage(
      title: context.tr(PlanStr.investments),
      subtitle: context.tr(PlanStr.investmentsSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver(grouped([
          SizedBox(height: Sp.sm),
          Text(tl('Invested in terms'), style: t.body.copyWith(color: c.muted)),
          MoneyText(total, size: 40, weight: FontWeight.w600),
          SizedBox(height: Sp.xs),
          Text(kAnnouncedNotGuaranteed, style: t.labelMuted),
          SectionHeader(tl('Your terms')),
          if (terms.isEmpty) EmptyState(title: tl('No term open'), body: tl('A Mudaraba term shares profit with Amãna by a ratio fixed on the day you open it. Open one to see how it works.'), icon: LucideIcons.landmark, actionLabel: tl('Open a term'), onAction: () => _open(context), compact: true),
          for (final a in terms) _TermRow(account: a),
          SectionHeader(context.tr(PlanStr.ratios)),
          Row(children: [Expanded(child: Text(tl('Your share of the profit, by how long you invest.'), style: t.labelMuted)), DemoTag(tl('demo ratios'))]),
          SizedBox(height: Sp.sm),
          _RatioTable(rows: ratios),
          if (last != null) ...[
            SizedBox(height: Sp.md),
            FigureRow(tl('Last announced pool rate'), text: tl('{0} % a year', [(last.poolGrossRateBps / 100).toStringAsFixed(2)]), note: tl('For {0}, announced {1}. A record of the past, not a forecast.', [Dates.monthYear(last.month, lang), Dates.format(Ymd.parse(last.announcedOn), lang)]), divider: false),
          ],
          SectionHeader(tl('If you withdraw early')),
          Text(tl('You can ask to close a term before it matures. Amãna decides how any profit already announced is treated, and it may be reduced or not paid for the term. Read the agreement before you open a term. Demo wording.'), style: t.body),
          const IllustrativeNote(),
        ])),
      ],
      bar: AmanaButton(label: tl('Open a new term'), icon: LucideIcons.plus, onPressed: () => _open(context)),
    );
  }

  static Future<void> _open(BuildContext context) => Navigator.of(context, rootNavigator: true).push<void>(flowRoute(const OpenTermScreen()));
}

class _TermRow extends StatelessWidget {
  const _TermRow({required this.account});
  final Account account;
  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final term = account.term!;
    final days = repo.today.daysUntil(Ymd.parse(term.maturityDate));
    return Tappable(
      onTap: () => Routes.toInvestmentDetail(context, account.id), minSize: 96, radius: Rad.sm, scale: 0.99,
      semanticLabel: tl('{0}. {1}. {2} months, matures {3}. Profit split {4} to {5}.', [account.name, Money.spoken(account.balanceMinor), term.tenorMonths, Dates.format(Ymd.parse(term.maturityDate)), term.customerPct, term.bankPct]), excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Sp.lg),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(tl('{0}-month term', [term.tenorMonths]), style: t.h3)),
                MoneyText(account.balanceMinor, size: 20, weight: FontWeight.w600),
                Padding(padding: const EdgeInsetsDirectional.only(start: Sp.sm, top: 4), child: Icon(LucideIcons.chevronRight, size: 18, color: c.muted)),
              ]),
              const SizedBox(height: Sp.xs),
              Text(tl('Opened {0} · matures {1} ({2})', [Dates.format(Ymd.parse(term.openedOn), context.lang), Dates.format(Ymd.parse(term.maturityDate), context.lang), days > 0 ? 'in $days days' : 'today']), style: t.labelMuted),
              const SizedBox(height: Sp.sm),
              ShareBar(customerBps: term.customerPct * 100, height: 10, compact: true),
              const SizedBox(height: Sp.xs),
              Wrap(spacing: Sp.sm, children: [for (final id in account.contractIds) ContractChip(repo.contract(id), dense: true)]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RatioTable extends StatelessWidget {
  const _RatioTable({required this.rows, this.selectedMonths, this.onPick});
  final List<TermRatioRow> rows;
  final int? selectedMonths;
  final ValueChanged<TermRatioRow>? onPick;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Semantics(
      container: true, label: tl('Profit-sharing ratios by tenor, customer to bank, demo values'),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Sp.xs),
          child: Row(children: [
            Expanded(flex: 5, child: Text(tl('Tenor'), style: t.captionStrong)),
            Expanded(flex: 3, child: Text(tl('You'), style: t.captionStrong, textAlign: TextAlign.end)),
            Expanded(flex: 3, child: Text('Amãna', style: t.captionStrong, textAlign: TextAlign.end)),
          ]),
        ),
        for (final r in rows)
          Tappable(
            onTap: onPick == null ? null : () => onPick!(r), minSize: 44, radius: Rad.sm, scale: 0.99,
            semanticLabel: tl('{0}: you {1} percent, Amãna {2} percent', [r.tenor, r.customer, r.bank]), excludeSemantics: true, selected: selectedMonths != null && r.months == selectedMonths && !r.tenor.contains('monthly'),
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: SizedBox(
                width: double.infinity, height: 48,
                child: Row(children: [
                  Expanded(flex: 5, child: Text(r.tenor, style: t.body)),
                  Expanded(flex: 3, child: Text('${r.customer} %', style: t.figure.copyWith(color: c.primary), textAlign: TextAlign.end)),
                  Expanded(flex: 3, child: Text('${r.bank} %', style: t.figure, textAlign: TextAlign.end)),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------------------------- open a term

class OpenTermScreen extends StatefulWidget {
  const OpenTermScreen({super.key});
  @override
  State<OpenTermScreen> createState() => _OpenTermScreenState();
}

class _OpenTermScreenState extends State<OpenTermScreen> {
  final _amount = TextEditingController();
  int _months = 12;
  String _from = 'acc-sav';
  bool _autoRenew = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  static const int minPrincipal = 10000000;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    final c = context.c;
    final from = repo.account(_from);
    final v = Money.parse(_amount.text);
    final ratios = repo.termRatios.where((r) => !r.tenor.contains('monthly')).toList();
    final row = ratios.firstWhere((r) => r.months == _months, orElse: () => ratios.first);
    String? err;
    if (v != null && v < minPrincipal) err = tl('The smallest term is {0} (demo).', [Money.format(minPrincipal)]);
    if (v != null && v > from.freeToSpendMinor) err = tl('Only {0} is free to invest.', [Money.format(from.freeToSpendMinor)]);
    final valid = v != null && err == null;
    final q = valid ? repo.quoteTermInvestment(principalMinor: v, tenorMonths: _months) : null;
    final accounts = repo.accounts.where((a) => !a.isTerm).toList();

    return PlanPage(
      title: tl('Open a term'),
      subtitle: tl('Mudaraba term investment'),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          StepperBar(current: 0, labels: ['Details', tl('Review'), tl('Result')]),
          const SizedBox(height: Sp.lg),
          Text(tl('How long'), style: t.label),
          const SizedBox(height: Sp.xs),
          _RatioTable(rows: ratios, selectedMonths: _months, onPick: (r) => setState(() => _months = r.months)),
          SizedBox(height: Sp.lg),
          ShareBar(customerBps: row.customer * 100, customerLabel: tl('You'), bankLabel: 'Amãna', semanticLabel: tl('Profit split {0} to {1}', [row.customer, row.bank])),
          SizedBox(height: Sp.xs),
          Text(tl('Fixed when you open the term. Demo ratio.'), style: t.caption),
          SizedBox(height: Sp.lg),
          AmountField(label: tl('Amount to invest'), controller: _amount, error: err, helper: tl('Free to invest: {0}', [Money.format(from.freeToSpendMinor)]), onMinorChanged: (_) => setState(() {})),
          SizedBox(height: Sp.md),
          Text(tl('From'), style: t.label),
          SizedBox(height: Sp.xs),
          Segmented<String>(items: [for (final a in accounts) SegmentItem(a.id, a.name.replaceFirst('Amãna ', ''))], value: _from, onChanged: (x) => setState(() => _from = x)),
          ToggleRow(title: tl('Renew at maturity'), subtitle: tl('Off: the principal comes back to {0} on the day.', [from.name]), value: _autoRenew, onChanged: (x) => setState(() => _autoRenew = x), divider: false),
          if (q != null) ...[
            SectionHeader(tl('Maturity preview')),
            FigureRow(tl('Matures on'), text: Dates.format(q.maturityDate, context.lang)),
            FigureRow(tl('Illustrative profit'), minor: q.illustrativeProfitMinor, note: tl('If the last announced rate ({0} % a year, demo) stayed the same, at your {1} % share.', [(q.lastAnnouncedGrossRateBps / 100).toStringAsFixed(2), q.customerPct]), divider: false),
            SizedBox(height: Sp.sm),
            AmanaBanner(text: q.note, kind: BannerKind.info, title: tl('Not a promise')),
          ],
          SizedBox(height: Sp.md),
          Text(kAnnouncedNotGuaranteed, style: t.labelMuted.copyWith(color: c.ink)),
          const IllustrativeNote(),
        ])),
      ],
      bar: AmanaButton(label: valid ? tl('Review {0}', [Money.format(v)]) : tl('Enter an amount'), onPressed: valid ? () => _review(v, q!, from) : null),
    );
  }

  Future<void> _review(int v, TermQuote q, Account from) async {
    final repo = context.repo;
    final lang = context.lang;
    final ok = await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
      title: tl('Review term'), headline: tl('You are investing'), amountMinor: v, beforeMinor: from.freeToSpendMinor, authoriseLabel: tl('Authorise {0}', [Money.format(v)]),
      lines: [
        (tl('Contract'), tl('Mudaraba (profit sharing)')), (tl('Tenor'), tl('{0} months', [_months])), (tl('Profit split'), tl('You {0} % · Amãna {1} %', [q.customerPct, q.bankPct])), (tl('Matures'), Dates.format(q.maturityDate, lang)),
        (tl('Renewal'), _autoRenew ? tl('Renews at maturity') : tl('Pays out at maturity')), (tl('From'), from.name),
      ],
      extraReview: Padding(padding: const EdgeInsets.only(top: Sp.lg), child: ShareBar(customerBps: q.customerPct * 100, financingTrack: false)),
      notes: [kAnnouncedNotGuaranteed, tl('Illustrative profit at maturity from the last announced rate: {0}. Not a promise.', [Money.format(q.illustrativeProfitMinor)]), tl('Early withdrawal is at Amãna\'s discretion and may forfeit announced profit.')],
      confirmBody: tl('This invests {0} for {1} months now. Profit is announced, not guaranteed.', [Money.format(v), _months]),
      run: () async {
        final before = repo.account(_from).freeToSpendMinor;
        final a = await repo.openTermInvestment(principalMinor: v, tenorMonths: _months, fromAccountId: _from, autoRenew: _autoRenew);
        return FlowResult(
          title: tl('Term opened'), message: tl('Your term is open'), amountMinor: v, balanceBeforeMinor: before, balanceAfterMinor: repo.account(_from).freeToSpendMinor, reference: a.term?.certificateNo ?? a.number,
          rows: [(tl('Matures'), Dates.format(q.maturityDate, lang)), (tl('Split'), '${q.customerPct} : ${q.bankPct}')],
        );
      },
    )));
    if (ok == true && mounted) Navigator.of(context).pop();
  }
}
