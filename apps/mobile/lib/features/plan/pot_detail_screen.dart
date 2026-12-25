// Pot detail: plan versus actual (CustomPaint), projection under the current rate, move money, edit, close.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/contract_chip.dart';
import '../../design/components/dialog.dart';
import '../../design/components/money_text.dart';
import '../../design/components/page_scaffold.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import 'plan_charts.dart';
import 'plan_widgets.dart';
import 'pots_screen.dart';
import '../../l10n/tr.dart';

/// Monthly plan vs actual series for the chart. Uses the stored plan series when present, else builds one
/// from the monthly plan and the ledger.
({List<int> plan, List<int?> actual, List<String> months, int now}) potSeries(Pot pot, Ymd today) {
  final months = <String>[];
  final plan = <int>[];
  final actual = <int?>[];
  if (pot.planSeries != null && pot.planSeries!.isNotEmpty) {
    for (final p in pot.planSeries!) {
      months.add(p.month);
      plan.add(p.planMinor);
      actual.add(p.actualMinor);
    }
  } else if (pot.monthlyPlanMinor > 0) {
    final end = pot.targetDate == null ? Ymd.parse('${pot.startMonth}-01').addMonths(11) : Ymd.parse(pot.targetDate!);
    var m = Ymd.parse('${pot.startMonth}-01');
    while (m.monthKey.compareTo(end.monthKey) <= 0 && months.length < 120) {
      months.add(m.monthKey);
      plan.add(plannedAt(pot, m.monthKey) ?? 0);
      if (m.monthKey.compareTo(today.monthKey) <= 0) {
        final cum = pot.ledger.where((e) => e.at.substring(0, 7).compareTo(m.monthKey) <= 0).fold<int>(0, (a, e) => a + e.amount);
        actual.add(cum);
      } else {
        actual.add(null);
      }
      m = m.addMonths(1);
    }
  }
  var now = months.indexOf(today.monthKey);
  if (now < 0) now = months.isEmpty ? 0 : (today.monthKey.compareTo(months.first) < 0 ? 0 : months.length - 1);
  if (months.isNotEmpty && actual[now] == null) actual[now] = pot.balanceMinor;
  return (plan: plan, actual: actual, months: months, now: now);
}

class PotDetailScreen extends StatelessWidget {
  const PotDetailScreen({super.key, required this.potId});
  final String potId;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final Pot pot;
    try {
      pot = repo.pot(potId);
    } on StateError {
      return missing(context, tl('Pot'));
    }
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final today = repo.today;
    final st = potStatus(pot, today);
    final s = potSeries(pot, today);
    final target = pot.targetMinor;
    final acc = repo.account(pot.accountId);

    String projection() {
      if (target == null) return tl('No target is set, so there is nothing to project. Add a target to see when you would reach it.');
      if (pot.balanceMinor >= target) return tl('You have reached the target.');
      if (st.projectedFinish == null) return tl('Nothing was added in the last three full months, so there is no projection. Move some money in to start one.');
      final f = Dates.monthYear(st.projectedFinish!.monthKey, lang);
      final late = st.monthsLate(pot);
      final vs = late == null ? '' : (late > 0 ? tl(' That is {0} month{1} after your target date.', [late, late == 1 ? '' : 's']) : (late < 0 ? tl(' That is {0} month{1} before your target date.', [-late, late == -1 ? '' : 's']) : tl(' That is your target month.')));
      final need = st.neededPerMonthMinor == null ? '' : tl(' To finish by {0} you would put aside about {1} a month.', [Dates.monthYear(pot.targetDate!.substring(0, 7), lang), Money.format(st.neededPerMonthMinor!)]);
      return tl('At your recent pace of {0} a month (average of the last three full months) you would reach it around {1}.{2}{3}', [Money.format(st.paceMinor), f, vs, need]);
    }

    final tableRows = <(String, int, int?)>[];
    for (var i = 0; i < s.months.length; i++) {
      if (i == 0 || i == s.now || i == s.months.length - 1 || i % 12 == 11) tableRows.add((Dates.monthYear(s.months[i], lang), s.plan[i], s.actual[i]));
    }

