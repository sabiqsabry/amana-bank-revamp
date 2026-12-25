// Give: charities (fictional, demo registrations), one-off and monthly gifts, sadaqah round-up,
// purification kept separate, receipts. Any streak is private, optional and off by default.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../app/scope.dart';
import '../../design/components/group.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/fields.dart';
import '../../design/components/money_text.dart';
import '../../design/components/section_header.dart';
import '../../design/components/sheet.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/plan_math.dart';
import '../../domain/zakat.dart';
import '../../l10n/plan_strings.dart';
import 'plan_charts.dart';
import 'plan_widgets.dart';
import '../../l10n/tr.dart';

class GiveScreen extends StatefulWidget {
  const GiveScreen({super.key});
  @override
  State<GiveScreen> createState() => _GiveScreenState();
}

class _GiveScreenState extends State<GiveScreen> {
  /// Private, optional, off by default. Kept only for this session on this device.
  bool _streak = false;

  Future<void> _setRoundUp(RoundUpSettings s) async => guarded(context, () => context.repo.setRoundUp(s));

  Future<void> _give(Charity ch) async {
    final res = await showAmanaSheet<_Gift>(context, semanticLabel: tl('Give to {0}', [ch.name]), builder: (ctx) => _GiftSheet(charity: ch));
    if (res == null || !mounted) return;
    final repo = context.repo;
    final from = repo.account('acc-sav');
    final key = 'gift-${DateTime.now().microsecondsSinceEpoch}';
    if (!res.monthly) {
      await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
        title: tl('Review gift'), headline: tl('You are giving'), amountMinor: res.amount, beforeMinor: from.freeToSpendMinor,
        lines: [('To', ch.name), (tl('Cause'), ch.cause), (tl('Registration'), ch.registrationNote), (tl('Kind'), tl('Sadaqah, one-off')), (tl('Paid from'), from.name)],
        notes: ['A receipt is added to your history.'],
        run: () async {
          final o = await repo.donate(charityId: ch.id, amountMinor: res.amount, fromAccountId: from.id, idempotencyKey: key);
          return FlowResult(title: tl('Gift given'), message: tl('Thank you. Your gift is given.'), amountMinor: res.amount, balanceBeforeMinor: from.freeToSpendMinor, balanceAfterMinor: repo.account(from.id).freeToSpendMinor, reference: o.reference, rows: [('To', ch.name)]);
        },
      )));
    } else {
      final day = repo.today.d.clamp(1, 28);
      await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
        title: tl('Review monthly gift'), headline: tl('Every month'), amountMinor: res.amount, authoriseLabel: tl('Set up monthly gift'), confirmBody: tl('This sets up a gift of {0} each month on day {1}. Nothing moves today. You can pause or stop it at any time.', [Money.format(res.amount), day]),
        lines: [('To', ch.name), (tl('Registration'), ch.registrationNote), (tl('Each month on'), tl('Day {0}', [day])), (tl('First gift'), Dates.format(repo.today.addMonths(1), context.lang)), (tl('Paid from'), from.name)],
        notes: ['Nothing moves today. Pause or stop whenever you like; you will see every gift in your history.'],
        run: () async {
          final s = await repo.createScheduled(name: tl('Monthly gift · {0}', [ch.name]), kind: 'giving', fromAccountId: from.id, toType: 'charity', toId: ch.id, amountMinor: res.amount, dayOfMonth: day);
          return FlowResult(title: tl('Monthly gift set'), message: tl('Your monthly gift is set up'), amountMinor: res.amount, reference: s.id, moved: false, rows: [('To', ch.name), (tl('Next gift'), s.nextRunOn)]);
        },
      )));
    }
  }

  Future<void> _purify() async {
    final repo = context.repo;
    final res = await showAmanaSheet<_Gift>(context, semanticLabel: tl('Record a purification gift'), builder: (ctx) => const _GiftSheet(purification: true));
    if (res == null || !mounted) return;
    final ch = repo.charity(res.charityId ?? repo.charities.first.id);
    final from = repo.account('acc-sav');
    final key = 'pur-${DateTime.now().microsecondsSinceEpoch}';
    await Navigator.of(context, rootNavigator: true).push<bool>(flowRoute(MoneyFlowScreen(
      title: tl('Review purification'), headline: tl('You are giving away'), amountMinor: res.amount, beforeMinor: from.freeToSpendMinor,
      lines: [('To', ch.name), (tl('Registration'), ch.registrationNote), (tl('Kind'), tl('Purification, kept apart from sadaqah')), (tl('Paid from'), from.name)],
      notes: const ['This is recorded as purification, not as sadaqah, and is never counted as a reward.'],
      run: () async {
        final o = await repo.purify(charityId: ch.id, amountMinor: res.amount, fromAccountId: from.id, idempotencyKey: key);
        return FlowResult(title: tl('Purification given'), message: tl('Recorded as purification'), amountMinor: res.amount, balanceBeforeMinor: from.freeToSpendMinor, balanceAfterMinor: repo.account(from.id).freeToSpendMinor, reference: o.reference, rows: [('To', ch.name)]);
      },
    )));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final c = context.c;
    final t = context.t;
    final lang = context.lang;
    final today = repo.today;
    final ru = repo.roundUp;
    final pot = repo.pots.where((p) => p.id == ru.potId).firstOrNull;
    final year = today.y;
    final yearStart = Ymd(year, 1, 1);
    final history = repo.givingHistory().where((x) => x.status == TxnStatus.completed).toList();
    final totals = givingTotals(history, yearStart, today, roundUpMinor: pot == null ? 0 : roundUpBetween(pot, yearStart, today));
    final monthly = repo.scheduled.where((s) => s.kind == 'giving').toList();
    final purifications = history.where((x) => (x.meta.note ?? '') == 'Purification').toList();
    final spend = 124300;
    final example = roundUpMinor(spend, ru.incrementMinor);
    final monthly12 = {for (final x in history) x.valueDate.substring(0, 7)};
    final months = [for (var i = 0; i < 12; i++) Ymd(today.y, today.m, 1).addMonths(-i).monthKey].where((k) => monthly12.contains(k)).length;

    return PlanPage(
      title: context.tr(PlanStr.give),
      subtitle: context.tr(PlanStr.giveSub),
      onRefresh: () => repo.refresh(),
      slivers: [
        gutterSliver(grouped([
          const SizedBox(height: Sp.sm),
          Text(tl('Given in {0}', [year]), style: t.body.copyWith(color: c.muted)),
          MoneyText(totals.totalMinor + totals.roundUpMinor, size: 44, weight: FontWeight.w600),
          const SizedBox(height: Sp.xs),
          Text(tl('Zakat {0} · sadaqah {1} · round-up {2} · purification {3}', [Money.formatWhole(totals.zakatMinor), Money.formatWhole(totals.sadaqahMinor), Money.formatWhole(totals.roundUpMinor), Money.formatWhole(totals.purificationMinor)]), style: t.labelMuted),

          // ---- round-up
          SectionHeader(context.tr(PlanStr.roundUp)),
          Text(tl('Each card or QR spend rounds up to the next amount you pick, and the change goes to your Giving pot. You choose where it is given.'), style: t.body),
          const SizedBox(height: Sp.md),
          ToggleRow(title: tl('Round up my spending'), subtitle: ru.enabled ? 'On' : tl('Off'), value: ru.enabled, onChanged: (v) => _setRoundUp(ru.copyWith(enabled: v))),
          if (ru.enabled) ...[
            ToggleRow(title: tl('Pause for now'), subtitle: ru.paused ? tl('Paused. Nothing is added until you resume.') : tl('You can pause at any time.'), value: ru.paused, onChanged: (v) => _setRoundUp(ru.copyWith(paused: v))),
            const SizedBox(height: Sp.md),
            Text(tl('Round up to the next'), style: t.label),
            const SizedBox(height: Sp.xs),
            Segmented<int>(
              items: const [SegmentItem(1000, 'LKR 10'), SegmentItem(5000, 'LKR 50'), SegmentItem(10000, 'LKR 100')], value: const [1000, 5000, 10000].contains(ru.incrementMinor) ? ru.incrementMinor : 5000,
              onChanged: (v) => _setRoundUp(ru.copyWith(incrementMinor: v)),
            ),
            const SizedBox(height: Sp.sm),
            Text(example == 0 ? tl('A {0} spend is already even, so nothing is added.', [Money.format(spend)]) : tl('Example: a {0} spend adds {1}.', [Money.format(spend), Money.format(example)]), style: t.labelMuted),
            FigureRow(
              tl('Monthly cap'), minor: ru.monthlyCapMinor, trailingIcon: LucideIcons.pencil, note: tl('Round-up stops for the month when it reaches this.'),
              onTap: () async {
                final v = await showAmountSheet(context, title: tl('Monthly cap'), body: tl('Round-up stops adding once this month has reached the cap.'), initial: ru.monthlyCapMinor, label: tl('LKR per month'));
                if (v != null) _setRoundUp(ru.copyWith(monthlyCapMinor: v));
              },
            ),
            const SizedBox(height: Sp.sm),
            Semantics(
              label: tl('This month {0} of a {1} cap', [Money.spoken(repo.roundUpThisMonthMinor), Money.spoken(ru.monthlyCapMinor)]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Sp.md, children: [Text(tl('This month'), style: t.label), Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [MoneyText(repo.roundUpThisMonthMinor, size: 16), Text('  of ${Money.formatWhole(ru.monthlyCapMinor)}', style: t.labelMuted)])]),
                const SizedBox(height: Sp.sm),
                FractionBar(fraction: ru.monthlyCapMinor == 0 ? 0 : repo.roundUpThisMonthMinor / ru.monthlyCapMinor),
              ]),
            ),
            if (pot != null) FigureRow(tl('Collected in {0}', [year]), minor: roundUpYearTotal(pot, year), note: tl('In your {0} pot, {1} now', [pot.name, Money.format(pot.balanceMinor)]), trailingIcon: LucideIcons.chevronRight, onTap: () => Routes.toPotDetail(context, pot.id)),
          ],

          // ---- charities
          SectionHeader(tl('Give to a charity')),
          Text(tl('These charities are fictional. Registration labels are demo only.'), style: t.labelMuted),
          const SizedBox(height: Sp.xs),
          for (final ch in repo.charities)
            Tappable(
              onTap: () => _give(ch), minSize: 68, radius: Rad.sm, scale: 0.99,
              semanticLabel: tl('{0}. {1}. {2}. Tap to give.', [ch.name, ch.cause, ch.registrationNote]), excludeSemantics: true,
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Sp.md),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(ch.name, style: t.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(ch.description, style: t.labelMuted, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: Sp.xs),
                        Wrap(spacing: Sp.sm, runSpacing: 4, children: [DemoTag(tl('demo registration')), if (ch.zakatEligible) DemoTag(tl('Zakat-eligible'))]),
                      ])),
                      Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
                    ]),
                  ),
                ),
              ),
            ),

          // ---- monthly
          if (monthly.isNotEmpty) ...[
            SectionHeader(tl('Monthly gifts')),
            for (final s in monthly)
              Padding(
                padding: const EdgeInsets.only(bottom: 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FigureRow(s.name.replaceFirst(tl('Monthly gift · '), ''), minor: s.amountMinor, note: s.active ? tl('Next {0}', [Dates.format(Ymd.parse(s.nextRunOn), lang)]) : tl('Paused'), divider: false),
                  Row(children: [
                    AmanaButton(label: s.active ? tl('Pause') : tl('Resume'), variant: ButtonVariant.secondary, compact: true, expand: false, onPressed: () => guarded(context, () => repo.setScheduledActive(s.id, !s.active))),
                    const SizedBox(width: Sp.sm),
                    AmanaButton(label: tl('Stop'), variant: ButtonVariant.quiet, compact: true, expand: false, onPressed: () => guarded(context, () => repo.cancelScheduled(s.id))),
                  ]),
                  Divider(color: c.line, height: Sp.lg),
                ]),
              ),
          ],

          // ---- purification
          SectionHeader(context.tr(PlanStr.purification)),
          Text(tl('If part of your income must be given away, record it here. It is kept apart from sadaqah and Zakat, and is never counted as extra reward. The amount is yours to decide.'), style: t.body),
          const SizedBox(height: Sp.sm),
          for (final p in purifications.take(3)) FigureRow(p.counterparty?.name ?? tl('Purification'), minor: -p.amount, note: Dates.format(Ymd.parse(p.valueDate), lang)),
          AmanaButton(label: tl('Record a purification gift'), icon: LucideIcons.droplets, variant: ButtonVariant.secondary, onPressed: _purify),

          // ---- receipts
          SectionHeader(context.tr(PlanStr.receipts)),
          if (history.isEmpty)
            Text(tl('Nothing given yet. Your receipts will appear here.'), style: t.labelMuted)
          else
            for (final x in history.take(8))
              FigureRow(x.counterparty?.name ?? x.description, minor: -x.amount, note: '${Dates.format(Ymd.parse(x.valueDate), lang)} · ${x.meta.note ?? 'Sadaqah'}', trailingIcon: LucideIcons.receipt, onTap: () => Routes.toReceipt(context, x.id)),

          // ---- private streak
          const SizedBox(height: Sp.lg),
          ToggleRow(
            title: tl('Show my private giving count'), subtitle: tl('Off by default. Only you see it, on this device. Never shared, never ranked.'), value: _streak,
            onChanged: (v) {
              Haptics.tick();
              setState(() => _streak = v);
            },
          ),
          if (_streak) Padding(padding: const EdgeInsets.only(top: Sp.sm), child: Text(tl('You gave in {0} of the last 12 months.', [months]), style: t.body)),
          IllustrativeNote(tl('Charities are fictional and registrations are demo labels, not verification.')),
        ])),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------- gift sheet

