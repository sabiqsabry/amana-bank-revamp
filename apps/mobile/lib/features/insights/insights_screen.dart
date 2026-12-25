// Insights: spending by category, month by month, sadaqah and zakat totals, top merchants.
// Plain charts only, each with a text alternative and a table. No scores, no streaks, no gimmicks.
import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../l10n/plan_strings.dart';
import '../plan/plan_charts.dart';
import '../plan/plan_widgets.dart';
import '../../l10n/tr.dart';

Map<String, String> kCategoryLabels = {
  'groceries': tl('Groceries'), 'bills': tl('Bills and utilities'), 'health': tl('Health'), 'transport': tl('Transport'), 'education': tl('Education'), 'financing': tl('Financing instalments'), 'giving': tl('Giving'),
  'transfer': tl('Transfers to others'), 'dining': tl('Dining'), 'shopping': tl('Shopping'), 'cash': tl('Cash withdrawals'), 'fees': tl('Fees'), 'income': tl('Income'), 'profit': tl('Profit'), 'savings': tl('Savings moved'),
};

enum _Period { month, three, six }

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  _Period _p = _Period.three;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final today = repo.today;
    final n = switch (_p) { _Period.month => 1, _Period.three => 3, _Period.six => 6 };
    final from = Ymd(today.y, today.m, 1).addMonths(-(n - 1));
    final prevFrom = from.addMonths(-n);
    final prevTo = from.addDays(-1);
    final label = switch (_p) { _Period.month => tl('this month'), _Period.three => tl('the last 3 months'), _Period.six => tl('the last 6 months') };

    Map<String, int> spend(Ymd a, Ymd b) => {for (final e in repo.spendByCategory(a, b).entries) if (e.key != 'savings') e.key: e.value};
    final cats = spend(from, today);
    final prev = spend(prevFrom, prevTo);
    final total = cats.values.fold<int>(0, (a, b) => a + b);
    final prevTotal = prev.values.fold<int>(0, (a, b) => a + b);
    final sorted = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final txns = repo.recentTransactions(limit: 2000);
    final merchants = topMerchants(txns, from, today);
    final pot = repo.pots.where((p) => p.id == repo.roundUp.potId).firstOrNull;
    final giving = givingTotals(txns, from, today, roundUpMinor: pot == null ? 0 : roundUpBetween(pot, from, today));
    final months = repo.monthlyTotals(months: 6);
    final hasData = total > 0;
    final diff = total - prevTotal;
    final prevHasData = prevTotal > 0 && prevFrom.compareTo(Ymd.parse(repo.calendar.ledgerWindowStart)) >= 0;

    String cmp() {
      if (!prevHasData) return tl('There is no earlier period in your history to compare with.');
      if (diff == 0) return tl('The same as the period before.');
      return tl('{0} {1} than the period before.', [Money.format(diff.abs()), diff > 0 ? 'more' : 'less']);
    }

    return PlanPage(
      title: context.tr(PlanStr.insights),
      subtitle: context.tr(PlanStr.insightsSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver(grouped([
          SizedBox(height: Sp.sm),
          Segmented<_Period>(items: [SegmentItem(_Period.month, tl('This month')), SegmentItem(_Period.three, tl('3 months')), SegmentItem(_Period.six, tl('6 months'))], value: _p, onChanged: (v) => setState(() => _p = v)),
          const SizedBox(height: Sp.xl),
          if (!hasData) EmptyState(title: tl('Nothing spent in this period'), body: tl('Choose a longer period, or come back after some spending.'), icon: Icons.insights_outlined)
          else ...[
            Text(tl('Spent {0}', [label]), style: t.body.copyWith(color: c.muted)),
            MoneyText(total, size: 44, weight: FontWeight.w600, settle: true),
            const SizedBox(height: Sp.xs),
            Semantics(liveRegion: true, child: Text(tl('{0} Money you moved into your own savings is not counted.', [cmp()]), style: t.labelMuted)),

            SectionHeader(context.tr(PlanStr.spendByCategory)),
            for (final e in sorted)
              Semantics(
                container: true, label: tl('{0}: {1}, {2} of spending', [kCategoryLabels[e.key] ?? e.key, Money.spoken(e.value), pctOf(e.value, total)]),
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Sp.md),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(kCategoryLabels[e.key] ?? e.key, style: t.body)),
                        const SizedBox(width: Sp.sm),
                        Text(Money.format(e.value), style: t.money(16)),
                        SizedBox(width: 48, child: Text(pctOf(e.value, total), style: t.caption, textAlign: TextAlign.end)),
                      ]),
                      const SizedBox(height: 6),
                      FractionBar(fraction: e.value / sorted.first.value, height: 8),
                    ]),
                  ),
                ),
              ),

            SectionHeader(context.tr(PlanStr.monthTrend)),
            GroupedBars(
              groups: [for (final m in months) BarGroup(Dates.monthName(int.parse(m.month.substring(5)), lang), m.inMinor, m.outMinor)], aLabel: tl('Money in'), bLabel: tl('Money out'),
              semanticLabel: tl('Money in and out by month: {0}', [[for (final m in months) '${Dates.monthYear(m.month)} in ${Money.spoken(m.inMinor)}, out ${Money.spoken(m.outMinor)}'].join('; ')]),
            ),
            const SizedBox(height: Sp.sm),
            HowItWorks(title: tl('Show as a table'), children: [
              Row(children: [
                Expanded(flex: 3, child: Text(tl('Month'), style: t.captionStrong)),
                Expanded(flex: 4, child: Text('In', style: t.captionStrong, textAlign: TextAlign.end)),
                Expanded(flex: 4, child: Text(tl('Out'), style: t.captionStrong, textAlign: TextAlign.end)),
                Expanded(flex: 4, child: Text(tl('Net'), style: t.captionStrong, textAlign: TextAlign.end)),
              ]),
              for (final m in months)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.sm),
                  child: Row(children: [
                    Expanded(flex: 3, child: Text(Dates.monthYear(m.month, lang), style: t.label)),
                    Expanded(flex: 4, child: Text(Money.formatWhole(m.inMinor, code: false), style: t.figure, textAlign: TextAlign.end)),
                    Expanded(flex: 4, child: Text(Money.formatWhole(m.outMinor, code: false), style: t.figure, textAlign: TextAlign.end)),
                    Expanded(flex: 4, child: Text(Money.formatWhole(m.inMinor - m.outMinor, code: false), style: t.figure, textAlign: TextAlign.end)),
                  ]),
                ),
              Text(tl('Whole rupees. Transfers between your own accounts are left out.'), style: t.caption),
            ]),

            SectionHeader(context.tr(PlanStr.givingTotals)),
            FigureRow(tl('Zakat paid'), minor: giving.zakatMinor),
            FigureRow(tl('Sadaqah given'), minor: giving.sadaqahMinor),
            FigureRow(tl('Round-up collected'), minor: giving.roundUpMinor, note: tl('In your Giving pot')),
            FigureRow(tl('Purification'), minor: giving.purificationMinor, divider: false),

            SectionHeader(context.tr(PlanStr.topMerchants)),
            if (merchants.isEmpty) Text(tl('No shop or merchant payments in this period.'), style: t.labelMuted),
            for (final m in merchants) FigureRow(m.name, minor: m.totalMinor, note: tl('{0} payment{1}', [m.count, m.count == 1 ? '' : 's'])),
          ],
          const SizedBox(height: Sp.lg),
          Text(tl('Totals use completed payments only. Pending and failed payments are not counted.'), style: t.caption),
        ])),
      ],
    );
  }
}