    return PlanPage(
      title: pot.name,
      subtitle: target == null ? tl('No target set') : tl('Target {0}{1}', [Money.formatWhole(target), pot.targetDate == null ? '' : ' by ${Dates.monthYear(pot.targetDate!.substring(0, 7), lang)}']),
      actions: [HeaderAction(icon: LucideIcons.pencil, label: tl('Edit pot'), onTap: () => _edit(context, pot))],
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(tl('Set aside so far'), style: t.body.copyWith(color: c.muted)),
          MoneyText(pot.balanceMinor, size: 44, weight: FontWeight.w600, settle: true),
          const SizedBox(height: Sp.sm),
          Wrap(spacing: Sp.sm, children: [for (final id in pot.contractIds) ContractChip(repo.contract(id), dense: true)]),
          const SizedBox(height: Sp.md),
          if (st.deltaMinor != null) Semantics(liveRegion: true, child: Text(tl('{0} The plan says {1} by {2}.', [aheadBehindText(st), Money.format(st.plannedNowMinor!), Dates.monthYear(today.monthKey, lang)]), style: t.bodyStrong.copyWith(color: st.isBehind ? c.warning : c.ink))),
          if (pot.includedNote != null) Padding(padding: const EdgeInsets.only(top: Sp.xs), child: Text(pot.includedNote!, style: t.labelMuted)),

          if (s.months.length > 1) ...[
            SectionHeader(tl('Plan versus actual')),
            PlanActualChart(
              plan: s.plan, actual: s.actual, nowIndex: s.now, targetMinor: target, startLabel: Dates.monthYear(s.months.first, lang), endLabel: Dates.monthYear(s.months.last, lang),
              semanticLabel: tl('Plan versus actual for {0}. Planned {1} by now, actual {2}. {3}', [pot.name, Money.format(st.plannedNowMinor ?? 0), Money.format(pot.balanceMinor), aheadBehindText(st)]),
            ),
            const SizedBox(height: Sp.sm),
            Row(children: [
              Container(width: 18, height: 3, color: c.primary),
              const SizedBox(width: 6),
              Text(tl('Actual'), style: t.caption),
              const SizedBox(width: Sp.lg),
              Text('- - -', style: t.caption.copyWith(color: c.muted, letterSpacing: 1)),
              const SizedBox(width: 6),
              Text(tl('Plan'), style: t.caption),
            ]),
            SizedBox(height: Sp.sm),
            HowItWorks(title: tl('Show as a table'), children: [
              Row(children: [
                Expanded(flex: 3, child: Text(tl('Month'), style: t.captionStrong)),
                Expanded(flex: 4, child: Text(tl('Plan'), style: t.captionStrong, textAlign: TextAlign.end)),
                Expanded(flex: 4, child: Text(tl('Actual'), style: t.captionStrong, textAlign: TextAlign.end)),
              ]),
              for (final r in tableRows)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: Sp.sm),
                  child: Row(children: [
                    Expanded(flex: 3, child: Text(r.$1, style: t.label)),
                    Expanded(flex: 4, child: Text(Money.formatWhole(r.$2, code: false), style: t.figure, textAlign: TextAlign.end)),
                    Expanded(flex: 4, child: Text(r.$3 == null ? tl('not yet') : Money.formatWhole(r.$3!, code: false), style: t.figure, textAlign: TextAlign.end)),
                  ]),
                ),
            ]),
          ],

          SectionHeader(tl('Where this is heading')),
          Text(projection(), style: t.body),
          SizedBox(height: Sp.xs),
          Text(tl('A projection from your own recent saving, not a promise. Profit on savings is announced, not guaranteed, and is not counted here.'), style: t.labelMuted),

          SizedBox(height: Sp.xl),
          Row(children: [
            Expanded(child: AmanaButton(label: tl('Move money in'), icon: LucideIcons.arrowDownToLine, onPressed: () => _move(context, pot, true))),
            SizedBox(width: Sp.md),
            Expanded(child: AmanaButton(label: tl('Take money out'), icon: LucideIcons.arrowUpFromLine, variant: ButtonVariant.secondary, onPressed: pot.balanceMinor == 0 ? null : () => _move(context, pot, false))),
          ]),
          SizedBox(height: Sp.sm),
          Text(tl('{0} has {1} free to put aside. Moving money here does not leave your account.', [acc.name, Money.format(acc.freeToSpendMinor)]), style: t.labelMuted),

          SectionHeader(tl('Recent movements')),
          if (pot.ledger.isEmpty) Text(tl('Nothing here yet. Move money in to begin.'), style: t.labelMuted),
          for (final e in pot.ledger.reversed.take(8))
            FigureRow(_kindLabel(e), minor: e.amount, signed: true, note: '${Dates.format(Ymd.parse(e.at), lang)}${e.note == null ? '' : ' · ${e.note}'}'),
          SizedBox(height: Sp.lg),
          AmanaButton(label: tl('Close this pot'), variant: ButtonVariant.quiet, onPressed: () => _close(context, pot)),
          const IllustrativeNote(),
        ])),
      ],
    );
  }

  static String _kindLabel(PotLedgerEntry e) => switch (e.kind) {
        'initial' => tl('Opening amount'),
        'contribution' => tl('Monthly contribution'),
        'topup' => tl('Moved in'),
        'roundup' => tl('Sadaqah round-up'),
        'payout' => tl('Released or given'),
        _ => e.kind,
      };

  Future<void> _edit(BuildContext context, Pot pot) async {
    await showAmanaSheet<String>(context, semanticLabel: tl('Edit pot'), builder: (ctx) => PotEditor(pot: pot));
  }

  Future<void> _move(BuildContext context, Pot pot, bool into) async {
    final repo = context.repo;
    final acc = repo.account(pot.accountId);
    final v = await showAmountSheet(context,
        title: into ? tl('Move money into {0}', [pot.name]) : tl('Take money out of {0}', [pot.name]), actionLabel: tl('Review'), max: into ? acc.freeToSpendMinor : pot.balanceMinor,
        maxMessage: into ? tl('Only {0} is free to put aside.', [Money.format(acc.freeToSpendMinor)]) : tl('The pot holds {0}.', [Money.format(pot.balanceMinor)]));
    if (v == null || !context.mounted) return;
    await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
      title: into ? tl('Review move') : tl('Review release'), headline: into ? tl('Putting aside') : tl('Releasing to free to spend'), amountMinor: v, beforeMinor: acc.freeToSpendMinor, credit: !into,
      lines: [(into ? tl('Into pot') : tl('Out of pot'), pot.name), (tl('Account'), acc.name), (tl('Pot after'), Money.format(into ? pot.balanceMinor + v : pot.balanceMinor - v))],
      notes: const ['The money stays in your savings account. Only the label on it changes.'],
      authoriseLabel: into ? tl('Put {0} aside', [Money.format(v)]) : tl('Release {0}', [Money.format(v)]),
      confirmBody: into ? tl('This sets aside {0} inside your savings for {1}.', [Money.format(v), pot.name]) : tl('This releases {0} from {1} back to free to spend.', [Money.format(v), pot.name]),
      run: () async {
        final before = repo.account(pot.accountId).freeToSpendMinor;
        if (into) {
          await repo.contributeToPot(pot.id, v);
        } else {
          await repo.withdrawFromPot(pot.id, v);
        }
        final after = repo.account(pot.accountId).freeToSpendMinor;
        return FlowResult(title: into ? tl('Set aside') : tl('Released'), message: into ? tl('Set aside for {0}', [pot.name]) : tl('Released from {0}', [pot.name]), amountMinor: v, balanceBeforeMinor: before, balanceAfterMinor: after, reference: 'POT-${repo.pot(pot.id).ledger.length}', rows: [(tl('Pot now'), Money.format(repo.pot(pot.id).balanceMinor))]);
      },
    )));
  }

  Future<void> _close(BuildContext context, Pot pot) async {
    final repo = context.repo;
    final ok = await showAmanaDialog(context, title: tl('Close {0}?', [pot.name]), body: pot.balanceMinor > 0 ? tl('{0} goes back to free to spend. The history stays in your records.', [Money.format(pot.balanceMinor)]) : tl('This pot is empty. It will be removed.'), confirmLabel: tl('Close pot'), cancelLabel: tl('Keep it'), destructive: true);
    if (!ok || !context.mounted) return;
    final nav = Navigator.of(context);
    final done = await guarded(context, () async {
      await repo.closePot(pot.id);
      return true;
    });
    if (done == true) {
      nav.pop();
    }
  }
}
