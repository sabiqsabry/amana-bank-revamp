// Diminishing Musharaka tracker (home finance). Ownership moves month by month: each instalment is rent on
// Amãna's remaining share plus a buy-out of part of it. Stacked ownership chart, next-month preview,
// extra-payment simulator, full schedule, Hijri instalment calendar.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/share_bar.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../domain/shares.dart';
import 'financing_widgets.dart';
import 'plan_charts.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class MusharakaScreen extends StatefulWidget {
  const MusharakaScreen({super.key, required this.financingId});
  final String financingId;
  @override
  State<MusharakaScreen> createState() => _MusharakaScreenState();
}

class _MusharakaScreenState extends State<MusharakaScreen> {
  final _extra = TextEditingController();
  int _extraMinor = 0;

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  void _setExtra(int minor) => setState(() {
        _extraMinor = minor;
        _extra.text = minor == 0 ? '' : (minor ~/ 100).toString();
      });

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final DiminishingMusharaka dm;
    try {
      dm = repo.financingById(widget.financingId) as DiminishingMusharaka;
    } on Object {
      return missing(context, tl('Diminishing Musharaka'));
    }
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final cur = dm.current;
    final nextRow = dm.schedule.firstWhere((r) => r.no == cur.nextDueNo, orElse: () => dm.schedule.last);
    final after = ShareSplit.fromBps(nextRow.customerShareBpsAfter);
    final base = simulateDm(dm, extraMinor: 0);
    final sim = simulateDm(dm, extraMinor: _extraMinor);
    final series = dmOwnershipSeries(dm);
    final startDate = Ymd.parse(dm.startedOn);
    final endDate = dm.schedule.last.dueDate;
    final simSeries = sim.unitsBoughtExtra > 0 ? dmSimSeries(dm, sim) : null;
    final propertyShare = roundHalfUp(dm.propertyValueMinor * cur.customerShareBps, 10000);
    final baseFinish = base.finishMonth ?? base.rows.length;
    final simFinish = sim.finishMonth ?? sim.rows.length;
    final finishDate = Ymd.parse(dm.current.nextDueDate).addMonths(simFinish - 1);
    final baseFinishDate = Ymd.parse(dm.current.nextDueDate).addMonths(baseFinish - 1);
    final canPay = nextRow.state == InstalmentState.due || nextRow.state == InstalmentState.overdue;
    final instalmentBuyBps = nextRow.instalmentMinor == 0 ? 0 : (nextRow.buyoutMinor * 10000 ~/ nextRow.instalmentMinor);
    final calendar = dm.schedule.where((r) => r.state != InstalmentState.paid).take(6).toList();
    final yearRows = <(String, int)>[];
    for (var i = 0; i < series.length; i++) {
      if (i == 0 || i == cur.instalmentsPaid || i % 12 == 0 || i == series.length - 1) yearRows.add((i == 0 ? tl('Start') : (i == cur.instalmentsPaid ? tl('Now (month {0})', [i]) : tl('Month {0}', [i])), series[i]));
    }

