// Profit statement: announced profit credited, the ratio applied (Share Bar), and "How this was worked out".
// The working is recomputed from the stored inputs and compared with the stored figures (domain/profit_working.dart).
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/feedback.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/components/tappable.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/profit_working.dart';
import '../../l10n/strings.dart';
import 'acc_strings.dart';
import 'account_detail_screen.dart' show AmanaButtonLink;
import 'txn_ui.dart';
import '../../l10n/tr.dart';

class ProfitStatementScreen extends StatefulWidget {
  const ProfitStatementScreen({super.key, this.accountId, this.statementId});
  final String? accountId;
  final String? statementId;
  @override
  State<ProfitStatementScreen> createState() => _ProfitStatementScreenState();
}

class _ProfitStatementScreenState extends State<ProfitStatementScreen> {
  bool _annual = false;
  String? _selected;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final t = context.t;
    // Profit sharing accounts only. Default: the first with statements.
    final all = repo.profitStatements(accountId: widget.accountId);
    final accId = widget.accountId ?? all.firstOrNull?.accountId;
    final acc = accId == null ? null : repo.account(accId);
    if (all.isEmpty || acc == null) {
      return PageScaffold(title: context.tr(AStr.profitStatement), child: EmptyState(title: tl('No profit announced yet'), body: tl('Accounts held as Mudaraba show announced profit here each month. Savings and Term Investment accounts do.'), actionLabel: context.tr(AStr.accounts), onAction: () => Navigator.of(context).maybePop()));
    }
    final selId = _selected ?? widget.statementId ?? all.first.id;
    final s = all.firstWhere((p) => p.id == selId, orElse: () => all.first);
    final year = repo.today.y;
    final annual = ProfitAnnual.of(all, year);
    return PageScaffold(
      title: context.tr(AStr.profitStatement),
      subtitle: '${acc.name} \u00b7 ${acc.maskedNumber}',
      slivers: gutter([
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.sm, bottom: Sp.md),
            child: Segmented<bool>(items: [SegmentItem(false, context.tr(AStr.monthly)), SegmentItem(true, context.tr(AStr.annual))], value: _annual, onChanged: (v) => setState(() => _annual = v)),
          ),
        ),
        if (_annual) ..._annualSlivers(context, annual, acc) else ..._monthlySlivers(context, all, s, acc),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Sp.xl, bottom: Sp.xl),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr(AStr.announcedNote), style: t.label),
              Disclosure(context.tr(Str.illustrative), padding: const EdgeInsets.only(top: Sp.md)),
              Text(tl('Pool rates and ratios here are demo values. Hijri dates (≈) come from a tabular calendar and can differ by a day from moon sighting.'), style: t.disclosure),
            ]),
          ),
        ),
      ]),
    );
  }

  List<Widget> _monthlySlivers(BuildContext context, List<ProfitStatement> all, ProfitStatement s, Account acc) {
    final t = context.t;
    final c = context.c;
    final w = ProfitWorking(s);
    final lang = context.lang;
    final start = Ymd.parse(s.periodStart), end = Ymd.parse(s.periodEnd), credited = Ymd.parse(s.creditedOn);
    String h(Ymd d) => HijriDate.fromGregorian(d).formatShort();
    final text = profitStatementText(s, accountName: acc.name, accountMasked: acc.maskedNumber, lang: lang);
    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal, itemCount: all.length, separatorBuilder: (_, _) => const SizedBox(width: Sp.sm),
            itemBuilder: (context, i) => Center(child: ChoiceChipX(label: Dates.monthYear(all[i].month, lang), selected: all[i].id == s.id, onTap: () => setState(() { _selected = all[i].id; _open = false; }))),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tl('Announced profit credited'), style: t.labelMuted),
            const SizedBox(height: Sp.xs),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(s.profitMinor, size: 44, weight: FontWeight.w600, color: c.profit, signed: true, direction: 'credit', settle: true)),
            const SizedBox(height: Sp.xs),
            Text('${Dates.format(credited, lang)}  \u00b7  \u2248 ${h(credited)}', style: t.label),
            const SizedBox(height: Sp.sm),
            Row(children: [
              Icon(LucideIcons.info, size: 14, color: c.muted),
              const SizedBox(width: Sp.xs),
              Expanded(child: Text(tl('{0} · announced {1}', [context.tr(AStr.announcedNotGuaranteed), Dates.format(Ymd.parse(s.announcedOn), lang)]), style: t.caption)),
            ]),
          ]),
        ),
      ),
      SliverToBoxAdapter(child: SectionHeader(tl('Ratio applied'))),
      SliverToBoxAdapter(child: ShareBar(customerBps: s.customerRatioPct * 100, semanticLabel: tl('Profit ratio applied. You {0} percent, Amãna {1} percent', [s.customerRatioPct, s.bankRatioPct]))),
      SliverToBoxAdapter(child: SectionHeader(tl('The month'))),
      SliverToBoxAdapter(
        child: Group(children: [
          KeyValue(tl('Period'), tl('{0} to {1} · {2} days', [Dates.short(start, lang), Dates.format(end, lang), s.days]), divider: false),
          KeyValue(tl('In Hijri (approx.)'), '\u2248 ${h(start)} to ${h(end)}', divider: false),
          KeyValue(tl('Opening balance'), Money.format(s.openingBalanceMinor), divider: false),
          KeyValue(tl('Average daily balance'), Money.format(s.avgDailyBalanceMinor), strong: true, divider: false),
          KeyValue(tl('Pool gross rate (demo)'), ProfitWorking.percentFromBps(s.poolGrossRateBps), divider: false),
          KeyValue(tl('Your ratio'), '${s.customerRatioPct} %', divider: false),
          KeyValue(tl('Effective rate for you'), tl('{0} % a year', [w.effectiveRatePercent.toStringAsFixed(2)]), divider: false),
          KeyValue(tl('Closing balance'), Money.format(s.closingBalanceMinor), divider: false),
          KeyValue(tl('Announced profit credited'), Money.format(s.profitMinor, signed: true), strong: true, divider: false),
        ]),
      ),
      SliverToBoxAdapter(child: _Working(s: s, w: w, open: _open, onToggle: () => setState(() => _open = !_open))),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: Sp.lg),
          child: Column(children: [
            AmanaButton(label: tl('Copy as text'), icon: LucideIcons.copy, variant: ButtonVariant.secondary, onPressed: () => copyText(context, text)),
            AmanaButtonLink(label: tl('See the credit on your account'), onTap: () => Routes.toReceipt(context, s.txnId)),
          ]),
        ),
      ),
    ];
  }

  List<Widget> _annualSlivers(BuildContext context, ProfitAnnual a, Account acc) {
    final t = context.t;
    final c = context.c;
    final lang = context.lang;
    if (a.isEmpty) {
      return [SliverToBoxAdapter(child: EmptyState(title: tl('Nothing announced in {0}', [a.year]), body: tl('Profit shows here once it has been announced and credited.')))];
    }
    final text = [
      'AM\u00c3NA (CONCEPT) \u00b7 PROFIT SUMMARY ${a.year}', 'Unofficial redesign concept. Demo data. Illustrative. Not a Shariah ruling.', '${acc.name} ${acc.maskedNumber}',
      'Announced profit credited: ${Money.format(a.totalProfitMinor)} over ${a.months.length} months (${a.totalDays} days)', 'Average daily balance: ${Money.format(a.averageDailyMinor)}',
      for (final p in a.months) '${Dates.monthYear(p.month)}: ${Money.format(p.profitMinor)} (ratio ${p.customerRatioPct} %, pool ${ProfitWorking.percentFromBps(p.poolGrossRateBps)})', 'Profit is announced, not guaranteed.',
    ].join('\n');
    final maxProfit = a.months.fold<int>(1, (m, p) => p.profitMinor > m ? p.profitMinor : m);
    return [
      SliverToBoxAdapter(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tl('Announced profit credited in {0}', [a.year]), style: t.labelMuted),
          const SizedBox(height: Sp.xs),
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: MoneyText(a.totalProfitMinor, size: 44, weight: FontWeight.w600, color: c.profit, signed: true, direction: 'credit', settle: true)),
          const SizedBox(height: Sp.xs),
          Text(tl('{0} months announced so far · {1}', [a.months.length, context.tr(AStr.announcedNotGuaranteed).toLowerCase()]), style: t.label),
        ]),
      ),
      SliverToBoxAdapter(child: SectionHeader(tl('Month by month'))),
      GroupSliver(sliver: SliverList.builder(
        itemCount: a.months.length,
        itemBuilder: (context, i) {
          final p = a.months[i];
          return Tappable(
            onTap: () => setState(() { _annual = false; _selected = p.id; _open = false; }), radius: Rad.sm, minSize: 64, scale: 0.99,
            semanticLabel: tl('{0}. Profit {1}, credit. Ratio {2} percent. Open.', [Dates.monthYear(p.month, lang), Money.spoken(p.profitMinor), p.customerRatioPct]), excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: Sp.md),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(Dates.monthYear(p.month, lang), style: t.bodyStrong)),
                  MoneyText(p.profitMinor, size: 18, color: c.profit, signed: true, direction: 'credit'),
                  const SizedBox(width: Sp.xs),
                  Icon(LucideIcons.chevronRight, size: 16, color: c.muted),
                ]),
                const SizedBox(height: Sp.xs),
                _MiniBar(fraction: p.profitMinor / maxProfit),
                const SizedBox(height: 2),
                Text(tl('avg {0} · ratio {1} / {2} · pool {3}', [Money.formatWhole(p.avgDailyBalanceMinor), p.customerRatioPct, p.bankRatioPct, ProfitWorking.percentFromBps(p.poolGrossRateBps)]), style: t.caption),
              ]),
            ),
          );
        },
      )),
      SliverToBoxAdapter(
        child: Column(children: [
          KeyValue(tl('Average daily balance, {0}', [a.year]), Money.format(a.averageDailyMinor)),
          KeyValue(tl('Days covered'), '${a.totalDays}', divider: false),
        ]),
      ),
      SliverToBoxAdapter(
        child: Padding(padding: const EdgeInsets.only(top: Sp.md), child: AmanaButton(label: tl('Copy as text'), icon: LucideIcons.copy, variant: ButtonVariant.secondary, onPressed: () => copyText(context, text))),
      ),
    ];
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.fraction});
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fraction.clamp(0.0, 1.0)), duration: Motion.dur(context, Motion.settle), curve: Motion.ease,
        builder: (context, v, _) => ClipRRect(borderRadius: Rad.rPill, child: SizedBox(height: 6, child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: c.surfaceAlt)),
          FractionallySizedBox(widthFactor: v, child: ColoredBox(color: c.profit)),
        ]))),
      ),
    );
  }
}