class _Gift {
  const _Gift(this.amount, this.monthly, this.charityId);
  final int amount;
  final bool monthly;
  final String? charityId;
}

class _GiftSheet extends StatefulWidget {
  const _GiftSheet({this.charity, this.purification = false});
  final Charity? charity;
  final bool purification;
  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  final _ctl = TextEditingController();
  bool _monthly = false;
  String? _charity;

  @override
  void initState() {
    super.initState();
    _charity = widget.charity?.id;
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final v = Money.parse(_ctl.text);
    final free = repo.account('acc-sav').freeToSpendMinor;
    String? err;
    if (v != null && v > free && !_monthly) err = tl('Only {0} is free to spend.', [Money.format(free)]);
    final valid = v != null && v > 0 && err == null && (_charity != null || !widget.purification);
    return SheetScaffold(
      title: widget.purification ? tl('Purification gift') : tl('Give to {0}', [widget.charity!.name]),
      footer: AmanaButton(label: tl('Review'), onPressed: valid ? () => Navigator.of(context).pop(_Gift(v, _monthly, _charity)) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!widget.purification) ...[
          Segmented<bool>(items: [SegmentItem(false, tl('One-off')), SegmentItem(true, tl('Every month'))], value: _monthly, onChanged: (x) => setState(() => _monthly = x)),
          const SizedBox(height: Sp.lg),
        ],
        AmountField(label: tl('Amount'), controller: _ctl, autofocus: true, error: err, onMinorChanged: (_) => setState(() {})),
        const SizedBox(height: Sp.sm),
        Wrap(spacing: Sp.sm, children: [
          for (final a in const [50000, 100000, 250000, 500000])
            IntrinsicWidth(child: AmanaButton(label: Money.formatWhole(a, code: false), variant: ButtonVariant.secondary, compact: true, expand: false, onPressed: () => setState(() => _ctl.text = (a ~/ 100).toString()))),
        ]),
        if (widget.purification) ...[
          const SizedBox(height: Sp.lg),
          Text(tl('Give it to'), style: context.t.label),
          const SizedBox(height: Sp.xs),
          for (final ch in repo.charities)
            Tappable(
              onTap: () => setState(() => _charity = ch.id), selected: _charity == ch.id, minSize: 52, radius: Rad.sm, semanticLabel: '${ch.name}${_charity == ch.id ? ', selected' : ''}', excludeSemantics: true,
              child: SizedBox(
                width: double.infinity,
                child: Row(children: [
                  Icon(_charity == ch.id ? LucideIcons.circleCheck : LucideIcons.circle, size: 20, color: _charity == ch.id ? context.c.primary : context.c.outline),
                  const SizedBox(width: Sp.md),
                  Expanded(child: Text(ch.name, style: context.t.body)),
                ]),
              ),
            ),
        ],
        const SizedBox(height: Sp.md),
      ]),
    );
  }
}
