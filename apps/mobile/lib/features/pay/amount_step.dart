/// The amount step shared by Send, Own accounts, Scan and Bills: big serif amount, inline funds check,
/// our own number pad, the funding account, and the optional "when" controls.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/controls.dart';
import '../../design/components/list_row.dart';
import '../../design/components/tappable.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/dates.dart';
import '../../domain/hijri.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../domain/pay_rules.dart';
import 'pay_widgets.dart';
import '../../l10n/tr.dart';

/// Who the money is for, shown as a one-line strip above the amount, with a Change link.
class RecipientStrip extends StatelessWidget {
  const RecipientStrip({super.key, required this.name, required this.detail, this.onChange, this.icon});
  final String name, detail;
  final VoidCallback? onChange;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: EdgeInsets.symmetric(vertical: Sp.sm),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(children: [
        leadMono(name, icon: icon, size: 40),
        SizedBox(width: Sp.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: context.t.bodyStrong, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text(detail, style: context.t.labelMuted, maxLines: 2, overflow: TextOverflow.ellipsis),
        ])),
        if (onChange != null) TextAction(tl('Change'), onTap: onChange!, semanticLabel: tl('Change recipient')),
      ]),
    );
  }
}

/// Amount, one-line funds check, number pad.
class AmountEntry extends StatelessWidget {
  const AmountEntry({super.key, required this.text, required this.onKey, required this.checkLine, this.problem = false, this.label});
  final String text;
  final ValueChanged<String> onKey;
  final String checkLine;
  final bool problem;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AmountDisplay(text: text, error: problem, label: label ?? tl('Amount')),
      Semantics(
        liveRegion: true,
        child: Padding(
          padding: EdgeInsets.only(bottom: Sp.md),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: EdgeInsets.only(top: 2), child: Icon(problem ? LucideIcons.circleAlert : LucideIcons.wallet, size: 15, color: problem ? c.error : c.muted)),
            SizedBox(width: Sp.sm),
            Expanded(child: Text(checkLine, key: ValueKey('check-line'), style: t.label.copyWith(color: problem ? c.error : c.muted))),
          ]),
        ),
      ),
      AmountPad(onKey: onKey),
    ]);
  }
}

/// "Pay from" row: the funding account and what is free to spend.
class FromRow extends StatelessWidget {
  const FromRow({super.key, required this.account, required this.onTap, this.label});
  final Account account;
  final VoidCallback? onTap;
  final String? label;
  @override
  Widget build(BuildContext context) => PickerField(
        label: label ?? tl('Pay from'), value: '${account.name} · ${account.maskedNumber}', onTap: onTap ?? () {},
      );
}

enum When { now, later, monthly }

/// Now / Later / Monthly, with the date or day detail underneath.
class WhenControl extends StatelessWidget {
  const WhenControl({super.key, required this.when, required this.onWhen, required this.date, required this.onDate, required this.today, required this.day, required this.onDay, this.monthlyAllowed = true, this.monthlyNote});
  final When when;
  final ValueChanged<When> onWhen;
  final Ymd date, today;
  final ValueChanged<Ymd> onDate;
  final int day;
  final ValueChanged<int> onDay;
  final bool monthlyAllowed;
  final String? monthlyNote;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    Widget stepper({required String valueText, String? sub, required VoidCallback? dec, required VoidCallback? inc, required String decLabel, required String incLabel}) => Container(
          padding: const EdgeInsets.symmetric(vertical: Sp.xs),
          decoration: BoxDecoration(color: c.surface, borderRadius: Rad.rMd, border: Border.all(color: c.outline, width: 1.5)),
          child: Row(children: [
            Tappable(onTap: dec, semanticLabel: decLabel, radius: Rad.pill, minSize: 48, excludeSemantics: true, child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.chevronLeft, color: dec == null ? c.line : c.ink))),
            Expanded(child: Column(children: [
              Text(valueText, style: t.bodyStrong, textAlign: TextAlign.center),
              if (sub != null) Text(sub, style: t.caption, textAlign: TextAlign.center),
            ])),
            Tappable(onTap: inc, semanticLabel: incLabel, radius: Rad.pill, minSize: 48, excludeSemantics: true, child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.chevronRight, color: inc == null ? c.line : c.ink))),
          ]),
        );
    final first = nextMonthlyRun(today, day);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Segmented<When>(
        value: when, onChanged: onWhen,
        items: [SegmentItem(When.now, tl('Now')), SegmentItem(When.later, tl('Later')), SegmentItem(When.monthly, tl('Every month'), semanticLabel: monthlyAllowed ? tl('Every month') : tl('Every month, unavailable'))],
      ),
      const SizedBox(height: Sp.md),
      if (when == When.now) Text(tl('Goes as soon as you authorise it.'), style: t.labelMuted),
      if (when == When.later) ...[
        Wrap(spacing: Sp.sm, runSpacing: Sp.sm, children: [
          for (final p in [(today.addDays(1), tl('Tomorrow')), (nextBusinessDay(today), tl('Next business day')), (today.addDays(7), tl('In a week')), (Ymd(today.y, today.m, 1).addMonths(1), tl('1st of next month'))])
            ChoiceChipX(p.$2, selected: date == p.$1, onTap: () => onDate(p.$1)),
        ]),
        const SizedBox(height: Sp.md),
        stepper(
          valueText: dateShort(date) + (date.y != today.y ? ' ${date.y}' : ''), sub: '\u2248 ${HijriDate.fromGregorian(date).formatShort()}',
          dec: date.compareTo(today.addDays(1)) > 0 ? () => onDate(date.addDays(-1)) : null, inc: date.daysUntil(today.addDays(365)) > 0 ? () => onDate(date.addDays(1)) : null,
          decLabel: tl('Earlier day'), incLabel: tl('Later day'),
        ),
        Note(tl('Money leaves on that day. We check funds and limits again then, not today.')),
      ],
      if (when == When.monthly) ...[
        if (!monthlyAllowed)
          Text(monthlyNote ?? tl('Save this recipient first to repeat the payment.'), style: t.label.copyWith(color: c.warning))
        else ...[
          stepper(
            valueText: tl('On day {0} of every month', [day]), sub: tl('Days 1 to 28, so every month has one'),
            dec: day > 1 ? () { Haptics.tick(); onDay(day - 1); } : null, inc: day < 28 ? () { Haptics.tick(); onDay(day + 1); } : null, decLabel: tl('Earlier day of month'), incLabel: tl('Later day of month'),
          ),
          const SizedBox(height: Sp.sm),
          for (final (i, r) in upcomingRuns(first).indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                SizedBox(width: 56, child: Text(i == 0 ? tl('First') : tl('Then'), style: t.caption)),
                Expanded(child: Text(dateWithHijri(r), style: t.label)),
              ]),
            ),
          Note(tl('Pause or cancel any time in Scheduled. The Hijri date is approximate (tabular calendar).')),
        ],
      ],
    ]);
  }
}