    return PlanPage(
      title: tl('Home Finance'),
      subtitle: tl('Diminishing Musharaka'),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(dm.propertyDescription, style: t.body),
          const SizedBox(height: Sp.sm),
          ContractChips(contracts: [for (final id in dm.contractIds) repo.contract(id)]),
          const SizedBox(height: Sp.lg),
          Text(tl('You own today'), style: t.body.copyWith(color: c.muted)),
          Text(ShareSplit.pct(cur.customerShareBps), style: t.money(52, w: FontWeight.w600)),
          Text(tl('{0} of {1} units, worth about {2} of {3}', [cur.customerUnits, dm.totalUnits, Money.formatWhole(propertyShare), Money.formatWhole(dm.propertyValueMinor)]), style: t.labelMuted),
          const SizedBox(height: Sp.md),
          ShareBar(customerBps: cur.customerShareBps, financingTrack: true, height: 18, semanticLabel: tl('You own {0}, Amãna {1}', [ShareSplit.pct(cur.customerShareBps), ShareSplit.pct(cur.bankShareBps)])),

          SectionHeader(tl('Ownership over time')),
          OwnershipChart(
            customerBps: series, nowIndex: cur.instalmentsPaid, simBps: simSeries, simOffset: cur.instalmentsPaid, startLabel: Dates.monthYear(startDate.monthKey, lang), endLabel: Dates.monthYear(endDate.substring(0, 7), lang),
            semanticLabel: tl('Your ownership grows from {0} at the start to {1} now and 100 percent at month {2}.', [ShareSplit.pct(dm.initialCustomerShareBps), ShareSplit.pct(cur.customerShareBps), dm.termMonths]),
          ),
          const SizedBox(height: Sp.sm),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, runSpacing: Sp.xs, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6), Text(tl('You'), style: t.caption),
            const SizedBox(width: Sp.lg),
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c.surfaceAlt, border: Border.all(color: c.outline), borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6), Text('Amãna', style: t.caption),
            if (simSeries != null) ...[const SizedBox(width: Sp.lg), Text('- - -', style: t.caption.copyWith(color: c.ink)), const SizedBox(width: 6), Text(tl('With extra payment'), style: t.caption)],
          ]),
          const SizedBox(height: Sp.sm),
          HowItWorks(title: tl('Show as a table'), children: [
            for (final r in yearRows) FigureRow(r.$1, text: ShareSplit.pct(r.$2), note: 'Amãna ${ShareSplit.pct(10000 - r.$2)}'),
          ]),

          SectionHeader(tl('This month\'s instalment')),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [MoneyText(nextRow.instalmentMinor, size: 32, weight: FontWeight.w600), Text(tl('due {0} · ≈ {1}', [Dates.short(Ymd.parse(nextRow.dueDate), lang), HijriDate.fromGregorian(Ymd.parse(nextRow.dueDate)).formatShort()]), style: t.labelMuted)]),
          const SizedBox(height: Sp.md),
          ShareBar(customerBps: instalmentBuyBps, showLabels: false, height: 14, semanticLabel: tl('Of {0}, rent {1} and buy-out {2}', [Money.spoken(nextRow.instalmentMinor), Money.spoken(nextRow.rentMinor), Money.spoken(nextRow.buyoutMinor)])),
          const SizedBox(height: Sp.sm),
          Text(tl('Buy-out {0} · Rent {1}', [Money.format(nextRow.buyoutMinor), Money.format(nextRow.rentMinor)]), style: t.bodyStrong),
          const SizedBox(height: Sp.xs),
          Text(tl('Rent is paid to Amãna for the share it still owns ({0}). The buy-out moves {1} units from Amãna to you.', [dm.rentRateLabel, nextRow.unitsBought]), style: t.labelMuted),
          FigureRow(tl('After you pay it'), text: '${ShareSplit.pct(cur.customerShareBps)} → ${after.customerLabel}', note: tl('Amãna keeps {0} units. Next month\'s rent falls with it.', [nextRow.bankUnitsAfter])),
          if (dm.schedule.length > nextRow.no)
            FigureRow(tl('Rent the month after'), minor: dm.schedule[nextRow.no].rentMinor, note: tl('This month {0}', [Money.format(nextRow.rentMinor)]), divider: false),
          if (canPay) ...[
            const SizedBox(height: Sp.md),
            AmanaButton(
              label: tl('Pay instalment {0}: {1}', [nextRow.no, Money.format(nextRow.instalmentMinor)]), icon: LucideIcons.wallet,
              onPressed: () => payInstalmentFlow(context, f: dm, no: nextRow.no, amountMinor: nextRow.instalmentMinor, fromAccountId: dm.accountId, title: tl('Instalment {0}', [nextRow.no])),
            ),
            const SizedBox(height: Sp.xs),
            Text(tl('It is also collected automatically on its due date. Paying now just brings it forward.'), style: t.labelMuted),
          ],

          SectionHeader(tl('Try an extra payment')),
          Text(tl('See how buying extra units now would move your ownership. This is a what-if. Nothing is paid.'), style: t.body),
          const SizedBox(height: Sp.md),
          AmountField(label: tl('Extra amount'), controller: _extra, onMinorChanged: (v) => setState(() => _extraMinor = v ?? 0), helper: tl('Whole units of {0} are bought.', [Money.format(dm.unitMinor)])),
          const SizedBox(height: Sp.sm),
          Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
            for (final a in const [10000000, 50000000, 100000000]) IntrinsicWidth(child: AmanaButton(label: Money.formatWhole(a, code: false), variant: ButtonVariant.secondary, compact: true, expand: false, onPressed: () => _setExtra(a))),
            if (_extraMinor > 0) IntrinsicWidth(child: AmanaButton(label: tl('Clear'), variant: ButtonVariant.quiet, compact: true, expand: false, onPressed: () => _setExtra(0))),
          ]),
          const SizedBox(height: Sp.md),
          Semantics(
            liveRegion: true,
            child: sim.unitsBoughtExtra == 0
                ? Text(tl('Enter an amount of at least {0} to compare.', [Money.format(dm.unitMinor)]), style: t.labelMuted)
                : Column(children: [
                    FigureRow(tl('Units you would buy'), text: '${sim.unitsBoughtExtra}', note: _extraMinor - sim.unitsBoughtExtra * dm.unitMinor > 0 ? tl('{0} is less than a unit and is not used', [Money.format(_extraMinor - sim.unitsBoughtExtra * dm.unitMinor)]) : null),
                    FigureRow(tl('Ownership right after'), text: '${ShareSplit.pct(cur.customerShareBps)} → ${ShareSplit.fromUnits(cur.customerUnits + sim.unitsBoughtExtra, dm.totalUnits).customerLabel}'),
                    FigureRow(tl('Ownership after next instalment'), text: '${after.customerLabel} → ${ShareSplit.pct(sim.rows.first.customerShareBpsAfter)}'),
                    FigureRow(tl('Next month\'s rent'), minor: sim.rows.first.rentMinor, note: tl('was {0}, saves {1}', [Money.format(base.rows.first.rentMinor), Money.format(base.rows.first.rentMinor - sim.rows.first.rentMinor)])),
                    FigureRow(tl('Home finance ends'), text: Dates.monthYear(finishDate.monthKey, lang), note: tl('{0} months sooner than {1} at the same instalment', [baseFinish - simFinish, Dates.monthYear(baseFinishDate.monthKey, lang)])),
                    FigureRow(tl('Rent over the rest of the term'), minor: sim.totalRentMinor, note: tl('{0} less than without the extra payment (rent follows the share Amãna still owns)', [Money.format(base.totalRentMinor - sim.totalRentMinor)]), divider: false),
                  ]),
          ),
          const SizedBox(height: Sp.sm),
          Text(dm.earlySettlementText, style: t.labelMuted),

          SectionHeader(tl('Instalment calendar')),
          for (final r in calendar) _CalendarRow(row: r),
          const SizedBox(height: Sp.sm),
          Text(tl('Hijri dates are approximate (≈): the tabular calendar can differ from moon sighting by a day.'), style: t.caption),

          SectionHeader(tl('Full schedule')),
          Text(dm.scheduleNote, style: t.labelMuted),
          const SizedBox(height: Sp.sm),
          AmanaButton(label: tl('See all {0} instalments', [dm.termMonths]), variant: ButtonVariant.secondary, icon: LucideIcons.list, onPressed: () => Navigator.of(context, rootNavigator: true).push<void>(flowRoute(_ScheduleScreen(dm: dm)))),
          IllustrativeNote(context.tr(dm.disclaimer)),
        ])),
      ],
    );
  }
}