/// The expandable arithmetic. Every line is computed from the stored inputs; the last line says whether the
/// result equals the stored, credited figure.
class _Working extends StatelessWidget {
  const _Working({required this.s, required this.w, required this.open, required this.onToggle});
  final ProfitStatement s;
  final ProfitWorking w;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = context.c;
    final rate = ProfitWorking.percentFromBps(s.poolGrossRateBps);
    Widget step(String n, String title, String math, {String? result}) => Padding(
          padding: const EdgeInsets.only(bottom: Sp.lg),
          child: Semantics(
            container: true, label: tl('Step {0}. {1}. {2}{3}', [n, title, math, result == null ? '' : '. $result']),
            child: ExcludeSemantics(
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle), child: Text(n, style: t.captionStrong.copyWith(color: c.onPrimarySoft))),
                const SizedBox(width: Sp.md),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: t.bodyStrong),
                  const SizedBox(height: 2),
                  Text(math, style: t.mono.copyWith(color: c.ink, fontSize: 13)),
                  if (result != null) Text(result, style: t.bodyStrong.copyWith(color: c.profit)),
                ])),
              ]),
            ),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: Sp.lg),
      Tappable(
        onTap: onToggle, minSize: 56, radius: Rad.sm, selected: open,
        semanticLabel: '${context.tr(AStr.howWorkedOut)}. ${open ? 'Expanded' : 'Collapsed'}', semanticHint: open ? tl('Collapses the working') : tl('Shows the arithmetic'), excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: Sp.md),
          decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: c.line))),
          child: Row(children: [
            Icon(LucideIcons.calculator, size: 20, color: c.primary),
            const SizedBox(width: Sp.md),
            Expanded(child: Text(context.tr(AStr.howWorkedOut), style: t.h3.copyWith(fontSize: 18))),
            AnimatedRotation(turns: open ? 0.5 : 0, duration: Motion.dur(context, Motion.fast), child: Icon(LucideIcons.chevronDown, size: 20, color: c.muted)),
          ]),
        ),
      ),
      AnimatedSize(
        duration: Motion.dur(context, Motion.base), curve: Motion.ease, alignment: Alignment.topCenter,
        child: !open
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: Sp.lg),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  step('1', tl('Add up each day’s closing balance'), tl('{0} days · sum = {1}', [s.days, Money.format(s.dailyBalanceSumMinor)])),
                  step('2', tl('Divide by the days to get the average'), '${Money.format(s.dailyBalanceSumMinor)} \u00f7 ${s.days}', result: '= ${Money.format(w.averageFromSum)}${w.averageMatches ? '' : '  (stored: ${Money.format(s.avgDailyBalanceMinor)})'}'),
                  step('3', tl('Your share of the announced pool rate'), '$rate \u00d7 ${s.customerRatioPct} %', result: tl('= {0} % a year', [w.effectiveRatePercent.toStringAsFixed(2)])),
                  step('4', tl('Apply it for {0} of 365 days', [s.days]), '${Money.format(s.avgDailyBalanceMinor)} \u00d7 $rate \u00d7 ${s.customerRatioPct} % \u00d7 ${s.days} \u00f7 365', result: tl('= {0}  (rounded half up to the cent)', [Money.format(w.profitFromAverage)])),
                  Container(
                    padding: const EdgeInsets.all(Sp.md),
                    decoration: BoxDecoration(color: w.reconciles ? c.profitSoft : c.warningSoft, borderRadius: Rad.rMd),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(w.reconciles ? LucideIcons.check : LucideIcons.triangleAlert, size: 18, color: w.reconciles ? c.profit : c.warning),
                      const SizedBox(width: Sp.sm),
                      Expanded(child: Text(w.reconciles ? tl('This equals the {0} that was credited.', [Money.format(s.profitMinor)]) : tl('This does not equal the {0} credited. Please contact the bank.', [Money.format(s.profitMinor)]), style: t.label)),
                    ]),
                  ),
                  const SizedBox(height: Sp.sm),
                  Text(tl('The ratio and rate were announced on {0}. They are demo values and can change next month.', [Dates.format(Ymd.parse(s.announcedOn), context.lang)]), style: t.caption),
                ]),
              ),
      ),
    ]);
  }
}