/// Plain label + wrap of purpose chips.
class PurposeChips extends StatelessWidget {
  const PurposeChips({super.key, required this.purposes, required this.value, required this.onChanged});
  final List<String> purposes;
  final String? value;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tl('Purpose'), style: context.t.label),
        const SizedBox(height: Sp.sm),
        Wrap(spacing: Sp.sm, runSpacing: Sp.sm, children: [for (final p in purposes) ChoiceChipX(p, selected: value == p, onTap: () => onChanged(value == p ? null : p))]),
      ]);
}

/// One option of a rail list (CEFTS / SLIPS / RTGS): name, fee, arrival, limit; disabled with the reason.
class RailRow extends StatelessWidget {
  const RailRow({super.key, required this.option, required this.arrival, required this.selected, required this.onTap, this.last = false});
  final RailOption option;
  final Arrival arrival;
  final bool selected, last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = context.t;
    final r = option.rail;
    final fee = r.feeMinor == 0 ? tl('No fee') : tl('Fee {0}', [Money.format(r.feeMinor)]);
    final limit = r.minMinor > 100 ? tl('from {0}', [Money.formatWhole(r.minMinor)]) : 'up to ${Money.formatWhole(r.maxMinor)}';
    final enabled = option.eligible;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Tappable(
        key: ValueKey('rail-${r.id}'),
        onTap: enabled ? () { Haptics.tick(); onTap(); } : null, selected: selected, radius: Rad.sm, minSize: 64, excludeSemantics: true,
        semanticLabel: tl('{0}. {1}. Arrives {2}. Limit {3}.{4}{5}', [r.name, fee, arrival.headline, limit, enabled ? '' : ' Not available: ${option.reason}.', selected ? ' Selected.' : '']),
        child: Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: Sp.md),
          decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: c.line))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 22, height: 22, margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? c.primary : c.outline, width: 1.5)),
              child: selected ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: c.primary))) : null,
            ),
            const SizedBox(width: Sp.md),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(r.name, style: t.bodyStrong),
                const Spacer(),
                Text(fee, style: t.label),
              ]),
              const SizedBox(height: 2),
              Text(enabled ? '${arrival.headline} · $limit' : option.reason!, style: t.labelMuted),
              if (selected && enabled) Padding(padding: const EdgeInsets.only(top: 2), child: Text(arrival.detail, style: t.caption)),
            ])),
          ]),
        ),
      ),
    );
  }
}

/// A divider-less labelled block used between sections of the amount step.
class Block extends StatelessWidget {
  const Block(this.title, {super.key, required this.child, this.top = Sp.xl});
  final String title;
  final Widget child;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(title, style: context.t.h3.copyWith(fontSize: 18))),
          const SizedBox(height: Sp.sm),
          child,
        ]),
      );
}

/// Rows for ListRow-style choice with a trailing check.
Widget choiceRow(BuildContext context, {required String title, String? subtitle, required bool selected, required VoidCallback onTap, bool last = false, Widget? leading}) => ListRow(
      title: title, subtitle: subtitle, leading: leading, divider: !last, chevron: false, onTap: onTap, minHeight: 60,
      semanticLabel: '$title${subtitle == null ? '' : ', $subtitle'}${selected ? ', selected' : ''}',
      trailing: selected ? Icon(LucideIcons.check, size: 18, color: context.c.primary) : null,
    );