class _CalendarRow extends StatelessWidget {
  const _CalendarRow({required this.row});
  final DmRow row;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final d = Ymd.parse(row.dueDate);
    final h = HijriDate.fromGregorian(d);
    final days = context.repo.today.daysUntil(d);
    return Semantics(
      container: true, label: tl('Instalment {0}, {1} {2}, about {3}, {4}', [row.no, Dates.weekdayName(d.weekday), Dates.format(d), h.format(), Money.spoken(row.instalmentMinor)]),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Sp.md),
            child: Row(children: [
              Container(
                width: 52, padding: const EdgeInsets.symmetric(vertical: 6), decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: Rad.rSm),
                child: Column(children: [Text(Dates.monthName(d.m), style: t.captionStrong), Text('${d.d}', style: t.money(22, w: FontWeight.w600))]),
              ),
              const SizedBox(width: Sp.md),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tl('{0} · instalment {1}', [Dates.weekdayName(d.weekday), row.no]), style: t.body),
                Text('≈ ${h.formatShort()}', style: t.labelMuted),
                if (days > 0) Text(tl('in {0} days', [days]), style: t.caption),
              ])),
              Text(Money.format(row.instalmentMinor), style: t.money(16)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ScheduleScreen extends StatelessWidget {
  const _ScheduleScreen({required this.dm});
  final DiminishingMusharaka dm;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    return PlanPage(
      title: tl('Schedule'),
      subtitle: tl('{0} instalments · rent + buy-out', [dm.termMonths]),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.gutter),
          sliver: SliverList.builder(
            itemCount: dm.schedule.length,
            itemBuilder: (context, i) {
              final r = dm.schedule[i];
              final paid = r.state == InstalmentState.paid;
              return Semantics(
                container: true, label: tl('Instalment {0}, {1}, {2}: rent {3}, buy-out {4}. You own {5} after. {6}', [r.no, Dates.format(Ymd.parse(r.dueDate), lang), Money.spoken(r.instalmentMinor), Money.spoken(r.rentMinor), Money.spoken(r.buyoutMinor), ShareSplit.pct(r.customerShareBpsAfter), paid ? 'Paid' : r.state.name]),
                child: ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.md),
                      child: Row(children: [
                        SizedBox(width: 38, child: Text('${r.no}', style: t.figure.copyWith(color: c.muted))),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${Dates.format(Ymd.parse(r.dueDate), lang)}${paid ? ' · paid' : ''}', style: t.label),
                          Text(tl('rent {0} + buy-out {1}', [Money.formatWhole(r.rentMinor, code: false), Money.formatWhole(r.buyoutMinor, code: false)]), style: t.caption),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(Money.formatWhole(r.instalmentMinor, code: false), style: t.money(15)),
                          Text(tl('you {0}', [ShareSplit.pct(r.customerShareBpsAfter)]), style: t.caption),
                        ]),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
