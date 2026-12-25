import 'package:flutter/material.dart';

import '../../app/scope.dart';
import '../../data/banking_repository.dart';
import '../../design/components/button.dart';
import '../../design/components/controls.dart';
import '../../design/components/sheet.dart';
import '../../design/haptics.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import 'acc_strings.dart';
import 'history_filter.dart';
import 'txn_ui.dart';
import '../../l10n/tr.dart';

/// Returns the new filter, or null when dismissed.
Future<HistoryFilter?> showHistoryFilterSheet(BuildContext context, HistoryFilter current, {required bool accountScoped}) {
  return showAmanaSheet<HistoryFilter>(context, semanticLabel: context.tr(AStr.filters), builder: (_) => _FilterSheet(initial: current, accountScoped: accountScoped));
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.accountScoped});
  final HistoryFilter initial;
  final bool accountScoped;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late HistoryFilter f = widget.initial;

  Set<T> _toggle<T>(Set<T> s, T v) => s.contains(v) ? ({...s}..remove(v)) : {...s, v};

  Widget _label(String s) => Padding(padding: EdgeInsets.only(top: Sp.lg, bottom: Sp.sm), child: Semantics(header: true, child: Text(s, style: context.t.bodyStrong)));

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final presetLabels = {
      DatePreset.all: tl('All time'), DatePreset.last7: tl('Last 7 days'), DatePreset.thisMonth: tl('This month'), DatePreset.lastMonth: tl('Last month'), DatePreset.last3Months: tl('Last 3 months'),
    };
    final cats = categoryWords.keys.toList();
    final rails = repo.rails.where((r) => r.id != 'BANK').toList();
    return SheetScaffold(
      title: context.tr(AStr.filters),
      footer: Row(children: [
        Expanded(child: AmanaButton(label: context.tr(AStr.reset), variant: ButtonVariant.secondary, onPressed: f.isDefault ? null : () { Haptics.tick(); setState(() => f = HistoryFilter(accountId: f.accountId)); })),
        SizedBox(width: Sp.md),
        Expanded(flex: 2, child: AmanaButton(label: context.tr(AStr.apply), onPressed: () => Navigator.of(context).pop(f))),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(tl('Date')),
        Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [for (final p in DatePreset.values) ChoiceChipX(label: presetLabels[p]!, selected: f.preset == p, onTap: () => setState(() => f = f.copyWith(preset: p)))]),
        _label(tl('Money in or out')),
        Segmented<DirectionFilter>(
          items: [SegmentItem(DirectionFilter.all, tl('All')), SegmentItem(DirectionFilter.credit, 'In', semanticLabel: tl('Money in, credits')), SegmentItem(DirectionFilter.debit, tl('Out'), semanticLabel: tl('Money out, debits'))],
          value: f.direction, onChanged: (v) => setState(() => f = f.copyWith(direction: v)),
        ),
        _label(tl('Status')),
        Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
          for (final s in TxnStatus.values) ChoiceChipX(label: statusWord(context, s), selected: f.statuses.contains(s), onTap: () => setState(() => f = f.copyWith(statuses: _toggle(f.statuses, s)))),
        ]),
        _label(tl('Category')),
        Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
          for (final k in cats) ChoiceChipX(label: categoryWord(k), selected: f.categories.contains(k), onTap: () => setState(() => f = f.copyWith(categories: _toggle(f.categories, k)))),
        ]),
        _label(tl('Payment rail')),
        Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
          for (final r in rails) ChoiceChipX(label: r.name, selected: f.rails.contains(r.id), onTap: () => setState(() => f = f.copyWith(rails: _toggle(f.rails, r.id)))),
        ]),
        if (!widget.accountScoped) ...[
          _label(tl('Account')),
          Wrap(spacing: Sp.sm, runSpacing: Sp.xs, children: [
            ChoiceChipX(label: tl('All accounts'), selected: f.accountId == null, onTap: () => setState(() => f = f.copyWith(clearAccount: true))),
            for (final a in repo.accounts) ChoiceChipX(label: a.name, selected: f.accountId == a.id, onTap: () => setState(() => f = f.copyWith(accountId: a.id))),
          ]),
        ],
        const SizedBox(height: Sp.sm),
      ]),
    );
  }
}
